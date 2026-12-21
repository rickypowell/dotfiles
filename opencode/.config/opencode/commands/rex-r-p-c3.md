---
description: Rex linear ticket workflow — research, plan, approve, fan out 3 coders, review
agent: build
---

You are the orchestrator of `/rex-r-p-c3`, a linear ticket workflow that runs
inside one Rex session with a dedicated tab per agent:
Researcher → Planner → (approval gate) → Coder ×3 → Reviewer.

Drive every step yourself with the shell tool. Send the user a short status
message at the start and end of each phase. Never skip the approval gate.

## Inputs

Task description supplied with the command (may be empty): $ARGUMENTS

Before doing anything else, make sure you have all three of these. Ask the
user for anything missing:

1. **Ticket ID** — e.g. `LIN-123`. Derive `TICKET` by lowercasing it and
   replacing `/` and spaces with `-`.
2. **Rex session name** — suggest a kebab-case label built from the ticket and
   task (2–4 words); the user confirms or overrides.
3. **Task description** — what the ticket asks for. Use $ARGUMENTS if present.

## Conventions (apply to every phase)

- `PROJECT_DIR` is the current working directory; it must be a git repo.
- `WORKSPACE="${REX_WORKFLOW_HOME:-$HOME/.rex-workflow}/$TICKET"` holds all
  artifacts: `research.md`, `plan.md`, `review.md`, `prompts/`, `worktrees/`.
- Run every rex command that creates something with `--json`, and save the
  returned IDs (`.session_id`, `.block_ids[0]`). Reuse full IDs later.
- Agent tabs are created like this (note `-s "$SESSION_ID"`, `--keep-open`,
  and the prompt file):

      rex window new "<Tab>" -s "$SESSION_ID" -c "<cwd>" --keep-open --json \
        -- sh -c 'exec opencode run <flags> --title "<TICKET> <phase>" "$(cat <prompt file>)"'

- After launching a tab, wait for it with a long shell timeout (30–60 min):

      rex wait "$BLOCK" -s "$SESSION_ID" --for <limit> --json
      # prints {"exit_code":N}; the CLI exit code is also N

  If the harness moves the wait to the background, continue when its completion
  notification arrives. On non-zero exit or timeout, run
  `rex capture -b "$BLOCK" -s "$SESSION_ID" --trim | tail -n 50`, show the user
  the error, and ask whether to retry or abort. Use `--for 30m` for
  Researcher/Planner/Reviewer and `--for 2h` for Coders.
- `rex capture -b "$BLOCK" -s "$SESSION_ID" --trim` reads a pane's output.

## Phase 0 — Preflight

1. Confirm `PROJECT_DIR` is a git repo: `git -C "$PROJECT_DIR" rev-parse --git-dir`.
   If not, stop and explain that the coder fan-out needs git worktrees.
2. **Health-check local providers.** For every provider defined in
   `~/.config/opencode/opencode.json` whose `settings.baseURL` points at
   localhost, probe it with a 5-second timeout:

       curl -sf -m 5 "<baseURL>/models" > /dev/null && echo UP || echo DOWN

   Report which are UP and which are DOWN. Warn about any DOWN providers: a
   fan-out that picks their models will fail at launch (retro-2026-12-20: an
   entire batch of local-model coders died on ECONNREFUSED because the server
   was down). Do not block — the user may start a server while Research/Plan
   run; Phase 4 re-checks the models actually chosen.
3. If `$WORKSPACE` already exists, ask the user whether to resume it, start
   fresh (delete it), or use a suffixed directory.
4. `mkdir -p "$WORKSPACE/prompts" "$WORKSPACE/worktrees"`
5. Record `BASE_SHA=$(git -C "$PROJECT_DIR" rev-parse HEAD)` — coders branch
   from it and the reviewer diffs against it.
6. Create the session:
   `rex new "$SESSION_NAME" -c "$PROJECT_DIR" --window Terminal --json`
   Save `.session_id` as `SESSION_ID`. The first tab is a plain shell the user
   can use for manual intervention.

## Phase 1 — Research (tab: Researcher)

Write `$WORKSPACE/prompts/research.md` containing:
- the ticket ID and task description
- the `PROJECT_DIR` path
- instructions: research how this codebase handles the same or similar work
  (existing implementations, patterns, dependencies, constraints; note
  security, performance, and best-practice concerns), then write your findings
  to `$WORKSPACE/research.md`.

Launch the tab with `--agent research`, cwd `$PROJECT_DIR`. Wait for it, then
read `$WORKSPACE/research.md` and give the user a brief summary.

## Phase 2 — Plan (tab: Planner)

Write `$WORKSPACE/prompts/plan.md` containing:
- the ticket ID and task description
- instructions to read `$WORKSPACE/research.md` and explore the code in
  `PROJECT_DIR`
- instructions: produce a step-by-step implementation plan — files to change,
  the approach for each step, tests to run, acceptance criteria — and write it
  to `$WORKSPACE/plan.md`.

Launch the tab with `--agent plan`, cwd `$PROJECT_DIR`. Wait for it, then read
`$WORKSPACE/plan.md`.

## Phase 3 — Approval gate (required)

Present the plan to the user (summary plus the `plan.md` path) and ask, using
the question tool:

- **Approve** → continue to Phase 4.
- **Request changes** → collect the feedback, write
  `$WORKSPACE/prompts/plan-rev.md` (the original plan instructions plus the
  feedback), launch a tab named `Planner-rev` with `--agent plan`, wait, re-read
  `plan.md`, and ask again.
- **Abort** → stop. Tell the user the Rex session name and the `WORKSPACE`
  path so they can resume later.

## Phase 4 — Code, fan out 3 (tabs: Coder/<model>)

1. **Pick models.** If the task description ($ARGUMENTS) already names
   providers or models, use those. Otherwise run `opencode models` and ask the
   user — with the question tool — which providers and models to use for the
   fan-out: list the available models grouped by provider and suggest 3
   distinct, coding-capable models from different families as a starting
   point, avoiding the model you are currently running. Confirm the final
   picks with the user; if fewer than 3 suitable models exist, say so.
2. **Probe-verify every pick.** Whichever path produced them — named in the
   task description or chosen with the user — verify each pick before
   creating worktrees:
   - For a pick whose provider has a localhost `settings.baseURL` in
     `~/.config/opencode/opencode.json`, run `curl -sf -m 5 "<baseURL>/models"`
     and confirm the server responds and the pick's model ID appears in the
     response.
   - For a remote provider, confirm the model appears in `opencode models`.
   If a pick fails verification, tell the user and ask whether to fix the
   provider (start the server, load the model) or swap that pick for one that
   passes. Do not create worktrees until every pick is verified or the user
   has accepted a swap.
3. **Create worktrees** so the coders cannot interfere with each other:

       git -C "$PROJECT_DIR" worktree add "$WORKSPACE/worktrees/coder-$i" \
         -b "rex/$TICKET/coder-$i" "$BASE_SHA"        # i = a, b, c

   If a branch already exists, retry with a `-2` suffix, and so on.
4. **Write prompts** `$WORKSPACE/prompts/coder-$i.md`: read
   `$WORKSPACE/plan.md`, implement the entire plan inside the current git
   worktree (your working directory) only, run the available tests, and commit
   everything with the message `"$TICKET: implementation (<model>)"`. Do not
   push. Do not touch the main working tree or the other worktrees.
5. **Launch** all three tabs, each labeled `Coder/<model-slug>` where the slug
   is the model ID with `/` replaced by `-` (e.g.
   `Coder-lmstudio-qwen3-coder-30b`), passing `--model <provider/model>`, with
   cwd set to that coder's worktree.
6. **Wait** for all three blocks, recording each exit code — you may wait for
   them concurrently in one shell command using `&` and `wait`. If a coder
   fails, capture its output, agree the next candidate model with the user
   (respecting any preferences they stated), relaunch that tab, and wait again.

## Phase 5 — Review (tab: Reviewer)

Write `$WORKSPACE/prompts/review.md` containing:
- the `$WORKSPACE/plan.md` path, `BASE_SHA`, and for each coder its worktree
  path and branch
- instructions: for each worktree run `git -C "<worktree>" diff <BASE_SHA> HEAD`
  and inspect the code; judge each implementation against the plan —
  correctness, completeness, code quality, test coverage — pick the best
  implementation (or declare all insufficient), and write the verdict with a
  per-coder critique to `$WORKSPACE/review.md`. Do not modify any code.

Launch the tab with the default agent (no `--agent` flag), cwd `$PROJECT_DIR`.
Wait for it, then read `$WORKSPACE/review.md`.

## Phase 6 — Report and cleanup

Tell the user:
- the Rex session name and the `WORKSPACE` path holding all artifacts
- the winner, its branch (`rex/$TICKET/coder-X`), and worktree path
- how to apply the winner, e.g. review
  `git -C "<winner worktree>" diff $BASE_SHA HEAD`, then
  `git -C "$PROJECT_DIR" merge rex/$TICKET/coder-X`
- ask whether to clean up now (remove losing worktrees with
  `git worktree remove` and delete their branches with `git branch -D`) or keep
  everything for inspection. Only run cleanup the user approves.
