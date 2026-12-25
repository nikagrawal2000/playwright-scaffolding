#!/usr/bin/env python3
"""PreToolUse hook (Bash): close the shell bypass around the Write/Edit gate.

enforce_constitution.py inspects Write/Edit/MultiEdit payloads — but a shell
command like `cat > pages/app/login.page.ts` or `tee tests/x.spec.ts` writes
the same files without ever passing through those tools, skipping every
mechanical rule and the explore-before-generate gate. This hook blocks shell
commands that write into the enforced paths and tells the agent to use the
Write/Edit tools instead (where the Constitution hook can inspect content).

Also protects the enforcement infrastructure itself (.claude/scripts/,
.claude/settings.json, the .playwright-cli/ exploration marker): an agent
must not be able to rewrite the rules or forge exploration evidence via the
shell.

Narrow by intent, but the verb list is deliberately broad: redirects, tee,
cp/mv/install/rsync (target position — file OR enforced directory — and past
sudo/env/xargs-style wrappers), sed/perl -i, dd/truncate, touch, interpreter
one-liners (python/node/... -c/-e as standalone flags) and interpreter
heredocs (`python3 - <<EOF` whose body names an enforced path), ln, unzip
and extracting tar into enforced paths, curl/wget downloads, and git
checkout/restore into
enforced paths (`git restore --staged` without --worktree is index-only and
allowed). Path matching is case-insensitive (macOS and Windows disks are).
Known residual: variable indirection (`f=...; cat > "$f"`) and `cd`-relative
paths cannot be caught statically — the threat model is a forgetful agent,
not an adversarial one.
Reading, running, and grepping stay mostly untouched — false positives here
would train permission fatigue. Two documented over-blocks: an interpreter
one-liner that merely READS an enforced path is still blocked (a read and a
write are indistinguishable statically — rephrase without -c/-e), and a
quoted `> <enforced-path>` string still matches unless preceded by an arrow
(`->`/`=>` are excluded).

Contract (Claude Code hooks):
  stdin  -- JSON payload: {"tool_name": "Bash", "tool_input": {"command": ...}}
  exit 0 -- allow;  exit 2 -- block (stderr fed back to the agent)
"""

import json
import os
import re
import sys

# Paths whose CONTENT the Write/Edit hook enforces — shell writes into these
# would bypass it. Every .ts under pages/ and tests/ (the hook's hard-wait,
# XPath, URL and JSDoc rules apply to all of them), schemas and static data.
ENFORCED_TARGET = r"\S*(?i:pages/\S+\.ts|tests/\S+\.ts|fixtures/api/schemas/\S+\.ts|test-data/static/\S+)"

# The enforcement layer itself: hook scripts (the directory too: `rm -rf
# .claude/scripts`), hook wiring (settings.local.json can disable every
# hook), and the explore-before-generate marker. Shell writes here disarm
# the gates.
INFRA_TARGET = r"\S*(?i:\.claude/scripts(?:/\S*)?|\.claude/settings(?:\.local)?\.json|\.playwright-cli(?:/\S*)?)"

# An enforced directory named as a bare token (tar -C, unzip -d, ln targets).
ENFORCED_DIR_TOKEN = r"(?i:(?<![\w.\-])(?:pages|tests|fixtures/api/schemas|test-data/static|\.claude/scripts|\.playwright-cli)(?:/\S*)?(?=$|[\s;&|)]))"

ANY_TARGET = rf"(?:{ENFORCED_TARGET}|{INFRA_TARGET})"

# Enforced DIRECTORY prefixes: `cp /tmp/evil.page.ts pages/app/` has a bare
# directory as the cp/mv target — no filename for ENFORCED_TARGET to match —
# but lands the file in an enforced tree all the same.
ENFORCED_DIR = re.compile(
    r"(^|/)(pages|tests|fixtures/api/schemas|test-data/static|"
    r"\.claude/scripts|\.playwright-cli)(/|$)",
    re.I,
)

# `[^|;&\n]*` (not `[^|;&]*`): a match must stay inside one pipeline segment
# on one line — spanning a newline once flagged unrelated multiline commands.
SEG = r"[^|;&\n]*"

WRITE_PATTERNS = [
    # >, >>, and >| redirects into an enforced file. The preceding char class
    # excludes `-`/`=` so the `->` / `=>` arrows common in commit messages and
    # prose are not read as redirects (`2>` still matches — digits pass).
    re.compile(r"(?:^|[^><=-])>{1,2}\|?\s*" + ANY_TARGET),
    # tee [-a] into an enforced file.
    re.compile(r"\btee\b" + SEG + ANY_TARGET),
    # sed/perl in-place edits.
    re.compile(r"\bsed\b" + SEG + r"-i" + SEG + ANY_TARGET),
    re.compile(r"\bperl\b" + SEG + r"-i" + SEG + ANY_TARGET),
    # dd/truncate/touch — touch alone defeats the explore gate (an existing
    # empty file used to skip it) and can forge the exploration marker.
    re.compile(r"\b(?:dd|truncate|touch)\b" + SEG + ANY_TARGET),
    # Interpreter one-liners naming an enforced file: python -c, node -e.
    # The flag must be a standalone token (lookbehind/lookahead) so long flags
    # containing `-c`/`-e` (`--experimental-vm-modules`, `--check`) don't
    # false-positive. Quotes in the lookahead: `-c"code"` / `-c'code'` (no
    # space before the code) is a form models routinely emit and is the same
    # one-liner. One-liner READS stay blocked — see the docstring.
    re.compile(
        r"\b(?:python3?|node|ruby|perl)\b"
        + SEG
        + r"""(?<=\s)(?:-c|-e|--eval)(?=[\s='"])"""
        + SEG
        + ANY_TARGET
    ),
    # Interpreter reading a heredoc from stdin whose body names an enforced
    # path: `python3 - <<'EOF' ... open('tests/x.spec.ts', 'w') ... EOF` is
    # the same write as a -c one-liner. The body spans lines, so this one
    # pattern may cross segments (an over-block, never a miss).
    re.compile(
        r"\b(?:python3?|node|ruby|perl)\b"
        + SEG
        + r"(?<=\s)-(?=\s)"
        + SEG
        + r"<<[\s\S]*?"
        + ANY_TARGET
    ),
    # Link or unpack into an enforced path or directory. tar only when it
    # extracts (`-x…`, `x…`, `--extract`): `tar -czf backup.tgz tests/` reads.
    re.compile(r"\b(?:ln|unzip)\b" + SEG + r"(?:" + ANY_TARGET + r"|" + ENFORCED_DIR_TOKEN + r")"),
    re.compile(
        r"\btar\b"
        + SEG
        + r"(?<=\s)(?:-[a-zA-Z]*x[a-zA-Z]*|x[a-zA-Z]*|--extract)(?=\s)"
        + SEG
        + r"(?:"
        + ANY_TARGET
        + r"|"
        + ENFORCED_DIR_TOKEN
        + r")"
    ),
    # Downloads straight into an enforced file.
    re.compile(r"\bcurl\b" + SEG + r"(?:-o|--output)\s*" + ANY_TARGET),
    re.compile(r"\bwget\b" + SEG + r"-O\s*" + ANY_TARGET),
    # Materializing file content from git history / patches bypasses content
    # inspection the same way a redirect does. (`git restore --staged` without
    # --worktree is index-only — handled in git_materializes_target below.)
    re.compile(r"\bgit\s+apply\b" + SEG + ANY_TARGET),
    re.compile(r"\bpatch\b" + SEG + ANY_TARGET),
    # Deleting enforcement infrastructure (rm on product paths is allowed —
    # deletions carry no new content — but removing a hook script or the
    # marker disarms the gates). Moving/copying infra away disarms them the
    # same way — cp_mv_writes_target blocks the SOURCE side of that.
    re.compile(r"\brm\b" + SEG + INFRA_TARGET),
]

ENFORCED_RE = re.compile(ANY_TARGET)
INFRA_RE = re.compile(INFRA_TARGET)

GIT_MATERIALIZE = re.compile(
    r"\bgit\b" + SEG + r"\b(?:checkout|restore)\b" + SEG + ANY_TARGET
)
STAGED_FLAG = re.compile(r"(?<=\s)--staged\b")
WORKTREE_FLAG = re.compile(r"(?<=\s)(?:--worktree|-W)\b")

# Wrapper commands a cp/mv/install verb may legitimately hide behind —
# matching the verb only at token 0 let `sudo cp`, `env cp`, `xargs mv`,
# and `/bin/cp` through.
WRAPPER_TOKENS = frozenset(
    {"sudo", "doas", "command", "env", "nice", "ionice", "nohup", "time",
     "stdbuf", "xargs"}
)


def git_materializes_target(command: str) -> bool:
    """git checkout/restore writing an enforced path into the WORKING TREE.

    `git restore --staged <path>` (without --worktree/-W) only moves the
    index and reads nothing into the tree — blocking it contradicts the
    "reading stays untouched" contract.
    """
    for segment in re.split(r"[|;&\n]", command):
        if not GIT_MATERIALIZE.search(segment):
            continue
        if STAGED_FLAG.search(segment) and not WORKTREE_FLAG.search(segment):
            continue
        return True
    return False


def cp_mv_writes_target(command: str) -> bool:
    """cp/mv/install/rsync writing into enforced paths.

    Token-parsed (not a bare regex) so `cp tests/x.spec.ts /tmp/backup.ts` —
    an enforced file in SOURCE position, i.e. a read — stays allowed. Blocks
    when:
      * the final non-flag argument matches an enforced FILE pattern, or
      * the final non-flag argument is an enforced DIRECTORY (a bare dir
        target has no filename for the pattern to match but lands the file
        in the enforced tree all the same), or
      * a GNU `-t`/`--target-directory` value is enforced (cp/mv/install
        only — the target comes BEFORE the sources there, so the last-arg
        heuristic misses it; rsync's `-t` is "preserve times", takes no
        value, and would misread a source as the target), or
      * for `mv` only: any SOURCE argument is enforcement infrastructure
        (mv'ing a hook script or settings.json away disarms the gates like
        `rm` would; cp'ing it OUT is a read and stays allowed).
    The verb is located past common wrappers (sudo/env/xargs/...) and
    VAR=val assignments, and matched by basename so `/bin/cp` counts.
    """
    for segment in re.split(r"[|;&\n]", command):
        tokens = segment.split()
        verb_idx = None
        for i, token in enumerate(tokens):
            base = os.path.basename(token)
            if base in ("cp", "mv", "install", "rsync"):
                verb_idx = i
                break
            if base in WRAPPER_TOKENS or "=" in token or token.startswith("-"):
                continue
            break  # first command word is something else — not a copy verb
        if verb_idx is None:
            continue
        args = [t for t in tokens[verb_idx + 1 :] if not t.startswith("-")]
        verb = os.path.basename(tokens[verb_idx])
        targets = []
        if verb in ("cp", "mv", "install"):
            raw = tokens[verb_idx + 1 :]
            for j, t in enumerate(raw):
                if t in ("-t", "--target-directory") and j + 1 < len(raw):
                    targets.append(raw[j + 1])
                elif t.startswith("-t") and len(t) > 2 and not t.startswith("--"):
                    targets.append(t[2:])
                elif t.startswith("--target-directory="):
                    targets.append(t.split("=", 1)[1])
        if targets:
            # `-t` present: everything in args is a SOURCE (the target came
            # from the flag) — appending args[-1] here would false-positive
            # on `cp -t /tmp/backup tests/x.spec.ts`, a read.
            sources = args
        else:
            if not args:
                continue
            targets = [args[-1]]
            sources = args[:-1]
        if any(ENFORCED_RE.search(t) or ENFORCED_DIR.search(t) for t in targets):
            return True
        if verb == "mv" and any(INFRA_RE.search(s) for s in sources):
            return True
    return False


MESSAGE = (
    "BLOCKED by the Bash write-guard: this command writes into a "
    "Constitution-enforced path (pages/**/*.ts, tests/**/*.ts, "
    "fixtures/api/schemas/**, test-data/static/**) or into the enforcement "
    "infrastructure (.claude/scripts/, .claude/settings.json, "
    ".claude/settings.local.json, .playwright-cli/) via the shell, which "
    "bypasses the enforcement hook. Use the Write/Edit tools for product "
    "files so the mechanical rules and the explore-before-generate gate can "
    "inspect the change; enforcement infrastructure changes belong to the "
    "human."
)


def main() -> int:
    # Canary hook — see scripts/check-hooks-canary.sh. Forces a crash so the
    # fail-closed guard below can be proven to block. Never set in normal use.
    if os.environ.get("_GUARD_SELFTEST_CRASH"):
        raise RuntimeError("selftest: forced crash to verify the fail-closed guard")

    try:
        payload = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError):
        return 0  # malformed payload: never block on hook infrastructure errors

    if payload.get("tool_name", "") != "Bash":
        return 0
    command = (payload.get("tool_input", {}) or {}).get("command", "")
    if not command:
        return 0

    for pattern in WRITE_PATTERNS:
        if pattern.search(command):
            print(MESSAGE, file=sys.stderr)
            return 2
    if cp_mv_writes_target(command) or git_materializes_target(command):
        print(MESSAGE, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    # Fail CLOSED on any unexpected crash: block the shell command (exit 2)
    # rather than let a hook bug silently reopen the shell-write bypass. A
    # malformed payload stays fail-open inside main() (hook-infra noise); the
    # CI hooks canary guards against always-crash breakage bricking a session.
    # settings.json additionally maps ANY non-zero exit (syntax error, missing
    # python3) to exit 2 via `|| exit 2`, so pre-main failures block too.
    try:
        code = main()
    except Exception as exc:  # noqa: BLE001 -- deliberate catch-all, fail closed
        import traceback

        print(
            "BLOCKED — Bash write-guard crashed (failing closed):\n"
            f"  {type(exc).__name__}: {exc}\n"
            "  The command was blocked because the guard could not run. This is "
            "a bug in the hook, not your command — fix the hook, then retry.",
            file=sys.stderr,
        )
        traceback.print_exc()
        code = 2
    sys.exit(code)
