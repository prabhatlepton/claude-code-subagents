#!/usr/bin/env bash
# Fires from PostToolUse with matcher "Task".
# If the Task that just completed was one of our 5 workflow agents,
# reads WORKFLOW_STATE.md, finds the `Next Agent:` value, and injects
# context telling the parent Claude to invoke that next agent.
# Stays silent (exit 0) for any other Task, idle, or user-routed state.
set -euo pipefail

INPUT="$(cat)"
SUBAGENT="$(echo "$INPUT" | jq -r '.tool_input.subagent_type // empty')"

case "$SUBAGENT" in
  cpo|software-architect|cto|full-stack-developer|qa) ;;
  *) exit 0 ;;
esac

WS="${CLAUDE_PROJECT_DIR:-$PWD}/WORKFLOW_STATE.md"
[ -f "$WS" ] || exit 0

NEXT="$(awk '
  /^## Next Agent[[:space:]]*$/ { in_section=1; next }
  in_section && /^## / { exit }
  in_section && /^- / {
    sub(/^- +/, "")
    sub(/[[:space:]]+$/, "")
    print
    exit
  }
' "$WS")"

case "$NEXT" in
  cpo|software-architect|cto|full-stack-developer|qa)
    jq -n --arg n "$NEXT" --arg prev "$SUBAGENT" '
      {
        hookSpecificOutput: {
          hookEventName: "PostToolUse",
          additionalContext: (
            "WORKFLOW HANDOFF: The `" + $prev + "` subagent just finished. " +
            "`WORKFLOW_STATE.md` routes to `Next Agent: " + $n + "`. " +
            "Invoke the `" + $n + "` subagent now via the Task tool " +
            "(subagent_type: \"" + $n + "\") with a brief that points it at " +
            "the WORKFLOW_STATE.md file and the user request. " +
            "After it returns, the hook will re-route automatically. " +
            "Stop only when Next Agent is `idle` or `user`."
          )
        }
      }
    '
    ;;
  idle|user|"")
    exit 0
    ;;
  *)
    # Unknown next agent — surface it so the human can fix WORKFLOW_STATE.md
    jq -n --arg n "$NEXT" '
      {
        systemMessage: ("WORKFLOW_STATE.md has unknown Next Agent: `" + $n + "`. Routing halted.")
      }
    '
    ;;
esac
