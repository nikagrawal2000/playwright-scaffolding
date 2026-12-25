#!/usr/bin/env python3
"""PostToolUse hook: nudge the Test Verification MUST after spec/setup edits.

The Constitution requires: "After adding or modifying test files, run the
affected tests with `npx playwright test [file]` and confirm all pass." Nothing
enforces that the run actually happens — an agent can edit a spec and report
done. This hook closes the loop the same way remind_refactor_values.py does
for enum edits: after any Write/Edit to tests/**/*.spec.ts or *.setup.ts it
injects a reminder into the agent's context.

Non-blocking by design: a PreToolUse gate can't know whether tests will be run
LATER in the turn, so a hard block would false-positive on every multi-file
change. A reminder is the honest ceiling.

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

WATCHED = re.compile(r"(^|/)tests/.+\.(spec|setup)\.ts$")

REMINDER = (
    "Reminder (Constitution MUST: Test Verification): you just modified "
    "`{path}`. Before reporting this task complete, run the affected tests "
    "(`npx playwright test {path}`) and confirm they pass. If the "
    "environment cannot run them (missing env vars, app unreachable), say so "
    "explicitly in the report — do not present unverified tests as done."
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
