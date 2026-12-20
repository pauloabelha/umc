import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
const source = readFileSync(new URL("../counter/compiled-counter.mjs", import.meta.url), "utf8");
const end = source.indexOf("const words = [");
assert(end > 0);
const module = source.slice(0,end) + "\nexport {bank, passage, initialize};";
const {bank, passage, initialize} = await import("data:text/javascript;base64," + Buffer.from(module).toString("base64"));
const list = xs => "[" + xs.join(", ") + "]";
const tagNames = ["P0", "P1", "X0", "X1", "Y0", "Y1"];
const exitNames = new Map([["out:inc-ok", "incremented"], ["out:dec-positive", "decremented"], ["out:zero", "zero"], ["out:overflow", "overflow"]]);

const renderVisit = ({port, old}) => {
  const [, name, i, mode] = port.match(/^([ABPXY])(\d+)([TS])$/);
  const index = name === "A" || name === "B" ? 6 + 2 * Number(i) + (name === "A" ? 0 : 1) : tagNames.indexOf(name+i);
  assert(index >= 0);
  return `(${index}, ${mode === "S"}, ${Boolean(old)})`;
};
console.log("/- Generated from the archived literal tagged JavaScript graph. -/");
console.log("import TaggedTrace\n\nnamespace UMC.CounterTagged\n");
let count = 0;
for (const cmd of ["INC", "DEC"]) {
  for (let width = 1; width <= 3; width++) {
    for (let k = 0; k < 2 ** width; k++) {
      const word = Array.from({length:width}, (_, i) => Boolean((k >> i) & 1));
      const state = initialize(width,k);
      const result = passage(bank(width, true), state, cmd);
      const out = exitNames.get(result.exit);
      assert(out);
      const input = `(start .${cmd.toLowerCase()} ${list(word)})`;
      const tag = "⟨" + tagNames.map(p => Boolean(state[p])).join(", ") + "⟩";
      const bits = list(word.map((_,i) => `⟨${Boolean(state[`A${i}`])}, ${Boolean(state[`B${i}`])}⟩`));
      console.log(`example : trace ${result.trace.length} ${input} =`);
      console.log(`    ${list(result.trace.map(renderVisit))} := rfl`);
      console.log(`example : run ${result.trace.length} ${input} =`);
      console.log(`    some (.done .${out} ${bits} ${tag}) := rfl`);
      count++;
    }
  }
}
assert.equal(count,28);
console.log("\nend UMC.CounterTagged");
