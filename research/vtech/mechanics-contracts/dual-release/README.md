# Two distinct marbles at a proposed rocker: timing diagnostic
See DUAL-PROTOCOL.md, frozen before execution; same isolated source and
read-only instrumentation as sibling rocker-readiness/. Source dependency
hashes and reproduction instructions there. Copy dual.mjs into that
instrumented archived project directory and run node dual.mjs.

66 cases: 11 release delays × 3 common inlet offsets × 2 initial poses.
All 30 at 50–250ms were inadmissible as the first marble center was less
than one diameter from the proposed second insertion. The second marble
was NOT inserted. 36 admitted cases at 300,400,500,600,700,800ms all passed
ordered opposite exits and final sampled readiness. In 30 of those, the
second release precedes the first exit (300–700ms); at 800ms the first
marble had exited. No mechanism reset, no hidden ball steering after
release; actual simultaneous two-ball collision dynamics in the model.
The initial launch is an external bench intervention, not a stock feeder.
These results do not prove a lower or upper safe arrival bound, monotonic
timing property, arbitrary multi-ball schedule, full clearance, robust
hardware, or any stochastic reliability. Important distinction: an inlet
release may precede an exit safely due to transport latency; enforcing
readiness before any other upstream release is sufficient but potentially
overrestrictive. Timing contracts must name the interaction boundary,
not conflate source release with entry into the actual switch's contact
region. Verify the actual input feeder geometry and contact boundary
before attempting a general compositional theorem. Retain all rejected
insertion cases.
