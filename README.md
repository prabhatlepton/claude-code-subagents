# claude-code-subagents

A five-role multi-agent pipeline for [Claude Code](https://claude.com/claude-code) that runs on the **Claude Pro / Max subscription** — not the API.

CPO → Software Architect → CTO → Full-Stack Developer → QA. Each agent has its own system prompt, its own toolset, its own narrow job. They hand off through a single shared file, `WORKFLOW_STATE.md`.

The whole framework is five markdown files in `.claude/agents/`, one shared state file, and a routing hook. No code. No dependencies. No per-token meter.

## Why this exists

Multi-agent pipelines on the Claude API (OpenCode, Aider, Cline, PI, Continue) bill you per token. A non-trivial feature passes through the loop at minimum six times — and that adds up to **$3,000–$6,000+ over a multi-month project**.

Claude Code subagents run under the Pro/Max subscription instead. Flat monthly bill. No per-iteration cost anxiety. No runaway-loop bill-shock risk.

The full argument is in [`docs/blog/why-claude-code-subagents-over-api-agents.md`](docs/blog/why-claude-code-subagents-over-api-agents.md).

## How it works

```
cpo ──► software-architect ──► cto ──► full-stack-developer ──► qa ──► full-stack-developer (commit)
 ▲              ▲                │              ▲                 │
 │              └────────────────┘              └─────────────────┘
 │            (revise plan if rejected)        (fix bugs if found)
 │
 (open questions go back to user, then back to cpo)
```

| Stage | Agent | Job |
|---|---|---|
| 1 | `cpo` | Clarify scope, gap-analyze the existing codebase, write acceptance criteria |
| 2 | `software-architect` | Produce a buildable plan with file list and API contracts |
| 3 | `cto` | Debate cost, risk, reversibility, strategic fit — approve or reject |
| 4 | `full-stack-developer` | Implement, lint |
| 5 | `qa` | Review against spec, run tests, security pass |
| 6 | `full-stack-developer` | Draft a Conventional Commits message |

The `PostToolUse` hook reads `Next Agent:` from `WORKFLOW_STATE.md` after each subagent returns and routes to the next one automatically. The orchestrator doesn't need to babysit.

Full pipeline spec in [`AGENTS.md`](AGENTS.md).

## Install

```bash
git clone https://github.com/prabhatlepton/claude-code-subagents.git
cd claude-code-subagents
```

Or drop the framework into an existing project:

```bash
cd your-project
curl -L https://github.com/prabhatlepton/claude-code-subagents/archive/main.tar.gz | \
  tar -xz --strip-components=1 \
  claude-code-subagents-main/.claude \
  claude-code-subagents-main/AGENTS.md \
  claude-code-subagents-main/WORKFLOW_STATE.md
```

Then in Claude Code:

```
/start-feature docs/prd/your-spec.md
```

The orchestrator resets `WORKFLOW_STATE.md`, writes your request, spawns `cpo`, and the hook drives the chain from there until `Next Agent: idle`.

## What's in the box

```
.
├── AGENTS.md                          # Pipeline spec
├── WORKFLOW_STATE.md                  # Shared handoff file (template)
├── .claude/
│   ├── settings.json                  # Registers the routing hook
│   ├── agents/
│   │   ├── cpo.md                     # Stage 1
│   │   ├── software-architect.md      # Stages 2 + 3b
│   │   ├── cto.md                     # Stage 3
│   │   ├── full-stack-developer.md    # Stages 4, 5b, 6
│   │   └── qa.md                      # Stage 5
│   ├── commands/
│   │   └── start-feature.md           # /start-feature slash command
│   └── hooks/
│       └── route-next.sh              # Reads Next Agent, routes automatically
└── docs/
    └── blog/                          # The "why" writeups
```

## Requirements

- [Claude Code](https://claude.com/claude-code) installed
- Claude Pro or Max subscription (for the cost story to work) — though it runs fine on the API too if you don't care about that
- `jq` and `awk` (for the routing hook — both ship on macOS and most Linux)

## Customising

- **Change which model each agent uses** — edit the `model:` line in the agent's frontmatter (`claude-opus-4-7` for architect/CTO; `claude-sonnet-4-6` for the rest is a sane default).
- **Add a stage** — drop another `.md` in `.claude/agents/`, update the routing table in `AGENTS.md`, add the name to the case statement in `.claude/hooks/route-next.sh`.
- **Remove a stage** — delete its agent file and edit the routing in the upstream agents' frontmatter and in `AGENTS.md`.
- **Run without the hook** — works fine; the orchestrator can read `Next Agent:` manually and spawn the next subagent each turn. The hook just removes the round-trip.

## Tradeoffs

| Choice | Why |
|---|---|
| One file, many sections | Easier to diff and audit than separate handoff files per stage |
| Hook-driven routing | Removes the orchestrator's need to re-read the state file every turn |
| `full-stack-developer` does both implement + commit-message | Same context, no re-grounding cost |
| QA combines review + test + security | One agent, one mental load — fewer handoffs |
| No headless / CI mode | The subscription is interactive; this is for in-IDE engineering |

If your workflow needs autonomous CI agents, fan-out parallelism, or multi-vendor model swapping, the [OpenCode](https://github.com/sst/opencode) / Aider / Cline path on the API is what you want. For long-form sequential work on one codebase by one team — this.

## License

MIT — see [LICENSE](LICENSE).
