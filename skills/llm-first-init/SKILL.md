---
name: llm-first-init
description: >
  Scaffold new LLM-First projects from real-world sources (docs, meetings, data).
  Creates structured markdown with stable IDs, explicit relationships, and traceability.
  WHEN: new project scaffolding, onboard project, capture knowledge, LLM-first init,
  structure scattered sources, create project from meetings/docs, multi-team coordination,
  external audit traceability, knowledge transfer before offboarding.
---

# /llm-first-init — LLM-First Project Scaffolding Skill

## Methodology

This skill implements [LLM-First Specification](https://github.com/gim-home/llm-first-specs).
The methodology repo is the authoritative reference; this skill references it, never duplicates it.

**Core Principles Applied:**
1. **Stable Identifiers** — Every entity gets a unique, immutable ID (`DEF-*`, `ENT-*`, `ACT-*`, `DEC-*`, `SRC-*`)
2. **Explicit Relationships** — All connections are navigable markdown links, never prose
3. **Consistent Structure** — Predictable patterns enabling semantic comprehension
4. **Projection Pattern** — Multiple audience views generated from single source of truth

**Failure Modes Prevented:**
- FM-1: Missing/unstable identifiers → Stable IDs on everything
- FM-2: Implicit relationships → Full-path cross-file links
- FM-3: Overloaded definitions → Ambiguity surfacing with AMB-* items
- FM-5: Mixing truth with drafts → Canonical source declaration
- FM-6: Word/Loop in authoring path → Markdown as POR
- FM-7: Missing projections → Handled by [`/llm-first-reporting`](../llm-first-reporting/SKILL.md)
- FM-8: No verification loop → Built-in structural validation + verification prompts

## Pipeline

The skill executes 7 phases sequentially (Phase 0 + 6 pipeline phases), waiting for user confirmation at gates.

### Phase 0: LOAD METHODOLOGY
**Trigger:** Skill invoked
**Actions:**
- Fetch the methodology repo content from [gim-home/llm-first-specs](https://github.com/gim-home/llm-first-specs) using `github-mcp-server-get_file_contents`
- **Access gate:** Attempt to read `README.md` from `owner: gim-home, repo: llm-first-specs`. If this fails (404, auth error), **STOP immediately** and tell the user:
  > ⛔ Cannot access the LLM-First Specification methodology repo (`gim-home/llm-first-specs`).
  > This skill requires the methodology as loaded context. Please authenticate to the `gim-home` GitHub EMU org and retry.
  > Run `gh auth login` and sign in with your `@microsoft.com` EMU account.
- **Fetch and hold in context** the following files (all from `owner: gim-home, repo: llm-first-specs`):
  - `WHITEPAPER_LLM_Driven_Specification.md` — Core methodology, principles, failure modes
  - `CASE_STUDY_1_SovereignAgent.md` — Example: specs as queryable knowledge
  - `CASE_STUDY_2_MultiTeam.md` — Example: multi-team coordination
  - `CASE_STUDY_3_Documentation.md` — Example: documentation at scale
  - `CASE_STUDY_4_Methodology.md` — Example: methodology capture (closest to init output)
  - `CASE_STUDY_5_InContextData.md` — Example: SQL in-context data
  - `references/methodology.md` — Engagement methodology reference
  - `references/structured-data-and-llm-grounding.md` — Research: why structure reduces hallucination
- These files become the loaded reference for all subsequent pipeline phases
**Output:** Methodology context loaded
**Gate:** None — proceeds automatically to Phase 1 (or stops if access check fails)

### Phase 1: INTAKE
**Trigger:** User provides project name + source links
**Actions:**
- Accept links to documents (SharePoint, OneDrive), meetings (Teams), data (Excel, ADO), images, transcripts
- Retrieve content via WorkIQ MCP tool (`workiq ask -q "..." -f "URL"`)
- For .vtt transcript files: read directly from local filesystem
- Catalog each source with: stable SRC-* ID, type, title, location, date, retrieval status, content summary
**Output:** Source catalog (will become SOURCES.md)
**Gate:** User confirms sources are complete → proceed to Phase 2

### Phase 2: DISCOVER
**Trigger:** Phase 1 complete
**Actions:**
- Extract entities (people, teams, systems, concepts) and keywords from Phase 1 sources
- Run WorkIQ searches:
  - Related documents by keywords and people names
  - Related ADO work items by keywords, area paths, assigned-to
  - Related communications (email, chat, meetings) by keywords
- Classify discovered sources by relevance:
  - 🔴 **High** — Directly addresses a gap or provides missing definitions
  - 🟡 **Medium** — Provides context, background, or related governance
  - 🟢 **Low** — Reference only, not needed for scaffold
- Present triage table to user
**Output:** Discovery log (will become DISCOVERY.md)
**Gate:** User selects which discoveries to include → fetch selected → proceed to Phase 3

### Phase 3: ANALYZE
**Trigger:** Phase 2 complete (all sources ingested)
**Actions:**
- For each source, extract along 5 dimensions:
  - **Context** — What type of work, who is involved
  - **Intent** — What problem is being solved, undocumented assumptions
  - **Structure** — What is structured vs. implicit
  - **Friction** — Where an LLM or new person would struggle
  - **Reusability** — What should be captured once and reused
- For meeting transcripts, extract:
  - Decisions (who decided, what, when, why, what it affects)
  - Action items (owner, task, deadline)
  - Disputed items (who disputes, rationale)
  - Context/background not in other sources
**Output:** Analysis artifacts (feeds Phases 4 and 5)
**Gate:** None — proceeds automatically to Phase 4

### Phase 4: CONSISTENCY CHECK
**Trigger:** Phase 3 complete
**Actions:**
- Cross-reference ALL sources to identify:
  - **Conflicts (CON-*)** — Sources contradict each other
  - **Ambiguities (AMB-*)** — Terms used without shared definition
  - **Gaps (GAP-*)** — Required information not found in any source
- Each item gets: stable ID, severity (Critical/High/Medium/Low), affected sources with SRC-* links, suggested resolution path, proposed owner
- Present CONSISTENCY_REPORT to user
**Output:** CONSISTENCY_REPORT.md
**Gate:** User reviews report → resolves critical items or acknowledges them → proceed to Phase 5

### Phase 5: SCAFFOLD
**Trigger:** Phase 4 complete (user confirmed)
**Actions:**
Generate 9 scaffold files in the target directory following the scaffold schema defined in the appendix below (see [Scaffold Schema](#scaffold-schema)).

> **Note:** Human-readable projections (status briefs, executive summaries) are produced by [`/llm-first-reporting`](../llm-first-reporting/SKILL.md), not by this skill.

**Output:** Complete project scaffold
**Gate:** Proceeds to Phase 6

### Phase 6: VALIDATE
**Trigger:** Phase 5 complete
**Actions (automatic):**
- Check all cross-file links resolve to existing anchors
- Check all entities have stable IDs with anchors
- Check no bare-anchor cross-file references exist
- Check every ACT-* has: owner, status, evidence field, MAP/source link
- Check no dangling references (mentioned in prose but no entity entry)
- Report structural issues found
**Output:** Validation summary (pass/fail with details)
**Gate:** If issues found, fix automatically or report to user

## Inputs

| Input Type | How Provided | Retrieval |
|-----------|-------------|-----------|
| Document links | SharePoint/OneDrive URLs | WorkIQ `-f` flag |
| Meeting links | Teams recording URLs | WorkIQ meeting search |
| Transcript files | Local .vtt files | Direct file read |
| ADO references | Work item IDs or keywords | WorkIQ ADO search |
| Images | Local files | Direct file read |
| Free text | Project name, description, key people | User input |
| Existing files | Local markdown, code, configs | Filesystem read |

## Outputs

All outputs are markdown following [LLM-First principles](https://github.com/gim-home/llm-first-specs/blob/main/WHITEPAPER_LLM_Driven_Specification.md):
- Stable IDs as primary keys
- Markdown links as foreign keys
- Consistent structural patterns
- The LLM is the query engine

## Non-Goals

- Does NOT generate project deliverables (reports, code, plans)
- Does NOT replace domain expertise
- Does NOT manage ongoing execution (sprints, status updates)
- Does NOT evolve existing projects with new information — that's [`/llm-first-update`](../llm-first-update/SKILL.md)
- Does NOT modify source documents or external systems
- Does NOT make decisions — surfaces information for humans to decide
- Does NOT duplicate the methodology — references it

## Guardrails

- Every output artifact traces to at least one input source
- No entity created without source citation
- Consistency report presented before scaffold finalized
- Discovery results user-triaged (not auto-included)
- Graceful degradation if WorkIQ unavailable:
  - Phase 1: Accept manual content paste instead of URL retrieval
  - Phase 2: Skip discovery, note limitation in DISCOVERY.md
  - Phases 3-6: Proceed normally with available sources

## Reference Examples

The [LLM-First Specification](https://github.com/gim-home/llm-first-specs) repo contains case studies that demonstrate the methodology principles applied in practice:
- [Case Study 1: SovereignAgent](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_1_SovereignAgent.md) — Specs as queryable knowledge
- [Case Study 4: Methodology Capture](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_4_Methodology.md) — Closest to scaffolding output
- [Example User Story](https://github.com/gim-home/llm-first-specs/blob/main/references/US-5616693.md) — Executable user story with stable IDs

These are loaded into context at runtime via Phase 0.

---

## Appendix

### Scaffold Schema {#scaffold-schema}

#### Output Files

| File | Content | ID Scheme |
|------|---------|-----------|
| `PROJECT.md` | Master index, methodology reference, canonical source declaration, exit criteria, verification prompts | — |
| `GLOSSARY.md` | Canonical definitions for all project terms; ambiguous terms flagged with ⚠️ pointing to AMB-* entries | `DEF-*` |
| `ENTITIES.md` | People, teams, systems, artifacts with roles and relationships | `ENT-*` |
| `ACTIVITIES.md` | Work items / action items with owner, status, evidence, dependencies | `ACT-*` |
| `RELATIONSHIPS.md` | Explicit link map — navigable markdown (no code-block trees) | — |
| `DECISIONS.md` | Strategic decisions from meetings and documents with rationale | `DEC-*` |
| `SOURCES.md` | Catalog of all input sources with retrieval metadata | `SRC-*` |
| `DISCOVERY.md` | Search log with triage decisions (included/excluded/deferred) | `DISC-*` |
| `CONSISTENCY_REPORT.md` | Conflicts, ambiguities, gaps with resolution status | `CON-*`, `AMB-*`, `GAP-*` |

> **Note:** Human-readable projections (status briefs, executive summaries) are produced by [`/llm-first-reporting`](../../llm-first-reporting/SKILL.md). This skill produces the structured source of truth; the reporting skill projects it for human audiences.

#### Structural Guarantees

These invariants MUST be enforced on every generated file:

- Every entity has a stable ID with `{#anchor}`
- Every cross-file reference uses full-path format `[ID](FILE.md#anchor)`
- Every activity links to its originating commitment and source
- Every decision links to its source meeting/document
- Every status claim has an evidence field (even if empty)
- Canonical source declaration present
- Methodology reference present (link, not duplication)
- Exit criteria section present

### Acceptance Criteria {#acceptance-criteria}

#### Must-Pass Criteria

| # | Criterion | How to Verify |
|---|-----------|---------------|
| AC-1 | Produces all 9 scaffold files in target directory | Check: PROJECT.md, GLOSSARY.md, ENTITIES.md, ACTIVITIES.md, RELATIONSHIPS.md, DECISIONS.md, SOURCES.md, DISCOVERY.md, CONSISTENCY_REPORT.md |
| AC-2 | Every entity across all files has a stable ID with `{#anchor}` | Grep all files for entity headers; each must have `{#ID}` anchor |
| AC-3 | Every cross-file reference uses full-path format `[ID](FILE.md#anchor)` | No bare-anchor cross-file refs (e.g., `[ID](#anchor)` referencing another file) |
| AC-4 | All cross-file links resolve to existing anchors | Follow every `[...](FILE.md#anchor)` link; target file and anchor must exist |
| AC-5 | User gates are respected — skill pauses at Phase 1, 2, and 4 gates | Skill asks for confirmation before proceeding past each gate |
| AC-6 | SOURCES.md catalogs every input source with SRC-* ID | Each provided source appears with stable ID, type, title, retrieval status |
| AC-7 | CONSISTENCY_REPORT.md surfaces conflicts, ambiguities, and gaps | CON-*, AMB-*, GAP-* items present (or explicit "none found" statement) |
| AC-8 | Graceful degradation without WorkIQ | When WorkIQ unavailable: Phase 1 accepts paste, Phase 2 skipped with note, Phases 3-6 proceed |
| AC-9 | Every ACT-* has owner, status, evidence field, and source link | Grep ACTIVITIES.md; each entry has all 4 required fields |
| AC-10 | Scaffold output matches the schema defined in appendix | Output files match schema (correct file names, ID schemes, structural guarantees) |

#### Test Scenarios

##### Scenario 1: Full pipeline with WorkIQ
- **Input:** Project name + 3 SharePoint URLs + 1 Teams meeting link
- **Expected:** All 7 phases execute; 9 files produced; user prompted at 3 gates; DISCOVERY.md contains WorkIQ search results
- **Validates:** AC-1, AC-5, AC-6, AC-10

##### Scenario 2: Graceful degradation without WorkIQ
- **Input:** Project name + manual text paste (no URLs)
- **Expected:** Phase 1 accepts paste; Phase 2 skipped with note in DISCOVERY.md; Phases 3-6 produce valid scaffold (9 files)
- **Validates:** AC-8, AC-1, AC-2, AC-3

##### Scenario 3: Cross-file link integrity
- **Input:** Any valid source set
- **Expected:** Phase 6 validates all links resolve; no dangling references; no bare-anchor cross-file refs
- **Validates:** AC-2, AC-3, AC-4

##### Scenario 4: Consistency report with conflicting sources
- **Input:** Two documents that define the same term differently
- **Expected:** CONSISTENCY_REPORT.md contains AMB-* entry with both source SRC-* links and suggested resolution
- **Validates:** AC-7

##### Scenario 5: Meeting transcript extraction
- **Input:** Project name + local .vtt transcript file
- **Expected:** DECISIONS.md contains DEC-* entries extracted from transcript; ACTIVITIES.md contains ACT-* action items with owner/deadline from transcript
- **Validates:** AC-6, AC-9
