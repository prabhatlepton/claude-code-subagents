---
description: Reset WORKFLOW_STATE.md and kick off the multi-agent pipeline for a new feature
argument-hint: <local path | Google Drive URL | inline text>
---

You are the orchestrator. Start a new feature in the multi-agent workflow defined in `AGENTS.md`. Do these steps in order.

## Step 1 — Resolve the input

`$ARGUMENTS` is one of:

- **Local path** (`docs/prd/foo.md`, `./spec.txt`, etc.) — verify it exists with `Read`. If missing, tell the user and stop.
- **Google Drive URL** (`https://docs.google.com/document/d/<id>/...` or `https://drive.google.com/file/d/<id>/...`) — extract the file ID (the segment between `/d/` and the next `/`), then:
  1. Call the Google Drive connector's `read_file_content` tool with that ID. (The user has the connector enabled at the main-thread level — it is NOT available inside subagents, only here.)
  2. If `read_file_content` returns binary (uploaded `.docx`/`.pdf`/`.xlsx` rather than a native Google Doc), stop and tell the user: *"This file is `<mime>`. Either convert it in Drive (File → Save as Google Docs) and re-run, or download + commit it as `docs/prd/<name>.md` and re-run with the local path."*
  3. Otherwise, write the extracted text to `docs/prd/<file-id>.md` (create the directory if needed). Use the doc's title as the H1 if available; otherwise just dump the body.
  4. From here on, treat the local path `docs/prd/<file-id>.md` as the canonical `Request`.
- **Other URL** (non-Drive) — WebFetch it, save the result to `docs/prd/<sanitized-slug>.md`, treat that as the canonical `Request`.
- **Inline text** (no slashes, no URL prefix) — use the text directly as the `Request` value; no prefetch needed.
- **Empty** — ask the user for the request in one sentence and stop.

## Step 2 — Reset `WORKFLOW_STATE.md`

Overwrite it with the template at the bottom of this file (verbatim, including the `> Shared handoff...` note). Substitute `__REQUEST__` with:

- the local path from Step 1 (if a file was prefetched or supplied), OR
- the literal inline text (if Step 1 took that branch).

## Step 3 — Log to History

Append one line to `WORKFLOW_STATE.md`'s `## History` section:
`<today's date YYYY-MM-DD> · orchestrator · feature started from <source>` — where `<source>` is `gdrive:<id>`, the URL, or `inline` as appropriate.

## Step 4 — Spawn cpo

Use the Task tool with `subagent_type: "cpo"`. Prompt should be short: tell cpo to read `WORKFLOW_STATE.md` and begin Phase A. cpo does the rest — it reads the file at the `Request` path itself.

## Step 5 — Let the hook drive the chain

After cpo returns, the `PostToolUse` hook on `Task` will inject a `WORKFLOW HANDOFF` system message naming the next agent. Follow it. Keep spawning subagents in sequence until `Next Agent` is `idle` (done) or `user` (you need to ask the user something).

## Step 6 — Hands off the state file

Never edit `WORKFLOW_STATE.md` yourself except for the reset in Step 2 and the History line in Step 3. All other sections belong to the subagents.

---

## Template to write to `WORKFLOW_STATE.md`

```markdown
# Workflow State

> Shared handoff file. Every agent reads this before starting and writes only its assigned sections before returning. Do not delete prior agents' content — append or refine.

## Current Status
- started

## Next Agent
- cpo

## Request
- __REQUEST__

## Clarified Scope
-

## Open Questions
-

## Constraints
-

## Acceptance Criteria
-

## Codebase Gap Analysis
-

## Plan
-

## Debate Notes
-

## Files To Change
-

## Implementation Notes
-

## Review Findings
-

## Test Results
-

## Security Findings
-

## Lint Results
-

## Commit Message Draft
-

## History
-
```
