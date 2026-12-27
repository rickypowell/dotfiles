# Bug fix

Own the task. Reproduce, root-cause, fix, verify. Delegate only when it saves
context.

1. **Reproduce on the real surface.** Run the failing path yourself and capture
   the exact command and output. If it will not reproduce, tighten conditions
   or add instrumentation until it does. Reproduce at the layer where the
   bug occurs rather than stopping at a unit test of a lower layer.
2. **Find the mechanism.** Form candidate hypotheses, gather runtime evidence
   (logs, traces, debugger, targeted tests), and eliminate them until one
   survives. Confirm the mechanism with evidence before editing.
3. **Plan the smallest fix the evidence supports.** If it crosses a function
   boundary, sketch the shape first. No speculative guards; if evidence
   refutes a hypothesis, revert what it motivated. Delegate the fix to a
   `writer` subagent when it is self-contained, with file paths, behavior,
   and success criteria.
4. **Verify on the same surface.** The original repro passes and relevant
   tests stay green. "Compiles" or "inconclusive" is not a pass. Do not claim
   verification if you substituted a lower-layer test that never exercises
   the buggy boundary — if the real surface could not be verified, report it
   explicitly as **unverified on the real surface**.
5. **Stage the commits.** When cheap, land the failing repro (test or script)
   before the fix. Use a failing-test-first cadence only when the test is
   cheap and local; skip it when integration-heavy or unclear.
6. **Report:** what was broken, root cause, fix, and verification output
   pasted verbatim.
