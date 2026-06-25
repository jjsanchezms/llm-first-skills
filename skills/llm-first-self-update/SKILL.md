---
name: llm-first-self-update
description: >
  Evolve the LLM-First plugin skills when the methodology repo changes, new capabilities emerge,
  or usage patterns reveal improvements. Detects drift between methodology and skill definitions,
  proposes changes, and applies approved updates while maintaining cross-skill consistency.
  WHEN: methodology changed, update skills, sync skills with methodology, skill drift,
  self-update, plugin maintenance, new case study added, new principle added,
  skills out of date, refresh skills from methodology.
---

# /llm-first-self-update — LLM-First Plugin Self-Evolution Skill

## Purpose

The LLM-First plugin contains skills (`/llm-first-init`, `/llm-first-update`, `/llm-first-audit`, `/llm-first-reporting`) that implement and reference the [LLM-First Specification](https://github.com/gim-home/llm-first-specs) methodology. When the methodology evolves — new principles, case studies, failure modes, or structural patterns — the skill definitions can drift out of sync.

This skill is a **meta-skill**: it applies the `/llm-first-update` pattern to the plugin's own skill files. It reads the current methodology, compares against what the skills implement, produces a change delta, and applies approved changes.

## What It Detects

Five drift dimensions:

1. **Methodology Drift** — New principles, failure modes, or case studies in the methodology repo not reflected in skill definitions
2. **Cross-Skill Inconsistency** — Shared patterns (Phase 0 loading, formatting conventions, guardrails) that have diverged between skills
3. **Reference Staleness** — Broken or outdated links to methodology files, renamed case studies, deprecated patterns
4. **Mirror Drift** — `commands/<name>.md` files that no longer match their `skills/<name>/SKILL.md` counterpart
5. **Capability Gaps** — New tool capabilities (MCP tools, WorkIQ features, Copilot features) that skills could leverage but don't

## Relationship to Other Skills

| Concern | `/llm-first-update` | `/llm-first-self-update` |
|---------|---------------------|--------------------------|
| Target | User's project files (ENTITIES.md, ACTIVITIES.md, etc.) | Plugin skill files (SKILL.md, commands/) |
| Source of truth | New meetings, documents, data | Methodology repo + usage feedback |
| ID continuity | Maintains ENT-*, ACT-*, DEC-* sequences | N/A — skill files don't use entity IDs |
| Structural integrity | Cross-file links between project files | Cross-references between skills, relative paths |
| Output | Updated project markdown | Updated skill definitions |

## Methodology

This skill implements [LLM-First Specification](https://github.com/gim-home/llm-first-specs) Principle 6 (Verification Loop) — it provides a repeatable mechanism to verify and update the plugin's alignment with the methodology.

**Core Principles Applied:**
1. **Verification Loop** — Repeatable check that skill definitions match methodology
2. **Consistent Structure** — Ensures all skills follow the same structural patterns
3. **Explicit Relationships** — Cross-skill references use correct relative paths
4. **Projection Pattern** — Change delta is a projection for human review

## Pipeline

The skill executes 7 phases sequentially (Phase 0 + 6 pipeline phases), pausing for user confirmation at gates.

### Phase 0: LOAD METHODOLOGY
**Trigger:** Skill invoked
**Actions:**
- Fetch the methodology repo content from [gim-home/llm-first-specs](https://github.com/gim-home/llm-first-specs) using `github-mcp-server-get_file_contents`
- **Access gate:** Attempt to read `README.md` from `owner: gim-home, repo: llm-first-specs`. If this fails (404, auth error), **STOP immediately** and tell the user:
  > ⛔ Cannot access the LLM-First Specification methodology repo (`gim-home/llm-first-specs`).
  > This skill requires the methodology as loaded context. Please authenticate to the `gim-home` GitHub EMU org and retry.
  > Run `gh auth login` and sign in with your `@microsoft.com` EMU account.
- **Fetch and hold in context** the following files (all from `owner: gim-home, repo: llm-first-specs`):
  - `README.md` — Repo index (detect new files, renamed files, removed files)
  - `WHITEPAPER_LLM_Driven_Specification.md` — Core methodology, principles, failure modes
  - `CASE_STUDY_1_SovereignAgent.md` — Example: specs as queryable knowledge
  - `CASE_STUDY_2_MultiTeam.md` — Example: multi-team coordination
  - `CASE_STUDY_3_Documentation.md` — Example: documentation at scale
  - `CASE_STUDY_4_Methodology.md` — Example: methodology capture
  - `CASE_STUDY_5_InContextData.md` — Example: SQL in-context data
  - `references/methodology.md` — Engagement methodology reference
  - `references/structured-data-and-llm-grounding.md` — Research: why structure reduces hallucination
- Also fetch the repo file listing to detect new files not in the current skill references
**Output:** Methodology context loaded + file inventory
**Gate:** None — proceeds automatically (or stops if access check fails)

### Phase 1: SCAN SKILLS
**Trigger:** Phase 0 complete
**Actions:**
- Read ALL skill files in the plugin:
  - `skills/llm-first-init/SKILL.md`
  - `skills/llm-first-update/SKILL.md`
  - `skills/llm-first-audit/SKILL.md`
  - `skills/llm-first-reporting/SKILL.md`
  - `skills/llm-first-planner-sync/SKILL.md`
  - `skills/llm-first-vibehub/SKILL.md`
  - `skills/llm-first-self-update/SKILL.md` (this skill)
  - All corresponding `commands/<name>.md` files
  - `.claude-plugin/plugin.json`
- For each skill, extract:
  - **Methodology references** — Which files from the methodology repo does it reference?
  - **Principles claimed** — Which of the 7 principles does it claim to implement?
  - **Failure modes addressed** — Which of the 10 failure modes does it prevent?
  - **Case studies referenced** — Which case studies are loaded in Phase 0 or cited?
  - **Phase 0 loading list** — Exact file list fetched from methodology repo
  - **Cross-skill references** — Relative links to other skills
  - **Shared patterns** — Access gate text, formatting conventions, structural guarantees
- Present summary: file count, methodology reference counts, shared pattern hashes
**Output:** Skill inventory with extracted metadata
**Gate:** User confirms correct plugin scanned → proceed to Phase 2

### Phase 2: DIFF METHODOLOGY
**Trigger:** Phase 1 complete
**Actions:**
- Compare methodology content (from Phase 0) against skill implementations (from Phase 1):

  **New methodology content not in skills:**
  - New principles added to the whitepaper not reflected in any skill's "Core Principles Applied" section
  - New failure modes not in any skill's "Failure Modes Prevented" section
  - New case studies not in Phase 0 loading lists
  - New reference files not fetched by skills
  - New structural patterns from case studies not reflected in output schemas

  **Deprecated/changed methodology content:**
  - Principles renamed or reworded
  - Failure modes consolidated or split
  - Case studies renamed or removed
  - Reference files moved or restructured

  **Skills referencing outdated content:**
  - Links to methodology files that no longer exist
  - Principles numbered or described differently than current methodology
  - Failure mode numbers or descriptions that don't match

- For each finding, classify severity:
  - 🔴 **Breaking** — Skill references a file that no longer exists, or a principle that was renamed
  - 🟡 **Drift** — Skill is missing new content that would improve its output
  - 🟢 **Enhancement** — Opportunity to leverage new methodology content (not a problem if missing)
**Output:** Methodology drift report
**Gate:** None — proceeds to Phase 3

### Phase 3: CROSS-SKILL CONSISTENCY
**Trigger:** Phase 2 complete
**Actions:**
- Check shared patterns across all skills for divergence:

  **Phase 0 Loading List:**
  - All skills should fetch the same base set of methodology files
  - Identify skills with missing or extra files in their Phase 0

  **Access Gate Text:**
  - All skills should have identical access gate wording
  - Flag any variations

  **Structural Guarantees:**
  - Skills that generate files (init, update) should enforce the same structural invariants
  - Compare structural guarantee sections for drift

  **Formatting Conventions:**
  - Skills that reference formatting conventions should point to the same definitions
  - Check for inconsistent formatting advice

  **Acceptance Criteria Patterns:**
  - Compare test scenario structures across skills
  - Identify inconsistencies in how criteria are expressed

- Check command mirrors:
  - For each `skills/<name>/SKILL.md`, verify `commands/<name>.md` is byte-identical
  - Flag any differences

- Check cross-skill relative paths:
  - Verify all `[text](../other-skill/SKILL.md)` links resolve to existing files
  - Check that the "Relationship to Other Skills" tables are consistent across skills

**Output:** Cross-skill consistency findings
**Gate:** None — proceeds to Phase 4

### Phase 4: PROPOSE CHANGES
**Trigger:** Phase 3 complete
**Actions:**
- Consolidate findings from Phases 2 and 3 into a structured change delta
- Group proposed changes by skill and type:

  ```
  ## Self-Update Delta

  ### Methodology Drift
  | Skill | Finding | Severity | Proposed Change |
  |-------|---------|----------|-----------------|

  ### Cross-Skill Consistency
  | Pattern | Skills Affected | Current State | Proposed Fix |
  |---------|-----------------|---------------|--------------|

  ### Mirror Sync
  | Skill | Difference Summary |
  |-------|--------------------|

  ### Reference Updates
  | Skill | Old Reference | New Reference | Reason |
  |-------|---------------|---------------|--------|
  ```

- Present delta to user with explanations
- User approves, rejects, or modifies each change:
  - ✅ Approve — include in apply phase
  - ❌ Reject — exclude (e.g., "we intentionally diverge here")
  - ✏️ Modify — adjust the proposed change
**Output:** User-approved change set
**Gate:** User confirms final set → proceed to Phase 5

### Phase 5: APPLY
**Trigger:** Phase 4 complete (user confirmed)
**Actions:**
- Apply approved changes to plugin files:

  **SKILL.md updates:**
  - Update Phase 0 file lists to include new methodology files
  - Update "Core Principles Applied" sections with new/renamed principles
  - Update "Failure Modes Prevented" sections with new/renamed failure modes
  - Update case study references (names, links, descriptions)
  - Fix broken relative links between skills
  - Update "Relationship to Other Skills" tables for consistency
  - Update acceptance criteria if methodology introduces new verifiable requirements

  **Command mirror sync:**
  - For each modified `skills/<name>/SKILL.md`, overwrite `commands/<name>.md` with identical content

  **plugin.json updates (if needed):**
  - Update description if new skill added or fundamental purpose changed

  **Format rules:**
  - Preserve the existing document structure (frontmatter, sections, appendix)
  - Only modify specific content within existing structural positions
  - Never reorder phases, rename skills, or remove acceptance criteria without explicit approval

**Output:** Updated plugin files
**Gate:** Proceeds to Phase 6

### Phase 6: VERIFY
**Trigger:** Phase 5 complete
**Actions (automatic):**
- Validate all changes:
  - All relative links between skills resolve (`../other-skill/SKILL.md` paths exist)
  - All `commands/<name>.md` files are byte-identical to their `skills/<name>/SKILL.md` counterparts
  - All skills reference the same methodology file set in Phase 0 (unless intentionally different)
  - No broken markdown links in any skill file
  - Frontmatter YAML is valid in all skill files
  - plugin.json is valid JSON
- Report validation results
**Output:** Validation summary (pass/fail with details)
**Gate:** If issues found, fix automatically or report to user

## Inputs

| Input Type | How Provided | Description |
|-----------|-------------|-------------|
| Plugin directory | Auto-detected or user specifies | Path to the LLM-First plugin root |
| Methodology repo | Default: `gim-home/llm-first-specs` | GitHub repo with authoritative methodology |
| Change context | Optional | Specific changelog, commit messages, or description of what changed in methodology |
| Focus area | Optional | "methodology only", "consistency only", "mirrors only", or "all" (default) |

## Outputs

| Output | Description |
|--------|-------------|
| Updated SKILL.md files | Modified in-place with approved changes |
| Updated commands/ files | Kept in sync with skills/ |
| Console summary | What was changed, what was skipped |
| SELF_UPDATE_LOG.md (optional) | Detailed changelog, produced if user requests it |

## Non-Goals

- Does NOT modify user project files — only plugin skill definitions
- Does NOT create new skills — only updates existing ones (creating skills is a manual authoring task)
- Does NOT auto-apply without approval — delta review is mandatory
- Does NOT change phase numbers or pipeline structure without explicit confirmation
- Does NOT remove acceptance criteria — only adds or updates
- Does NOT duplicate the methodology — references it
- Does NOT modify the methodology repo — read-only consumer

## Guardrails

- **Approval gate:** No file modifications before delta approval (Phase 4)
- **Structural preservation:** Never removes phases, acceptance criteria, or appendix sections without explicit approval
- **Mirror enforcement:** After every SKILL.md modification, the corresponding command file is synced
- **Conservative changes:** When in doubt about a methodology change's intent, flag it for human decision rather than auto-applying
- **Graceful degradation without methodology access:**
  - If methodology repo is inaccessible, still run Phase 3 (cross-skill consistency) and Phase mirror checks
  - Report that methodology drift check was skipped due to access issues

## Reference Examples

The [LLM-First Specification](https://github.com/gim-home/llm-first-specs) repo is both the source of truth for methodology AND the primary input for this skill. The skill reads from it to determine what the current state of the methodology is.

---

## Appendix

### Drift Detection Heuristics {#drift-heuristics}

#### Methodology File Matching

When comparing methodology content against skill references:

1. **Principle matching** — Extract principle names/numbers from whitepaper; compare against "Core Principles Applied" sections in skills
2. **Failure mode matching** — Extract FM-* from whitepaper; compare against "Failure Modes Prevented" sections
3. **Case study matching** — List all `CASE_STUDY_*.md` files; compare against Phase 0 loading lists
4. **Reference file matching** — List all files in `references/`; compare against Phase 0 loading lists

#### Cross-Skill Pattern Hashing

To detect divergence in shared patterns:

1. Extract the Phase 0 section from each skill
2. Normalize whitespace and compare content
3. Flag any skill whose Phase 0 differs from the majority pattern
4. Same approach for: access gate text, structural guarantees, formatting conventions

#### Mirror Check

For each skill `X`:
- Read `skills/X/SKILL.md`
- Read `commands/X.md`
- Byte-compare; if different, report which is newer (by last-modified) and propose syncing

### Acceptance Criteria {#acceptance-criteria}

#### Must-Pass Criteria

| # | Criterion | How to Verify |
|---|-----------|---------------|
| AC-1 | Loads methodology repo and builds file inventory | Phase 0 output shows file list with sizes/dates from methodology repo |
| AC-2 | Scans all skill files and extracts methodology references | Phase 1 output shows per-skill metadata: principles, failure modes, case studies, Phase 0 lists |
| AC-3 | Detects new methodology files not referenced by skills | If a new case study or reference file exists in repo but not in any skill's Phase 0, it appears in drift report |
| AC-4 | Detects command/skill mirror drift | If `commands/X.md` differs from `skills/X/SKILL.md`, it appears in consistency findings |
| AC-5 | Produces structured change delta before modifying any files | Phase 4 output shows grouped changes with severity, affected skills, and proposed fixes |
| AC-6 | User approval gate is respected — no files modified before Phase 4 confirmation | Skill pauses and presents delta for review |
| AC-7 | Applied changes maintain valid markdown structure | Phase 6 validates: no broken links, valid YAML frontmatter, valid JSON for plugin.json |
| AC-8 | Command mirrors are synced after every SKILL.md update | After Phase 5, every `commands/<name>.md` matches its `skills/<name>/SKILL.md` |
| AC-9 | Graceful degradation without methodology access | When repo inaccessible: cross-skill consistency and mirror checks still run; methodology drift check skipped with explanation |
| AC-10 | Never removes acceptance criteria without explicit user approval | Even if methodology removes a pattern, existing AC items are preserved unless user explicitly confirms removal |

#### Test Scenarios

##### Scenario 1: New case study added to methodology
- **Input:** Methodology repo has `CASE_STUDY_6_NewPattern.md` not referenced by any skill
- **Expected:** Phase 2 drift report lists it as 🟡 Drift for all skills; Phase 4 proposes adding it to each skill's Phase 0 loading list
- **Validates:** AC-3, AC-5

##### Scenario 2: Command mirror out of sync
- **Input:** `skills/llm-first-audit/SKILL.md` was updated but `commands/llm-first-audit.md` was not
- **Expected:** Phase 3 flags the mirror drift; Phase 5 syncs the command file
- **Validates:** AC-4, AC-8

##### Scenario 3: Phase 0 divergence between skills
- **Input:** One skill loads 8 methodology files, another loads only 6
- **Expected:** Phase 3 reports the inconsistency with specific missing files per skill
- **Validates:** AC-2, AC-5

##### Scenario 4: Methodology repo inaccessible
- **Input:** `gim-home/llm-first-specs` returns 404 or auth error
- **Expected:** Phase 0 fails gracefully; Phases 3 (consistency) and mirror checks still execute; drift check skipped with explanation
- **Validates:** AC-9

##### Scenario 5: Approval gate enforcement
- **Input:** Any findings from Phases 2-3
- **Expected:** Skill presents delta and waits for user approval; no files are modified until user confirms
- **Validates:** AC-6, AC-10

##### Scenario 6: Broken cross-skill reference
- **Input:** A skill contains `[/llm-first-reporting](../llm-first-reporting/SKILL.md)` but the file was moved
- **Expected:** Phase 3 flags the broken relative path; Phase 4 proposes the corrected path
- **Validates:** AC-7
