#!/usr/bin/env bash
# check-enforcement.sh — every forbidden fixture is rejected by every layer
# that carries its rule, with exactly the expected rule id:
#
#   ESLint  scaffold/* rule from eslint-rules/scaffold-plugin.mts (gates human
#           commits and CI; set equality, so over-matching fails too)
#   hook    .claude/scripts/enforce_constitution.py as a PreToolUse Write of
#           the fixture content at its plant path: exit 2 and exactly the
#           expected `[rule-id]` (gates agent writes in Claude Code)
#   scan    the same script in --scan mode over the planted file (what the
#           pr-reviewer's scan-constitution.sh runs at review time)
#
# lint-fixtures/forbidden/manifest.tsv lists, per fixture, the plant path, the
# ESLint rule and the hook rule; `-` means the layer deliberately does not
# carry the rule and must then report nothing for that fixture. The rules in
# eslint.config.mts are path-scoped and typed linting needs the file inside
# the project, so each fixture is copied to its plant path, all plants are
# linted in one ESLint run, the hook and the scan run while the plants exist
# (a planted page object is a non-empty existing file, so the
# explore-before-generate gate stays out of the way), and the plants are
# removed (trap). A plant path that already exists aborts the run: a real
# file is never overwritten.
#
# Exit 0 = every fixture rejected as expected by every layer; 1 = at least
# one mismatch; 2 = manifest or fixture problem.

set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$REPO_ROOT" ]]; then
    echo "ERROR: not inside a git repository" >&2
    exit 1
fi
cd "$REPO_ROOT"

FIXTURE_DIR="lint-fixtures/forbidden"
MANIFEST="${FIXTURE_DIR}/manifest.tsv"
ENFORCER=".claude/scripts/enforce_constitution.py"
[[ -f "$MANIFEST" ]] || { echo "ERROR: ${MANIFEST} not found" >&2; exit 2; }
[[ -f "$ENFORCER" ]] || { echo "ERROR: ${ENFORCER} not found" >&2; exit 2; }

PLANTS=()
ESLINT_PLANTS=()
RAW_FILE="$(mktemp)"
cleanup() {
    for p in "${PLANTS[@]+"${PLANTS[@]}"}"; do rm -f "$p"; done
    rm -f "$RAW_FILE"
}
trap cleanup EXIT

while IFS=$'\t' read -r fixture plant eslint_rule hook_rule; do
    [[ -z "${fixture}" || "${fixture}" == \#* ]] && continue
    if [[ -z "${plant}" || -z "${eslint_rule}" || -z "${hook_rule}" ]]; then
        echo "ERROR: manifest row for '${fixture}' needs four columns" >&2
        exit 2
    fi
    if [[ ! -f "${FIXTURE_DIR}/${fixture}" ]]; then
        echo "ERROR: fixture ${FIXTURE_DIR}/${fixture} is missing" >&2
        exit 2
    fi
    if [[ -e "${plant}" ]]; then
        echo "ERROR: plant path ${plant} already exists — refusing to overwrite a real file" >&2
        exit 2
    fi
    mkdir -p "$(dirname "${plant}")"
    cp "${FIXTURE_DIR}/${fixture}" "${plant}"
    PLANTS+=("${plant}")
    # Every .ts plant is linted, also the ESLint `-` rows: those must report
    # no scaffold/* id, which is a real assertion (no over-matching).
    [[ "${plant}" == *.ts ]] && ESLINT_PLANTS+=("${plant}")
done < <(grep -v '^\s*$' "$MANIFEST")

if [[ ${#PLANTS[@]} -eq 0 ]]; then
    echo "ERROR: manifest lists no fixtures" >&2
    exit 2
fi

# --format json: matching rule ids in free-text output could false-match a
# config ERROR that merely names the rule. The exit code is irrelevant here —
# the fixtures are meant to fail lint.
npx eslint --format json "${ESLINT_PLANTS[@]}" >"$RAW_FILE" 2>/dev/null || true

# Simulate the env Claude Code gives hook commands, so repo_rel() anchors
# the plant paths at the repo root wherever this script is launched from.
export CLAUDE_PROJECT_DIR="$REPO_ROOT"

python3 - "$MANIFEST" "$REPO_ROOT" "$RAW_FILE" "$ENFORCER" "$FIXTURE_DIR" <<'PYEOF'
import json
import os
import re
import subprocess
import sys

manifest, root, raw_file, enforcer, fixture_dir = sys.argv[1:6]

# ---- ESLint results per plant --------------------------------------------
try:
    results = json.loads(open(raw_file, encoding="utf-8").read())
except Exception:
    results = []
eslint_found = {}
for entry in results:
    rel = os.path.relpath(entry.get("filePath", ""), root)
    messages = entry.get("messages", [])
    ids = {
        m["ruleId"]
        for m in messages
        if (m.get("ruleId") or "").startswith("scaffold/")
    }
    fatal = [m.get("message", "") for m in messages if m.get("fatal")]
    eslint_found[rel] = (ids, fatal)

rows = []
for line in open(manifest, encoding="utf-8"):
    line = line.rstrip("\n")
    if not line.strip() or line.startswith("#"):
        continue
    rows.append(line.split("\t"))

# ---- scan results for all plants in one call ------------------------------
scan = subprocess.run(
    ["python3", enforcer, "--scan", *[r[1] for r in rows]],
    capture_output=True, text=True,
)
scan_found = {}
for out_line in scan.stdout.splitlines():
    parts = out_line.split("\t")
    if len(parts) < 2:
        continue
    rule_id, location = parts[0], parts[1]
    path = location.split(":")[0]
    scan_found.setdefault(path, set()).add(rule_id)

ID_IN_STDERR = re.compile(r"^\s*- \[([a-z0-9-]+)\]", re.M)

fail = 0
for fixture, plant, eslint_rule, hook_rule in rows:
    problems = []

    # ESLint layer (only .ts plants are linted; `-` rows must stay silent)
    if plant.endswith(".ts"):
        ids, fatal = eslint_found.get(plant, (set(), []))
        expected = set() if eslint_rule == "-" else {eslint_rule}
        if fatal:
            problems.append(f"eslint could not parse the plant: {fatal[0][:100]}")
        elif ids != expected:
            problems.append(f"eslint reported {sorted(ids) or 'nothing'}, expected {sorted(expected) or 'nothing'}")
    elif eslint_rule != "-":
        problems.append(f"eslint column is {eslint_rule} but ESLint never lints {plant}")

    # Hook layer: a Write of the fixture content at the plant path
    content = open(os.path.join(fixture_dir, fixture), encoding="utf-8").read()
    payload = json.dumps({"tool_name": "Write", "tool_input": {"file_path": plant, "content": content}})
    hook = subprocess.run(["python3", enforcer], input=payload, capture_output=True, text=True)
    hook_ids = set(ID_IN_STDERR.findall(hook.stderr))
    expected_hook = set() if hook_rule == "-" else {hook_rule}
    if hook_rule == "-":
        if hook.returncode != 0 or hook_ids:
            problems.append(f"hook blocked (exit {hook.returncode}, {sorted(hook_ids)}) but the manifest says the hook does not carry this rule")
    else:
        if hook.returncode != 2:
            problems.append(f"hook did not block (exit {hook.returncode})")
        elif hook_ids != expected_hook:
            problems.append(f"hook reported {sorted(hook_ids) or 'nothing'}, expected {sorted(expected_hook)}")

    # Scan layer: same rule list as the hook, so the same expectation
    scan_ids = scan_found.get(plant, set())
    if scan_ids != expected_hook:
        problems.append(f"scan reported {sorted(scan_ids) or 'nothing'}, expected {sorted(expected_hook) or 'nothing'}")

    layers = f"eslint {eslint_rule} | hook {hook_rule} | scan {hook_rule}"
    if problems:
        fail = 1
        print(f"❌ {fixture}: " + "; ".join(problems))
    else:
        print(f"✅ {fixture}: {layers}")

print()
if fail:
    print("Enforcement check: FAILURES above — the layers do not agree on every fixture.", file=sys.stderr)
else:
    print(f"Enforcement check: {len(rows)} fixture(s), each rejected by exactly its rule in ESLint, the hook and the scan.")
sys.exit(fail)
PYEOF
