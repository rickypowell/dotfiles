---
name: Arena
description: Send the same task to multiple competing agents, then have a reviewer judge and pick the winner
---

# /arena — Competitive evaluation across models

## Core concept

Send the same task to multiple agents (optionally with different models), wait
for all to finish, then have a reviewer judge the results and pick a winner.
This is the competition pattern — distinct from `/swarm`'s collaboration pattern.

## When to use

Suggest `/arena` when the user wants to **compare** how different models or
approaches handle the same task:

- "Which model is best at this kind of task?"
- "Try 3 different approaches and pick the best one"
- "I'm not sure which model should handle this — let me see options"
- Evaluating model capability on a specific codebase or task type
- Getting a second opinion by having multiple models attempt the same work

**Do not suggest when:**

- The task is read-only — use `/swarm --agent scout` or `--agent research`;
  competition is overkill when there's nothing to compare
- The task is clearly sequential — one agent is faster
- The user already knows which model to use
- The task is small — coordination and judging overhead isn't worth it

## Flags

| Flag | Purpose |
|------|---------|
| `--count N` | Number of competitors (default: 3) |
| `--models "provider/model,..."` | Specific models, one per competitor |
| `--agents "writer,writer,writer"` | Per-competitor agent type |
| `--no-worktrees` | Skip isolation (sequential, read-only tasks only) |
| `--judge-only` | Re-judge existing results without re-running |

## Orchestration procedure

### Phase 0 — Preflight

1. Confirm the current directory is a git repo: `git rev-parse --git-dir`.
   If not and `--no-worktrees` is not set, warn and ask whether to proceed
   without isolation or abort.
2. Record `BASE_SHA=$(git rev-parse HEAD)`.
3. Derive a task slug from the task description (kebab-case, 2–4 words).
4. Create the arena workspace:

       ARENA="${TMPDIR:-/tmp}/arena-${TASK_SLUG}-$(date +%s)"
       mkdir -p "$ARENA"

5. If `--judge-only` is set, look for existing results. If none, abort.
   Skip to Phase 3.

### Phase 1 — Pick competitors

If `--models` is provided, use those (cycle if fewer than `--count`).

Otherwise, auto-select:

1. Run `opencode models` to list available models.
2. Pick `--count` distinct, coding-capable chat models from different families.
   Avoid the model you are currently running. Prefer a mix of providers
   (local: lmstudio, ollama, omlx; remote: llm-gateway).
3. Present the picks to the user and confirm. Allow swaps.

If fewer than `--count` suitable models exist, tell the user and ask whether
to proceed with fewer or abort.

### Phase 2 — Compete

1. **Create worktrees** (unless `--no-worktrees`):

       git worktree add "$ARENA/competitor-$i" \
         -b "arena/$TASK_SLUG/competitor-$i" "$BASE_SHA"

   for i = 1..N. If a branch exists, retry with `-2` suffix.

   If `--no-worktrees`, competitors run sequentially in the main tree. After
   each, capture the diff and reset (`git checkout -- . && git clean -fd`).

2. **Write prompts** — for each competitor, a self-contained prompt saved to
   `$ARENA/prompts/competitor-$i.md`:
   - The task description
   - The working directory (worktree path or main tree)
   - `BASE_SHA` for diffing
   - Instructions: implement the task, run tests/build, commit with
     `"arena: competitor-$i (<model>)"`. Do not push. Do not touch other
     worktrees or the main tree.

3. **Launch all competitors in parallel** (or sequentially if `--no-worktrees`)
   using the `subagent` tool. Each receives:
   - Its prompt (self-contained — competitors cannot see each other)
   - Its assigned agent type
   - Its assigned model — pass as the `model` parameter. The user has
     explicitly chosen or confirmed these models.
   - The working directory

4. **Wait** for all competitors. Track via session IDs. Do not proceed until
   every competitor has finished.

   If a competitor fails:
   - Capture the error.
   - Report to the user.
   - Ask whether to **retry**, **skip**, or **abort**.

5. **Collect results**: exit code, commit hash, summary of changes,
   test/build results.

### Phase 3 — Judge

1. Write a review prompt to `$ARENA/prompts/review.md`:
   - The original task description
   - `BASE_SHA`
   - For each competitor: worktree path, branch, model, summary
   - Instructions: for each worktree, run `git -C "<worktree>" diff $BASE_SHA
     HEAD` and inspect. Judge against the task — correctness, completeness,
     code quality, test coverage, minimal diff. Pick the best (or declare all
     insufficient). Write verdict with per-competitor critique to
     `$ARENA/review.md`. Do not modify code. Do not spawn subagents.

2. Spawn a **reviewer** subagent with the review prompt. Wait.

3. Read `$ARENA/review.md`.

### Phase 4 — Report

Present to the user:

- **Winner** — competitor, model, provider, branch, worktree path
- **Critique** — per-competitor summary from the reviewer
- **Runner-up notes** — one line each on what they did well/poorly
- **How to apply the winner**:

      git -C "<winner worktree>" diff $BASE_SHA HEAD    # review
      git merge arena/$TASK_SLUG/competitor-<winner>    # apply

- **Cleanup** — ask whether to remove losing worktrees or keep for inspection.
  Only clean up what the user approves.

If all competitors were insufficient, suggest:
- Refining the task and re-running
- Trying different models (`--models`)
- Breaking the task into smaller pieces (`/swarm`)

## Rules

- Never skip user confirmation of model picks (unless `--models` is explicit).
- Each competitor prompt must be self-contained.
- Do not let competitors modify files outside their worktree.
- If a competitor fails, do not silently retry — report and ask.
- The reviewer must not modify code or spawn subagents.
- Keep the report concise. Prefer tables over prose.
- If the task is read-only, suggest `/swarm --agent scout` or `--agent research`.

## Related commands

- `/swarm` — when the user wants to **combine** work, not compare it
- `/rex-r-p-c3` — full ticket lifecycle with fan-out and review