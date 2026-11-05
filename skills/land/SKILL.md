---
name: land
description: "Review and fix the current branch with matt-code-review, create or reuse its PR with gh-pr, then use babysit to see it through remote review and merge. Works with or without wt. Use when the user invokes $land or asks to review, fix, and land this branch. Scoped to one checkout; requires the project's matt-code-review skill."
---

# Land

Finish an implemented task in this order: local review, fixes, PR creation,
remote review, then merge. Use the existing skills as the source of their
procedures.

Invoking `$land`, or explicitly asking to review and land this branch,
delegates this task's commit, push, PR, review-thread responses and merge. Act
on that delegation once the branch meets the merge requirements.

These don't authorize landing the current checkout:

- A discussion about this skill.
- A request to create this skill.
- Ordinary task completion.

## Choose the mode

Use **wt mode** when either of these is true:

- `WT_AGENT` is set to a worktree slug.
- `wt` is on PATH and `wt fleet --json` lists a row whose path is this
  checkout.

Otherwise, use **plain mode**. That includes plain git checkouts, OpenCode
worktrees and Codex worktrees. If `WT_AGENT` is `manager`, stop. The manager
session can't run this workflow.

| concern | wt mode | plain mode |
|---|---|---|
| status updates | `wt status <state>` | none; report state in the final message |
| task brief / spec | the wt task, `prompt.txt`, linked issues | the session's task, linked issue, branch-name issue key |
| recorded base | the worktree's recorded base / stack parent | the branch's upstream or `gh pr view` base |
| dev server | `wt dev ...` | the project's own instructions |
| remote review + merge | `babysit` (wt mode) | `babysit` (plain mode) |

In either mode, operate only on this checkout and its PR. If you're unsure who
owns the checkout, resolve that before any writes.

## Resolve dependencies

Locate these skills and read each before its phase:

- **`matt-code-review`:** the project's copy, normally under `.agents/skills/`
  or `.claude/skills/`.
- **`gh-pr`:** the personal skill.
- **`babysit`:** the personal skill. It handles both modes.

If a required skill is missing, report which one and stop before publishing.
Keep their responsibilities separate. This skill supplies the task context, the
ordering and the handoff between them.

## Prepare a complete review subject

Inspect committed, staged, unstaged and untracked changes. Use the session and
the task brief to identify the task's changes. Preserve unrelated work.

Before the first review, commit only the task's changes. That way the review
skill's comparison to `HEAD` covers the complete implementation. Resolve
uncertain ownership before including files in a commit or push.

Resolve the intended PR base from these sources, in order:

1. The user's instruction.
2. The existing PR.
3. The recorded base: the wt base in wt mode, or the upstream branch in plain
   mode.

Preserve a stack parent. Use the repository's default branch only as a fallback
for an independent branch.

Use `gh-pr`'s context helper with that base. Run the helper from the current
checkout, because its Git commands use the caller's directory. Pass the branch
and base explicitly when needed.

Fetch in this checkout before comparing remote refs. Then:

- Resolve the base commit and record it as the fixed point for
  `matt-code-review`.
- Check that the ref exists and the task diff isn't empty. For an empty diff,
  report that there's nothing to land.
- Reuse any existing PR for this head branch. If it has already merged and no
  new work is requested, run only the post-merge steps.

Give the review skill the fixed point and the issue or spec source you know of.
The originating task instructions can serve as requirements when they are the
actual specification. Label the source accurately. Resolve a missing
requirement only when it prevents a sound review.

## Review, decide, and fix

In wt mode, set `wt status review`. Then run `matt-code-review`. Keep its
Standards and Spec reviews independent and their findings separate. Its review
agents are read-only. When launching agents, apply the model, effort and
service-tier rules from the applicable instructions.

Check each finding against the current code, callers, requirements and
repository conventions. Apply every sound improvement within the task's scope,
including worthwhile minor fixes. Treat code smells as judgment calls, but
documented repository rules take priority. A review suggestion alone isn't a
merge gate. For each finding you reject or defer, record a short reason.

In wt mode, set `working` while applying fixes. Run the required checks and any
manual verification the task needs. Commit accepted fixes together after
verification. If fixes materially change an earlier review conclusion, repeat
the affected review and checks against the updated commits.

Stop the local review loop when no accepted fixes or required checks remain.
Report work that needs a separate task. Don't keep expanding this branch.

## Open the PR and run the merge loop

Push the verified commits as one batch. For the first push, use the
checkout's documented upstream setup, commonly `git push -u origin HEAD`.

Run `gh-pr` to create a concise draft PR, or continue the existing PR. Keep the
resolved base and the issue-title prefix. Use a body file for multiline PR
text. The draft is an intermediate step in this workflow, not its completion.

Read and run the current `babysit` skill. It handles bot state, thread
replies and resolution, CI diagnosis, conflicts, risk, merge gates and the
merge itself. In plain mode, it does all of this with `gh` and never calls
`wt`.

This invocation carries the merge delegation, so don't ask again just because
the branch is ready.

- Wait for CI on the draft when its checks run on drafts.
- If a required job waits for readiness, mark the PR ready once local work is
  stable.
- Keep known fixes and failing local checks out of a one-shot review trigger.
- Batch fixes per review round.
- A missing required review isn't a clean review.
- A clean review of an older head doesn't cover the latest push.

Before you request human action, repair routine setup failures and continue
independent work.

## Finish with the actual state

Report:

- The PR URL.
- Accepted fixes.
- Rejected or deferred findings, with reasons.
- Verification run.
- The actual merge state, as one of these:
  - **Merged:** the PR has landed. Complete any post-merge verification that
    is now due.
  - **Merge armed or queued:** GitHub accepted the merge request. Stop
    watching the queue. Record any post-merge verification for when the landed
    version becomes available.
  - **Needs human action:** name the exact unresolved gate, action or
    decision, and give a concrete recommendation. In wt mode, also set the
    matching wt status. Don't request permission again for work this
    invocation already authorized.

When verification no longer needs the dev server, stop it (`wt dev stop` in wt
mode).
