# Feature

Own the design. Trace, shape, implement, verify.

1. **Trace the affected subsystem** and name the data shape first: types,
   state transitions, and invariants. Prefer a typed model, state machine, or
   registry over scattered conditionals.
2. **Settle the shape.** If multiple valid designs exist and the choice
   matters, use `arena` or a `reviewer` subagent before committing. Otherwise state
   the design and why it fits.
3. **Write the throughput checkpoint** as four todo items. Mark genuinely
   inapplicable dimensions with `n/a: <reason>` instead of deleting them:
   - Blocking first steps
   - Independent workstreams (disjoint files can parallelize via `swarm`)
   - Shared mutable state (split or serialize)
   - Smallest safe decomposition (or why one worker is best)
4. **Implement in small verified units.** Use `writer` subagent(s) with exact
   scope, named data shape, and success criteria. Commit each unit once green.
5. **Verify on the matching surface.** Add or update tests for observable
   behavior and run checks. "Inconclusive" or wrong-surface is not a pass.
   When tests guard behavior, list each distinct part of the change they
   guard; the `writer` kickoff requires each test to FAIL with its part
   reverted and PASS with it restored, at the layer the part lives in. A
   lower-layer test does not substitute.
6. **Report:** what was built, choices and why, throughput checkpoint, open
   decisions, verification evidence.
