# Uniform memory extension in the native Bickford-basis reconstruction

The shared source tape is one-sided (natural-number addresses); the left
boundary is not removed by adding cells on the right. The underlying
program has a fixed finite number n of states; each newly installed blank
cell repeats the same independent 3n-mouth ring and fixed program-wiring
pattern. This extends the independently reconstructed Bickford basis,
not a claim about the original 2014 netlist.

## Literal primitive-prefix preservation

`BickfordExtension.widenPhase` embeds the current cell index and appends
blank native rings to the passive store. An active ring is unchanged.
`widen_advance` proves that each actual switch/wire event on a valid old
interval commutes with this embedding. The only excluded endpoint is
an exhausted-capacity observation, since appending cells might turn a
previously unavailable right neighbor into a valid one.

`widen_primitive_prefix` inducts over the individual native events:
a finite path ending at a non-capacity phase executes in exactly the
same number of events on every wider board and reaches the widened
phase. Every old physical ring record agrees; additional cells remain
blank. This includes an active intermediate phase, not just completed
source instructions.

`widen_compile` identifies the widening of an actual compiled board with
the compilation of its blank-extended source input.
`widen_initialized_prefix` combines these theorems for an ordinary
initialized run. `widen_related` shows the ready source/target relation
is likewise preserved.

## Every finite ordinary unbounded-source prefix

The shared `Pitt.UnboundedPath` models finite prefixes of a natural-address
source machine without a finite right boundary. In the Bickford-source
bridge the finite control table is fixed and has exactly n states.
`transition_fits` and `refit_rows` prove that every successful instruction
of that translated table stays within this same finite state vocabulary.

A finite initialized board cannot represent arbitrary infinite nonblank
input; the theorem assumes finite initial nonblank support. For any
finite ordinary prefix, choose capacity covering that support, the
initial head, and all visited head positions.
`crop_step` proves each unbounded source instruction commutes with
restriction to that sufficient finite interval. `crop_prefix` composes
those steps. `support_path` establishes the unvisited suffix remains zero,
and `crop_view` proves that zero extension reconstructs the full source
configuration.

The theorem `every_finite_shared` then constructs a finite Bickford board
at this capacity and invokes the checked primitive trace construction.
For k source steps it supplies a native finite trace of at most
(2τ+4)k switch/wire events, where τ=9n+8. The final actual retained board is
related to the restricted source, and the zero-extended final tape and
running head/state are exactly the unbounded source configuration.
No input or output is precomputed by the runtime. The existence proof
merely establishes a sufficient capacity for the given finite prefix.

This is a uniform program-specific ideal tape family; it is not a fixed
stored-program interpreter theorem. Terminal halt and capacity are
distinguished separately by the native observation result, and the
no-write halt convention is implemented explicitly. Physical power,
lifting, geometry, transport qualification and real dynamic expansion of
a build are not established by these mathematical tape extensions.

## Reproduction

```sh
lake env lean BickfordExtension.lean
```

Lean 4.24.0 checked the module. All audited conclusions depend only on
standard Lean axioms (propext and Quot.sound); no custom axioms or admitted
goals.
