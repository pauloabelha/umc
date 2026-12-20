# The UMC Constitution

**Build a computer a child can understand by following a marble. Prove in Lean
that the same construction, with enough memory, can run any program.**

The kit, simulator, proof and paper must describe the same machine. A reader
should be able to pick a step in the proof, find the corresponding assembly,
open it and follow that step all the way down to the moving parts.

These rules govern the search. The [README](README.md#whats-demonstrated)
records what has actually been demonstrated.

## 1. Earn every abstraction

We may specify a desired behavior before we know how to build it. We may
teach it as a property of UMC only once we can explain how the components
produce it. Every lesson must let the learner **predict, follow and change**
something that matters to the result.

Consider a proposed two-bit counter, with the low bit on the right. Starting
at `01`, the marble tips the low gate to 0 and takes its carry exit. For a
moment the gates show `00`. The marble then tips the high gate to 1. At the
completion exit we can read `10`. That intermediate `00` explains why we need
to say *when* an increment has finished.

**Break the carry path.** The assembly must now fail to complete that
increment. If the display still announces success, find the computation
that bypassed the parts. Apply this test to every important abstraction.

An instruction interpreter may predict the answer for comparison. In the
route model, only local transitions and connections advance the marble.
In physics, motion comes from geometry, contact, gravity, joints and declared
drives. Observers may decode and compare. They may never steer, repair,
supply a missing bit or silently switch models.

## 2. Build recursively

Preserve the division of responsibility already present in the repository.

| Layer | Responsibility |
| --- | --- |
| [Component](src/component.js) | Define one reusable primitive at level 0. Specify ports, state, local behavior, geometry and evidence. Runtime state belongs to each instance in an execution. |
| [Composition](src/composition.js) | Group children recursively. Depth is `1 + max(child depths)`, independent of elevation. Each physical instance occurs once in the tree. |
| [Circuit](src/circuit.js) | Connect those same instances. Validate port alignment, direction, occupancy and elevation. Account for every route, including the return. |

Give each assembly a public contract. For each admissible entry and starting
state, specify the exit, state changes, untouched state and when it is ready
again. Derive that contract from its children. A higher level may summarize
a trace. Expanding it must recover the same events and instance identities.

Name the physical carrier of every bit, instruction and pending destination.
Two callers sharing memory must reach the same storage. Before merging paths,
show where any distinction still needed has been saved. Feedback belongs in
the wiring. The component tree stays finite and inspectable.

## 3. Design parts that belong in a children's kit

Start with [stock VTech Marble Rush parts](USEFUL-ITEMS.md) and one circulating
control marble. A motor may restore height. Once started, the machine makes
its own decisions. If a coupling, extra marble or custom part helps, identify
the precise behavior it adds. Keep stock and modified claims separate.

For a new part, show how a child would connect it, see what it does, reuse
it and reset it. Explain how to manufacture it consistently at toy scale.
Reject designs that depend on expert adjustment, exact release timing
or a hidden programmable device doing the computation.

Before a build, set a budget for the intended age and level of adult help.
Count distinct part types, total pieces, sets, cost, table space, height,
assembly time and time to a visible result. Include supports, crossings,
merges and lifts. Price one more cell **with its transport**.

Qualify handoffs at realistic speeds, offsets and settling times. Repeat
without intervention, then rebuild from illustrated instructions. Report
every attempt. A simulated fit remains an estimate until measured on a build.

## 4. Write code another builder can trust

- Give each module one responsibility. Use descriptive names, explicit units,
  small functions and consistent formatting. Explain mechanical assumptions
  and invariants beside the code that depends on them.
- Keep the machine definition independent of rendering, controls and logging.
  Reuse the same topology across backends. Isolate approximations and report
  unsupported behavior explicitly.
- Test each primitive, its connections and the composed behavior. Cover both
  sides of a branch, repeated use, reset, boundary cases and deliberate
  failures. Compare checkpoints with an independent reference. Turn each
  discovered defect into a regression test.
- Keep a clean checkout reproducible. Run `npm test`, `npm run build` and
  checks for the affected backends. Record commands, versions and any checks
  that could not run.

## 5. Document for the child and the next researcher

For every reusable assembly, give the builder a parts list, a labeled drawing,
an initial setup, a prediction to make and a run to follow. Show one change
that makes the outcome different and explain why.

Alongside it, give the researcher the port and state table, operating limits,
failure modes, evidence and reproduction steps. Link the implementation,
tests, traces and Lean declarations. Distinguish manufacturer documentation,
observations, estimates, simulation, physical trials and mathematical proof.
Update these records with the design. Keep superseded results tied to the
version that produced them.

## 6. Prove the construction in Lean

Formalize the primitive transitions and the actual recursive wiring. Define
what a configuration encodes and where a completed step can be observed.
Prove local contracts, prove that they compose, then instantiate those
results on the machine we describe. Assuming a working register or tape cell
leaves its construction open.

The universality theorem must establish all of the following.

1. **Initialization.** Fix a universal interpreter, a finite parts vocabulary
   and a uniform rule for adding blank memory. Encode the program and input
   effectively without precomputing the run. Give an output decoder.
2. **Progress and correctness.** With sufficient space, every reachable
   nonhalting checkpoint reaches its first next checkpoint in a positive,
   finite number of primitive steps. It represents exactly the required
   successor, preserves unrelated memory and leaves the mechanism reusable.
3. **Halt and capacity.** Prove that simulated and source halts agree, with
   the same decoded output, while space suffices. Every finite run prefix
   must fit some finite build. Adding blank storage preserves that prefix.
   Exhaustion has a distinct outcome. Jams and escapes are failures.

Write small named lemmas with meaningful statements, explicit hypotheses
and docstrings. Separate definitions, constructions and proofs. Pin the
Lean toolchain, build the full development with `lake build` and
[audit dependencies](https://lean-lang.org/doc/reference/latest/ValidatingProofs/)
with `#print axioms`. Completed results contain no `sorry`, `admit` or
unjustified axioms.

Check that Lean and the simulator describe the same parts and connections
using a shared description or an explicit correspondence check. State what
remains unverified. A proof about ideal transitions leaves their mechanical
realization to experiment.

## 7. Write the paper as we discover the machine

Make the sequence of definitions and lemmas carry a readable argument.
Introduce each mechanism through the problem it solves. Draw it, follow one
marble through it, state the invariant and explain why it survives composition.
Use the same names and notation in figures, prose and Lean.

A reader should understand the proof without opening Lean and be able to
check each formal claim by its declaration name. Give the construction,
resource costs, prior work, limitations and failed alternatives enough space
for someone else to reproduce and challenge the result.

## 8. Choose the next component by what it would unlock

For each candidate, record the missing behavior, the simplest competing
explanation, the smallest distinguishing experiment and the result that
would make us abandon it. Set acceptance criteria before running the test.
Prefer a reusable mechanism that removes an assumption or makes the kit
smaller, easier to assemble or more reliable.

For example, the [earlier machine](SEVEN-INSTRUCTION-MACHINE.md) returned
correctly because its callers alternated. Try callers `A, A, B`. A gate
that merely alternates fails on the second call. One short sequence exposes
what a long successful run could hide.

Keep the architecture open. Preserve negative results and record any change
to these rules with its reason. We finish when the proof covers the design
and a child can run a finite version of it. Demonstrate two programs on the
same input and one program on different inputs without rebuilding. The child
should be able to explain a decision by pointing to the parts.
