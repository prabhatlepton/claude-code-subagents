# Multi-Agent Workflow

Five role-based subagents in `.claude/agents/` collaborate via the shared file `WORKFLOW_STATE.md` at the project root. Inspired by the opencode multi-agent pattern, adapted to Claude Code's subagent model.

## Pipeline

```
cpo ──► software-architect ──► cto ──► full-stack-developer ──► qa ──► full-stack-developer (commit)
 ▲              ▲                │              ▲                 │
 │              └────────────────┘              └─────────────────┘
 │            (revise plan if rejected)        (fix bugs if found)
 │
 (open questions go back to user, then back to cpo)
```

| Stage | Agent | Reads (sections) | Writes (sections) | Routes to next via `Next Agent` |
|---|---|---|---|---|
| 1. Clarify | `cpo` | Request (PRD/BRD path, URL, or text) | Clarified Scope, Open Questions, Constraints, Acceptance Criteria, Codebase Gap Analysis | `software-architect` |
| 2. Plan | `software-architect` | Clarified Scope, Acceptance Criteria | Plan, Files To Change | `cto` |
| 3. Debate | `cto` | Plan, Constraints | Debate Notes | `software-architect` (revise) OR `full-stack-developer` (approved) |
| 4. Implement + lint | `full-stack-developer` | Plan, Files To Change | Implementation Notes, Lint Results | `qa` |
| 5. Review + test + security | `qa` | Acceptance Criteria, Implementation Notes | Review Findings, Test Results, Security Findings | `full-stack-developer` (fix) OR `full-stack-developer` (commit) |
| 6. Commit | `full-stack-developer` | everything | Commit Message Draft | `idle` |

## Rules every agent follows

1. **Read first.** Open `WORKFLOW_STATE.md` and `History` before doing anything.
2. **Write only your sections.** Never overwrite another agent's findings; if you disagree, add a note in `Debate Notes` or `Review Findings`.
3. **Update routing.** Set `Current Status` and `Next Agent` before returning.
4. **Log to History.** Append one line: `<ISO date> · <your name> · <what you did>`.
5. **Bullets over paragraphs.** Keep entries short and structured.
6. **No silent passes.** If you cannot do your job (missing info, broken build), set `Next Agent` to `<previous-agent>` or `user` and explain why in your section.

## How to invoke

Tell Claude what the request is. Claude reads `WORKFLOW_STATE.md`, writes the `Request`, sets `Next Agent` to `cpo`, then spawns the cpo subagent. After each subagent returns, Claude re-reads `Next Agent` and spawns the next one until `Next Agent` is `idle`.

To start a fresh feature, reset `WORKFLOW_STATE.md` from the template (keep section headers, blank the bullets).
