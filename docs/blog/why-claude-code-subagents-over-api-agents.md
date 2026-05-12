# Why We Built Our Multi-Agent Pipeline on Claude Code Subagents — Not OpenCode, Aider, or PI

*Or: how a flat-rate Claude Max subscription replaced what would have been a four-figure monthly API bill on a real, long-running project.*

---

## The setup

We are building a non-trivial product — a Next.js 15 monolith on a managed cloud runtime, backed by Postgres + Prisma, a data warehouse with nightly rollups, scheduled jobs, OAuth + magic-link auth, PDF/XLSX generation, and the usual smattering of webhooks and Terraform. The roadmap runs across multiple phases over several months.

To ship it, we are not coding solo and we are not vibe-prompting one giant model either. We run a **five-role multi-agent pipeline** — CPO → Software Architect → CTO → Full-Stack Developer → QA — that hands off through a single shared file, `WORKFLOW_STATE.md`. Each agent has its own system prompt, its own toolset, and its own narrow job.

That kind of pipeline is exactly the workload that has made tools like **OpenCode**, **Aider**, **PI**, and the various "autonomous coding" agents popular over the last year.

But every one of those tools has the same problem: **they bill you per token, through the API.** And on a project of any real size, that gets ugly fast.

We sidestepped it by building the entire pipeline on **Claude Code subagents**, which run inside the IDE under the **Claude Pro / Max subscription** instead of the API. This post is about why, what we gave up, and what the cost delta actually looks like in practice.

---

## The cost problem with API-based agent tools

OpenCode, Aider, Cline, PI, Continue, and friends all share the same architecture:

1. You bring your own API key (Anthropic, OpenAI, OpenRouter, etc.).
2. The tool spins up an agent loop, which reads files, plans, edits, and verifies.
3. Every step — every file read, every plan revision, every "let me re-check the schema" — is billed against your API key per input + output token.

Now layer a multi-agent pipeline on top. Each handoff means another agent reads the shared state file, re-grounds itself in the codebase, generates its section, and writes back. For our pipeline, a single feature passes through the loop **at minimum 6 times** (CPO → Architect → CTO → Dev → QA → Dev-commit), often more when the CTO sends the plan back for revision or QA finds a bug.

For Claude Sonnet 4.6 at API list price (~$3 per million input tokens, $15 per million output), a non-trivial feature — one that touches a database migration, a job runner, a few API routes, a query against the warehouse, a UI page, and tests — burns roughly:

- **CPO pass:** ~40k input (spec + codebase grep) + ~5k output
- **Architect pass:** ~80k input (spec + scope + relevant file reads) + ~10k output
- **CTO pass:** ~30k input + ~3k output
- **Developer pass:** ~150k input (the real work — reading every file it touches, often re-reading after edits) + ~30k output
- **QA pass:** ~100k input + ~8k output
- **Developer commit pass:** ~20k input + ~2k output

That's roughly **420k input + 58k output per feature**, before counting any rejection loops. At Sonnet API list price that is **~$2.13 per feature, on a good day**. Switch the Architect and CTO to Opus 4.7 (which you want, because they make architectural and strategic calls) and those two stages alone — at $15/$75 per million — push the per-feature cost to **$8–$12**.

A real backlog has dozens of features. With rejection loops, debugging cycles, and the inevitable "actually, re-plan that" iterations, you should expect **3–5x the happy-path token count** in practice. Realistic API spend for a multi-month project on the API: **easily into the thousands of dollars**.

---

## Why the Pro/Max subscription is the unlock

Claude Pro ($20/mo) and Claude Max ($100–$200/mo depending on tier) are flat-rate subscriptions. They give you Claude inside the Anthropic apps — the web app, the desktop app, mobile, **and Claude Code**.

Claude Code is the part that matters for engineering. It runs inside your terminal or IDE, has a real toolset (Read, Edit, Write, Bash, Grep, Glob, WebFetch, plus MCP servers), and — critically — **it spawns subagents using the same subscription quota.**

That means a 5-role pipeline runs against the same flat monthly bill that you were already paying for chat. There is no per-token meter. There is a usage cap, but it is generous enough that across a full week of active multi-agent development we have not hit it once.

**Annoyingly, none of the third-party agent tools can do this.** Anthropic does not expose the subscription as an API surface. OpenCode, Aider, PI, Cline — they all require an API key, and an API key bills you per token whether you have a Max subscription or not. The subscription and the API are two separate billing rails. If you want subscription-priced agentic coding, **Claude Code is currently the only first-party path.**

That single fact is what made us pick the Claude Code subagent model over OpenCode's (otherwise excellent) multi-agent runtime.

---

## What the subagent model actually looks like

A Claude Code subagent is a markdown file in `.claude/agents/<name>.md` with frontmatter describing its tools and a system prompt below. Ours look like this (abbreviated):

```
.claude/agents/
  cpo.md                    # Stage 1 — clarify scope, gap-analyze codebase
  software-architect.md     # Stage 2 — produce plan + file list
  cto.md                    # Stage 3 — debate cost/risk/reversibility
  full-stack-developer.md   # Stages 4 & 6 — implement, then commit
  qa.md                     # Stage 5 — review, test, security pass
```

The orchestrator (the main Claude Code session) reads `WORKFLOW_STATE.md`, sees `Next Agent: software-architect`, spawns that subagent, waits for it to write back, then loops. Each subagent only has the tools it actually needs — the CPO has `WebFetch` (it reads specs from the web or Drive), the developer has `Bash`, the QA has both, the CTO has neither because debate doesn't need them.

The whole pipeline is defined in `AGENTS.md`. The state file enforces discipline: each agent **only writes its own sections**, **only reads what it needs**, and **must update routing** before returning. No silent passes, no losing context across handoffs.

Every one of those subagent calls is **subscription-billed, not API-billed.**

---

## The real cost comparison, on a real workload

Here is what we measured running production multi-agent work to date:

| Lever | API-based (OpenCode + own key) | Claude Code subagents (Max sub) |
|---|---|---|
| Per-feature cost (happy path, mixed Sonnet/Opus) | $8–$12 | $0 marginal |
| Per-feature cost (with 2x revision loops) | $20–$30 | $0 marginal |
| First-quarter projected total (~30 features) | $600–$900 | flat monthly subscription |
| Multi-month project (~80 features, realistic loops) | $3,000–$6,000+ | flat monthly subscription |
| Risk of a runaway loop draining $$ overnight | Real | None — subscription cap throttles instead |
| Can switch models per agent (Opus for architect, Sonnet for dev) | Yes, but every switch is metered | Yes, no metering |

The **runaway loop** column matters more than people credit. Every team using API-based agents has at least one war story about an agent that got stuck in a "let me read the file again to be sure" cycle and ate $40 before anyone noticed. On the subscription, the worst case is you hit your weekly cap and have to wait — your card does not get charged extra.

---

## What you give up

Honestly, not much for our use case — but worth naming:

1. **No headless / CI runs at scale.** The subscription is interactive. If you want to run agents in a nightly batch job from a server, you need the API. We do all our agent work in the IDE, so this is fine; if your workflow needs autonomous CI agents, the API is the only option.
2. **Tool ecosystem is narrower.** OpenCode, Aider, and Cline have years of plugin ecosystems. Claude Code's MCP support has caught up fast, but if you depend on a specific OpenCode feature, that is a real switching cost.
3. **One vendor.** API-based agents let you swap to OpenAI, Gemini, Llama, DeepSeek mid-pipeline. We made the deliberate call to lock to Claude — Sonnet 4.6 for grunt work, Opus 4.7 for architecture and debate — because the quality at those tiers is what makes the 5-role pipeline actually work, and the savings let us upgrade to Max without thinking about it.
4. **Concurrency limits.** Subscription has rate caps. Our pipeline is mostly sequential anyway (each stage depends on the prior stage's output), so this hasn't bitten us. If your workload is wide-parallel, the API model scales further.

---

## When the API model still wins

Be honest about this:

- **Production agent products** that you ship to your own users — they need the API, full stop. The subscription is for human use.
- **Very short, very wide jobs** — like running 200 small refactors in parallel across a monorepo — overrun the subscription's concurrency.
- **Multi-vendor pipelines** — if you genuinely want GPT-5 to plan and Sonnet to implement, the API is the only path.

For long-form, sequential, high-context **engineering on a single codebase by a single team** — which is what 95% of "internal AI dev tooling" actually is — the subscription wins by an order of magnitude on cost and removes a whole class of bill-shock risk.

---

## What this means in practice

By moving the pipeline to Claude Code subagents under Max:

- We have a **predictable, flat-line monthly cost** for the entire build phase.
- We can let the pipeline iterate aggressively — CTO sending plans back twice, QA finding bugs, devs re-running the loop — **without any per-iteration cost anxiety.**
- The savings versus API list price across a multi-month project are roughly **$2,000–$5,000.** On a real engineering project that is the difference between "we paid for the Max tier ten times over" and "we paid an API bill that needed a manager's signoff."
- The infrastructure to do this is, no exaggeration, **five markdown files in `.claude/agents/` and one shared state file.** The whole multi-agent pipeline definition is shorter than this blog post.

---

## TL;DR

If you are building agent-driven workflows for **your own engineering team** on **your own codebase**:

- API-based tools (OpenCode, Aider, PI, Cline) are good but **bill you per token** — and multi-agent pipelines multiply the token count by 5–10x per feature.
- **Claude does not let those tools use your subscription.** Subscription and API are separate rails.
- **Claude Code subagents** run under the Pro/Max subscription with no per-token meter, and they support the same multi-role pipeline pattern.
- For a real multi-month project, the difference is **flat monthly subscription vs. $3,000–$6,000+ metered.**
- The tradeoffs (no headless CI, single vendor, lower concurrency) are real but rarely matter for in-IDE engineering work.

The pipeline lives in `AGENTS.md`. The agent definitions are in `.claude/agents/`. The state machine is `WORKFLOW_STATE.md`. The whole thing runs on a flat subscription bill.
