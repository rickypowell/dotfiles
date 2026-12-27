# Refactoring

Own the contract. Structure changes; behavior does not.

1. **Pin the behavior contract first.** Write a characterization test,
   snapshot, or equivalence script capturing current behavior before any
   structure moves. If the area has no coverage, write the pin first. Type
   check and lint are not a pin.
2. **Name the target shape** (module layout, types, call graph) and what
   branches or invalid states it removes. If it crosses a function boundary,
   settle the shape before editing. The reshape must reduce reader load, not
   add indirection.
3. **Subtract before adding.** Delete dead code, collapse one-caller wrappers,
   and remove redundant validators. Keep the smallest change that reaches the
   target shape.
4. **Move in small behavior-preserving steps**, keeping the pin green after
   each. Migrate every caller and delete the old API in the same wave. Delegate
   mechanical edits to a `writer` subagent with exact scope and names.
5. **Prove behavior is unchanged** on the real artifact: diff old-vs-new
   outputs, replay a baseline, or smoke-run. Not "it compiles."
6. **Confirm the change is worth keeping.** If the diff does not lower reader
   load somewhere, revert it. Split out any discovered bug or missing feature
   and ship the structural change first.
7. **Report:** structure changed, pin held, equivalence proof, reader-load
   delta, what shipped and what was reverted. No new behavior.
