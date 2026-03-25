---
name: llm-first-update
description: >
  Evolve existing LLM-First projects with new information from documents, meetings, or data.
  Ingests new sources, matches to existing entities, produces a change delta for user approval,
  and applies approved changes while maintaining ID continuity and cross-file integrity.
  WHEN: new meeting happened, new document to incorporate, update project, evolve project,
  ingest new source, what changed, incorporate feedback, add new information, project update,
  new transcript, merge new data into project.
---

# /llm-first-update — LLM-First Project Evolution Skill

## Purpose

LLM-First projects are living knowledge bases. After `/llm-first-init` creates the scaffold, new information arrives — meetings happen, documents are updated, decisions are made. This skill ingests new sources into an **existing** project while preserving stable IDs, maintaining cross-file integrity, and surfacing what changed.

The core output is a **change delta** — a structured diff showing proposed additions, modifications, and resolutions, traced to the new source, presented for user approval before any files are touched.

## Relationship to Other Skills

| Concern | `/llm-first-init` | `/llm-first-update` | `/llm-first-audit` | `/llm-first-reporting` |
|---------|-------------------|---------------------|---------------------|------------------------|
| Purpose | Create project from scratch | Evolve project with new information | Audit methodology compliance | Generate human-readable reports |
| Starting point | No project exists | Project exists with stable IDs | Project exists | Project exists |
| Sources | All sources at once | New/incremental sources | Existing project files | Existing project files |
| Output | Create all files | Merge into existing files | AUDIT_REPORT.md | Human-readable report |
| IDs | Assign from scratch | Continue sequence, reuse existing | Read-only | Read-only |
| Modifies project | Yes — creates all files | Yes — updates existing files | No — read-only + audit report | No — read-only + report file |

## Methodology

This skill implements [LLM-First Specification](https://github.com/gim-home/llm-first-specs).
The methodology repo is the authoritative reference; this skill references it, never duplicates it.

**Core Principles Applied:**
1. **Stable Identifiers** — Reuse existing IDs for known entities; assign next-in-sequence for new ones
2. **Explicit Relationships** — All new connections are navigable markdown links
3. **Consistent Structure** — New entries follow the same patterns as existing ones
4. **Projection Pattern** — Change delta is itself a projection for human review

**Failure Modes Prevented:**
- FM-1: Duplicate/unstable identifiers → Match before create; continue ID sequences
- FM-2: Implicit relationships → New links use full-path cross-file format
- FM-3: Overloaded definitions → Detect when new source uses term differently than GLOSSARY.md
- FM-5: Mixing truth with drafts → Source attribution on every change
- FM-8: No verification loop → Structural validation after applying changes

## Pipeline

The skill executes 8 phases sequentially (Phase 0 + 7 pipeline phases), pausing for user confirmation at gates.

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
  - `CASE_STUDY_4_Methodology.md` — Example: methodology capture
  - `CASE_STUDY_5_InContextData.md` — Example: SQL in-context data
  - `references/methodology.md` — Engagement methodology reference
  - `references/structured-data-and-llm-grounding.md` — Research: why structure reduces hallucination
**Output:** Methodology context loaded
**Gate:** None — proceeds automatically (or stops if access check fails)

### Phase 1: READ PROJECT
**Trigger:** Phase 0 complete
**Actions:**
- Read ALL markdown files in the target project directory
- Build a complete project index:
  - **Entity index:** All ENT-* (people, teams, systems) with names, roles, aliases
  - **Activity index:** All ACT-* with owners, statuses, evidence, sources
  - **Decision index:** All DEC-* with dates, deciders, what they affect
  - **Source index:** All SRC-* with types, dates, retrieval status
  - **Glossary index:** All DEF-* with canonical definitions
  - **Consistency index:** All CON-*, AMB-*, GAP-* with resolution status
  - **Discovery index:** All DISC-* with triage decisions
  - **Relationship map:** Cross-file link graph
- Determine current ID high-water marks (e.g., ENT-P008, ACT-022, DEC-007, SRC-009)
- Present project summary to user: file count, entity counts, status distribution
**Output:** Project context loaded with full index
**Gate:** User confirms correct project → proceed to Phase 2

### Phase 2: INGEST SOURCE
**Trigger:** Phase 1 complete
**Actions:**
- Accept new source(s): meeting transcript, document link, text paste, local file
- Retrieve content via WorkIQ MCP tool if URL provided (`workiq ask -q "..." -f "URL"`)
- For Teams meetings: use WorkIQ to get transcript/summary (`workiq ask -q "What was discussed in [meeting] on [date]? Include decisions, action items, updates"`)
- For local files (.vtt, .md, .docx summaries): read directly
- Assign next SRC-* ID (e.g., SRC-010)
- Catalog: type, title, date, participants, retrieval method
**Output:** New source content loaded and cataloged
**Gate:** User confirms source content is complete → proceed to Phase 3

### Phase 3: ANALYZE
**Trigger:** Phase 2 complete
**Actions:**
- Compare new source content against the project index from Phase 1
- For each piece of information in the new source, classify as:

  **Confirmations** — Information that validates existing entries without changing them
  - Match mentioned people/teams/systems to existing ENT-* entries
  - Match discussed topics to existing ACT-*, DEC-* entries
  - Note: confirmations strengthen confidence but don't modify files

  **Status changes** — Existing entries whose state has changed
  - Activities that moved status (e.g., Not Started → In Progress)
  - Decisions that were modified, superseded, or reinforced
  - Consistency items (AMB-*, GAP-*, CON-*) that were partially or fully resolved

  **New entries** — Information not captured in any existing entry
  - New people, teams, or systems mentioned (→ new ENT-*)
  - New action items assigned (→ new ACT-*)
  - New decisions made (→ new DEC-*)
  - New terms requiring definition (→ new DEF-*)

  **Conflicts** — New source contradicts existing entries
  - A decision is reversed or changed
  - A status claimed doesn't match existing evidence
  - A definition used differently than GLOSSARY.md

- For each proposed change, extract **supporting quotes** from the new source
**Output:** Raw change analysis with evidence
**Gate:** None — proceeds to Phase 4

### Phase 4: SCOPE
**Trigger:** Phase 3 complete
**Actions:**
- Present each proposed change to the user with:
  - **What would change** (existing entry + proposed modification)
  - **Supporting evidence** (quote from new source)
  - **Project relevance question** — Is this a project concern or out of scope?
- User approves, rejects, or modifies each change:
  - ✅ Approve — include in delta
  - ❌ Reject — exclude (e.g., "that's a personal goal, not project-related")
  - ✏️ Modify — adjust the proposed change (e.g., "keep Not Started, the meeting hasn't happened yet")
- Group changes by type for efficient review:
  1. New source to add
  2. Decision updates / new decisions
  3. Activity status changes / new activities
  4. Consistency items resolved or progressed
  5. New entities / glossary terms
  6. Conflicts to address
**Output:** User-approved change set
**Gate:** User confirms final set → proceed to Phase 5

### Phase 5: DELTA
**Trigger:** Phase 4 complete (user approved changes)
**Actions:**
- Produce the final **change delta** document:

  ```
  ## Change Delta — [Source Title] ([Date])

  **Source:** SRC-XXX — [title], [type], [date]

  ### Decisions
  | ID | Change | Detail | Evidence |
  |----|--------|--------|----------|

  ### Activities
  | ID | Change | Detail | Evidence |
  |----|--------|--------|----------|

  ### Consistency Items
  | ID | Change | Detail | Evidence |
  |----|--------|--------|----------|

  ### New Entries
  | File | ID | Description |
  |------|----|-------------|

  ### No Change (Confirmed)
  | ID | What was confirmed |
  |----|-------------------|
  ```

- Each row includes: the ID, what changed, the detail, and the supporting quote from the new source
- Present delta to user as final review
**Output:** Structured change delta
**Gate:** User confirms delta is correct → proceed to Phase 6

### Phase 6: APPLY
**Trigger:** Phase 5 complete (user confirmed delta)
**Actions:**
- Apply approved changes to project files:

  **SOURCES.md** — Add new SRC-* entry with full metadata

  **DECISIONS.md** — For updated decisions:
  - Update the existing DEC-* entry (add new source link, update fields that changed)
  - Preserve original decision text; add "Updated" note with date and new source
  - For new decisions: append DEC-* entry following existing format exactly

  **ACTIVITIES.md** — For status changes:
  - Update Status field
  - Add new source to Source field
  - For new activities: append ACT-* entry following existing format; use next-in-sequence ID

  **CONSISTENCY_REPORT.md** — For resolved/progressed items:
  - Update status from Open → Progressing or Resolved
  - Add resolution note with source attribution

  **ENTITIES.md** — For new entities (if any):
  - Append entry following existing format; use next-in-sequence ID

  **GLOSSARY.md** — For new definitions (if any):
  - Append entry following existing format; use next-in-sequence ID

  **RELATIONSHIPS.md** — Update if new relationships were created

  **DISCOVERY.md** — Update if new discovery was performed

  **Format rules:**
  - Every new entry gets a stable ID with `{#anchor}`
  - Every cross-file reference uses full-path format `[ID](FILE.md#anchor)`
  - New entries follow the exact structural pattern of existing entries in the same file
  - ID sequences continue from the current high-water mark (never reuse, never skip)
**Output:** Updated project files
**Gate:** Proceeds to Phase 7

### Phase 7: VERIFY
**Trigger:** Phase 6 complete
**Actions (automatic):**
- Run the same structural validation as `/llm-first-init` Phase 6:
  - Check all cross-file links resolve to existing anchors
  - Check all entities have stable IDs with anchors
  - Check no bare-anchor cross-file references exist
  - Check every ACT-* has: owner, status, evidence field, source link
  - Check no dangling references
- Additionally verify update-specific invariants:
  - No duplicate IDs were created
  - ID sequences are contiguous (no gaps, no reuse)
  - Updated entries still have valid cross-file links
  - New source (SRC-*) is referenced by at least one changed entry
- Report validation results
**Output:** Validation summary (pass/fail with details)
**Gate:** If issues found, fix automatically or report to user

## Inputs

| Input Type | How Provided | Retrieval |
|-----------|-------------|-----------|
| Target project directory | User specifies path | Filesystem read |
| Meeting transcript/summary | Teams meeting link or date/participants | WorkIQ query |
| Document link | SharePoint/OneDrive URL | WorkIQ `-f` flag |
| Transcript file | Local .vtt file | Direct file read |
| Free text | Meeting notes, verbal summary | User input (paste) |
| ADO updates | Work item IDs | WorkIQ ADO search |

## Outputs

The skill modifies existing project files in-place. No new files are created (unless the project is missing an expected file, in which case the skill reports this and defers to `/llm-first-init`).

The change delta (Phase 5) can optionally be saved as `CHANGELOG.md` or appended to an existing changelog if the user requests it.

## Non-Goals

- Does NOT create projects from scratch — that's `/llm-first-init`
- Does NOT audit methodology compliance — that's `/llm-first-audit`
- Does NOT generate human-readable reports — that's `/llm-first-reporting`
- Does NOT make scoping decisions — presents options, user decides
- Does NOT auto-apply changes without user approval — delta review is mandatory
- Does NOT modify source documents or external systems
- Does NOT duplicate the methodology — references it

## Guardrails

- **ID continuity:** Never reuse, skip, or duplicate an ID. Continue from high-water mark.
- **Source attribution:** Every change traces to the new SRC-* entry
- **User approval gate:** No file modifications before delta approval (Phase 4 + Phase 5)
- **Evidence-backed changes:** Every proposed status change or decision update includes supporting quotes from the new source
- **Scope filtering:** Explicitly ask user whether each change is project-relevant before including
- **Format preservation:** New entries match the exact structural pattern of existing entries
- **Graceful degradation without WorkIQ:**
  - Phase 2: Accept manual content paste instead of URL retrieval
  - Phase 3-7: Proceed normally with available content

## Reference Examples

The [LLM-First Specification](https://github.com/gim-home/llm-first-specs) repo contains case studies that demonstrate the methodology principles applied in practice:
- [Case Study 1: SovereignAgent](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_1_SovereignAgent.md) — Specs as queryable knowledge (demonstrates stable ID reuse)
- [Case Study 2: Multi-Team](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_2_MultiTeam.md) — Multi-team coordination (demonstrates incremental updates)

These are loaded into context at runtime via Phase 0.

---

## Appendix

### Delta Schema {#delta-schema}

#### Change Delta Format

The change delta is the core output of the update skill. It is presented to the user for review before any files are modified.

##### Delta Structure

```markdown
## Change Delta — [Source Title] ([Date])

**Source:** SRC-XXX — [title], [type], [date]
**Project:** [project directory path]
**Existing counts:** [X] entities, [Y] activities, [Z] decisions, [W] sources

### Decisions
| ID | Change Type | Current State | Proposed State | Evidence |
|----|-------------|---------------|----------------|----------|

### Activities
| ID | Change Type | Current State | Proposed State | Evidence |
|----|-------------|---------------|----------------|----------|

### Consistency Items
| ID | Change Type | Current State | Proposed State | Evidence |
|----|-------------|---------------|----------------|----------|

### New Entries
| File | ID | Type | Description | Evidence |
|------|----|------|-------------|----------|

### Entities (if changed)
| ID | Change Type | Detail | Evidence |
|----|-------------|--------|----------|

### No Change (Confirmed)
| ID | What was confirmed |
|----|-------------------|
```

##### Change Types

| Label | Meaning | When to Use |
|-------|---------|-------------|
| ✅ Confirmed | Existing entry validated by new source, no modification needed | Entity mentioned, decision referenced without change |
| ⚠️ Changed | Existing entry needs modification | Status change, cadence change, scope change |
| 🆕 New | Entry does not exist in project, needs to be created | New action item, new decision, new entity |
| ❌ Superseded | Existing entry replaced by new decision | Decision reversed, approach abandoned |
| 🔄 Progressing | Consistency item partially addressed | Gap has action plan but isn't fully resolved |
| ✔️ Resolved | Consistency item fully addressed | Ambiguity defined, gap filled, conflict resolved |

#### Update Guarantees

These invariants MUST be enforced during Phase 6 (APPLY):

##### ID Continuity
- Determine high-water mark for each ID scheme before any changes
- New IDs = high-water mark + 1, incrementing sequentially
- Never reuse a previously assigned ID
- Never skip an ID in the sequence

##### Entity Matching
- Before creating a new ENT-*, search existing entities by:
  - Exact name match
  - First name / last name partial match
  - Known aliases (if documented in existing entry)
- If match found → reuse existing ID
- If no match → assign next ENT-* ID

##### Format Preservation
- New entries MUST follow the exact structural pattern of existing entries in the same file
- Copy the table layout (Field/Value pairs) from an existing entry as template
- Maintain consistent heading levels, anchor format, separator lines

##### Source Attribution
- Every modified or new entry MUST reference the new SRC-* in its Source field
- For updated entries: append new source to existing Source field (don't replace)
- Format: `[SRC-XXX](SOURCES.md#src-xxx)`

##### Cross-File Links
- Every new cross-file reference uses full-path format: `[ID](FILE.md#anchor)`
- No bare-anchor references to other files (e.g., never `[ACT-023](#act-023)` when ACTIVITIES.md is a different file)
- Intra-file references may use bare anchors

##### Update Notation
When modifying an existing entry, add a brief update note:
```markdown
| **Updated** | 2026-03-24 via [SRC-010](SOURCES.md#src-010) — cadence changed from weekly to bi-weekly |
```

### Acceptance Criteria {#acceptance-criteria}

#### Must-Pass Criteria

| # | Criterion | How to Verify |
|---|-----------|---------------|
| AC-1 | Reads all existing project files and builds complete index before any changes | Phase 1 output shows entity/activity/decision/source counts and ID high-water marks |
| AC-2 | Matches new source mentions to existing entities by name/alias | People, teams, systems mentioned in new source are linked to existing ENT-* IDs, not duplicated |
| AC-3 | Assigns next-in-sequence IDs for genuinely new entries | New ACT-* ID = previous high-water mark + 1; no gaps, no reuse |
| AC-4 | Produces change delta with supporting quotes before modifying any files | Phase 5 delta includes evidence column with source quotes for every proposed change |
| AC-5 | User scoping gate is respected — skill pauses for approval at Phase 4 | User can reject changes as out-of-scope (e.g., personal goals) and they are excluded from delta |
| AC-6 | Updated files maintain structural integrity | Phase 7 validates: all cross-file links resolve, all IDs have anchors, no bare-anchor cross-file refs |
| AC-7 | New SRC-* entry is created and referenced by at least one changed entry | SOURCES.md updated; every change in delta cites the new SRC-* |
| AC-8 | Existing entries are updated in-place, not duplicated | DEC-003 confirmed = DEC-003 updated (not DEC-003 + DEC-008 with same content) |
| AC-9 | Status changes include both old and new status in the delta | Delta shows "Not Started → In Progress" not just "In Progress" |
| AC-10 | Graceful degradation without WorkIQ | When WorkIQ unavailable: Phase 2 accepts paste, Phases 3-7 proceed normally |

#### Test Scenarios

##### Scenario 1: Meeting ingestion with mixed relevance
- **Input:** Existing project + meeting transcript that is partially about the project, partially off-topic
- **Expected:** Phase 4 presents all proposed changes; user rejects off-topic items; only approved changes appear in final delta and are applied
- **Validates:** AC-4, AC-5

##### Scenario 2: Entity matching (no duplicates)
- **Input:** Existing project with ENT-P002 (Daysha Carter) + new source mentioning "Daysha" by first name
- **Expected:** "Daysha" maps to existing ENT-P002, not a new ENT-P009
- **Validates:** AC-2, AC-8

##### Scenario 3: ID continuity
- **Input:** Project with ACT-001 through ACT-022 + new source with 2 new action items
- **Expected:** New activities assigned ACT-023 and ACT-024 (not ACT-001, not ACT-100)
- **Validates:** AC-3

##### Scenario 4: Decision update vs. new decision
- **Input:** Project with DEC-005 ("Weekly sync") + new source changing cadence to bi-weekly
- **Expected:** DEC-005 is updated (not a new DEC-008 created for the cadence change); delta shows DEC-005 with "Changed" label
- **Validates:** AC-8, AC-9

##### Scenario 5: Consistency item resolution
- **Input:** Project with GAP-001 ("No audit relationship") + new source where audit meeting is being scheduled
- **Expected:** GAP-001 status updated from Open to Progressing with source attribution; delta includes supporting quote
- **Validates:** AC-4, AC-7

##### Scenario 6: Cross-file link integrity after update
- **Input:** Any valid update that adds new ACT-* entries
- **Expected:** New ACT-* entries have proper anchors; RELATIONSHIPS.md updated if needed; all links resolve; Phase 7 passes
- **Validates:** AC-6

##### Scenario 7: Graceful degradation
- **Input:** Project path + manual paste of meeting notes (no WorkIQ)
- **Expected:** Phase 2 accepts paste; skill produces valid delta and applies changes without WorkIQ
- **Validates:** AC-10
