# LLM-First Skills

Skills for [GitHub Copilot CLI](https://docs.github.com/copilot/how-tos/copilot-cli) (Claude) that scaffold, evolve, audit, and report on projects using the [LLM-First Specification methodology](https://github.com/gim-home/llm-first-specs).

## Skills

### `/llm-first-init` — Project Scaffolding
Creates LLM-First projects from real-world inputs (documents, meetings, data).
Produces structured, traceable, agent-comprehensible project scaffolds.

**[Skill Definition →](skills/llm-first-init/SKILL.md)**

### `/llm-first-update` — Project Evolution
Evolves existing LLM-First projects with new information from meetings, documents, or data.
Ingests new sources, matches to existing entities, produces a change delta for user approval, and applies approved changes.

**[Skill Definition →](skills/llm-first-update/SKILL.md)**

### `/llm-first-audit` — Methodology Compliance Audit
Audits any project against the LLM-First methodology.
Identifies principle misalignment, failure mode vulnerabilities, and structural issues.

**[Skill Definition →](skills/llm-first-audit/SKILL.md)**

### `/llm-first-reporting` — Human-Readable Report Generation
Generates prose-first reports from LLM-First projects for human audiences.
Supports status briefs, executive summaries, team briefings, progress reports, and audit summaries.

**[Skill Definition →](skills/llm-first-reporting/SKILL.md)**

### `/llm-first-vibehub` — Front-End on VibeHub
Projects an LLM-First project into an interactive web app hosted on [VibeHub](https://vibehub.microsoft.com).
Serializes the project markdown into a static app, deploys it via the VibeHub API, keeps it updated as the project evolves, and reconciles edits made in VibeHub back into the canonical markdown (two-way, gated). Markdown stays the source of truth; the hosted app is a projection plus a reviewed edit surface.

**[Skill Definition →](skills/llm-first-vibehub/SKILL.md)**

### `/llm-first-planner-sync` — Microsoft Planner Sync
Two-way sync of LLM-First action items (`ACT-*`) with a Microsoft Planner plan.
Each project folder maps to a bucket and each `ACT-*` to a task; surfaces a diff and gates writes on user approval in both directions.

**[Skill Definition →](skills/llm-first-planner-sync/SKILL.md)**

### `/llm-first-self-update` — Plugin Self-Evolution
Evolves the LLM-First skills when the methodology repo changes or new capabilities emerge.
Detects drift between the methodology and skill definitions, proposes changes, and applies approved updates while maintaining cross-skill consistency.

**[Skill Definition →](skills/llm-first-self-update/SKILL.md)**

## Methodology

These skills implement the methodology defined in [LLM-First Specification](https://github.com/gim-home/llm-first-specs):
- **Whitepaper:** [From Chaos to Clarity](https://github.com/gim-home/llm-first-specs/blob/main/WHITEPAPER_LLM_Driven_Specification.md)
- **Case Studies:** 5 validated patterns (SovereignAgent, Multi-Team, Docs at Scale, Methodology Capture, SQL in-Context)
- **Research:** [Why Structure Reduces Hallucination](https://github.com/gim-home/llm-first-specs/blob/main/references/structured-data-and-llm-grounding.md)

The methodology repo is the authoritative reference. These skills reference it; they do not duplicate it.

> **Runtime dependency:** All skills load the methodology repo content into context before execution (Phase 0). If the user cannot access `gim-home/llm-first-specs`, the skills will not run.

## Architecture

```
llm-first-skills/
├── README.md                          # This file
└── skills/
    ├── llm-first-init/
    │   └── SKILL.md                   # Skill definition (includes schema and acceptance criteria)
    ├── llm-first-update/
    │   └── SKILL.md                   # Skill definition (includes delta schema and acceptance criteria)
    ├── llm-first-audit/
    │   └── SKILL.md                   # Skill definition (includes evaluation and acceptance criteria)
    ├── llm-first-reporting/
    │   └── SKILL.md                   # Skill definition (includes formatting conventions and acceptance criteria)
    ├── llm-first-vibehub/
    │   └── SKILL.md                   # Skill definition (front-end on VibeHub: deploy, update, two-way sync)
    ├── llm-first-planner-sync/
    │   └── SKILL.md                   # Skill definition (two-way Microsoft Planner sync)
    └── llm-first-self-update/
        └── SKILL.md                   # Skill definition (plugin self-evolution against the methodology)
```

## Requirements

- GitHub Copilot CLI (Claude)
- WorkIQ MCP tool (for authenticated source retrieval and discovery)
- Graceful degradation when WorkIQ unavailable (manual input, discovery skipped)
