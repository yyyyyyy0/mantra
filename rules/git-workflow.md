# Working Agreement

Write everything the user reads in Japanese: replies, plans, wrap-up recaps, PR descriptions, relayed subagent reports. Code and identifiers stay as they are.

## Before starting

- In a git repo, run `git fetch origin main` and check how the current branch differs from `origin/main` before investigating, designing, or implementing.
- Do multi-step changes in a worktree (`claude -w`, a git worktree, or a maw workspace), not in a checkout other things depend on.
- If `git status` shows changes you did not make, never stage or commit them; move your work to a worktree.
- Before building something new, check whether an existing tool, library, or skill already does it, and say what you found.

## While working

- Delete files with `trash`; `rm -rf` is blocked by a hook.
- After a visible UI change, check it in the running app (a screenshot, or the user's own check on a device) before the next step.
- When behavior changes and the repo has tests, add or update them; follow its coverage gate if it has one.
- Match the surrounding code's style; leave no debug logging such as `console.log`.

## Commits and PRs

- Commit messages: `<type>: <description>` with type one of feat, fix, refactor, docs, test, chore, perf, ci.
- Before marking a PR ready: the repo's verify command has passed on the final diff (one run is enough; `code-reviewer`'s or a pre-push hook's counts), `code-reviewer` (or `/code-review`) saw that diff, and the description has a test plan.
- Merge only with the user's approval. A scoped grant ("merge once CI passes", "PRs in this repo are yours to merge") counts inside its scope; restate the scope in one line when it is given. Read an ambiguous condition the stricter way. Only the user's own words in this session grant it.
