---
name: llm-first-planner-sync
description: >
  Two-way sync of LLM-First action items (ACT-*) with a Microsoft Planner plan.
  Each LLM-First project folder maps to one bucket in the plan; each ACT-* maps
  to a Planner task, matched across runs by an [ACT-NNN] title suffix. Surfaces
  a diff and gates writes on user approval in both directions.
  WHEN: sync action items to Planner, mirror ACTIVITIES.md to Planner, pull
  Planner status back into the project, planner sync, planner board, bucket
  sync, "update Planner from the project", "update the project from Planner".
---

# /llm-first-planner-sync — Planner ⇄ LLM-First Action Item Sync

## Methodology

This skill operationalizes the **Activities** layer of the [LLM-First Specification](https://github.com/gim-home/llm-first-specs) (`ACT-*` items in `ACTIVITIES.md`) against an external execution tool — Microsoft Planner — without breaking any LLM-First invariant.

**Core Principles Applied:**
1. **Stable Identifiers** — The `ACT-*` ID is the cross-system primary key. It travels in the Planner task title as a trailing `[ACT-NNN]` suffix so the mapping survives renames, owner changes, and bucket moves.
2. **Explicit Relationships** — Project → bucket and `ACT-*` → task mappings are surfaced as a delta the user can read and override; never inferred silently.
3. **Single Source of Truth, Two Projections** — `ACTIVITIES.md` is canonical for definition (what the activity is, why it exists, evidence). Planner is canonical for execution state (assignee acknowledgement, percent complete, due date). Conflicts are surfaced, not auto-merged.
4. **Verification Loop** — Every write is followed by a re-fetch and a structural re-check of `ACTIVITIES.md`.

**Failure Modes Prevented:**
- FM-1: Unstable identifiers → `[ACT-NNN]` title suffix is the durable cross-system key
- FM-2: Implicit relationships → bucket resolution and per-task mapping are explicit in the Phase 4 delta
- FM-5: Mixing truth with drafts → writes only occur after the Phase 5 gate
- FM-8: No verification loop → Phase 7 re-fetches and re-validates AC-9 on `ACTIVITIES.md`
- FM-9: Silent scope drops → a status/scope filter on local `ACT-*` never suppresses remote **Planner-only** tasks; every unmarked bucket task is surfaced as an adopt row and the Phase 4 reconciliation arithmetic must balance (Phase 3–5, AC-11)

## Target Plan

| Field | Value |
|---|---|
| Plan ID | `h9ZutUxdgUKIJdZgRS1JDpUABOi4` |
| Tenant | `72f988bf-86f1-41af-91ab-2d7cd011db47` (Microsoft) |
| Board URL | <https://planner.cloud.microsoft/webui/plan/h9ZutUxdgUKIJdZgRS1JDpUABOi4/view/board?tid=72f988bf-86f1-41af-91ab-2d7cd011db47> |

The plan ID and tenant are defaults — the skill accepts overrides if invoked against a different plan.

## Pipeline

The skill executes 8 phases sequentially (Phase 0 + 7 pipeline phases), waiting for user confirmation at gates.

### Phase 0: LOAD METHODOLOGY & VERIFY AUTH
**Trigger:** Skill invoked
**Actions:**
- Fetch methodology context from [gim-home/llm-first-specs](https://github.com/gim-home/llm-first-specs) using `github-mcp-server-get_file_contents` (at minimum `WHITEPAPER_LLM_Driven_Specification.md` and `references/methodology.md`).
- **Methodology access gate:** If the repo cannot be read, stop and tell the user:
  > ⛔ Cannot access the LLM-First Specification methodology repo (`gim-home/llm-first-specs`).
  > Run `gh auth login` and sign in with your `@microsoft.com` EMU account, then retry.
- **Graph access gate:** Acquire a Microsoft Graph token via Azure CLI:
  ```sh
  az account get-access-token \
    --resource https://graph.microsoft.com \
    --tenant 72f988bf-86f1-41af-91ab-2d7cd011db47 \
    --query accessToken -o tsv
  ```
  If this fails (no `az`, not signed in, wrong tenant), stop and instruct:
  > ⛔ Cannot acquire a Microsoft Graph token.
  > 1. Install Azure CLI if missing: <https://aka.ms/installazurecliwindows>
  > 2. Run `az login --tenant 72f988bf-86f1-41af-91ab-2d7cd011db47 --use-device-code`
  > 3. Re-run this skill.
- Required Graph delegated scopes: `Tasks.ReadWrite`, `Group.Read.All`, `User.Read.All`.

**Output:** Methodology context loaded; `$GRAPH_TOKEN` available for subsequent phases.
**Gate:** None — proceeds automatically (or stops on access failure).

### Phase 1: LOAD PROJECT
**Trigger:** Phase 0 complete
**Actions:**
- Determine the target LLM-First project: cwd by default, or a path the user provides.
- Read `PROJECT.md`, `ACTIVITIES.md`, and `ENTITIES.md`.
- Build the **ACT index**: for every `ACT-*` capture
  - id, title, owner (ENT-* + display name, resolved via `ENTITIES.md`), status, evidence, source link, due date (if present), anchor.
- Determine the project's display name (from `PROJECT.md` `# title` or folder name).
- Present a one-line summary: "Project `<name>` — N action items (X open, Y in progress, Z done)".
**Output:** ACT index + project display name.
**Gate:** User confirms the project is correct → proceed to Phase 2.

### Phase 2: RESOLVE BUCKET (smart match)
**Trigger:** Phase 1 confirmed
**Actions:**
- `GET https://graph.microsoft.com/v1.0/planner/plans/{plan-id}/buckets` (uses `$GRAPH_TOKEN`).
- Match the project display name against bucket names using case-insensitive token-set similarity (ignore punctuation, "the", "project").
- Branching:
  - **Exact match** → use it, no prompt.
  - **Strong fuzzy match (≥ ~0.8)** → propose: "Project `<name>` looks like bucket `<bucket>`. Use it? [yes / pick another / supply name / create new]".
  - **No good match** → list all buckets in the plan and ask the user to (a) pick one, (b) supply the exact bucket name to use, or (c) confirm creation of a new bucket with a proposed name (default: project display name).
- Only create a bucket after explicit confirmation. Creation: `POST /planner/buckets` with `planId` + `name` + `orderHint " !"`.
- Record the chosen bucket: `bucketId`, `bucketName`.
**Output:** Resolved `bucketId`.
**Gate:** Implicit — user picks/confirms before proceeding.

### Phase 3: FETCH PLANNER STATE
**Trigger:** Phase 2 complete
**Actions:**
- `GET /planner/plans/{plan-id}/tasks` and filter to `bucketId == <resolved>`.
- For each task, fetch task details (`/planner/tasks/{id}/details`) only if it carries an `[ACT-*]` marker (suffix or legacy prefix) or will be touched; otherwise skip detail fetch to save round-trips.
- Build the **remote index**:
  - For tasks whose title matches the canonical suffix regex `\s+\[ACT-(\d+)\]\s*$`: key by that `ACT-NNN`.
  - For tasks whose title matches the **legacy prefix** regex `^\[ACT-(\d+)\]\s+`: key by that `ACT-NNN` AND flag them for a title-format migration (prefix → suffix) in Phase 4.
  - For tasks with no `[ACT-*]` marker on either end: collect as **Planner-only candidates**. These MUST be surfaced as "Adopt into project" rows in Phase 4 — never silently dropped, and never filtered out by any local status/scope selection (a scope like "open work only" governs which *local* `ACT-*` get pushed; it does NOT suppress remote adoption candidates).
- Capture `@odata.etag` for every task and the bucket — required for any later `PATCH`.
**Output:** Remote index + ETag map.
**Gate:** None.

### Phase 4: COMPUTE DELTA (two-way)
**Trigger:** Phase 3 complete
**Actions:**
Categorize every item:

| Category | Trigger | Default action |
|---|---|---|
| **Create in Planner** | `ACT-*` in local, no matching task in remote | POST new task `<title> [ACT-NNN]` in bucket |
| **Adopt into project** | Remote task in bucket has no `[ACT-*]` marker | Propose new `ACT-*` (next-in-sequence) and a Planner title rename to `<existing title> [ACT-NNN]` |
| **Migrate title format** | Remote task uses legacy `[ACT-NNN] <title>` prefix | PATCH Planner title to suffix form `<title> [ACT-NNN]`; no project-side change |
| **In sync** | Both sides exist; mapped fields match | No-op |
| **Update Planner** | Both exist; local field differs and is the newer/authoritative side | PATCH Planner task |
| **Update project** | Both exist; remote field differs and is the newer/authoritative side | Edit `ACTIVITIES.md` entry following `llm-first-update` conventions |
| **Conflict** | Both exist; fields differ on both sides since last sync, or authority is unclear | Show side-by-side; user picks winner per field |

Authority defaults (overridable per row at the gate):
- **Title, evidence, source** → project authoritative
- **Status, percent complete, due date, assignees** → Planner authoritative
- **Owner (ENT-*)** → project authoritative; Planner assignees are derived

Render the delta as a single table grouped by category, with one row per change. Each row has a `[x]` toggle so the user can include/exclude it at the gate.

> **Completeness guarantee (no silent drops):** Every task in the bucket and every local `ACT-*` MUST appear in exactly one delta category. In particular, **every Planner-only task (no `[ACT-*]` marker) must appear as an "Adopt into project" row**, even when the user has scoped the run to a subset of local activities (e.g., "open work only"). A status/scope filter narrows which *local* `ACT-*` are pushed to Planner; it never hides remote tasks that exist only in Planner. Before moving to Phase 5, reconcile counts: `bucket task count == in-sync + update + migrate + adopt + conflict` and `local ACT count == in-sync + create + update + conflict (+ excluded-by-scope, listed explicitly)`. If the arithmetic doesn't balance, do not proceed — surface the unaccounted items.

**Output:** Delta + per-row apply flags (all on by default).
**Gate:** None yet — feeds Phase 5.

### Phase 5: USER APPROVAL GATE
**Trigger:** Phase 4 complete
**Actions:**
- Present the delta table. Counts at top: "→ Planner: C creates, U updates; → Project: A adopts, U updates; Conflicts: K". Also state the reconciliation line: "Bucket has T tasks: M mapped, P Planner-only (adopt candidates); Local has L activities: S in scope, X excluded by scope".
- **Planner-only tasks require an explicit decision.** If any adopt rows exist, the user must consciously choose per task: adopt (→ next-in-sequence `ACT-*` + suffix rename) or skip. Skipping is allowed but must be deliberate — list every skipped Planner-only task by title in the run summary so it is never lost. Never default-drop an unmarked task by omitting it from the table.
- The user may:
  - Approve all
  - Approve a subset (toggle rows or whole categories off)
  - Override authority on conflict rows
  - Cancel — exit without writes
**Output:** Approved change set.
**Gate:** Explicit approval. **No writes occur before this gate passes.**

### Phase 6: APPLY CHANGES
**Trigger:** Phase 5 approved
**Actions:**
- **Planner side (Microsoft Graph):**
  - Create: `POST /planner/tasks` with `planId`, `bucketId`, `title = "<activity title> [ACT-NNN]"`, optional `assignments`, `dueDateTime`, `percentComplete`.
  - Update: `PATCH /planner/tasks/{id}` with `If-Match: <etag>` header; same for `/details` when updating description.
  - Description field (`details.description`) gets `Source: <source link>` and the evidence field as plain text, so reviewers can trace back to `ACTIVITIES.md`.
  - Status mapping (LLM-First ↔ Planner `percentComplete`):

    | LLM-First Status | Planner % Complete |
    |---|---|
    | Not started / Proposed | 0 |
    | In Progress / Open with activity | 50 |
    | Done / Completed | 100 |
    | Blocked | 50 + Planner label `blocked` (created on demand) |
  - Assignee mapping: for each ENT-* owner, look up the user via `GET /users?$filter=mail eq '<email>' or displayName eq '<name>'`. Cache results in-memory for the run. If no user is found, skip assignment and note it in the post-run summary.
- **Project side (`ACTIVITIES.md`):**
  - Update Status field; add the Planner task URL as an additional `Source:` entry.
  - For adopted tasks: append a new `ACT-NNN` entry using the next-in-sequence ID (per `llm-first-update`), with `Source: <planner task URL>` and `Evidence: adopted from Planner on <date>`.
  - Preserve anchors and the full-path cross-file link format.
- Apply Planner writes first, then project edits. If a Planner write fails, skip the corresponding project edit and report the failure; project writes are idempotent (re-running the skill resumes cleanly).
**Output:** Applied changes + per-row result (ok / failed + reason).
**Gate:** None — proceeds to Phase 7.

### Phase 7: VERIFY & REPORT
**Trigger:** Phase 6 complete
**Actions:**
- Re-fetch tasks in the bucket; confirm every approved create/update is reflected (title suffix `[ACT-NNN]` present at end, status mapping consistent).
- Run the `llm-first-init` AC-9 invariant on `ACTIVITIES.md`: every `ACT-*` still has owner, status, evidence field, and source link.
- Re-validate cross-file links touched by this run.
- Print a summary:
  ```
  Planner ⇄ <project-name> sync complete
    → Planner: created N, updated M, deleted D, failed F
    → Project: adopted A, updated U, failed F
    Conflicts resolved: K
    Planner-only tasks skipped (not adopted): S  ← list each by title
    Bucket: <name> (<id>)
    Plan: <plan-id>
  ```
- **Adoption-coverage check:** re-fetch the bucket and confirm zero unaccounted Planner-only tasks — every unmarked task is either adopted (now carries `[ACT-NNN]`) or appears in the "skipped" list above. If a Planner-only task is neither adopted nor explicitly skipped, that is a defect — surface it.
**Output:** Verification result.
**Gate:** If issues found, surface to user; do not silently retry.

## Inputs

| Input Type | How Provided | Notes |
|---|---|---|
| Project path | cwd, or `--project <path>` | Must contain `ACTIVITIES.md` |
| Plan ID | Default `h9ZutUxdgUKIJdZgRS1JDpUABOi4`, override with `--plan-id` | |
| Tenant ID | Default Microsoft tenant, override with `--tenant` | |
| Bucket name | Discovered + confirmed in Phase 2 | User may supply explicitly to skip matching |
| Graph token | Acquired via `az` in Phase 0 | Never persisted |

## Outputs

- Updated tasks in the target Planner bucket
- Updated `ACTIVITIES.md` (status changes, adopted entries, additional sources)
- A run summary printed to the user
- No new files are created in the project

## Non-Goals

- Does NOT create new `ENT-*`, `DEC-*`, `SRC-*`, or `DEF-*` entries — that's [`/llm-first-update`](../llm-first-update/SKILL.md).
- Does NOT manage Planner plans other than buckets/tasks in the target plan.
- Deletes Planner tasks **only** as an explicit, per-task, user-approved delta row (e.g., a "Planner-only cleanup" or an owner-scope rule like "keep Planner to my tasks only"). Deletion is never a default action and never cascades to `ACTIVITIES.md` — the `ACT-*` activity remains the source of truth; only its Planner mirror is removed. On the next run the now-missing `ACT-*` surfaces as a "Create in Planner" candidate, which the user may decline to keep it out.
- Does NOT auto-migrate legacy prefix-format titles silently — migration is a normal delta row gated on Phase 5 approval.
- Does NOT modify the LLM-First methodology files — references them.
- Does NOT auto-merge conflicts.

## Guardrails

- Every write is preceded by an explicit user-approved delta (Phase 5).
- Token is acquired per run and never written to disk.
- `If-Match` ETag is required for every Planner `PATCH` **and `DELETE`**; stale ETags trigger a re-fetch and re-render of that row rather than a blind retry.
- Bucket creation requires explicit user confirmation.
- Adopting a Planner task into the project always uses the next-in-sequence `ACT-*` ID (no reuse, no gaps).
- **No silent drops:** every bucket task and every local `ACT-*` is accounted for in the Phase 4 delta; Planner-only tasks are always surfaced as adopt rows and any the user skips are listed in the Phase 7 summary.
- Run is idempotent: re-running with no remote/local changes produces zero writes.

## Reference Examples

- [LLM-First Specification](https://github.com/gim-home/llm-first-specs) — methodology
- [`/llm-first-update`](../llm-first-update/SKILL.md) — conventions for editing `ACTIVITIES.md` in-place (anchors, next-in-sequence IDs, evidence field)
- [Microsoft Graph Planner API](https://learn.microsoft.com/en-us/graph/api/resources/planner-overview) — buckets, tasks, ETag/`If-Match` semantics

---

## Appendix

### Title Convention {#title-convention}

Every Planner task that mirrors an LLM-First activity MUST be titled:

```
<activity title> [ACT-NNN]
```

- `NNN` is the zero-padded `ACT-*` number from `ACTIVITIES.md` (e.g., `ACT-007`).
- The trailing `[ACT-NNN]` suffix is the **only** durable cross-system key. Renames in either system are safe as long as the suffix is preserved.
- Detection regex (canonical): `\s+\[ACT-(\d+)\]\s*$` — anchored at end-of-title to avoid false matches on titles that mention an ACT mid-sentence.
- **Legacy compatibility:** Tasks created before this convention used the prefix form `[ACT-NNN] <title>` (regex `^\[ACT-(\d+)\]\s+`). The skill reads both forms as the same `ACT-NNN` key, but only writes the suffix form. Legacy-prefixed tasks surface in Phase 4 as a "Migrate title format" row.
- Phase 6 will rename a remote task to add the suffix only when adopting it or migrating a legacy prefix (and only after Phase 5 approval).

### Status Mapping {#status-mapping}

| LLM-First Status | Planner `percentComplete` | Planner labels |
|---|---|---|
| Proposed / Not started | 0 | — |
| Open / In Progress | 50 | — |
| Blocked | 50 | `blocked` |
| Done / Completed | 100 | — |

When Planner is authoritative for status, the reverse mapping picks the LLM-First status nearest the `percentComplete` value, with the `blocked` label overriding to **Blocked**.

### Graph Calls Used {#graph-calls}

| Purpose | Method | Endpoint |
|---|---|---|
| List buckets | GET | `/planner/plans/{plan-id}/buckets` |
| Create bucket | POST | `/planner/buckets` |
| List tasks | GET | `/planner/plans/{plan-id}/tasks` |
| Task details | GET | `/planner/tasks/{task-id}/details` |
| Create task | POST | `/planner/tasks` |
| Update task | PATCH | `/planner/tasks/{task-id}` (requires `If-Match`) |
| Update task details | PATCH | `/planner/tasks/{task-id}/details` (requires `If-Match`) |
| Resolve user | GET | `/users?$filter=mail eq '...' or displayName eq '...'` |

### Acceptance Criteria {#acceptance-criteria}

| # | Criterion | How to Verify |
|---|---|---|
| AC-1 | Skill stops with a friendly message if Graph auth fails | Disable `az`, run skill; halts at Phase 0 with install/login instructions |
| AC-2 | Project name fuzzy-matches an existing bucket and prompts before use | Project "FooBar"; bucket "Foo Bar Project" → skill proposes, doesn't auto-pick |
| AC-3 | New bucket is created only after explicit user confirmation | Project name with no match → user must confirm before POST `/planner/buckets` |
| AC-4 | Every Planner task created by the skill has an `[ACT-NNN]` title suffix | Re-fetch in Phase 7; every approved create matches `\s+\[ACT-(\d+)\]\s*$` |
| AC-4b | Legacy prefix-titled tasks are recognized as the same ACT key and surface as a "Migrate title format" row | Seed bucket with `[ACT-007] Foo`; run sync — row appears proposing rename to `Foo [ACT-007]`; no duplicate ACT created |
| AC-5 | Re-running the skill with no changes produces zero writes | Two consecutive runs; second prints "0 creates, 0 updates" |
| AC-6 | Phase 5 gate is honored — no writes happen before user approves | Cancel at Phase 5; verify neither Planner nor `ACTIVITIES.md` was touched |
| AC-7 | Conflicts surface with both sides shown and a per-row override | Modify status in both systems; delta row shows both values and lets user pick |
| AC-8 | Adopted Planner tasks get the next-in-sequence `ACT-*` ID | Project at `ACT-022`; adopt 2 remote tasks → new IDs `ACT-023`, `ACT-024` |
| AC-9 | `ACTIVITIES.md` still satisfies AC-9 invariant after run | Every `ACT-*` has owner, status, evidence field, source link |
| AC-10 | ETag conflicts are handled by re-fetch + re-render, not blind retry | Force a 412 from Planner; row is re-rendered in delta and user re-approves |
| AC-11 | Planner-only tasks are never silently dropped, even under a local scope filter | Scope run to "open work only"; bucket has an unmarked task → it still appears as an "Adopt into project" row; Phase 4 reconciliation balances; if user skips it, Phase 7 lists it under "Planner-only tasks skipped" |
| AC-12 | Per-task deletion is gated and never cascades to the scaffold | Approve a "delete non-owner tasks" row → Planner task removed via `DELETE` + `If-Match`; the `ACT-*` entry in `ACTIVITIES.md` is unchanged |

### Test Scenarios

##### Scenario 1: First sync of a fresh project
- **Input:** Project with `ACT-001..ACT-005`, plan has no bucket for this project
- **Expected:** Phase 2 proposes bucket creation; user confirms; Phase 6 creates bucket + 5 tasks all titled `... [ACT-NNN]`; Phase 7 reports 5 creates / 0 updates
- **Validates:** AC-3, AC-4, AC-6

##### Scenario 2: Status flowed back from Planner
- **Input:** Project with `ACT-007` "Open"; same task in Planner is 100% complete
- **Expected:** Phase 4 lists "Update project: ACT-007 status Open → Done"; user approves; `ACTIVITIES.md` updated; Planner untouched
- **Validates:** AC-7 (Planner authoritative on status), AC-9

##### Scenario 3: Adopt an orphan Planner task
- **Input:** Bucket has task "Refresh quarterly metrics" with no `[ACT-*]` marker
- **Expected:** Phase 4 proposes new `ACT-NNN` (next-in-sequence) and Planner title rename to `Refresh quarterly metrics [ACT-NNN]`; on approval, `ACTIVITIES.md` gets new entry with `Source: <task url>`, Planner task is renamed
- **Validates:** AC-8, AC-4

##### Scenario 8: Planner-only task survives a scoped run
- **Input:** User scopes the run to "open work only"; the bucket also contains an unmarked task "Read Brian's page"
- **Expected:** Phase 4 still lists "Read Brian's page" as an "Adopt into project" row (the scope filter only narrows which local `ACT-*` are pushed); reconciliation arithmetic balances; if the user adopts it, it gets the next `ACT-NNN` + suffix; if they skip it, Phase 7 names it under "Planner-only tasks skipped"
- **Validates:** AC-11, AC-8

##### Scenario 9: Owner-scoped Planner cleanup
- **Input:** User asks to keep Planner to their tasks only; bucket has tasks owned solely by other people
- **Expected:** Phase 4 lists those as gated delete rows; on approval each is removed with `DELETE` + `If-Match`; `ACTIVITIES.md` activities are untouched and remain the source of truth
- **Validates:** AC-12

##### Scenario 7: Migrate legacy prefix titles
- **Input:** Bucket has tasks `[ACT-003] Audit auth flows` and `[ACT-004] Ship report v2` from a pre-migration sync
- **Expected:** Phase 4 lists two "Migrate title format" rows (`[ACT-003] Audit auth flows` → `Audit auth flows [ACT-003]`, same for 004); on approval, Planner titles are PATCHed; `ACTIVITIES.md` is untouched; re-run produces zero changes
- **Validates:** AC-4b, AC-5

##### Scenario 4: Idempotency
- **Input:** Run the skill twice in a row with no external edits between runs
- **Expected:** Second run's Phase 4 has every row in "In sync"; Phase 5 shows zero changes; user cannot accidentally write anything
- **Validates:** AC-5

##### Scenario 5: Auth missing
- **Input:** `az` not installed or not signed in
- **Expected:** Phase 0 halts with install / `az login` instructions; no project or Planner state is touched
- **Validates:** AC-1

##### Scenario 6: Conflict resolution
- **Input:** `ACT-012` status changed locally to "Blocked"; same task in Planner moved to 100%
- **Expected:** Phase 4 surfaces a conflict row with both values; user picks winner; Phase 6 applies only the chosen side
- **Validates:** AC-7
