---
name: llm-first-audit
description: >
  Audit any project against the LLM-First Specification methodology.
  Scores principle alignment, identifies failure mode vulnerabilities, and checks structural integrity.
  WHEN: audit project, check methodology compliance, verify LLM-first structure,
  validate scaffold, post-edit verification, methodology drift check, before milestone,
  catch structural drift, works on any project.
---

# /llm-first-audit — LLM-First Methodology Compliance Audit

## Methodology

This skill audits against [LLM-First Specification](https://github.com/gim-home/llm-first-specs).
The methodology repo is the authoritative reference.

## What It Evaluates

Four evaluation dimensions — see the evaluation criteria defined in the appendix below (see [Evaluation Criteria](#evaluation-criteria)):
- **A. Core Principles Compliance** — 7 principles scored 1-5 with evidence
- **B. Failure Mode Vulnerability** — 10 failure modes rated PROTECTED / PARTIALLY PROTECTED / VULNERABLE
- **C. Structural Integrity** — Cross-file links, orphaned entities, required fields
- **D. Case Study Pattern Alignment** — 5 case study patterns from the methodology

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
- These files become the loaded reference for all subsequent pipeline phases (especially Phase 3: PRINCIPLE ALIGNMENT and Phase 4: FAILURE MODE ASSESSMENT)
**Output:** Methodology context loaded
**Gate:** None — proceeds automatically to Phase 1 (or stops if access check fails)

### Phase 1: SCAN
- Read all markdown files in the target directory
- Build an inventory of: files, IDs, anchors, cross-file links, entity types
- Identify the ID schemes in use

### Phase 2: STRUCTURAL CHECK
- Validate all cross-file links resolve
- Find bare-anchor cross-file references
- Find orphaned entities and dangling references
- Check anchor format consistency
- Check required fields on activities, decisions, entities

### Phase 3: PRINCIPLE ALIGNMENT
- Score each of the 7 principles (1-5) with evidence
- For each score < 5, identify specific gaps

### Phase 4: FAILURE MODE ASSESSMENT
- Evaluate each of the 10 failure modes
- Rate: PROTECTED / PARTIALLY PROTECTED / VULNERABLE
- For VULNERABLE items, provide specific remediation

### Phase 5: REPORT
Generate `AUDIT_REPORT.md` following the formatting conventions from [`/llm-first-reporting`](../llm-first-reporting/SKILL.md):
- Write in natural prose, not raw data tables
- Use bracket tags `[ACT-023]` sparingly for traceable items
- No inline markdown links in the report body
1. **Alignment Scorecard** — Table with scores and evidence
2. **Failure Mode Assessment** — 10 items with ratings and explanations
3. **Structural Issues** — Specific broken links, missing anchors, inconsistencies
4. **Improvement Opportunities** — Ranked by impact (High/Medium/Low) with examples
5. **What the Project Does Well** — Novel patterns, strong implementations
6. **Recommended Changes** — Actionable next steps

## Inputs

| Input | Required | Description |
|-------|----------|-------------|
| Target directory | Yes | Path to the project to audit |
| Methodology reference | No | Path or URL to LLM-First Specs repo (defaults to `https://github.com/gim-home/llm-first-specs`) |

## Outputs

| File | Content |
|------|---------|
| `AUDIT_REPORT.md` | Full methodology compliance audit (placed in target directory) |

## Non-Goals

- Does NOT modify project files — read-only audit
- Does NOT auto-fix issues — reports them for human decision
- Does NOT replace human judgment — provides structured analysis
- Does NOT audit content quality — only structural/methodology compliance

## Relationship to Other Skills

| Concern | `/llm-first-init` (built-in Phase 6) | `/llm-first-audit` | `/llm-first-reporting` |
|---------|--------------------------------------|---------------------|------------------------|
| Scope | Structural validation only | Full methodology audit | Human-readable projections |
| When | Automatically at scaffold creation | On-demand, anytime | On-demand, after init or audit |
| Checks | Links resolve, anchors exist, required fields present | Principle alignment, failure modes, case study patterns | N/A — generates reports, not checks |
| Output | Pass/fail with fix list | Comprehensive AUDIT_REPORT.md | Prose-first reports (status brief, exec summary, etc.) |
| Re-runnable | Only during creation | Yes — run after any edit | Yes — regenerate anytime |

> **Tip:** Use `/llm-first-reporting` with report type "audit summary" to produce a human-friendly version of the AUDIT_REPORT.md generated by this skill.

## Reference Examples

The [LLM-First Specification](https://github.com/gim-home/llm-first-specs) repo contains case studies that exemplify good methodology compliance — use them as reference when scoring:
- [Case Study 1: SovereignAgent](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_1_SovereignAgent.md) — Specs as queryable knowledge
- [Case Study 2: MultiTeam](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_2_MultiTeam.md) — Multi-team coordination
- [Case Study 4: Methodology Capture](https://github.com/gim-home/llm-first-specs/blob/main/CASE_STUDY_4_Methodology.md) — Methodology capture with exit criteria

These are loaded into context at runtime via Phase 0.

---

## Appendix

### Evaluation Criteria {#evaluation-criteria}

#### A. Core Principles Compliance (scored 1-5)

1. **Stable Identifiers** — Does every important concept have a stable ID? Consistent format? No fragile references (row numbers, section numbers)?
2. **Explicit Relationships** — Are ALL relationships navigable markdown links? No prose descriptions masquerading as relationships? Full-path cross-file format?
3. **Consistent Structure** — Predictable patterns? Consistent header hierarchy? Parseable by an LLM?
4. **Projection Pattern** — Can audience-specific views be generated? Does at least one projection exist?
5. **Markdown as Database** — IDs as primary keys? Links as foreign keys? Schema documented?
6. **Verification Loop** — Is verification repeatable? Are there prompts/checklists for re-running checks?
7. **Definitions as First-Class** — Every important term defined? Ambiguities surfaced? Source attribution?

#### B. Failure Mode Vulnerability (10 checks)

For each of the 10 failure modes from the [whitepaper](https://github.com/gim-home/llm-first-specs/blob/main/WHITEPAPER_LLM_Driven_Specification.md#lessons-learned):
- **PROTECTED** — The project actively prevents this failure mode
- **PARTIALLY PROTECTED** — Some protection but gaps exist
- **VULNERABLE** — The project is susceptible to this failure mode

Failure modes checked:
1. Missing or Unstable Identifiers
2. Implicit Relationships
3. Overloaded Definitions
4. Inconsistent Formatting or Structure
5. Mixing Authoritative Truth with Draft Brainstorming
6. Unstructured Word or Loop Documents in Authoring Path
7. Missing Projections for Complex Data
8. No Verification Loop
9. Shallow Definitions or Partial Schemas
10. Attempting Multi-step Reasoning Without Structure

#### C. Structural Integrity

- All cross-file links resolve to existing anchors
- No bare-anchor cross-file references
- No orphaned entities (defined but never referenced)
- No dangling references (referenced but never defined)
- Consistent anchor format (`{#id}` pattern)
- Every activity has: owner, status, evidence field
- Every decision has: date, source, participants

#### D. Case Study Pattern Alignment

- Specs as Queryable Knowledge (CS1)
- Markdown as Database / POR pattern (CS2)
- Multi-Audience Views (CS3)
- Methodology Capture with exit criteria (CS4)
- SQL/structured data in context (CS5)

### Acceptance Criteria {#acceptance-criteria}

#### Must-Pass Criteria

| # | Criterion | How to Verify |
|---|-----------|---------------|
| AC-1 | Produces `AUDIT_REPORT.md` in the target directory | File exists after skill completes |
| AC-2 | Report contains an Alignment Scorecard with all 7 principles scored 1-5 | Check report has 7 rows, each with numeric score and evidence text |
| AC-3 | Report contains Failure Mode Assessment with all 10 modes rated | Check report has 10 items each rated PROTECTED, PARTIALLY PROTECTED, or VULNERABLE |
| AC-4 | Report contains Structural Issues section with specific findings | Section present; if no issues found, explicitly states "No structural issues found" |
| AC-5 | Report contains Improvement Opportunities ranked by impact | Each opportunity tagged High/Medium/Low |
| AC-6 | Skill is read-only — no project files modified or created (except AUDIT_REPORT.md) | Compare file checksums before/after audit |
| AC-7 | Works on projects NOT created by `/llm-first-init` | Run against a plain markdown project with no LLM-First structure |
| AC-8 | Uses evaluation criteria defined in appendix during execution | Criteria from all 4 dimensions (A–D) reflected in report |

#### Test Scenarios

##### Scenario 1: Audit an llm-first-init scaffold
- **Input:** Any project directory scaffolded by `/llm-first-init` (10 markdown files with stable IDs, cross-file links, and structural guarantees)
- **Expected:** High scores (4-5) on most principles, most failure modes PROTECTED, few structural issues
- **Validates:** AC-1, AC-2, AC-3, AC-4, AC-5

##### Scenario 2: Audit a plain markdown project
- **Input:** A directory with 3 markdown files, no stable IDs, no cross-file links
- **Expected:** Low scores (1-2) on principles, most failure modes VULNERABLE, many improvement opportunities
- **Validates:** AC-7, AC-2, AC-3, AC-5

##### Scenario 3: Audit a project with broken links
- **Input:** A scaffold where some cross-file links point to non-existent anchors
- **Expected:** Structural Issues section lists each broken link with file and line
- **Validates:** AC-4, AC-8

##### Scenario 4: Read-only guarantee
- **Input:** Any project directory
- **Expected:** Only `AUDIT_REPORT.md` is created; all other files unchanged
- **Validates:** AC-6
