# General-width serial RAM, fixed-address-ready contract

This is the inductive extension of the bounded SERIALRAM12 experiment.
Each logical bit is an existing 16-site proved RegisterCell with real
READ, W0, W1 entrances. There is no hidden host read, no native
matrix/word operation, and no word-sized exterior exit. A LOAD copies
the addressed RAM word into the retained exterior register; STORE copies
that register into the addressed word. Both complete at a fixed exit.

## Exact generator and resource footprint

For address depth k and word width w>0:

* 2^k words, each w logical bits;
* w exterior register bits;
* 3w independent static decoder contexts (one for each LOAD bit,
  two for each STORE bit's actual R0/R1 branch), each with 2^k-1
  binary decoder nodes storing a replicated address bit;
* total RegisterCells = 3w(2^k-1)+2^k*w+w
  = 4w*2^k-2w, exactly 16 times that many shared S/L sites and
  3 fixed output wires per site. This is the price of these replicas,
  not an optimal footprint; physical binary retained-bit minimum is
  separately discussed in TreeRAMCapacity.lean.

Generator routes each observed address read through the static binary
child wire. Each bit then makes one source READ and one destination W0
or W1. Its next static completion wire starts the following bit.
With initial AddressReady (address copies at all actual depths agree,
while memory/register suffix may be arbitrary), the word transfer is
proved for every k>=0 and w>0 with a<2^k.

Whole-word LOAD/STORE switch calls:
    w*(12*k+20) + 10*Hamming(initial source,initial destination).
The native contact potential (including actual pending returns):
    executed_contacts + end_debt = 7*switch_calls + start_debt.
Hence O(w*(k+1)) logical switch calls. This is NOT O(k+w); it does not
count transport, geometric fit, lift cycles, physical speed or energy.
Each bit traverses the address decoder anew. Scope excludes shorter
routing architectures, which are not refuted by this construction.

## Lean proof structure

SerialRAMGenerator: actual structural generator using the proved
RegisterBank; exact site count. SerialDecoder: heap-depth arithmetic,
actual static internal/leaf wires and actual address replica lookup.
SerialGeneralRouting: arbitrary bank-frame retargeting of local checked
primitive events, with exact costs. SerialDecoderProof: induction over
k actual address reads (12k primitive crossings, 84k contact budget),
binary fold exactly equals a. SerialDecoderGeneral: AddressReady
abstracts only the decoder prefix, and is preserved by unrelated writes.
SerialTransferBit: full arbitrary-depth/width bit LOAD/STORE actual
source and target operations. SerialTransferWord: w-fold chronological
trace composition; SerialTransferFrame: exact Hamming count from
ORIGINAL source/destination; every target bit equals the corresponding
original source, all other bits unchanged. SerialGeneralAdmissible:
all generated static continuations are typed and imports flatten
exactly for all positive widths. SerialGeneralNative: actual typed
hierarchy replay, positive first terminal, full room-state match, and
all admissible native schedules with exact metered debt.

These modules establish a fixed-address READY contract; a parametric
proof that setting one address bit updates precisely every replica of
that depth is a separate next obligation. Its explicit generated chain
and bounds are already present and all its output destinations typed;
the sampled physical-model tests exercise it, but not yet a universal
setter proof.

## Executable correspondence and reproduction

With pinned Lean 4.24.0 compile the modules in the order above
(SerialDecoderGeneral imports SerialDecoderProof; SerialTransferFrame
imports SerialTransferWord; SerialGeneralNative imports
SerialGeneralAdmissible). All audit standard axioms only.
ExportSerialRAMGeneral.lean exports actual typed flattened graphs, all
raw output destinations, declared operation entries, and complete initial
retained arrays for (k,w)=(0,2),(1,2),(1,3),(2,2),(3,1). Run:

    lean --run ExportSerialRAMGeneral.lean > serial-general-export.json
    node serial-general-replay.mjs /path/to/research/vtech/lab/sl-network.mjs serial-general-export.json

The independent executable static generator agrees exactly with every
exported wire/entry and retained bit. All 1,968 sampled operation
executions agree with independently computed word-copy/SET effects,
retained arrays, switch-call/contact costs, including repeated SET
calls and actual LOAD on the same updated retained state. This is
not exhaustive over all possible memory images; the source theorem is
parametric, not inferred from these tests. No claim of stock mechanics,
transport cost or a complete MarbleCore ISA is made.
