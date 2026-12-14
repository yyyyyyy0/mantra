#!/usr/bin/env bash
# Build codex/AGENTS.md, the global instructions file for Codex, from the
# rules that are not specific to Claude Code.
#
#   scripts/codex-agents.sh            write codex/AGENTS.md
#   scripts/codex-agents.sh --check    exit 1 when codex/AGENTS.md is missing or stale
#   scripts/codex-agents.sh --print    print the result, write nothing
#
# Codex reads one file ($CODEX_HOME/AGENTS.md) and has no include syntax, so
# the sources are concatenated and the result is committed. scripts/install.sh
# links ~/.codex/AGENTS.md to it; scripts/verify.sh runs --check.
set -euo pipefail
unset CDPATH

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
OUT="$ROOT/codex/AGENTS.md"
SOURCES=(codex/AGENTS.head.md rules/git-workflow.md rules/failure-modes.md)

usage() {
  cat <<'USAGE'
Usage: scripts/codex-agents.sh [--check | --print]

Writes codex/AGENTS.md from codex/AGENTS.head.md, rules/git-workflow.md and
rules/failure-modes.md.
--check  exit 1 when codex/AGENTS.md is missing or differs from the sources
--print  print the result and write nothing
USAGE
}

MODE='write'
case "${1:-}" in
  '') ;;
  --check) MODE='check' ;;
  --print) MODE='print' ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    echo "codex-agents.sh: unknown argument: $1" >&2
    usage >&2
    exit 2
    ;;
esac
if [ "$#" -gt 1 ]; then
  echo "codex-agents.sh: too many arguments" >&2
  usage >&2
  exit 2
fi

for f in "${SOURCES[@]}"; do
  if [ ! -f "$ROOT/$f" ] || [ -L "$ROOT/$f" ]; then
    echo "codex-agents.sh: source is missing or a symlink: $f" >&2
    exit 2
  fi
done

render() {
  local f first=1
  for f in "${SOURCES[@]}"; do
    [ "$first" -eq 1 ] || printf '\n'
    first=0
    cat "$ROOT/$f"
  done
}

case "$MODE" in
  print)
    render
    ;;
  check)
    if [ ! -f "$OUT" ] || [ -L "$OUT" ]; then
      echo "codex-agents.sh: codex/AGENTS.md is missing or a symlink; run scripts/codex-agents.sh" >&2
      exit 1
    fi
    # The trailing x keeps $(...) from dropping a difference in final newlines.
    want=$(
      render
      printf x
    )
    have=$(
      cat "$OUT"
      printf x
    )
    if [ "$want" != "$have" ]; then
      echo "codex-agents.sh: codex/AGENTS.md is stale; run scripts/codex-agents.sh" >&2
      exit 1
    fi
    ;;
  write)
    render >"$OUT"
    echo "wrote codex/AGENTS.md ($(wc -c <"$OUT" | tr -d ' ') bytes)"
    ;;
esac
