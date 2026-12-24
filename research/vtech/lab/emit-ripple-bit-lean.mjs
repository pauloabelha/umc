// Generate only the *wiring and initial template*. The Lean truth table,
// claim and cost formula are handwritten separately and never imported
// from the JavaScript traversal or observer.
import {rippleBlueprint} from './ripple-alu.mjs';
const x=rippleBlueprint(1);
const pos=n=>n>=0?`.inlet ${n>>1} ${n&1}`:`.exit ${-n-2}`;
const wires=Array.from({length:x.initial.length},(_,i)=>'    ⟨sl, ['+Array.from(x.wire.slice(3*i,3*i+3),pos).join(', ')+']⟩');
console.log(`import Certificate

/-! Exact finite wiring produced by rippleBlueprint(1). See
    emit-ripple-bit-lean.mjs; the arithmetic contract is separate. -/
namespace PriorArt.RippleBitBlueprint
open Certificate

def sl : Component := ⟨2,3,2,[⟨0,0,0,1⟩,⟨0,1,1,0⟩,⟨1,0,2,1⟩,⟨1,1,2,0⟩]⟩

def circuit : Circuit := ⟨[
${wires.join(',\n')}
  ], 3⟩

def template : List Nat := [${Array.from(x.initial).join(', ')}]
def entry (carry : Bool) : Position := if carry then ${pos(x.entries[1])} else ${pos(x.entries[0])}
def aSite : Nat := ${x.cells[0].sites.a}
def bSite : Nat := ${x.cells[0].sites.b}
end PriorArt.RippleBitBlueprint
`);
