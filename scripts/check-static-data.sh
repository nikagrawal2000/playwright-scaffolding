#!/usr/bin/env bash
# check-static-data.sh — test-data/static holds TypeScript only.
#
# Constitution WON'T: No JSON Static Data — `test-data/static/**` is `.ts`
# with `as const` exports. The write-time hook blocks an agent writing a
# `.json` there (hook rule no-json-static-data); ESLint never lints non-TS
# files, so this script is the harness-neutral twin for human commits, the
# pre-commit gate and CI. Any file that is not `.ts` fails.
#
# Exit 0 = clean, 1 = a non-TypeScript file is present.

set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$REPO_ROOT" ]]; then
    echo "ERROR: not inside a git repository" >&2
    exit 1
fi
cd "$REPO_ROOT"

DIR="test-data/static"
if [[ ! -d "$DIR" ]]; then
    echo "SKIP: ${DIR} not present — nothing to check."
    exit 0
fi

# Tracked and untracked alike: a stray .json is a violation before it is added.
offenders="$(find "$DIR" -type f ! -name '*.ts' ! -name '.DS_Store' | sort)"
count_ts="$(find "$DIR" -type f -name '*.ts' | wc -l | tr -d ' ')"

if [[ -n "$offenders" ]]; then
    while IFS= read -r f; do
        echo "DRIFT ${f} :: not a .ts file — static data is TypeScript with \`as const\` exports (Constitution WON'T: No JSON Static Data)"
    done <<< "$offenders"
    echo
    echo "Static data: $(printf '%s\n' "$offenders" | wc -l | tr -d ' ') non-TypeScript file(s) under ${DIR}."
    exit 1
fi

echo "Static data: ${count_ts} .ts file(s) under ${DIR}, no other file types."
