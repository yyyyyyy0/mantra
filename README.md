# mantra

日本語版: [README.ja.md](./README.ja.md)

My personal Claude Code harness: four short rule files, four agents and two hooks (a command guard and a Stop check), linked into `~/.claude` from a dedicated clone. It needs only bash and jq.

## What it is

Claude Code loads `~/.claude/rules` and `~/.claude/agents` in every session. mantra is the version-controlled source for both, plus the scripts that keep them safe to change.

- **Rules** say how I want work done: use subagents and reviews without being asked, pick the cheapest model that does the job, avoid a few known shortcuts, follow my git habits.
- **Agents**: the reviewers `code-reviewer`, `security-reviewer` and `mob-critic` (sonnet), and a haiku `Explore`. Planning stays in the main session.
- **Guard hook**: a PreToolUse hook that denies destructive commands and attempts to bypass git hooks.
- **Templates** for adding a small harness to other repos.

## Why it is small

mantra used to be much bigger: fifteen agents, a TypeScript sync tool, and about 40 KB of rules loaded in every session. Usage data showed that most of it was never used or had no visible effect. Current guidance also favours short always-on instructions that get pruned whenever a new model ships. So the rules are capped at 200 lines and 8 KB, and the rest was retired. The evidence and reasoning are in [docs/MODERNIZATION_PLAN.md](./docs/MODERNIZATION_PLAN.md). Everything from before is recoverable from the git tag `pre-redesign`.

## Layout

| Path | Contents |
|---|---|
| `rules/` | `delegation.md`, `failure-modes.md`, `git-workflow.md`, `pstack-models.md` (always loaded, 200 lines / 8 KB in total) |
| `agents/` | `code-reviewer`, `security-reviewer`, `mob-critic`, `Explore` (haiku, replaces the built-in one) |
| `hooks/guard.sh` | PreToolUse guard for destructive commands and hook bypasses |
| `hooks/excuse-check.sh` | Stop hook that sends the agent back once for workaround comments and unrequested report `.md` files it wrote (read from the session transcript, no git) |
| `scripts/` | `install.sh`, `deploy.sh`, `verify.sh`, `pstack.sh`, `codex-agents.sh` |
| `codex/` | `AGENTS.md`, the global instructions for Codex, built by `scripts/codex-agents.sh` from `AGENTS.head.md`, `rules/git-workflow.md` and `rules/failure-modes.md` |
| `pstack/PIN` | Source and pinned commit of the pstack base |
| `githooks/pre-push` | Runs `scripts/verify.sh` before a push |
| `tests/` | Shell tests for the guard, `install.sh`, `deploy.sh`, `pstack.sh` and `verify.sh` |
| `templates/` | Pointer-style `AGENTS.md` and a pre-push hook for other repos |
| `skills/` | Claude Code skills (`skills/<name>/SKILL.md`); `install.sh` links each into `~/.claude/skills/` |
| `docs/` | The redesign plan, the rules mapping, and the [harness guide for other repos](./docs/ja/harness-engineering.md) (Japanese) |

## Install

There are two checkouts. The dev checkout (for example `~/src/mantra`) is where you work, in branches and worktrees as you like. The live clone `~/.mantra/live` is detached at `origin/main`, and `~/.claude` points only at it. Work in progress therefore never changes the live config.

First install, from the dev checkout:

```sh
scripts/deploy.sh --init
```

This clones the live clone and then deploys it. `scripts/install.sh` does the linking:

- `~/.claude/rules` becomes a symlink to `<live>/rules`.
- `~/.claude/agents/` becomes a real directory with one symlink per mantra agent. Other agents already in it are kept.
- When `~/.codex` exists, `~/.codex/AGENTS.md` becomes a symlink to `<live>/codex/AGENTS.md`. A real file there is moved to `AGENTS.md.bak-<time>`; a symlink to anywhere else is left alone. Nothing else under `~/.codex` is touched.
- It supports `--dry-run`, is idempotent, and never edits `settings.json`.
- It refuses to run from anything but the live clone (for the real `HOME`, only from `~/.mantra/live`).

Register the guard once by hand in `~/.claude/settings.json`, merging into any existing hooks:

```json
"PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "bash ~/.mantra/live/hooks/guard.sh"}]}]
```

The guard is fail-open: if `jq` is missing it does nothing. It is a seatbelt against accidents, not a sandbox.

The Stop hook `excuse-check.sh` is registered the same way. It never runs git and never reads the repository: it reads the session transcript (`transcript_path` from the hook input) and checks only the Edit and Write calls the agent itself made, and only if the written line is still in the file. For an Edit, lines that were already in `old_string` are not reported. Each finding is reported once per session (at most 10 are listed, the rest are only counted), a stop looks at no more than 40 Write/Edit calls and 50 findings, and your own uncommitted changes are never reported. A Write over an existing file such as `SUMMARY.md` cannot be told from a new one, and if the same line occurs several times the first occurrence's line number is shown. Files written through Bash and edits made by subagents are not seen (register the script for `SubagentStop` as well to cover subagents):

```json
"Stop": [{"hooks": [{"type": "command", "command": "bash ~/.mantra/live/hooks/excuse-check.sh", "timeout": 10}]}]
```

In the dev checkout, turn on the pre-push gate once:

```sh
git config core.hooksPath githooks
```

## Updating

1. Make the change in a branch or worktree of the dev checkout and open a PR.
2. CI (`validate`) runs `scripts/verify.sh`.
3. A human merges.
4. Run `scripts/deploy.sh` from the dev checkout.

`scripts/deploy.sh [--init] [--dry-run] [--force]` does the following:

- fetches origin in the live clone, and refuses a non-fast-forward unless you pass `--force`;
- shows `git log --stat` of what will change;
- verifies origin/main in a temporary export (`bash -n` on both hooks, then `scripts/verify.sh`) before switching;
- checks out origin/main detached and runs `install.sh`; if that fails, it returns to the previous commit.

## Verify

```sh
npm run verify    # same as: bash scripts/verify.sh
```

It has no dependencies. It needs bash and jq; shellcheck is optional locally and required in CI. It checks:

- the always-on rules budget (200 lines, 8 KB);
- a few sentinel strings that must survive in `rules/`;
- no relative `../` links in `rules/` or `agents/`;
- agent frontmatter, and that agents do not set `hooks`, `mcpServers` or `permissionMode`;
- that `codex/AGENTS.md` matches what `scripts/codex-agents.sh` builds (run it after changing a source) and fits Codex's 32 KiB limit;
- the shell test suites in `tests/`;
- shellcheck.

## Maintenance

- When a new Claude model ships, run `/doctor prompt-audit` and go through each rule line with one question: would removing this cause a mistake? If not, delete it.
- To bring back a retired behavior, find it in [docs/redesign/rules-mapping.md](./docs/redesign/rules-mapping.md) and restore one line from `git show pre-redesign:rules/<file>`.

## Skills

`skills/` holds Claude Code skills as `skills/<name>/SKILL.md`. `install.sh` links each one as `~/.claude/skills/<name>` into the live clone. A real directory of the same name is moved to `~/.claude/skills.bak/`; a same-named symlink that points elsewhere stops the install before anything changes. Skills that are not mantra's are never touched.

| Skill | Purpose |
|---|---|
| `nil-mode` | This user's working style. It builds on [pstack](https://github.com/cursor/plugins/tree/main/pstack)'s `poteto-mode` and overrides only what differs (Japanese, when to stop, grant scope, models, verification, adversarial review). `scripts/pstack.sh` fetches pstack at the commit pinned in `pstack/PIN` into `~/.mantra/vendor/pstack/`. Design: [docs/redesign/pstack-layer.md](./docs/redesign/pstack-layer.md) |
| `deepen-request` | Rewrite a request the way a top expert in its field would approach it, show the rewrite, then execute it (`/deepen-request <request>`) |
| `grilling` | Round-by-round interview that settles open decisions before work starts; `nil-mode` follows it for its pre-work grill. Copied unmodified from [mattpocock/skills](https://github.com/mattpocock/skills) (MIT) |
| `grill-me` | `/grill-me` entry point that calls `grilling`. Copied unmodified from the same repo |

A skill copied from another repo keeps three files: `SKILL.md` (unmodified), the upstream `LICENSE`, and `UPSTREAM` (`repo=`, `commit=`, `path=`, and `blob=`, the git blob SHA of `SKILL.md` at that commit). `verify.sh` check j fails when `SKILL.md` no longer hashes to `blob=`, so local edits are caught; put overrides for this user in `nil-mode` instead. To take a new upstream version, replace `SKILL.md` with the file at the new commit and update `commit=` and `blob=` (`git hash-object --no-filters skills/<name>/SKILL.md`).

## Other repos

[docs/ja/harness-engineering.md](./docs/ja/harness-engineering.md) (Japanese) explains how to give another repo a minimal harness. The templates are [templates/repo-agents-pointer.md](./templates/repo-agents-pointer.md), a thin `AGENTS.md` that points to the real docs, and [templates/repo-pre-push.example.sh](./templates/repo-pre-push.example.sh), a pre-push hook that calls one verify command.

## License

MIT. See [LICENSE](./LICENSE).
