---
name: Swarm
description: Decompose a task into parallel subtasks, dispatch agents in dependency-aware waves, and synthesize results
---

# /swarm — Parallel fan-out for decomposable tasks

## Core concept

Decompose a task into independent work items with dependencies, dispatch them
to subagents in parallel waves, then synthesize the combined result. Inspired
by GitHub Copilot's `/fleet` pattern: dependency-aware wave dispatching, not
flat fan-out.

## When to use

Suggest `/swarm` when the task has **natural parallelism**:

- Multiple independent files, modules, or concerns
- Refactoring across several areas at once
- Adding tests or docs to multiple components
- A feature spanning API + UI + config with independent tracks
- Exploring or researching multiple codebase areas

**Do not suggest when:**

- The task is sequential (step 2 needs step 1's output)
- It's a single-file or single-module change
- Edits are tightly coupled (workers would conflict)
- The task is small enough for one agent

For read-only tasks, use `--agent scout` or `--agent research` instead of the
default writer agent.

## Flags

| Flag | Purpose |
|------|---------|
| `--count N` | Max parallel workers per wave |
| `--agents "writer,scout,research"` | Per-subtask agent (maps to index) |
| `--models "provider/model"` | Per-subtask model override |
| `--worktrees` | Git worktree isolation per subtask |
| `--no-synthesize` | Skip final synthesis step |

## Orchestration procedure

### Phase 1 — Decompose

Analyze the task and break it into discrete work items. For each work item,
define:

- **ID** — a short slug (e.g. `api-tests`, `docs-auth`, `config-schema`)
- **Description** — what the subagent must do, with file paths and constraints
- **Depends on** — IDs of work items that must complete first (empty = none)
- **Agent** — which subagent type (writer, scout, research, reviewer, general)
- **Model** — optional model override (`provider/model-id`)

Decomposition rules:

- Each work item must own a **distinct set of files**. If two items would edit
  the same file, either merge them or add a dependency so they run sequentially.
- Prefer 2–5 work items. More than 6 suggests the task is too large — tell the
  user and suggest breaking it into smaller tasks.
- If the task is inherently sequential, tell the user and ask whether to
  proceed sequentially or abort.
- If `--worktrees` is set and the current directory is not a git repo, warn
  and proceed without worktrees.
- If `--count` is set, no wave may contain more than `--count` parallel workers.

Present the decomposition to the user as a table:

    ## Swarm Plan

    | # | Work Item | Agent | Model | Depends On |
    |---|-----------|-------|-------|------------|
    | 1 | api-tests | writer | — | — |
    | 2 | docs-auth | research | — | — |
    | 3 | config-schema | writer | — | 1, 2 |

    Wave 1: items 1, 2 (parallel)
    Wave 2: item 3 (after 1 and 2 complete)

Ask the user to **approve**, **adjust**, or **abort**. Do not dispatch until
approved.

### Phase 2 — Dispatch (wave by wave)

Group work items into waves:

- **Wave 1** — items with no dependencies.
- **Wave N** — items whose dependencies are all satisfied by waves 1..N-1.

For each wave, in order:

1. **Set up isolation** (if `--worktrees` is set):

       WORKSPACE="${TMPDIR:-/tmp}/swarm-$(date +%s)"
       mkdir -p "$WORKSPACE/worktrees"
       git worktree add "$WORKSPACE/worktrees/<id>" \
         -b "swarm/<task-slug>/<id>" HEAD

   If a branch already exists, retry with a `-2` suffix.

2. **Spawn all subtasks in the current wave in parallel** using the `subagent`
   tool. Each subagent prompt must be **self-contained** — subagents cannot see
   this conversation. Include:

   - The work item description with file paths and constraints
   - The working directory (main tree or worktree path)
   - The agent type (from `--agents` or default `writer`)
   - The model override (from `--models`, if specified) — pass as the `model`
     parameter to the subagent tool only when the user has explicitly provided
     or confirmed a model
   - Instructions: implement the task, verify with tests/build if applicable,
     report what changed (`path:line` bullets) and any blockers. Do not touch
     files outside your assigned scope. Do not spawn subagents. Do not commit
     or push unless explicitly instructed.

3. **Wait for all subagents in the wave to complete.** Track which are still
   running via their session IDs. Do not start the next wave until every
   subagent in the current wave has completed.

   If a subagent fails:
   - Capture the error output.
   - Report to the user.
   - Ask whether to **retry**, **skip**, or **abort**.
   - If the failed subtask is a dependency of a later wave, halt — the
     dependency chain is broken.

4. **Verify the wave** before proceeding:
   - Check that expected files/artifacts exist.
   - If `--worktrees` is set, verify each worktree has expected changes.
   - If a dependency produced a broken result, halt and report.

### Phase 3 — Synthesize

After all waves complete (skip if `--no-synthesize`):

1. Review all subagent outputs. Check for:
   - **Conflicts** — did any two subagents modify the same file? If
     `--worktrees` was used, note overlaps and suggest a merge strategy. If
     not, a conflict means one subagent's changes were overwritten — report as
     critical.
   - **Completeness** — does the combined result satisfy the original task?
   - **Consistency** — do the changes work together? Run tests/build if
     applicable.
2. If conflicts exist and `--worktrees` was NOT used, report and ask the user
   how to resolve. Do not auto-resolve.

### Phase 4 — Report

Present a unified summary:

- **Task** — the original task description
- **Work items** — per-item outcome: completed / failed / blocked / skipped
- **Changes** — combined list of files modified, tagged with which subagent
- **Verification** — tests/build results
- **Conflicts** — any file overlaps and resolution status
- **Blockers** — anything incomplete, with the reason

If `--worktrees` was used, also provide:
- Worktree paths and branch names
- How to apply: review each diff, merge in dependency order
- How to clean up: `git worktree remove` + `git branch -D`

Ask whether to clean up now or keep for inspection.

## Rules

- Never dispatch before the user approves the decomposition.
- Each subagent prompt must be self-contained.
- Do not start the next wave until every subagent in the current wave has
  completed.
- If a subagent fails, do not silently retry — report and ask.
- Never modify files outside the assigned scope of a subtask.
- Prefer fewer, well-scoped items over many tiny ones.

## Related commands

- `/arena` — when the user wants to **compare** approaches, not combine them
- `/rex-r-p-c3` — full ticket lifecycle (research → plan → approve → fan-out → review)