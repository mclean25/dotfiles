---
name: babysit
description: >-
  Drives this checkout's own PR through review-bot rounds and merges it, when
  the human hands you the merge (/babysit, or asks you to land your branch).
  Works in wt worktrees and plain git/OpenCode/Codex checkouts. Not for the wt
  manager session; fleet-wide work is `shepherd`.
user_invocable: true
---

# Babysit

**Invoking this hands you the merge for this one branch.** Otherwise the human
merges. Merge when the branch has earned it, and say plainly when it hasn't.
Stopping to ask once the branch is ready is the wrong answer.

**Scope: your checkout only.** Never touch another branch, PR or thread.

## First: choose the mode

Do this before any command that writes.

- `WT_AGENT` is `manager`: stop. This is the wrong skill. Fleet sweeps belong
  to `shepherd`, and code changes and merges belong to the owning worktree's
  session.
- `WT_AGENT` is a slug, or `wt fleet --json` lists a row whose path is this
  checkout: use **wt mode**.
- Otherwise use **plain mode**, and never call `wt`. This covers plain git
  checkouts, OpenCode worktrees and Codex worktrees.

Resolve `<owner/name>` and the PR number `<N>` once, with
`gh pr view --json number,url,baseRefName`. Pass `--repo` explicitly after that.

## The loop

Each pass:

1. Read the state.
2. Do the one thing it calls for.
3. Wait minutes, not seconds, then repeat.

Re-read the state every pass, because the bot, CI and the base all change.

### Reading state: wt mode

```bash
wt fleet --json | jq '.[] | select(.slug == env.WT_AGENT)'
```

Read review state from this row, not from `gh` or the bot's comments.
`.pr.review_bot` already separates the bot's full passes from its appended
per-commit delta findings. Your own parsing would disagree with the badge the
human sees.

- `.pr` null: there is no PR when `.pr_note` is null. GitHub is unreachable
  when it's set.
- `.pr.review_bot`: `{state: pending|unresolved|clean|none, unresolved, stale}`.
  `stale: true` means the bot hasn't reviewed your current head.
- `.pr.checks`, `.pr.mergeable`, `.pr.merge_state`, `.pr.draft`,
  `.pr.unresolved_threads`, `.pr.unresolved_human_threads`.
- `.work.blockedOn`, `.work.verifyAfterMerge`, `.base` (the parent, when
  stacked).

### Reading state: plain mode

```bash
gh pr view <N> --repo <owner/name> \
  --json state,isDraft,headRefOid,baseRefName,mergeable,mergeStateStatus,reviewDecision,autoMergeRequest
gh pr checks <N> --repo <owner/name>
gh api graphql -F owner=<owner> -F name=<name> -F n=<N> -f query='
query($owner:String!,$name:String!,$n:Int!){repository(owner:$owner,name:$name){
  pullRequest(number:$n){
    headRefOid
    reviews(last:20){nodes{author{login} state submittedAt commit{oid}}}
    reviewThreads(first:100){nodes{id isResolved path line
      comments(first:1){nodes{databaseId author{login} body}}}}}}}'
```

- **Bot state:**
  - **Pending:** the review bot has a check run or review in progress on the
    head.
  - **Stale:** the bot's latest review has a `commit.oid` other than
    `headRefOid`.
  - **No review object:** if the bot posts none, use its latest check run or
    summary comment, matched to the head SHA.
- **Unresolved findings:** unresolved threads written by the bot.
- **Human threads:** unresolved threads written by anyone else.
- **Blockers:**
  - An external prerequisite the task recorded.
  - A stack parent: the base isn't the default branch, and it has an open PR.

### What to do

| state | do |
|---|---|
| no PR | finish and push the work first |
| draft | mark it ready only when it's finished; see *One-shot review* |
| bot pending | wait |
| bot has unresolved findings | address them; see *Findings* |
| clean but stale | wait for the review of the current head |
| clean, not stale, checks not failing, no threads | merge; see *Merging* |
| checks failing | read the failure first; see *Red check* |
| conflicting | rebase onto the base and resolve; in wt mode, `wt restack` if stacked |
| open human threads | reply to them and resolve them |
| open reader comments on a recorded guide (wt) | treat them as human threads: answer or fix, then mark them addressed |
| merged, and more work is asked for | see *Next PR* |

## Findings

Each finding needs four separate actions. None of them implies another.

1. Fix it, or decide not to.
2. Reply on the review thread itself, saying what you did or why you declined.
   A top-level PR comment isn't a thread reply. In plain mode:
   `gh api repos/<owner>/<name>/pulls/<N>/comments/<databaseId>/replies -f body=...`
3. Resolve the thread. Resolving it silently reads as "implemented". In plain
   mode:
   `gh api graphql -f query='mutation{resolveReviewThread(input:{threadId:"<id>"}){thread{isResolved}}}'`
4. Tick its box in the bot's summary comment, if it keeps one. The PR summary
   counts boxes, not threads.

Keep going after the first pass. The review that counts covers the head you
pushed last, and every round of fixes creates a new head.

## Pushing

A review belongs to one head SHA, and some bots have a per-head budget. Batch
your work:

1. Fix the whole round.
2. Verify locally.
3. Push once. After a rebase, use `git push --force-with-lease`.
4. Update the PR body and any change guide your instructions require. In wt
   mode, re-run `wt guide <url>` for a recorded guide.

To re-run a check, re-run it with `gh run rerun <run-id> --failed`. Never push,
or push an empty commit, to re-trigger anything.

## Red check

| shape | meaning |
|---|---|
| `skipped`, 0 steps | draft gate |
| `failed`, 0 steps, ~2 s | billing or quota refusal |
| `fail` while still running | interim state |
| `fail` after minutes of real steps | read `gh run view <id> --log-failed`; fix a real failure, re-run a crash |

None of these is a review finding. Only the last one needs action.

## One-shot review

Marking a PR ready (`gh pr ready <N>`) can trigger a review that won't
re-trigger. Do it only once the branch has stopped moving:

- The work is done.
- No checks are failing.
- Your own review is done.

## Merging

Merge when all of these are true on the current head:

- The bot's review is clean and not stale.
- No checks are failing.
- No threads are open.
- The PR isn't conflicting.

Don't merge if any of these holds:

- **A blocker is set.**
  - wt mode: `.work.blockedOn` is set. Run `wt status --unblock` only if the
    gate is satisfied. Re-asserting `ready` without `--blocked-on` clears the
    gate, so check it first.
  - Plain mode: a recorded prerequisite hasn't happened yet.
- **Your stack parent hasn't landed.** In wt mode, if the order looks wrong,
  run `wt manager send`.
- **You can't honestly claim `low` or `medium` risk.** Verify it, or hand the
  risk back to the human. In wt mode that means `needs-human`. In plain mode,
  report it and stop.
- **The human said not to.**

Anything else goes in the note, and you merge. That includes a declined
finding, a re-triggered check, or a note for the human.

### wt mode

```bash
wt status ready --risk <low|medium> -m "<note>"
wt merge
```

`wt merge` arms GitHub's merge-when-ready. It picks the merge queue or classic
auto-merge from the PR's base branch.

- **Exit 75:** a required check hasn't reported yet. Wait and re-run; don't
  escalate.
- **Disarming:** `wt merge --cancel` disarms and dequeues.

### Plain mode

First, check whether the base uses a merge queue:

```bash
gh api graphql -F owner=<owner> -F name=<name> -F b=<base> \
  -f query='query($owner:String!,$name:String!,$b:String!){repository(owner:$owner,name:$name){mergeQueue(branch:$b){id}}}'
```

- **Queue present:** run `gh pr merge <N> --repo <owner/name>` with no method
  flag. The queue sets the method. Don't use `--auto`: on queue bases it fails
  with a misleading "Auto merge is not allowed" error.
- **No queue:** run `gh pr merge <N> --repo <owner/name> --auto --<method>`.
  Use the repository's method (`squash`, `merge` or `rebase`). Check the repo
  settings or recent merged PRs.
- **Disarming:** `gh pr merge <N> --disable-auto`.

Before merging, post the note as a PR comment so the human can see what landed
and why.

### Both modes

Once the merge is armed or queued, you're finished. Checks that are still
running are fine. Don't watch the queue, and don't merge again.

## After it lands

- **Post-merge verification:** if it's required, confirm the deploy that
  contains the change is live, then run the steps. In wt mode, the steps are in
  `verifyAfterMerge`. Finish with
  `wt status verified -m "<what you checked, where>"`. In plain mode, report
  what you checked and where.
- **Cleanup:** don't remove the worktree or checkout. In wt mode, merge cleanup
  archives it.
- **Stopping:** stop at one of these points:
  - It merged and verification is done.
  - It's blocked on a human.
  - A pass finds nothing to do or wait for.

  Never keep polling a clean current-head review; merge it.

## Next PR

When the human asks for more work after the merge, don't reset the merged
branch onto the base by hand. The merged PR would stay attached to the branch.

- **wt mode:** run `wt next`. Use `--issue <ID>|none` or `--gh <N>|none` for a
  different issue. It moves the worktree to a fresh branch from the latest base
  and keeps its sessions, section and history. Then `wt status working`.
- **Plain mode:** fetch, then create a new branch from the latest base:
  `git switch -c <new-branch> origin/<base>`.

Then commit, run `git push -u origin HEAD`, open the PR and run this loop.
