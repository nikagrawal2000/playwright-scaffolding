#!/usr/bin/env python3
"""PostToolUse hook: nudge the refactor-values workflow after risky edits.

The refactor-values skill mandates impact analysis BEFORE changing existing
enum values/keys or static test data — but nothing enforces that the skill
was loaded. This hook closes the loop from the other side: after any edit
to enums/** or test-data/static/**, it injects a short reminder into the
agent's context so the impact grep + verification can't be silently skipped.

Non-blocking by design: additions of new values need no impact analysis, so
a hard gate would false-positive constantly. A reminder is the honest ceiling.

Contract (Claude Code PostToolUse hooks):
  stdin  -- JSON: {"tool_name": ..., "tool_input": {...}, ...}
  stdout -- JSON with hookSpecificOutput.additionalContext fed to the agent
  exit 0 always (never fail the pipeline on a reminder).
"""

import json
import os
import re
import sys


def _project_root() -> str:
    """Repo root, independent of the CWD the hook was launched from."""
    env_root = os.environ.get("CLAUDE_PROJECT_DIR", "")
    if env_root and os.path.isdir(env_root):
        return env_root
    return os.path.dirname(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    )


PROJECT_ROOT = _project_root()

WATCHED = re.compile(r"(^|/)(enums/.+\.ts|test-data/static/.+\.ts)$")

REMINDER = (
    "Reminder (refactor-values skill): you just modified `{path}`. "
    "If this change ALTERED an existing enum value, enum key, or static "
    "test-data value (not just added a new one), the refactor-values impact "
    "analysis (its first Critical rule) is mandatory: grep every consumer of "
    "the old key AND the "
    "old raw value across tests/, pages/, fixtures/, helpers/, test-data/; "
    "update all of them; then run `npx tsc --noEmit` and the affected tests. "
    "Purely additive changes need no impact analysis."
)


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError):
        return 0

    if payload.get("tool_name", "") not in ("Write", "Edit", "MultiEdit"):
        return 0
    file_path = (payload.get("tool_input", {}) or {}).get("file_path", "")
    if not file_path:
        return 0

    # Relativize against the repo root, not the CWD — a session launched from
    # a subdirectory must not change which paths the watcher matches.
    if os.path.isabs(file_path):
        rel_path = os.path.relpath(file_path, PROJECT_ROOT).replace(os.sep, "/")
    else:
        rel_path = file_path.replace(os.sep, "/")
    if not WATCHED.search(rel_path):
        return 0

    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PostToolUse",
                    "additionalContext": REMINDER.format(path=rel_path),
                }
            }
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
