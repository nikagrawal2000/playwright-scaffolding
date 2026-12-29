#!/usr/bin/env bash
# check-hook-eslint-parity.sh
#
# The Constitution's mechanical rules live in TWO enforcement implementations:
# the PreToolUse hook (.claude/scripts/enforce_constitution.py, regex, gates
# agent writes) and the local ESLint plugin (eslint-rules/scaffold-plugin.mts,
# AST, gates human commits + CI). Their rule sets were hand-mirrored by
# convention only — this gate makes the seam explicit and bidirectional:
#
#   1. Every hook rule id maps to an ESLint rule id, or to `-` with a reason
#      (regex-only rules the AST layer deliberately does not carry).
#   2. Every mapped ESLint id exists in the plugin.
#   3. Every plugin rule is enabled in eslint.config.mts.
#   4. Every plugin rule has a fixture in lint-fixtures/forbidden/manifest.tsv
#      (run by check-enforcement.sh), and the manifest names no rule that no
#      longer exists.
#   5. Every hook rule has a fixture too (the two write-time gates excepted),
#      and the manifest names no hook id that no longer exists.
#   6. Every scaffold rule in eslint.config.mts is at 'error': a 'warn'
#      downgrade still reports the id (so every fixture check stays green)
#      but passes lint-staged and CI.
#
# Semantics can still diverge within a shared id (regex vs AST reach differs
# by design); what CANNOT drift silently anymore is set membership.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENFORCER="${REPO_ROOT}/.claude/scripts/enforce_constitution.py"
PLUGIN="${REPO_ROOT}/eslint-rules/scaffold-plugin.mts"
ESLINT_CONFIG="${REPO_ROOT}/eslint.config.mts"
MANIFEST="${REPO_ROOT}/lint-fixtures/forbidden/manifest.tsv"

for f in "${ENFORCER}" "${PLUGIN}" "${ESLINT_CONFIG}" "${MANIFEST}"; do
    if [[ ! -f "${f}" ]]; then
        echo "ERROR: required file not found: ${f}" >&2
        exit 2
    fi
done

errors=0
checked=0

# hook-id|eslint-id-or-dash|reason-when-dash
read -r -d '' MAP <<'EOF' || true
no-playwright-test-import|no-playwright-test-import|
no-hard-wait|no-hard-wait|
no-loose-schema|no-loose-schema|
no-xpath|no-xpath|
no-json-static-data|-|file-type ban; ESLint never lints .json here
no-functional-tag|no-functional-tag|
no-multiple-tags|no-multiple-tags|
no-tags-on-describe|no-tags-on-describe|
no-manual-instantiation|no-manual-instantiation|
no-runtime-code-in-static-data|static-data-literals-only|
no-hardcoded-url|no-hardcoded-url-prop|
no-hardcoded-goto-url|no-hardcoded-goto-url|
no-unknown-tag|no-unknown-tag|
no-jsdoc-on-locators|no-jsdoc-on-locators|
no-hardcoded-test-content|no-hardcoded-test-content|
no-missing-tag|no-missing-tag|
no-inline-universal-invalids|-|array-shape regex; AST equivalent not worth the FP risk
no-eslint-disable-scaffold|-|an inline-config comment; ESLint cannot judge its own disable directives
explore-before-generate|-|write-time gate on live-exploration evidence; not lintable
protected-path|-|write-time gate on enforcement infrastructure; not lintable
EOF

# `|| true` inside each substitution: under set -e + pipefail an empty grep
# would otherwise abort the whole script MUTE (bare exit 1, no diagnostics) —
# an empty id set already produces explicit DRIFT messages downstream, which
# is the diagnosis this gate exists to print.
HOOK_IDS="$(
    {
        grep -E '",\s*#\s*hook-rule-id' "${ENFORCER}" | grep -oE '"[a-z0-9-]+"' | tr -d '"'
        grep -oE '\[explore-before-generate\]|\[protected-path\]' "${ENFORCER}" | tr -d '[]'
    } | sort -u || true
)"
PLUGIN_IDS="$(grep -oE "^\s+'[a-z0-9-]+': rule\(" "${PLUGIN}" \
    | grep -oE "'[a-z0-9-]+'" | tr -d "'" | sort -u || true)"
CONFIG_IDS="$(grep -oE "'scaffold/[a-z0-9-]+'" "${ESLINT_CONFIG}" \
    | sed "s/'scaffold\///; s/'//" | sort -u || true)"
FIXTURE_IDS="$(grep -v '^#' "${MANIFEST}" | awk -F'\t' 'NF >= 3 && $3 != "-" { print $3 }' \
    | sed 's#^scaffold/##' | sort -u || true)"
FIXTURE_HOOK_IDS="$(grep -v '^#' "${MANIFEST}" | awk -F'\t' 'NF >= 4 && $4 != "-" { print $4 }' \
    | sort -u || true)"

# ---- 1+2. hook ids -> mapped eslint ids that exist ---------------------------
while IFS= read -r hid; do
    [[ -z "${hid}" ]] && continue
    mapped="$(awk -F'|' -v h="${hid}" '$1 == h { print $2 }' <<< "${MAP}")"
    if [[ -z "${mapped}" ]]; then
        echo "DRIFT parity :: hook rule '${hid}' has no entry in the hook<->eslint map"
        errors=$((errors + 1))
    elif [[ "${mapped}" == "-" ]]; then
        checked=$((checked + 1))
    elif grep -F -x -q -- "${mapped}" <<< "${PLUGIN_IDS}"; then
        checked=$((checked + 1))
    else
        echo "DRIFT parity :: hook rule '${hid}' maps to eslint rule '${mapped}' which is not in the plugin"
        errors=$((errors + 1))
    fi
done <<< "${HOOK_IDS}"

# Inverse of 1: every map entry's hook id must still exist.
while IFS='|' read -r hid _rest; do
    [[ -z "${hid}" ]] && continue
    if ! grep -F -x -q -- "${hid}" <<< "${HOOK_IDS}"; then
        echo "DRIFT parity :: mapped hook rule '${hid}' no longer present in enforce_constitution.py"
        errors=$((errors + 1))
    fi
done <<< "${MAP}"

# Inverse of 2: every plugin rule must be the target of some hook rule —
# an eslint-only rule is fine, but it must be a deliberate map addition.
while IFS= read -r pid; do
    [[ -z "${pid}" ]] && continue
    if awk -F'|' -v p="${pid}" '$2 == p { found=1 } END { exit !found }' <<< "${MAP}"; then
        checked=$((checked + 1))
    else
        echo "DRIFT parity :: plugin rule '${pid}' is not mapped from any hook rule — add a map entry (or a '-' hook row) deliberately"
        errors=$((errors + 1))
    fi
done <<< "${PLUGIN_IDS}"

# ---- 3. every plugin rule enabled in eslint.config.mts ------------------------
while IFS= read -r pid; do
    [[ -z "${pid}" ]] && continue
    if grep -F -x -q -- "${pid}" <<< "${CONFIG_IDS}"; then
        checked=$((checked + 1))
    else
        echo "DRIFT parity :: plugin rule '${pid}' is not enabled anywhere in eslint.config.mts"
        errors=$((errors + 1))
    fi
done <<< "${PLUGIN_IDS}"

# ---- 4. fixture manifest <-> plugin set equality ------------------------------
while IFS= read -r pid; do
    [[ -z "${pid}" ]] && continue
    if grep -F -x -q -- "${pid}" <<< "${FIXTURE_IDS}"; then
        checked=$((checked + 1))
    else
        echo "DRIFT parity :: plugin rule '${pid}' has no fixture in lint-fixtures/forbidden/manifest.tsv"
        errors=$((errors + 1))
    fi
done <<< "${PLUGIN_IDS}"
while IFS= read -r fid; do
    [[ -z "${fid}" ]] && continue
    if ! grep -F -x -q -- "${fid}" <<< "${PLUGIN_IDS}"; then
        echo "DRIFT parity :: manifest names '${fid}' which is not in the plugin (stale fixture row)"
        errors=$((errors + 1))
    fi
done <<< "${FIXTURE_IDS}"

# ---- 5. fixture manifest <-> hook set equality (gates excepted) ----------------
while IFS= read -r hid; do
    [[ -z "${hid}" ]] && continue
    case "${hid}" in
        explore-before-generate|protected-path) checked=$((checked + 1)); continue ;;
    esac
    if grep -F -x -q -- "${hid}" <<< "${FIXTURE_HOOK_IDS}"; then
        checked=$((checked + 1))
    else
        echo "DRIFT parity :: hook rule '${hid}' has no fixture in lint-fixtures/forbidden/manifest.tsv"
        errors=$((errors + 1))
    fi
done <<< "${HOOK_IDS}"
while IFS= read -r fid; do
    [[ -z "${fid}" ]] && continue
    if ! grep -F -x -q -- "${fid}" <<< "${HOOK_IDS}"; then
        echo "DRIFT parity :: manifest hook id '${fid}' is not in enforce_constitution.py (stale fixture row)"
        errors=$((errors + 1))
    fi
done <<< "${FIXTURE_HOOK_IDS}"

# ---- 6. every scaffold rule enabled at 'error' -------------------------------
soft="$(grep -nE "'scaffold/[a-z0-9-]+':\s*(\[|'(warn|off)'|\"(warn|off)\"|[01]\b)" "${ESLINT_CONFIG}" || true)"
if [[ -n "${soft}" ]]; then
    while IFS= read -r hit; do
        echo "DRIFT parity :: eslint.config.mts sets a scaffold rule below 'error' (lint-staged and CI would pass it): ${hit}"
    done <<< "${soft}"
    errors=$((errors + 1))
else
    checked=$((checked + 1))
fi

echo
echo "Checked ${checked} parity point(s); ${errors} drift(s)."
[[ "${errors}" -eq 0 ]] || exit 1
