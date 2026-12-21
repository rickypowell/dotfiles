---
description: Retrospective over rex-workflow runs — model win rates, failure causes, phase durations
agent: build
---

You run `/retro`: a retrospective over past rex-workflow runs, so Phase 4
model selection in `/rex-r-p-c3` is driven by evidence instead of guesswork.
This command observes and recommends only — the single file you write is the
retro report. Never modify run artifacts, the OpenCode database, or workflow
commands.

## Inputs

Optional filter supplied with the command: $ARGUMENTS

- Empty → analyze every run.
- A ticket/run name (e.g. `example-1`) → analyze only that run.
- `last <N>` → analyze the N most recent runs.

## Data sources

1. **Run artifacts** — `RUNS="${REX_WORKFLOW_HOME:-$HOME/.rex-workflow}"`.
   Each subdirectory is one run named after its ticket (e.g. `example-1/`),
   holding `research.md`, `plan.md`, `review.md`, `prompts/`, `worktrees/`.
   A run without `review.md` was aborted before the review phase.
2. **OpenCode session database** — `~/.local/share/opencode/opencode.db`
   (SQLite). Always open it read-only. Two tables hold sessions:
   - `session_v2` — recent sessions; query this first
   - `session` — older sessions; fall back to it when `session_v2` has no match
   Columns you need: `title`, `model` (JSON like
   `{"id":"...","providerID":"..."}`), `agent`, `time_created` / `time_updated`
   (epoch milliseconds), `cost`, `tokens_input`, `tokens_output`.
   Phase sessions are titled `<ticket> <phase>` — e.g. `example-1 Research`,
   `example-1 Plan`, `example-1 Coder-a`, `example-1 Review` — because
   `/rex-r-p-c3` launches them with `--title "<TICKET> <phase>"`.
3. **Deep-dive export** — for one session,
   `opencode session export <session-id> --sanitize` prints the full
   transcript as JSON. Use it when you need to know *why* a session failed.

## Procedure

### 1. Collect runs

List the subdirectories of `$RUNS` and apply the $ARGUMENTS filter. If there
are no runs, tell the user and stop.

### 2. Match sessions to runs

For each run ticket, query the database for sessions titled
`<ticket> <phase>`:

    sqlite3 "file:$HOME/.local/share/opencode/opencode.db?mode=ro" \
      "SELECT id, title, model, agent,
              datetime(time_created/1000,'unixepoch','localtime') AS started,
              (time_updated - time_created)/1000 AS seconds, cost
       FROM session_v2
       WHERE title LIKE '<ticket> %'
       ORDER BY time_created;"

If nothing matches, repeat against the `session` table. More than one session
with the same title (e.g. two `Coder-a` rows) means that coder was retried —
the later batch replaced the earlier one. Count retries; they are failures
worth reporting.

### 3. Extract per-run facts

For each run, gather:

- **Winner** — parse `review.md` for `## Verdict: Winner: **coder-X**`
  (or an all-insufficient / no-verdict outcome).
- **Coder → model mapping** — from the database, the model of the *latest*
  `<ticket> Coder-X` session per coder letter (retries overwrite the worktree,
  so the last batch is the one that was reviewed). If the run's prompts or
  worktrees reveal the project directory, cross-check the winner's commit
  message on branch `rex/<ticket>/coder-X` (`<ticket>: implementation (<model>)`).
- **Phase durations** — seconds per phase from the query above.
- **Cost and tokens** — from `cost` and `tokens_*`. Local models report 0;
  say "local (no cost data)" rather than counting them as free.
- **Outcome** — completed / aborted before review / plan rejected at the gate.

### 4. Analyze failures

For each failure or retry, classify the cause from evidence:

- **Timeout** — duration at or near the wait limit (30m for
  Research/Plan/Review, 2h for Coders).
- **Credits/quota/provider error** — export the session
  (`opencode session export <id> --sanitize`) and look for error text about
  credits, rate limits, or provider failures.
- **Bad plan** — `review.md` rejects every implementation, or the plan was
  rejected at the approval gate.
- **User abort** — sessions stop after some phase and `review.md` is missing.

If the evidence is inconclusive, write "unknown" — never guess.

### 5. Write the report

Write `$RUNS/retro-$(date +%Y-%m-%d).md` (same-day runs overwrite) with:

- **Summary** — runs analyzed, date range, one-line outcome per run.
- **Model leaderboard** — per model (and provider): fan-out appearances,
  wins, win rate, average duration, average cost. Sort by wins, then win rate.
- **Failures** — run, phase, model, cause, and the evidence for each.
- **Phase durations** — min / median / max per phase across runs.
- **Recommendations** — concrete Phase 4 model picks the data supports
  (e.g. "prefer provider X for coder fan-outs; avoid Y on large repos — 2 of
  3 runs timed out"), plus workflow tweaks if warranted (wait limits, retry
  policy, prompt fixes). State the sample size: with fewer than ~5 runs,
  label recommendations as preliminary.

### 6. Report to the user

Present the leaderboard, top failures, and recommendations in chat, and point
to the report file. Then offer — do not apply — two follow-ups:

- Patching Phase 4 of `~/.config/opencode/commands/rex-r-p-c3.md` to encode
  the evidence-based model picks.
- Re-running `/retro` after the next batch of runs.

## Rules

- Read-only everywhere except the report file.
- Keep the report under ~150 lines; prefer tables over prose.
- If the database is locked by a running server, retry once, then fall back
  to `opencode session list` / `opencode session export`.