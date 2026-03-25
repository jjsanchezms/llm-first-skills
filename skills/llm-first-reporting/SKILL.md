---
name: llm-first-reporting
description: >
  Generate human-readable reports from LLM-First projects.
  Produces prose-first documents with minimal bracket references for agent traceability.
  WHEN: status report, executive summary, team briefing, progress update, project summary,
  human-readable view, audience-specific projection, reformat audit report,
  generate status brief, create executive summary.
---

# /llm-first-reporting — Human-Readable Report Generation

## Purpose

LLM-First structured files are optimized for agent comprehension: inline IDs, full-path cross-file links, anchors on every entity. Humans need readable prose. This skill bridges the gap — it reads structured project files and generates reports that prioritize human readability while preserving lightweight traceability for the agent round-trip.

## Formatting Convention

See the formatting conventions defined in the appendix below (see [Formatting Conventions](#formatting-conventions)). The key principles:

- **Prose first** — write for human readers; natural language, not database dumps
- **Bracket tags sparingly** — use `[ACT-023]` only where a human might comment or want to trace back
- **No inline links** — never `[ACT-023](ACTIVITIES.md#ACT-023)` in the report body
- **Tags are for the agent** — when the report is fed back, the agent resolves bracket tags to structured entries

### Round-Trip Flow

```
Structured files ──→ /llm-first-reporting ──→ Human-readable report
                                                      │
                                                      ▼
                                              Human reads & annotates
                                                      │
                                                      ▼
                                              Feed back to agent
                                                      │
                                                      ▼
                                        Agent resolves [ACT-023] → ACTIVITIES.md#ACT-023
                                        Agent updates structured files
```

## Report Types

| Type | Description | Typical Audience |
|------|-------------|-----------------|
| **Status Brief** | Project status snapshot — what's on track, what's blocked, what needs attention | Leadership, stakeholders |
| **Executive Summary** | High-level project overview — goals, scope, key findings, recommendations | Executives, sponsors |
| **Team Briefing** | Focused view for a specific team or workstream — their activities, blockers, dependencies | Team leads, ICs |
| **Progress Report** | What changed since a reference point — completed items, new blockers, emerging risks | Project managers, stakeholders |
| **Audit Summary** | Human-readable reformatting of an AUDIT_REPORT.md — scores, findings, actions needed | Anyone reviewing audit results |

## Pipeline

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
- See the formatting conventions defined in the appendix below (see [Formatting Conventions](#formatting-conventions))
**Output:** Methodology context loaded, formatting conventions loaded
**Gate:** None — proceeds to Phase 1 (or stops if access check fails)

### Phase 1: READ PROJECT
**Trigger:** Phase 0 complete
**Actions:**
- Read all markdown files in the target project directory
- Build an inventory of: entities (ENT-*), activities (ACT-*), decisions (DEC-*), definitions (DEF-*), sources (SRC-*), consistency items (CON-*, AMB-*, GAP-*)
- Identify project status: which activities are complete, in progress, blocked
- If AUDIT_REPORT.md exists and report type is "Audit Summary", read and parse it
**Output:** Project context loaded
**Gate:** None — proceeds to Phase 2

### Phase 2: AUDIENCE & TYPE
**Trigger:** Phase 1 complete
**Actions:**
- Ask user: What type of report? (status brief, executive summary, team briefing, progress report, audit summary)
- Ask user: Who is the audience? (e.g., "VP of Engineering", "ServiceTree migration team", "external auditors")
- Ask user: Any specific focus? Offer these predefined options plus a freeform option:
  1. **Full overview** — Cover everything: status, risks, blockers, decisions, next steps
  2. **V-Team brief** — Simple and scannable: current status, action items, risks. Designed for the internal team working on the project day-to-day
  3. **Deadline readiness** — Frame around milestone countdown: what must happen by when
  4. **Blocked & at-risk items** — Emphasize stalled work, blockers, disputed activities, and critical not-started items
  5. Type something (freeform — e.g., "highlight decisions from last week")
- If "progress report", ask: What is the reference point? (e.g., "since last week", "since the last STATUS_BRIEF.md")
**Output:** Report parameters captured
**Gate:** None — proceeds to Phase 3

### Phase 3: GENERATE
**Trigger:** Phase 2 complete
**Actions:**
- Generate the report following formatting conventions:
  - Write in natural prose, structured with clear headers
  - Use bracket tags `[ACT-023]` sparingly — only on items a reader might want to comment on or trace
  - Place bracket tags at the **end** of the item title, styled as footnote-like markers (small, superscript feel) — not inline within prose
  - Never use full markdown links in the body
  - Tailor language and detail level to the stated audience
  - Prioritize: what matters to this audience → what's changed → what needs action
- For each report type, follow the structure defined in the appendix (see [Formatting Conventions](#formatting-conventions))
- **V-Team brief enforcement:** When focus is "V-Team brief", the report **must** use exactly this template:
  ```
  ## Status
  One paragraph: total counts, overall trajectory, biggest change since last check-in.

  ## Action Items
  Bulleted list by owner. One line per item. Bracket tag at end of item title.

  ## Risks
  Bulleted list. Each risk tagged with severity (Critical/High/Medium). Bracket tag at end.
  ```
  No additional sections. Target half a page. No background context — the v-team already has it.
- **Blocking chains:** When RELATIONSHIPS.md shows blocking dependencies between activities, surface them inline (e.g., "Schedule audit intro meeting — blocks closure criteria definition ᴬᶜᵀ⁻⁰¹⁶ ᴬᶜᵀ⁻⁰¹⁸"). This helps the audience prioritize.
**Output:** Draft report
**Gate:** Present draft to user → user reviews

### Phase 3.5: RECONCILIATION
**Trigger:** Phase 3 complete (before presenting to user)
**Actions:**
- Cross-check the draft report against source files:
  - Every activity with status "At Risk" or "Not Started — Critical" in ACTIVITIES.md **must** appear in the report
  - Every consistency item (CON-\*, AMB-\*, GAP-\*) with severity "Critical" or "High" **must** be either mentioned in the report or explicitly listed in an "Out of Scope" note with justification
  - If CONSISTENCY_REPORT.md or SOURCES.md flag incomplete/unretrievable data (e.g., GAP-005), the report **must** include a data quality disclosure
- If the check finds missing items, add them to the draft before presenting
**Output:** Reconciled draft report
**Gate:** None — proceeds to Phase 4

### Phase 4: REVIEW
**Trigger:** Phase 3 complete
**Actions:**
- Present the generated report to the user
- Accept feedback and iterate:
  - "Too detailed" → condense
  - "Missing X" → add coverage
  - "Wrong tone" → adjust for audience
  - "Add more/fewer bracket tags" → adjust traceability density
- When user approves, write the final report to the project directory
**Output:** Final report file written
**Gate:** User confirms → done

## Inputs

| Input | Required | Description |
|-------|----------|-------------|
| Target directory | Yes | Path to the LLM-First project |
| Report type | Prompted | One of: status brief, executive summary, team briefing, progress report, audit summary |
| Audience | Prompted | Description of who will read the report |
| Focus areas | No | Specific topics, entities, or activities to emphasize |
| Reference point | If progress report | When to measure progress from |

## Outputs

| Report Type | Output File | Placement |
|-------------|-------------|-----------|
| Status Brief | `STATUS_BRIEF.md` | Project directory |
| Executive Summary | `EXECUTIVE_SUMMARY.md` | Project directory |
| Team Briefing | `TEAM_BRIEFING_<team>.md` | Project directory |
| Progress Report | `PROGRESS_REPORT.md` | Project directory |
| Audit Summary | `AUDIT_SUMMARY.md` | Project directory |

## Non-Goals

- Does NOT modify structured project files — read-only on project data
- Does NOT create or update entities, activities, or decisions
- Does NOT replace `/llm-first-audit` — that skill performs the analysis; this skill can reformat its output
- Does NOT generate LLM-optimized files — that's `/llm-first-init`'s job

## Relationship to Other Skills

| Concern | `/llm-first-init` | `/llm-first-audit` | `/llm-first-reporting` |
|---------|-------------------|---------------------|------------------------|
| Purpose | Create structured project scaffold | Audit methodology compliance | Generate human-readable reports |
| Output format | LLM-optimized (IDs, links, anchors) | LLM-optimized with formatting conventions | Human-optimized (prose, bracket tags) |
| Audience | Agents, LLMs | Agents, methodology reviewers | Humans — executives, teams, stakeholders |
| Modifies project | Yes — creates all files | No — read-only + AUDIT_REPORT.md | No — read-only + report file |

## Reference Examples

The [LLM-First Specification](https://github.com/gim-home/llm-first-specs) repo contains case studies that demonstrate the Projection Pattern (Principle 4) — the foundation for this skill:
- [Case Study 3: Documentation at Scale](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_3_Documentation.md) — Multi-audience views from structured source
- [Case Study 4: Methodology Capture](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_4_Methodology.md) — Audience-specific projections

These are loaded into context at runtime via Phase 0.

---

## Appendix

### Formatting Conventions {#formatting-conventions}

#### Core Principle

**Write for humans. Tag for agents.**

Reports generated by `/llm-first-reporting` prioritize readability. The structured project files (ENTITIES.md, ACTIVITIES.md, etc.) are the LLM-optimized source of truth. Reports are projections — they distill that truth into prose that humans can read, share, and annotate.

#### Rules

##### 1. Prose First

Write in natural language. Use complete sentences and paragraphs. Do not reproduce data tables or entity lists from the structured files — summarize, synthesize, and narrate.

**Bad:**
```
| ACT-023 | Migrate Service Tree data | @deanw | In Progress | Due: 2026-04-01 |
| ACT-024 | Validate mapping rules | @juans | Blocked | Waiting on ACT-023 |
```

**Good:**
```
The Service Tree data migration [ACT-023] is in progress with Dean leading the effort,
targeting an April 1 completion. Mapping rule validation [ACT-024] is blocked until
the migration completes.
```

##### 2. Bracket Tags — Sparse, Not Exhaustive

Use `[ACT-023]` bracket tags only when:
- The item is **actionable** — someone reading might want to comment on or follow up
- The item is **specific** — a particular decision, activity, or entity being discussed
- The item is **traceable** — feeding back to the agent with context would be useful

Do NOT tag:
- Every entity mentioned in passing
- Definitions that are obvious from context
- Items listed only for background

**Placement:** Place bracket tags at the **end** of the item title or statement, not inline within prose. They should read like footnote markers — small, unobtrusive, there for traceability but not interrupting the narrative flow.

**Too many tags:**
```
The ServiceTree [ENT-001] migration [ACT-023] was decided [DEC-007] by the
governance team [ENT-012] following the March review [SRC-003].
```

**Right density:**
```
The ServiceTree migration [ACT-023] was decided by the governance team following
the March review. Dean is leading the effort with an April 1 target.
```

##### 3. No Inline Markdown Links

Never use `[ACT-023](ACTIVITIES.md#ACT-023)` in report body. Bracket tags are plain text — they are lightweight markers, not navigable links. The agent knows how to resolve `[ACT-023]` without the full path.

##### 4. Headers and Structure

Use clear, descriptive headers that communicate content — not file-internal terminology.

**Bad:** `## ACT-* Status Summary`
**Good:** `## What's In Progress`

Prefer narrative structure:
- **Status Brief:** Summary → What's Working → What's Blocked → What Needs Attention → Next Steps
- **Status Brief (V-Team brief focus):** Exactly **3 sections**: Status → Action Items → Risks. Keep it short and scannable — one or two sentences per item, bulleted lists preferred. Target half a page. No background context (the v-team already has it). Name owners on action items. Flag risks with severity (Critical/High/Medium). No additional sections beyond these three.
- **Executive Summary:** Context → Key Findings → Recommendations → Timeline
- **Team Briefing:** Your Focus → Dependencies → Blockers → Decisions Needed
- **Progress Report:** Since Last Report → Completed → In Progress → New Blockers → Upcoming
- **Audit Summary:** Overall Score → Strengths → Vulnerabilities → Top Recommendations

##### 4b. Blocking Chains

When RELATIONSHIPS.md defines blocking dependencies between activities, surface them inline rather than listing items as independent. This helps readers prioritize correctly.

**Without blocking context:**
```
- Schedule audit intro meeting [ACT-016]
- Define acceptance criteria for audit closure [ACT-018]
```

**With blocking context:**
```
- Schedule audit intro meeting — blocks closure criteria definition [ACT-016] [ACT-018]
```

##### 4c. Data Quality Disclosure

When source files indicate incomplete, unretrievable, or partially indexed data (e.g., a GAP-\* item noting retrieval failures, or a CON-\* item noting unindexed rationale), the report **must** include a brief disclosure. Place it at the end of the report:

```
---
⚠️ **Data limitations:** Source content for [SRC-004], [SRC-005], [SRC-006] was not
fully retrievable; summaries were used. Two disputed MAP items (CON-003) have not
been identified in the structured files.
```

This ensures readers know where the report's confidence is lower.

##### 5. Audience-Appropriate Language

Adjust language, detail level, and emphasis based on the stated audience:
- **Executives** — outcome-focused, no jargon, 1-page target
- **Team leads** — actionable detail, dependencies highlighted, owners named
- **External auditors** — formal, evidence-cited, methodology references
- **Project managers** — status-focused, timeline-aware, risk-highlighted

##### 6. Round-Trip Intent

When writing, imagine the reader will:
1. Read the report
2. Scribble notes next to specific items (e.g., "push this to next sprint", "need to discuss with Dean")
3. Hand the annotated report back to an agent

The bracket tags are anchors for that hand-off. Place them where a reader is most likely to react.

#### Tag Resolution Reference

When a report is fed back to an agent, the agent resolves bracket tags using this mapping:

| Tag Pattern | Source File | Example |
|-------------|------------|---------|
| `[ACT-*]` | `ACTIVITIES.md` | `[ACT-023]` → Activity entry with owner, status, evidence |
| `[DEC-*]` | `DECISIONS.md` | `[DEC-007]` → Decision with rationale, participants, date |
| `[ENT-*]` | `ENTITIES.md` | `[ENT-001]` → Entity with role, relationships |
| `[DEF-*]` | `GLOSSARY.md` | `[DEF-012]` → Canonical definition |
| `[SRC-*]` | `SOURCES.md` | `[SRC-003]` → Source with retrieval metadata |
| `[CON-*]` | `CONSISTENCY_REPORT.md` | `[CON-001]` → Conflict with affected sources |
| `[AMB-*]` | `CONSISTENCY_REPORT.md` | `[AMB-002]` → Ambiguity with resolution status |
| `[GAP-*]` | `CONSISTENCY_REPORT.md` | `[GAP-003]` → Gap with suggested resolution |

### Acceptance Criteria {#acceptance-criteria}

#### Must-Pass Criteria

| # | Criterion | How to Verify |
|---|-----------|---------------|
| AC-1 | Produces a single report file in the project directory | Output file exists with correct name for report type |
| AC-2 | Report is written in natural prose, not data tables | Read the output — it should read like a document, not a spreadsheet |
| AC-3 | Bracket tags are sparse — only on actionable/traceable items | Count bracket tags; should be significantly fewer than total entities in project |
| AC-4 | No inline markdown links in report body | Grep for `](` patterns — should find none in body sections |
| AC-5 | Report is tailored to stated audience | Language, detail level, and emphasis match the audience description |
| AC-6 | Bracket tags resolve to valid IDs in the structured project files | Every `[ACT-*]`, `[DEC-*]`, etc. in the report maps to an entry in the corresponding file |
| AC-7 | Skill is read-only — no project files modified (except the report) | Compare file checksums before/after report generation |
| AC-8 | Follows formatting conventions defined in appendix during execution | Output follows all formatting convention rules |
| AC-9 | Phase 0 access gate blocks execution if methodology repo inaccessible | When gim-home/llm-first-specs is unreachable, skill stops with auth instructions |

#### Test Scenarios

##### Scenario 1: Status brief from an init scaffold
- **Input:** A project directory with 9 scaffold files, report type "status brief", audience "VP of Engineering"
- **Expected:** STATUS_BRIEF.md produced; prose-first format; bracket tags only on key blocked items and decisions; no more than 1 page of content
- **Validates:** AC-1, AC-2, AC-3, AC-4, AC-5

##### Scenario 1b: V-Team brief from an init scaffold
- **Input:** A project directory with scaffold files, report type "status brief", focus "V-Team brief", audience "v-team"
- **Expected:** STATUS_BRIEF.md produced; three sections (Status, Action Items, Risks); half-page or less; bulleted items with owners; no background context; risks tagged with severity
- **Validates:** AC-1, AC-2, AC-3, AC-5

##### Scenario 2: Audit summary from audit output
- **Input:** A project directory containing AUDIT_REPORT.md from `/llm-first-audit`, report type "audit summary", audience "project team"
- **Expected:** AUDIT_SUMMARY.md produced; narrative explaining scores and findings; bracket tags on specific improvement items; actionable next steps
- **Validates:** AC-1, AC-2, AC-5, AC-8

##### Scenario 3: Bracket tag traceability
- **Input:** Any valid project directory, any report type
- **Expected:** Every bracket tag `[ACT-*]`, `[DEC-*]`, etc. in the report corresponds to a valid entry in the structured files
- **Validates:** AC-6, AC-3

##### Scenario 4: Read-only guarantee
- **Input:** Any project directory
- **Expected:** Only the report file is created; all other files unchanged
- **Validates:** AC-7

##### Scenario 5: Round-trip — annotated report fed back
- **Input:** A report previously generated by this skill, with human annotations next to bracket tags
- **Expected:** An agent can identify the bracket tags, resolve them to structured file entries, and process the annotations
- **Validates:** AC-6 (indirectly — verifies tags are well-formed for round-trip)

#### Additional Criteria

| # | Criterion | How to Verify |
|---|-----------|---------------|
| AC-10 | V-Team briefs have exactly 3 sections (Status, Action Items, Risks) and are ≤ half a page | Count H2 headers — must be exactly 3 with the specified names; total content ≤ ~250 words |
| AC-11 | All Critical/High consistency items are either mentioned or listed as out-of-scope | Cross-check every CON-\*/AMB-\*/GAP-\* with severity Critical or High against report content |
| AC-12 | Data quality limitations from source files are disclosed in the report | If any GAP-\* or source entry flags incomplete/unretrievable data, report must contain a disclosure section |

##### Scenario 6: V-Team brief format enforcement
- **Input:** A project directory with scaffold files, report type "status brief", focus "V-Team brief"
- **Expected:** Report contains exactly 3 H2 sections: Status, Action Items, Risks. No Summary, no Decisions Pending, no Next Check-In. Total length ≤ half a page (~250 words). Risks include severity tags.
- **Validates:** AC-10, AC-5

##### Scenario 7: Critical item reconciliation
- **Input:** A project with "At Risk" activities and Critical/High consistency items
- **Expected:** Every at-risk or critical-not-started activity appears in the report. Every Critical/High CON-\*/AMB-\*/GAP-\* is either mentioned or explicitly noted as out-of-scope with justification.
- **Validates:** AC-11

##### Scenario 8: Data quality disclosure
- **Input:** A project where SOURCES.md or CONSISTENCY_REPORT.md flags unretrievable or incomplete data
- **Expected:** Report includes a data limitations disclosure at the end
- **Validates:** AC-12
