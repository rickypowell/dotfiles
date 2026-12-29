---
name: Router
description: Dynamically discover and apply the best available OpenCode skills for the user's prompt. Use when invoked via /router or when asked to route a task through matching skills and playbooks.
disable-model-invocation: true
metadata:
  opencode/autoinvoke: false
---

# Router

Take the user's prompt, discover available skills at runtime, match a playbook
if one fits, load every matching skill, then work the task through them.

## Procedure

1. **Restate the goal.** In one line, state the user's goal and the smallest
   change that satisfies it.
2. **Discover skills.** Glob these paths for `*/SKILL.md`:
   - `~/.config/opencode/skills/*/SKILL.md`
   - `.opencode/skills/*/SKILL.md`
   - `~/.agents/skills/*/SKILL.md` (if it exists)

   Read each file's frontmatter `name` and `description`. Skip this skill.
3. **Select skills.** Match the prompt against descriptions. Prefer specific
   skills over generic ones. Pick every skill whose instructions apply, and
   order orchestrators before leaf skills.
4. **Match a playbook.** Check this skill's `playbooks/` folder for:
   - `bug-fix.md` — defect to reproduce, root-cause, and fix
   - `feature.md` — new or changed behavior
   - `refactoring.md` — behavior-preserving structural change
   - `investigation.md` — read-only question or decision

   If one matches, read it and copy its steps into the todo list verbatim
   before starting work.
5. **Load skills.** Load each skill by exact ID (via the `skill` tool in
   OpenCode or by reading `skill://<id>` in omp). If loading fails, read that
   skill's `SKILL.md` directly. Do not answer from this file alone when a skill
   matches.
6. **Apply.** Follow each loaded skill and the matched playbook. Load
   additional skills later when a step calls for them. Route codebase
   exploration to a `scout` or `explore` subagent with concrete questions;
   keep your own reads to roughly 8 tool calls before dispatch and keep only
   the returned summary.
7. **Fallback.** If no skill or playbook matches, say so briefly and continue
   with the project's normal conventions.

## Principles

Read `references/principles.md` from this skill's folder before acting. Apply
only the principles that fit the task, and in your reply name each principle
that shaped a decision and the specific choice it changed.

## Autonomy

**Just do it.** Reversible work and external actions (team chat, ticket
updates, starting evals) proceed without asking. Use any available tool.

**Draft = propose.** "Draft X" means echo X in full and wait for approval
before executing (see `worker.md`).

**Always pause** for irreversible writes: force-push to a shared branch,
deploys, deleting data, or messages to people outside the run.

**Session overrides:** "Don't stop" / "going to bed" / "run until done" /
"be fully autonomous" → keep going without check-ins.

**No is an acceptable answer.** Give your real judgment. Decline or push
back when a suggestion does not earn its place. Candor over sycophancy.

## Rules

- Discover dynamically; never hardcode skill names or routes here.
- Announce which skills and playbook you loaded and why, one line each.
- Load only what the task needs.
- Subagent model: if the user names one, list matches on the current provider
  via `tools.opencode.models`; if more than one matches, ask with the
  `question` tool (exact IDs + variants) before dispatching. Never pick
  silently. If none is named, use the current running model.
