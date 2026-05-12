# We replaced a $4,000 API bill with a $100 subscription.

Here's how.

---

We're building a non-trivial product: Next.js 15 monolith, Postgres + Prisma, a data warehouse, scheduled jobs, OAuth, PDF generation. Multi-month roadmap.

To ship it, we don't code solo and we don't vibe-prompt one giant model.

We run a **5-role multi-agent pipeline:**

CPO → Software Architect → CTO → Full-Stack Developer → QA

Each agent has its own system prompt, its own toolset, its own narrow job. They hand off through a single shared file: `WORKFLOW_STATE.md`.

This is exactly the workload that made OpenCode, Aider, Cline, and PI popular over the last year.

But every one of those tools has the same problem.

**They bill you per token, through the API.**

---

**Let's do the math.**

A single feature on our pipeline passes through the loop at minimum 6 times. CPO reads the spec. Architect plans. CTO debates. Dev implements. QA reviews. Dev commits.

Each handoff: another agent reads the state, re-grounds in the codebase, generates output, writes back.

Per feature on the API (Sonnet 4.6 + Opus 4.7 for architecture):

→ ~420k input tokens
→ ~58k output tokens
→ **$8–$12 per feature on a happy day**

With realistic revision loops? **$20–$30.**

A real backlog has 80+ features over a multi-month project.

**API spend: $3,000–$6,000+.**

That's before the inevitable "let me re-read the file to be sure" runaway loop that eats $40 overnight.

---

**The unlock: Claude Code subagents under the Max subscription.**

Claude Pro ($20/mo) and Claude Max ($100–$200/mo) are flat-rate.

Claude Code runs inside your terminal or IDE. And critically — **it spawns subagents using the same subscription quota.**

No per-token meter.

Across a full week of active multi-agent development, we have not hit the cap once.

---

**Here's the kicker.**

None of the third-party agent tools can do this.

Anthropic does not expose the subscription as an API surface. OpenCode, Aider, Cline, PI — they all require an API key. The subscription and the API are two separate billing rails.

If you want subscription-priced agentic coding, **Claude Code is currently the only first-party path.**

---

**The infrastructure?**

Five markdown files in `.claude/agents/`.
One shared state file.

```
.claude/agents/
  cpo.md
  software-architect.md
  cto.md
  full-stack-developer.md
  qa.md
```

The orchestrator reads `WORKFLOW_STATE.md`, sees `Next Agent: software-architect`, spawns that subagent, waits, loops.

The entire pipeline definition is shorter than this post.

---

**What you give up:**

→ No headless CI runs (subscription is interactive)
→ Narrower plugin ecosystem than OpenCode
→ Single vendor (we deliberately locked to Claude)
→ Lower concurrency (our pipeline is sequential anyway)

**When the API still wins:**

→ Production agent products you ship to users
→ Very wide parallel jobs (200 refactors at once)
→ Multi-vendor pipelines (GPT plans, Claude implements)

---

**For 95% of internal AI dev tooling** — long-form, sequential, high-context engineering on a single codebase by a single team — the subscription wins by an order of magnitude.

The cost delta on our project: **$2,000–$5,000 saved.**

The bill-shock risk: **zero.**

The pipeline: **five markdown files.**

---

If you're running multi-agent pipelines on the API and watching the meter spin, this is the architecture worth stealing.

What's your team doing for agent infrastructure?
