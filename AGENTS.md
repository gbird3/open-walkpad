# Open Walkpad agents

This repo uses Matt Pocock's engineering skills for spec-driven work. Skills live in `.agents/skills/`, which Cursor, Grok Build, and Google Antigravity all read.

Vendored from https://github.com/mattpocock/skills at release v1.3.2 (MIT, Copyright 2026 Matt Pocock). Keep the license at `third_party/mattpocock-skills/LICENSE` and `.agents/skills/LICENSE.mattpocock-skills`.

`grilling` is included because `grill-with-docs` calls it.

## Domain language

Read `GLOSSARY.md` before naming walkpad concepts. Only Greg's DeerRun pad (0xFBA0) is verified. SupeRun and FTMS are untested.

## Planning docs

- `RESEARCH.md`: repo assessment and outside research
- `ROADMAP.md`: phased plan
- `BACKLOG.md`: ordered index of Phase 0 and Mac issues
- `docs/design/DESIGN.md`: Ledger design spec, with tokens and Mac mockups

## Agent skills

### Issue tracker

Issues and specs live as GitHub issues on `gbird3/open-walkpad`. Never file issues on `mattpocock/skills`. See `docs/agents/issue-tracker.md`.

### Triage labels

Canonical triage roles map to tracker labels, with `AFK` for ready-for-agent and `HITL` for ready-for-human. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context layout: `GLOSSARY.md` at the repo root and ADRs in `docs/adr/`. See `docs/agents/domain.md`.
