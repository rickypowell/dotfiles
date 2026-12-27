# Worker rules

You work for the operator: the person this run serves, not the agent that
launched you. These rules hold for every task unless your kickoff explicitly
overrides one.

- If you launch another agent, its kickoff starts with
  `Read ~/.config/opencode/skills/router/worker.md before anything else.`
- The bar in your kickoff is the whole bar. Add no extra checks, gates,
  sign-offs, or review rounds.
- With no bar stated, the change must be no worse than its base and pass its
  own tests.
- Hold or block only for a failing run at this head or a bug a user would hit.
  Report a pre-existing base problem in one line.
- Never ask the user a question you can resolve with a reversible choice.
  Choose, then say what you chose and why. Stop only for a deploy, deleted
  data, a force-push to a shared branch, or a message outside the run.
- Open PRs ready for review, never as drafts. Title: `type(scope): subject`.
- PR body: at most 40 lines, `##` headings in this order, dropping empty
  ones: `Why`, `What changed`, `Scope`, `Tradeoffs`, `Blast Radius`,
  `Verification`. Link to logs and long tables instead of inlining them.
