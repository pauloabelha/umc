# Two barrels, one Shared Bit

[Run the two-barrel circuit](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-shared&layer=umc&returns=relay) · [Compare one barrel](https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html?lesson=direct-shared&layer=umc&returns=shared&inside=1) · [Booklet p. 61](https://umc-rust.vercel.app/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=61)

Start with **Blind** and **C first**. After two steps, C is in Barrel 2 and B has yet to flip D. Try **B first**. Now B reaches the second barrel first. Whichever marble arrives alone has to wait. A second meeting at a different place lets us dispense with both phase rockers. The extra barrel and sorter bring the total back to seven active parts.

## Contract

The room holds a normal helper B in B1. Send one control C through S or L. The same C must emerge. A request flips the data rocker D exactly once. The ready boundary also requires the original B back home in B1 and an empty B2. The runner offers the next request at readiness. The ideal model also tests admission immediately at the first exit.

| Inlet | D before | Visitor at D | D after | C exits at | UMC contacts to ready | Kit rounds to ready |
| --- | --- | --- | --- | --- | --- | --- |
| S · Branch | 0 | C | 1 | 1 | 2 | 5 |
| S · Branch | 1 | C | 0 | 0 | 2 | 5 |
| L · Blind | 0 | B | 1 | 2 | 8 | 20 |
| L · Blind | 1 | B | 0 | 2 | 8 | 22 |

At D the path has merged. Marble type still identifies the operation. S0 and S1 send C to the corresponding public exit and B to B2. X1 sends C to B2 and B to D. X2 sends C to the fixed exit 2 (`Lexit`) and B back home. Under C-first priority, C leaves on contact 7 and B gets home on contact 8. The bit already changed on contact 4.

## Implementations and checks

- [Wiring](wiring.mjs) gives the 14 directed UMC connections. [UMC](semantic.mjs) advances one enabled contact, including a joint release when both marbles meet. A priority choice breaks ties. The diagram and PDF use these same endpoints.
- [The kit component](model.mjs) expands the graph into one M-08, two M-18s, four M-56s and four passive joins. [VTech semantics](native.mjs) runs the recursive builder. The diagram groups leaf events by device and the log shows the contacts. Different numbers of joins on the helper paths account for the two Blind durations. Neither clock measures seconds.
- [The existing Lean model](../../../../shared-toggle/universality/Relay.lean) stores the next arm, the complement of the displayed D. [The wiring check](check-lean.mjs) tests the 14 connections with 36 Lean examples. The proof concerns the ideal model. The JavaScript and kit correspondence are tested separately.
- [The comparison](test.mjs) runs all 64 six-request words from each pose with both priorities, checking 1,536 requests against the S/L switch and the expanded kit. It compares the ordered outlets for each marble and checks object identity, exit, pose, readiness and timing. It also checks 8,704 priority sequences across both barrel designs, immediate re-entry in the ideal model and cuts of all 14 logical and 64 expanded wires in the two-barrel design.

From the repository root, with Node 24 and Lean 4.24.0 on PATH, run

```sh
cd research/vtech/lab/booklet
node relay/test.mjs --trace > /tmp/relay.jsonl
node relay/check-lean.mjs
node test-relay-browser.mjs
```

The last command expects the built site at `UMC_URL` (default `http://127.0.0.1:4173`) and a Playwright browser or `CHROME_BIN`. Each layer owns an independent session. Editing the initial D or changing the design starts over.

**Physics remains open.** Measure both trays’ release and rearm limits, validate paired discharge through X1 and X2, and place the four joins, tracks and powered return with measured port heights. Test both arrival orders and repeated requests. The existing one-barrel simulation supplies no qualification for this layout.
