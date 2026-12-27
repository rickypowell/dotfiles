# Principles

- **Prove It Works.** Verify against the real artifact after the task, before
  declaring done. Not "it compiles."
- **Fix Root Causes.** Trace each symptom to the first place the system went
  wrong and fix it there.
- **Laziness Protocol.** Bias to deletion and the smallest change that solves
  the problem.
- **Foundational Thinking.** Decide core types and data structures before logic.
- **Model the Domain.** Encode domain rules in a model, state machine, table,
  or boundary instead of scattered conditionals.
- **Guard the Context Window.** Route bulk work to subagents; keep summaries
  in the main thread.
- **Explain the Number.** Before trusting a measurement, find what limits it
  and rule out that it measured something else.
- **Attack the Premise.** When fixes sharing one premise keep failing, test
  the premise directly before writing another fix.
- **Minimize Reader Load.** Collapse layers and hidden state; revert changes
  that do not make the code easier to trace.
- **Encode Lessons in Structure.** The second time you write the same rule,
  encode it as a lint, flag, check, or script.
