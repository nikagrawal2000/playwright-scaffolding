#!/usr/bin/env bash
# check-hooks-canary.sh — prove the enforcement hooks actually fire.
#
# Claude Code treats any exit other than 2 as "allow", so a hook that cannot
# run (path typo, missing interpreter) would silently disable ALL
# enforcement. settings.json maps every non-zero exit to 2 and the scripts
# fail closed on a crash; this canary proves both, and feeds known-good and
# known-bad payloads to each hook script to assert the exact exit codes and
# outputs the hook contract expects. Wired into `npm run check:skills` and CI.
#
# Exit 0 = every probe behaved; exit 1 = enforcement is (partially) dead.

set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$REPO_ROOT" ]]; then
    echo "ERROR: not inside a git repository" >&2
    exit 1
fi
cd "$REPO_ROOT"

ENFORCER=".claude/scripts/enforce_constitution.py"
REMINDER=".claude/scripts/remind_refactor_values.py"
SETTINGS=".claude/settings.json"
FAIL=0

fail() { echo "❌ $1"; FAIL=1; }
ok()   { echo "✅ $1"; }

# Simulate the env Claude Code provides to hook commands.
export CLAUDE_PROJECT_DIR="$REPO_ROOT"

# ---- 1. PreToolUse blocks a known-bad write (exit 2, stderr populated) -----
payload() {
    # $1 = file_path, $2 = content
    python3 -c 'import json,sys; print(json.dumps({"tool_name":"Write","tool_input":{"file_path":sys.argv[1],"content":sys.argv[2]}}))' "$1" "$2"
}

BAD_CASES=(
    "tests/app/functional/canary.spec.ts|await page.waitForTimeout(500);|no-hard-wait"
    "tests/app/functional/canary.spec.ts|await page.waitForTimeout (500);|no-hard-wait (spaced call)"
    "tests/app/functional/canary.spec.ts|await page['waitForTimeout'](500);|no-hard-wait (computed member)"
    "tests/app/functional/canary.spec.ts|await new Promise((r) => setTimeout(r, 3000));|no-hard-wait (setTimeout Promise)"
    "fixtures/api/schemas/app/canarySchema.ts|const S = z .object({});|no-loose-schema (formatter-split call)"
    "fixtures/api/schemas/app/canarySchema.ts|const S = z.looseObject({});|no-loose-schema (Zod 4 looseObject)"
    "fixtures/api/schemas/app/canarySchema.ts|const S = zod.object({});|no-loose-schema (aliased import)"
    "fixtures/api/schemas/app/canarySchema.ts|const S = z.strictObject({}).catchall(z.unknown());|no-loose-schema (catchall reopen)"
    "tests/app/functional/canary.spec.ts|page.locator('(//div)[1]')|no-xpath (parenthesized)"
    "tests/app/functional/canary.spec.ts|page.locator('descendant::button')|no-xpath (axis without //)"
    "tests/app/functional/canary.spec.ts|await page.goto('https://example.com');|no-hardcoded-goto-url"
    "fixtures/api/canary-fixture.ts|const cfg = { baseURL: 'https://api.example.com' };|no-hardcoded-url (Playwright baseURL casing)"
    "tests/app/api/canary.spec.ts|import { test } from '@playwright/test';|no-playwright-test-import"
    "tests/app/api/canary.spec.ts|test('login works @smoke @regression', async () => {});|no-multiple-tags (title)"
    "tests/app/api/canary.spec.ts|test('login works', { tag: ['@smoke', '@regression'] }, async () => {});|no-multiple-tags (tag array)"
    "tests/app/api/canary.spec.ts|test('login works @smoke', { tag: '@regression' }, async () => {});|no-multiple-tags (title + option split)"
    "tests/app/api/canary.spec.ts|test.describe('login', { tag: '@smoke' }, () => {});|no-tags-on-describe (options API)"
    "tests/app/api/canary.spec.ts|new pages.LoginPage(page)|no-manual-instantiation (member callee)"
    "tests/app/api/canary.spec.ts|test('nightly run', { tag: '@nightly' }, async () => {});|no-unknown-tag (option)"
    "tests/app/api/canary.spec.ts|test('nightly run @nightly', async () => {});|no-unknown-tag (title)"
    "pages/app/canary.page.ts|/** The heading. */ get heading(): Locator {|no-jsdoc-on-locators"
    "tests/app/api/canary.spec.ts|await expect(alert).toHaveText('Invalid email or password');|no-hardcoded-test-content (matcher)"
    "tests/app/api/canary.spec.ts|page.getByText('Invalid email or password')|no-hardcoded-test-content (getByText)"
    "tests/app/api/canary.spec.ts|test('login works', async () => {});|no-missing-tag (untagged test)"
    "tests/app/api/canary.spec.ts|import { setTimeout } from 'node:timers/promises';|no-hard-wait (timers/promises import)"
    "tests/app/api/canary.spec.ts|// eslint-disable-next-line scaffold/no-xpath|no-eslint-disable-scaffold (line directive)"
    "tests/app/api/canary.spec.ts|/* eslint-disable */|no-eslint-disable-scaffold (blanket directive)"
)
for case_line in "${BAD_CASES[@]}"; do
    IFS='|' read -r path content label <<< "$case_line"
    OUT="$(payload "$path" "$content" | python3 "$ENFORCER" 2>&1)"
    RC=$?
    if [[ $RC -eq 2 && -n "$OUT" ]]; then
        ok "PreToolUse blocks: $label"
    else
        fail "PreToolUse DID NOT block: $label (exit $RC)"
    fi
done

# Multi-line new Promise(setTimeout) sleep must block — the pattern once
# forbade a newline between `new Promise` and `setTimeout`, so the idiomatic
# multi-line sleep slipped through both layers.
ML_SLEEP=$'await new Promise((resolve) => {\n    setTimeout(resolve, 1000);\n});'
OUT="$(payload "tests/app/functional/canary.spec.ts" "$ML_SLEEP" | python3 "$ENFORCER" 2>&1)"; RC=$?
[[ $RC -eq 2 && "$OUT" == *no-hard-wait* ]] \
    && ok "PreToolUse blocks: no-hard-wait (multi-line setTimeout-Promise)" \
    || fail "PreToolUse DID NOT block multi-line setTimeout-Promise sleep (exit $RC)"

# Known-good payloads the OLD regexes false-positived on (or over-blocked):
# prose comments naming a forbidden API, a type-only @playwright/test import,
# an untagged test in a setup project.
GOOD_CASES=(
    "tests/app/functional/canary.spec.ts|// note: xpath= selectors are forbidden here|comment mentioning xpath="
    "tests/app/functional/canary.spec.ts|// never use page.waitForTimeout() here|comment mentioning waitForTimeout"
    "fixtures/api/schemas/app/canarySchema.ts|/* z.object() is forbidden in schemas */ const S = z.strictObject({});|block comment mentioning z.object"
    "tests/app/api/canary.spec.ts|test('login works', { tag: '@smoke' }, async () => {});|tag in the option only"
    "tests/app/auth.setup.ts|test('setup token', async () => {});|untagged test in a setup project"
    "tests/app/api/canary.spec.ts|import type { APIResponse } from '@playwright/test';|type-only playwright import"
    "tests/app/api/canary.spec.ts|test('login works @smoke', async () => {});|single tag"
    "tests/app/api/canary.spec.ts|test('login as user@example.com @smoke', async () => {});|email in a title is not a tag"
    "tests/app/api/canary.spec.ts|await expect(alert).toHaveText(Messages.LOGIN_ERROR);|enum text in an assertion"
    "pages/app/app.page.ts|// the heading\n    get heading(): Locator {|line comment on a locator getter (existing page object, no explore gate)"
)
for case_line in "${GOOD_CASES[@]}"; do
    IFS='|' read -r path content label <<< "$case_line"
    OUT="$(payload "$path" "$content" | python3 "$ENFORCER" 2>&1)"
    RC=$?
    if [[ $RC -eq 0 ]]; then
        ok "PreToolUse allows: $label"
    else
        fail "PreToolUse FALSE-POSITIVE on: $label ($OUT)"
    fi
done

# Enforcement infrastructure is not agent-writable: rewriting a hook script,
# the hook wiring, or the exploration marker via Write/Edit would disarm the
# gates the same way a shell write would (the Bash guard blocks that side).
PROTECTED_CASES=(
    ".claude/scripts/enforce_constitution.py"
    ".claude/settings.json"
    ".claude/settings.local.json"
    ".playwright-cli/.last-explored"
    "./.claude/settings.json"
    "tests/../.claude/scripts/enforce_constitution.py"
    ".Claude/Settings.json"
)
for ppath in "${PROTECTED_CASES[@]}"; do
    OUT="$(payload "$ppath" "x" | python3 "$ENFORCER" 2>&1)"
    RC=$?
    if [[ $RC -eq 2 && "$OUT" == *protected-path* ]]; then
        ok "PreToolUse blocks agent write to: $ppath"
    else
        fail "PreToolUse allowed agent write to enforcement infra: $ppath (exit $RC)"
    fi
done

# Edit-shaped payload (new_string, not content) must be inspected too — a
# matcher/regression here would let every Edit through unchecked.
OUT="$(python3 -c 'import json; print(json.dumps({"tool_name":"Edit","tool_input":{"file_path":"tests/app/api/canary.spec.ts","old_string":"x","new_string":"await page.waitForTimeout(500);"}}))' | python3 "$ENFORCER" 2>&1)"
[[ $? -eq 2 ]] && ok "PreToolUse blocks Edit-shaped payload (new_string)" \
               || fail "PreToolUse ignored Edit-shaped payload — Edit tool is unenforced"

# An Edit is judged on the file it PRODUCES: a fragment that is innocent on
# its own but completes a violation in the file must block, and an unrelated
# edit in a file that already carries a violation must not.
EDIT_FILE="tests/app/functional/canary-edit.spec.ts"
if [[ -e "$EDIT_FILE" ]]; then
    fail "canary edit file already exists, refusing to overwrite: $EDIT_FILE"
else
    printf "import { expect, test } from '../../../fixtures/pom/test-options';\n\ntest('canary @smoke', async ({ page }) => {\n    await page.waitForSelector('#x');\n    await page.waitForTimeout(100);\n    await expect(page).toHaveURL(/./);\n});\n" > "$EDIT_FILE"
    edit_payload() {
        python3 -c 'import json,sys; print(json.dumps({"tool_name":"Edit","tool_input":{"file_path":sys.argv[1],"old_string":sys.argv[2],"new_string":sys.argv[3]}}))' "$1" "$2" "$3"
    }
    OUT="$(edit_payload "$EDIT_FILE" "Selector('#x')" "Timeout(500)" | python3 "$ENFORCER" 2>&1)"; RC=$?
    [[ $RC -eq 2 && "$OUT" == *no-hard-wait* ]] \
        && ok "PreToolUse blocks an Edit whose fragment completes a violation in the file" \
        || fail "PreToolUse judged the Edit fragment alone — the produced file has a hard wait (exit $RC)"
    OUT="$(edit_payload "$EDIT_FILE" "toHaveURL(/./)" "toHaveURL(/x/)" | python3 "$ENFORCER" 2>&1)"; RC=$?
    [[ $RC -eq 0 ]] \
        && ok "PreToolUse allows an unrelated Edit in a file with a pre-existing violation" \
        || fail "PreToolUse blocked an unrelated Edit because of a pre-existing violation (exit $RC): $OUT"
    rm -f "$EDIT_FILE"
fi

# Absolute path must block the same as a relative one (subdir-launch regression).
OUT="$(payload "$REPO_ROOT/tests/app/functional/canary.spec.ts" "await page.waitForTimeout(500);" | python3 "$ENFORCER" 2>&1)"
[[ $? -eq 2 ]] && ok "PreToolUse blocks absolute-path payload" \
               || fail "PreToolUse ignored absolute-path payload (subdir launch would fail open)"

# ---- 2. PreToolUse allows a clean write (exit 0) ----------------------------
OUT="$(payload "tests/app/functional/canary.spec.ts" "await expect(locator).toBeVisible();" | python3 "$ENFORCER" 2>&1)"
[[ $? -eq 0 ]] && ok "PreToolUse allows clean write" \
               || fail "PreToolUse blocked a clean write: $OUT"

# ---- 3. Scan mode flags a planted violation (exit 1, output) ----------------
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"; rm -f "$EDIT_FILE"' EXIT
mkdir -p "$TMP_DIR/tests/app/functional"
printf 'await page.waitForTimeout(500);\n' > "$TMP_DIR/tests/app/functional/planted.spec.ts"
SCAN_OUT="$(python3 "$ENFORCER" --scan "$TMP_DIR/tests/app/functional/planted.spec.ts" 2>&1)"
RC=$?
if [[ $RC -eq 1 && "$SCAN_OUT" == *no-hard-wait* ]]; then
    ok "--scan flags planted violation"
else
    fail "--scan missed planted violation (exit $RC): $SCAN_OUT"
fi

# ---- 4. PostToolUse reminder emits additionalContext ------------------------
OUT="$(python3 -c 'import json; print(json.dumps({"tool_name":"Edit","tool_input":{"file_path":"enums/app/app.ts","new_string":"x"}}))' | python3 "$REMINDER" 2>&1)"
if [[ $? -eq 0 && "$OUT" == *additionalContext* ]]; then
    ok "PostToolUse reminder fires on enums edit"
else
    fail "PostToolUse reminder silent on enums edit: $OUT"
fi

# ---- 4b. PostToolUse test-verification reminder ------------------------------
VERIFY_REMINDER=".claude/scripts/remind_test_verification.py"
OUT="$(python3 -c 'import json; print(json.dumps({"tool_name":"Edit","tool_input":{"file_path":"tests/app/api/login.spec.ts","new_string":"x"}}))' | python3 "$VERIFY_REMINDER" 2>&1)"
if [[ $? -eq 0 && "$OUT" == *additionalContext* ]]; then
    ok "PostToolUse test-verification reminder fires on spec edit"
else
    fail "PostToolUse test-verification reminder silent on spec edit: $OUT"
fi
OUT="$(python3 -c 'import json; print(json.dumps({"tool_name":"Edit","tool_input":{"file_path":"pages/app/login.page.ts","new_string":"x"}}))' | python3 "$VERIFY_REMINDER" 2>&1)"
if [[ $? -eq 0 && -z "$OUT" ]]; then
    ok "PostToolUse test-verification reminder stays quiet on non-spec edit"
else
    fail "PostToolUse test-verification reminder misfired on non-spec edit: $OUT"
fi

# ---- 4c. Bash write-guard blocks shell writes into enforced paths -----------
GUARD=".claude/scripts/guard_bash_writes.py"
bash_payload() {
    python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","tool_input":{"command":sys.argv[1]}}))' "$1"
}
BAD_BASH=(
    "cat > pages/app/login.page.ts"
    "echo x >> tests/app/api/login.spec.ts"
    "printf 'x' | tee pages/app/nav.component.ts"
    "cp /tmp/x.ts fixtures/api/schemas/app/userSchema.ts"
    "sed -i '' 's/a/b/' test-data/static/app/invalidCredentials.ts"
    "touch pages/app/login.page.ts"
    "touch .playwright-cli/.last-explored"
    "python3 -c \"open('pages/app/login.page.ts','w').write('x')\""
    "node -e \"require('fs').writeFileSync('tests/app/api/login.spec.ts','x')\""
    "curl -sS https://example.com/x -o tests/app/api/login.spec.ts"
    "git checkout main -- tests/app/api/login.spec.ts"
    "cat > .claude/scripts/enforce_constitution.py"
    "rm .claude/scripts/guard_bash_writes.py"
    "echo x >> .claude/settings.json"
    "cp /tmp/evil.page.ts pages/app/"
    "sudo cp /tmp/x.ts tests/app/functional/x.spec.ts"
    "mv .claude/settings.json /tmp/bak.json"
    "echo x >| pages/app/login.page.ts"
    "rsync -av /tmp/dir/ pages/app/"
    "cp -t pages/app/ /tmp/evil.page.ts"
    "python3 -c\"open('pages/app/x.page.ts','w').write('x')\""
    "echo x > pages/app/helpers.ts"
    "echo x > tests/app/util.ts"
    "cat > Tests/app/x.spec.ts"
    "rm -rf .claude/scripts"
    "echo x >> .claude/settings.local.json"
    "ln -sf /dev/null .claude/settings.json"
    "tar -xzf /tmp/a.tgz -C tests/app"
    "unzip /tmp/a.zip -d pages/app"
    $'python3 - <<\'EOF\'\nopen("tests/app/functional/x.spec.ts", "w").write("x")\nEOF'
)
for cmd in "${BAD_BASH[@]}"; do
    OUT="$(bash_payload "$cmd" | python3 "$GUARD" 2>&1)"
    [[ $? -eq 2 && -n "$OUT" ]] && ok "Bash guard blocks: $cmd" \
                                 || fail "Bash guard MISSED: $cmd"
done
GOOD_BASH=(
    "npx playwright test tests/app/api/login.spec.ts"
    "grep -rn waitForTimeout tests/"
    "git diff pages/app/login.page.ts"
    "cat pages/app/login.page.ts"
    "npx tsc --noEmit 2>&1 | head -5"
    "cp tests/app/api/login.spec.ts /tmp/backup.ts"
    "rm tests/app/api/obsolete.spec.ts"
    "git commit -m 'refactor: move helpers -> tests/login.spec.ts'"
    "node --experimental-vm-modules run.js tests/foo.spec.ts"
    "git restore --staged tests/app/api/login.spec.ts"
    "rsync tests/app/api/login.spec.ts /tmp/backup/"
    "rsync -t tests/app/api/login.spec.ts /tmp/backup/"
    "cp -t /tmp/backup tests/app/api/login.spec.ts"
    "ls .claude/scripts"
    "tar -czf /tmp/backup.tgz tests/"
    $'python3 - <<\'EOF\'\nprint(1)\nEOF'
)
for cmd in "${GOOD_BASH[@]}"; do
    OUT="$(bash_payload "$cmd" | python3 "$GUARD" 2>&1)"
    [[ $? -eq 0 ]] && ok "Bash guard allows: $cmd" \
                    || fail "Bash guard FALSE-POSITIVE on: $cmd ($OUT)"
done

# Multiline command where the write target and an enforced path sit on
# DIFFERENT lines/segments — the old [^|;&]* patterns spanned newlines and
# false-positived on this shape.
MULTILINE_CMD="$(printf 'echo hi | tee /tmp/canary-log.txt\nls tests/app/api/login.spec.ts')"
OUT="$(bash_payload "$MULTILINE_CMD" | python3 "$GUARD" 2>&1)"
[[ $? -eq 0 ]] && ok "Bash guard allows: multiline tee-to-tmp + ls enforced file" \
                || fail "Bash guard FALSE-POSITIVE on multiline command ($OUT)"

# ---- 4d. Both blocking hooks FAIL CLOSED on an unexpected crash -------------
# A bug in a rule regex must block (exit 2), never exit 1 (PreToolUse treats a
# bare traceback as non-blocking = the fail-open hole this layer removes). The
# _*_SELFTEST_CRASH env vars force a post-parse crash inside main().
OUT="$(payload "tests/app/functional/canary.spec.ts" "await expect(x).toBeVisible();" \
        | _ENFORCE_SELFTEST_CRASH=1 python3 "$ENFORCER" 2>&1)"; RC=$?
[[ $RC -eq 2 && "$OUT" == *"failing closed"* ]] \
    && ok "enforce_constitution fails CLOSED on crash (exit 2)" \
    || fail "enforce_constitution did NOT fail closed on crash (exit $RC)"

OUT="$(bash_payload "echo hi" | _GUARD_SELFTEST_CRASH=1 python3 "$GUARD" 2>&1)"; RC=$?
[[ $RC -eq 2 && "$OUT" == *"failing closed"* ]] \
    && ok "guard_bash_writes fails CLOSED on crash (exit 2)" \
    || fail "guard_bash_writes did NOT fail closed on crash (exit $RC)"

# ---- 5. settings.json wires hooks via \$CLAUDE_PROJECT_DIR ------------------
if grep -q 'CLAUDE_PROJECT_DIR.*enforce_constitution\.py' "$SETTINGS" \
   && grep -q 'CLAUDE_PROJECT_DIR.*guard_bash_writes\.py' "$SETTINGS" \
   && grep -q 'CLAUDE_PROJECT_DIR.*remind_refactor_values\.py' "$SETTINGS" \
   && grep -q 'CLAUDE_PROJECT_DIR.*remind_test_verification\.py' "$SETTINGS"; then
    ok "settings.json hook commands are \$CLAUDE_PROJECT_DIR-anchored (incl. Bash guard)"
else
    fail "settings.json hook commands are not \$CLAUDE_PROJECT_DIR-anchored or the Bash guard stanza is gone (fail-open)"
fi

# The Bash guard must be wired to the Bash matcher — deleting that stanza
# kills the whole shell-write gate while everything else stays green.
if grep -q '"matcher": "Bash"' "$SETTINGS"; then
    ok "settings.json has a PreToolUse matcher for Bash"
else
    fail "settings.json lost the Bash matcher stanza — shell-write guard is dead"
fi

# Both blocking hooks must map ANY non-zero exit to a block: a module-level
# syntax error or missing python3 exits 1/127 BEFORE the in-script fail-closed
# guard runs, and bare exit 1 is non-blocking to PreToolUse.
if [[ "$(grep -cF '.py\" || exit 2' "$SETTINGS")" -ge 2 ]]; then
    ok "settings.json wraps both blocking hooks with '|| exit 2' (pre-main crashes block)"
else
    fail "settings.json blocking hooks lack '|| exit 2' — a syntax error or missing python3 fails OPEN"
fi

# End to end: run each blocking hook through the exact command settings.json
# holds, the way Claude Code does (payload on stdin, bash, CLAUDE_PROJECT_DIR).
# The probes above call the scripts directly, so a wrapper or launcher that
# loses stdin (an empty payload is let through) would pass them all.
settings_cmd() { node -p "require('./${SETTINGS}').hooks.PreToolUse[$1].hooks[0].command" 2>/dev/null; }
e2e() { # $1 = PreToolUse index, $2 = label, $3 = known-bad payload
    local cmd rc
    cmd="$(settings_cmd "$1")"
    if [[ -z "$cmd" ]]; then
        fail "settings.json PreToolUse[$1] command not found ($2)"
        return
    fi
    printf '%s' "$3" | bash -c "$cmd" >/dev/null 2>&1
    rc=$?
    if [[ $rc -eq 2 ]]; then
        ok "$2 blocks a known-bad payload through its settings.json command (exit 2)"
    else
        fail "$2 through its settings.json command: exit $rc on a known-bad payload — enforcement is OFF in Claude Code"
    fi
}
e2e 0 "Write/Edit hook" '{"tool_name":"Write","tool_input":{"file_path":"tests/app/canary.spec.ts","content":"test(\"a @smoke\", async ({ page }) => { await page.waitForTimeout(5); });"}}'
e2e 1 "Bash guard" '{"tool_name":"Bash","tool_input":{"command":"echo x > tests/app/canary.spec.ts"}}'

echo
if [[ $FAIL -eq 0 ]]; then
    echo "Hook canary: all probes passed — enforcement is live."
else
    echo "Hook canary: FAILURES above — enforcement is (partially) dead." >&2
fi
exit $FAIL
