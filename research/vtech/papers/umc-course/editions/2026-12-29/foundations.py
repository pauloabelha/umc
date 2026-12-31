"""What grows, what the two Lean constructions show, and what a run tests."""
import gzip
from flow import *
from writers import writer_tapes, writer_inputs
from component_records import universal_record
from rf import replace_switch

U=GIT+'research/shared-toggle/universality/'
MINSKY='https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf'
AUDIT=SOURCE+'audit/'


def universal(b):
    b.chapter('universal','Universality')
    b.ix('Universality')
    b.p('The two-bit loop records the number of laps modulo four. Starting from 00, it reads 01 after one lap and again after five. A third bit separates those cases, but one lap and nine then agree. In general, a binary counter with N bits repeats its reading after 2<super>N</super> increments.')
    b.p('The six-switch counter of Chapter 9 accepts arbitrarily long sequences of requests. At every return the two copies of each bit agree and the auxiliary switches are clear. That leaves four possible stored counts, however many requests have been processed.')
    b.ix('Finite-state machine')
    b.note('Bound  /  A fixed board',
        'The ideal board is a finite-state machine. Its complete configuration consists of the position of the control marble and the values of the switches. With P positions and N binary switches, there are at most P × 2<super>N</super> configurations. With deterministic rules and no further input, revisiting a configuration repeats the entire subsequent path. The model omits speeds and shaft angles.')
    b.p('The '+b.ref('exchange','cup experiment')+' can distinguish a READ before a FLIP from a READ after it. A single RF-bit already does that. Give it a fixed collection of companions and it still obeys the finite bound. The experiment identifies a property required for our shared memory. A proof of universality must also explain how to reach more storage and how a program selects the next operation.')
    b.ix('Unbounded memory')
    b.p('A universal marble computer can run a different program on the same wiring by changing the initial switch settings. Its storage must be extensible. We specify one section of track and repeat it along a line. The wiring and blank state of each new section are fixed in advance, so extending the line supplies no information about the answer.')
    b.h('Encoding several counters in two')
    b.ix('Prime encoding')
    b.p('First consider a machine with two counters that can each hold any nonnegative integer. A finite program specifies the next instruction after INC and the two possible successors of DECJZ. How could such a program operate on three independent counts x, y and z?')
    b.p('Store 2<super>x</super> × 3<super>y</super> × 5<super>z</super> in the first counter and leave the second at zero. This <b>encoding</b> assigns a distinct product to each triple by unique prime factorisation. The triple (0, 0, 0) has product 1.')
    b.block(table(['x','y','z','Factors','Packed value'],[
             [0,1,1,'3 × 5',15],[1,1,1,'2 × 3 × 5',30],[2,1,1,'2 × 2 × 3 × 5',60]],
             [.47,.47,.47,1.68,1.15],rh=27,mono=[0,1,2,3,4],highlight=[1]))
    b.p('Increasing x by one doubles the product and leaves the exponents of three and five unchanged. The available instructions alter a counter by only one unit. To double the product we use the second counter for temporary storage.')
    b.p('Apply DECJZ to the first counter. After each successful decrement, increment the second twice and repeat. On Zero, transfer the contents of the second back to the first one unit at a time. For example, 15 successful decrements give 30 increments. The second counter ends at zero.')
    b.p('To implement DECJZ on x, remove units from the first counter in pairs. Increment the second once per complete pair. If Zero occurs on the first attempt of a pair, the product was even. Transfer the quotient back. Dividing by two has reduced x by one.')
    b.p('If Zero occurs on the second attempt, the product was odd and x was zero. The two tests have separate exits, so the path itself records the remainder. For 15 we have seven pairs and one unit already removed. Restore one unit, then two for each of the seven. The Zero exit must return the original 15, preserving y and z.')
    b.note('Invariant  /  Division by a fixed prime',
        'For divisor p, after removing complete groups and part of the next one, the original product equals the remaining count plus p times the temporary count plus the partial group size. That last number is less than p, so a finite choice of program locations can record it. A nonzero remainder requires restoration. Exact division removes one factor of p.')
    b.ix('Minsky, counter machines')
    b.p('The same construction assigns a distinct prime to each of any fixed number of registers. It explains the reduction in the number of counters in Minsky’s two-register theorem. The theorem states that a finite program with two unbounded counters and suitably encoded inputs can simulate a Turing machine. The packing argument alone leaves open how to simulate its tape. Moreover, even 15 lies outside the range of our two-bit board.')
    b.h('Representing a tape on the track')
    b.ix('Tape')
    b.p('A marble can simulate a Turing machine by moving between neighbouring copies of a circuit. For the machine we consider here, the <b>tape</b> consists of squares numbered by all the integers, each holding a 0 or a 1. Zero denotes a blank. A head selects one square at a time.')
    b.ix('Turing machine','Configuration')
    b.p('The machine has finitely many states. Its table gives one instruction for each state and scanned bit. An instruction writes a bit, moves one square left or right and enters a specified state, or it halts without changing the tape. The state, head position and entire tape form a <b>configuration</b> of this binary Turing machine.')
    b.p('A single table entry may require many switch visits. Call this sequence a transaction. We must identify the configurations at its two ends and prove that the marble can reach a terminal only by completing a halt instruction. Correct outputs on terminating examples alone would leave open the possibility of a false halt.')
    b.ix('Direct compilation','Terminal')
    b.note('Statement  /  Direct compilation',
        'For each finite binary machine table M, the compiler builds a circuit repeated at every square. Load the tape bits, initialise the auxiliary switches, and put the marble at the inlet for the initial head position and state. It reaches a terminal, an exit with no successor, exactly when M halts. The terminal specifies the final absolute head position and state. The store represents the entire final tape, with all auxiliary switches restored. Nontermination is equivalent to the existence of paths of every finite length.')
    b.h('Reading a shared tape square')
    b.ix('Site')
    b.p('Each square contains one switch for its symbol. A <b>site</b> is a numbered switch in the circuit. We store the bit as the arm the symbol switch will select on its next Branch visit. That visit reports the old bit and flips it. Because every state uses the same inlet, neither exit alone identifies the state that requested the read.')
    b.ix('Return marker')
    b.p('Assign a separate return marker to each path that can request a read. We call such a path a caller. Before the paths merge, the caller sets its own marker. The old symbol selects one of two return lanes. In that lane the marble tests the markers in order until it finds the set one. It clears this marker and takes the continuation for that caller and lane.')
    b.p('The lane supplies the old symbol and the marker supplies the caller. The continuation can therefore depend on both. Testing a clear marker must leave it clear. Finding a set marker must clear it, since the next transaction may enter in a different state.')
    b.note('Construction  /  The marker',
        'Each lane has its own copy of the marker bit. A clear copy flips to 1 when tested. A second visit restores 0 before the search continues. A set copy flips to 0, and a Blind visit clears the other copy. Two auxiliary pairs per copy route the setting and clearing operations. The two copies and eight auxiliary switches occupy ten sites. The local proof checks both lanes and the restoration of every auxiliary switch.')
    b.p('If the scanned bit was 0 and the instruction writes 1, the read has already made the required change. The continuation leads to the next square. If the instruction writes 0 instead, the marble must visit the symbol switch again. For this purpose each state has a second caller.')
    b.p('The second read restores the original bit. If this read reports 1, the first must have reported 0, and conversely. The second caller’s return wires use that fact to select the original instruction. A halt also uses two reads, preserving the scanned bit before the marble reaches the terminal.')
    b.block(table(['Scanned','Instruction','First flip','Second flip','Final bit'],[
        ['0','Write 1','0 → 1','None','1'],
        ['0','Write 0','0 → 1','1 → 0','0'],
        ['0','Halt','0 → 1','1 → 0','0']],[.94,1.17,1,1.25,.85],rh=23,mono=[0,2,3,4]))
    b.ix('Invariant','Halting')
    b.note('Invariant  /  At each simulated boundary',
        'At the start of a transaction the marble is at the first inlet for the current state in the square under the head. Each symbol switch holds its tape bit. All markers are clear and every auxiliary switch has its prescribed value. A move restores these conditions at the next square. A halt preserves the tape and takes the marble to a terminal.')
    b.note('Proof  /  From the machine to the line',
        'The initial encoding satisfies the invariant. The one-read and two-read cases give the required symbol, leaving all other squares unchanged. The continuation supplies the prescribed move and state. Induction on the number of moves gives a corresponding path for each source computation. A final halt transaction gives the specified terminal and store.')
    b.ix('Reflection')
    b.note('Proof  /  From the line to the machine',
        'Consider a finite path to any terminal. Determinism forces it to agree with the prescribed first transaction for as long as both continue. It cannot end earlier, since every intermediate position has a successor. If the transaction halts, the path ends there. If it moves, it uses at least one visit and restores the invariant. Induction on the remaining path length proves that the source also halts.')
    b.p('If the source continues indefinitely, each transaction contributes at least one visit. Its path therefore has prefixes of every finite length. If the source halts, the corresponding terminal has no successor, and determinism excludes a longer path from the same start.')
    b.ix('Cost of a simulated step')
    b.note('Cost  /  Direct circuit',
        'Number the n states from zero and let s be the current state. Two ten-site markers per state and the symbol site give 20n + 1 switch sites per square, excluding passive wires. For caller i, setting the marker costs 18 visits, reading the symbol one, passing i clear markers 10i and clearing the set marker six. That gives 25 + 10i visits. The first caller is 2s. A changed bit costs 25 + 20s. Keeping the bit, including on halt, also uses caller 2s + 1 and costs 60 + 40s in total. These are construction costs, with no claim of minimality.')
    replace_switch(b)
    b.ix('Two writers')
    b.h('Two writers on a blank tape')
    b.p('A line of 41 switches per square can run a program that writes a 1 on an otherwise blank tape, moves right, writes a second bit and returns to its starting square. Consider the two programs obtained by choosing 0 or 1 for that second bit.')
    b.p('Both start in state 0 at square 0. In state 0 they write 1, move right and enter state 1. In state 1 they halt on a 1. On a 0 they write a bit, move left and remain in state 1. <b>Writer 0</b> writes 0 on this move and <b>Writer 1</b> writes 1. Which observation at the halt distinguishes them?')
    b.ix('Two writers')
    b.block(writer_tapes())
    b.p('The head follows the same sequence of positions in both runs. Both halt in state 1 at square 0, scanning a 1. Square 1, immediately to the right of the head, holds the only difference. A compiler that always produced the circuit for Writer 0 would pass a test restricted to the final state, head position and scanned bit on this input.')
    b.p('The two states require 20 × 2 + 1 = 41 switches per square. The circuits differ in the return path for state 1 reading 0. At square 1 the first read flips 0 to 1. Writer 1 can now move left. Writer 0 makes a second read to restore 0 before moving.')
    b.h('Can the wiring be fixed before the program is chosen?')
    b.ix('Universality')
    b.p('In direct compilation a change to one instruction can require a change in every copy of the circuit. We now require the same wiring for both writers and for programs with arbitrarily many states. Only the initial switch settings may depend on the program and its input.')
    b.p('The circuit must now read the instructions from storage. A machine that reads and executes another machine’s instructions is an <b>interpreter</b>. It is <b>universal</b> for a class of machines if it can simulate every member of that class. This requires effective procedures for encoding the program and input and for decoding the result. Neither procedure may presuppose the outcome of the run.')
    b.ix('Fixed interpreter')
    b.note('Statement  /  Fixed interpreter',
        'One ideal line suffices for every binary table above and every initial tape with finitely many ones. Given a bound covering those ones, the encoder produces a finite inscription. Every run starts at cell 0, inlet 13. Reaching the halt exit is equivalent to source halting, independently of decoding. A single reader recovers the final state and the entire tape relative to the final head. This representation discards the absolute head position.')
    b.p('Measure each tape position from the head. Read the bits on the left as a binary integer L, with the nearest worth one, the next worth two and so on. Define R in the same way on the right. Since only finitely many bits are 1, these integers and the scanned bit specify the entire relative tape.')
    b.p('After writing w and moving right, the nearest bit on the left is w. Every previous left bit has doubled in place value, giving 2L + w. The low bit of R is now under the head. The new right count is the quotient on dividing R by two. A left move exchanges the roles of L and R.')
    b.p('For example, suppose the first three bits to the right of the head, in order of increasing distance, are 1, 0, 1 and the rest are blank. Then R = 1 + 0 + 4 = 5. After a right move the first 1 lies under the head, and the two bits remaining to its right give 0 + 2 = 2. Both answers follow from the single division 5 = 2 × 2 + 1.')
    b.ix('Tag system')
    b.p('The Cocke–Minsky construction implements this arithmetic by rewriting a finite string of symbols. It translates each machine table into a deletion-two <b>tag system</b>. Read the first symbol, delete the first two and append the string prescribed by the first. A designated stop symbol at the front signals a halt. The construction ensures that every ordinary deletion has two symbols available.')
    b.p('In Minsky’s example the symbols are 1, 2 and 3. A leading 1 appends 2, a leading 2 appends 23 and a leading 3 halts. Starting with 222 gives the following two deletions.')
    b.block(seq(['222','223','323'],['Initial string','Leave 2, append 23','Leave 3, append 23'],73))
    b.p('In 223 the final 3 survives the deletion of both twos and becomes the leading symbol. If it had occupied the second position, the same rule would have deleted it without consulting it. The position within a pair determines whether a symbol selects a rule.')
    b.ix('Parity')
    b.h('Recovering the low bit by parity')
    b.p('For a move to the right we need the parity of R to determine the new scanned bit. The pairing of symbols implements this test.')
    b.p('The tag system represents L and R by two blocks. Each starts with a heading and a padding symbol, followed by one pair for each unit of the count. The first letter of each pair carries the state and scanned bit. Its partner is padding. Thus L = 2 gives three pairs in the left block, one for the heading and two for the units.')
    b.p('One stage places a heading S before R copies of a symbol s, followed by D1 and D0. The wider spaces in the middle column separate pairs. Only the first member of a pair selects a rule.')
    b.block(table(['R','Beginning of the string in pairs','Which D chooses?'],[
        [2,'S s     s D1     D0 …','D0'],
        [3,'S s     s s      D1 D0','D1']],[.48,2.35,1.45],mono=[0,1,2],rh=27,highlight=[1]))
    b.p('For R = 2 the second deletion removes D1 and leaves D0 first. For R = 3 it leaves D1 first. Adding two copies of s inserts an entire pair, preserving the choice. At R = 0 the first pair is S with D1. Thus D0 is selected for every even R and D1 for every odd R.')
    b.note('Invariant  /  A move to the right',
        'Write R = 2r or 2r + 1. Exactly r copies of s are first in a pair. Each contributes one unit to the new right count. The selected D rule supplies the scanned bit and, for D0, a spare padding symbol to absorb the shift by one place. On the left each old unit yields two units and its heading adds w, giving 2L + w. For a left move the rules rotate the left block to the back, carry out the same calculation with the roles exchanged, and restore the order.')
    b.h('Locating a rule in storage')
    b.p('Adding states can enlarge the alphabet of the tag system. To keep the interpreter’s alphabet fixed, encode each letter by a run of identical marks. The length of that run gives the position of its rule. Number the output slots starting at one, assigning one slot per emitted letter and three to the stop rule.')
    b.p('In the example, the first rule emits 2 and uses slot 1. The second emits 23 and uses slots 2 and 3. The stop rule begins at slot 4. The codes for the three letters are therefore runs of one, two and four marks. A slot can contain a code of several marks, so a slot number differs from a tape address.')
    b.ix('Minsky, tape machine','Fixed interpreter')
    b.p('Minsky’s seven-state tape machine uses four symbols. Its rule table occupies negative addresses, with slot 1 nearest the data at cell 0. For each mark in the leading letter’s code the machine makes a trip across the tape and marks one further slot boundary. The final boundary identifies the rule to copy to the end of the data.')
    b.p('Each interpreter cell uses 1,666 switches. The proof checks all 28 combinations of seven states and four symbols, comparing the first exit and every switch with the specified result. For example, state 2 reading the symbol coded 01 writes 00 and enters state 1 one cell to the left.')
    b.note('Check  /  The first exit from one cell',
        'In the next-arm convention the symbol y is encoded as 01. Fourteen switches hold copies of its high bit and 28 hold copies of its low bit. The other 1,624 have prescribed starting values. In the example, inlet 45 selects state 2. In the replay the marble first exits to the left in state 1 after 1,252 switch visits. Every one of the 42 copies must now hold 0, and the other 1,624 must be restored. Checking only a single copy of each bit would miss errors affecting the next visit.')
    b.note('Proof outline  /  The fixed line',
        'Each source move takes a positive finite sequence of tag deletions. Each deletion takes a positive finite sequence of interpreter moves, each verified against the switch circuit. At every boundary the restored state permits the next simulation step. Determinism forces these prefixes on any path to a terminal. The separate halt case produces a complete output block from which the reader reconstructs the relative configuration.')
    universal_record(b)
    b.ix('Two writers','Program inscription')
    b.h('Two programs on the same line')
    b.p('The same line of 1,666 switches per cell runs both writers. Consider two runs with identical data and only the program inscription changed. The diagram covers the negative addresses to show what an observer can determine from the data alone.')
    b.p('A blank source tape still requires an initial state and a scanned bit. The two counts L and R are both zero. Each count therefore has a heading and a padding symbol but no units. The headings encode state 0 scanning 0. The four symbols give four runs of marks.')
    b.block(writer_inputs())
    b.p('The four runs contain 20 + 4 + 28 + 4 = 56 marks. Each has a preceding delimiter. All 60 data cells agree between the two runs. At negative addresses Writer 0 occupies 13,351 cells and Writer 1 occupies 13,605. Both runs start at cell 0, inlet 13.')
    b.note('Calculation  /  The four input codes',
        'The first three slots are reserved for stopping. Padding begins at 4. The padding rule, the left unit, the separator, the right unit, and the four headers for the two states and two scanned bits each occupy two slots. The first instruction therefore begins at 4 + 8 × 2 = 20. In both writers it writes 1 and moves right. The rules for the left heading and the left unit each emit four symbols, so the right heading begins at 20 + 4 + 4 = 28. Each heading is followed by padding.')
    b.ix('Output codes')
    b.h('Identifying the program from its output')
    b.p('At the halt exit, read from cell 0 to the right. Skip the initial blanks. One mark followed by two delimiters introduces the output. Count each run of marks up to its delimiter. The first subsequent blank ends the block. Which record corresponds to Writer 1?')
    b.block(table(['Record','Run lengths in the answer','After checking pairs'],[
        ['A','18   18    8    8   10   10','18    8   10'],
        ['B','18   18    8    8','18    8']],[.65,2.57,1.65],rh=26,mono=[1,2],highlight=[0]))
    b.p('The output contains two copies of each code. Reject an unequal pair and retain one copy of each equal pair. In both records the header 18 represents state 1 scanning a 1. The code 8 separates the units of L from those of R. Each 6 before it adds one to L. Each 10 after it adds one to R.')
    b.ix('Output codes','Two writers')
    b.p('Neither record contains a 6, so L = 0 in both. Record A contains one 10 after the separator, giving R = 1. The square immediately to the right of the head contains a 1. This identifies Writer 1. In record B the separator is the last code, giving R = 0 and identifying Writer 0.')
    b.note('Derivation  /  Program-independent output codes',
        'The stop rule occupies slots 1–3. Padding and each output symbol occupy two slots apiece. Padding starts at 4, the left unit at 6, the separator at 8 and the right unit at 10. Output headers start at 12, with two choices of scanned bit per state. Thus state q scanning bit b has code 12 + 4q + 2b, giving 18 for q = b = 1. All program-dependent rules follow these slots.')
    b.ix('Finite intervals')
    b.p('A halting run visits finitely many cells. Take an interval containing every cell visited, the initial inscription and the complete readout. No move leaves that interval, so the same run succeeds on any extension of it. On a shorter strip, reaching the end of the track can instead cause overflow. A valid halt requires the designated halt exit.')
    b.p('For the two writers take the smaller of the two left endpoints and the larger of the two right endpoints. Both computations then fit on one finite strip with identical wiring. The proof establishes existence of this strip. The inscription lengths alone give no bound on the space needed during execution.')
    b.p('A third program starts from the same sixty data cells and writes a 1, moves right and repeats. The scanned bit stays 0 and L takes the values 1, 3, 7, 15 and so on, since each move replaces L by 2L + 1. The source never halts. Each unit in the left count needs its own pair of symbols. Eventually the inscription exceeds any given finite strip. The wiring is fixed, while the amount of storage has no fixed upper bound.')
    b.exercise(2,'The packed product is 45. Trace the attempt to decrease the exponent of two. Why is it wrong to return 22?',
        'There are 22 complete pairs and one remaining unit. Failure on the second removal records the odd remainder. The exponent of two is zero. Restore one plus twice 22, giving 45, and empty the temporary register before reporting Zero. Returning 22 would alter the other exponents.')
    b.exercise(3,'The two writers use states 0 and 1. Their three transactions start in states 0, 1 and 1. Compute the two direct costs and explain why matching just the last scanned bit proves too little.',
        'The first write changes a blank and costs 25. The last halt costs 100. At the neighbouring blank, writing 0 costs 100 and writing 1 costs 45. The totals are 225 and 170. Both halt at square zero over 1 in state 1, but square one differs. The direct theorem recovers it as part of the entire tape.')
    b.exercise(3,'A third record gives 18, 6, 8, 10, 10 after the pairs have been checked. Where are the ones on the simulated tape? Could this record come from either writer?',
        'The header gives state 1 scanning a 1. One 6 gives L = 1, so the nearest square to the left holds a 1. Two tens give R = 2. Its low bit is 0 and its next bit is 1. The ones are at offsets −1, 0 and +2 from the head. Neither writer puts a 1 to the left. A run of ten marks adds a unit to the number R, so two such runs do not mean two adjacent ones.')
    b.sources([('Minsky, chapter 14',MINSKY),('Proof map',U+'README.md'),('Marker',U+'Flag.lean'),('Return lanes',U+'Dispatch.lean'),
       ('Step costs',U+'Design.lean'),('Site count',U+'Footprint.lean'),('Direct compiler',U+'Direct.lean'),('Two writers',U+'Writers.lean'),
       ('Two programs on one strip',U+'Examples.lean'),('Rule addresses',U+'Book.lean'),('Output codes',U+'Codes.lean'),('Reader',U+'UniversalRead.lean'),('Worked example',GIT+'research/vtech/papers/umc-course/editions/2026-12-29/WritersCheck.lean'),
       ('Tag rules',U+'Binary.lean'),('Parity pass',U+'CockeMachine.lean'),('Minsky example',U+'examples.py'),('Fixed interpreter',U+'Full.lean'),('Finite strips',U+'Line.lean'),('Illustrated proof',U+'UMC-Universality.pdf')])


def checks(b,data):
    b.chapter('checks','From proof to plastic')
    b.h('What the RF-bit tests cover')
    b.p('The '+b.ref('component-rf','RF-bit')+' has four ready pairs of data poses and two possible requests. The '+b.ref('component-guard','DECJZ with RF-bits')+' has sixteen ready combinations for its four data rockers. The transition tables collect the eight and sixteen cases respectively by the digits they represent. The interpreter follows the nested components down to the individual contacts.')
    b.p('For the RF-bit we also run all 64 sequences of six requests from each pair of poses. For DECJZ we repeat the request six times from each of the sixteen settings. At every return we check the outlet, the path between children, the poses, the phase rockers and the identities of the returning marbles. Cutting each observed connection in turn interrupts a run that uses it. These checks concern the ideal wiring. They cannot tell us whether a wheel will lift a real marble.')
    b.p('The reverse substitution starts from each of sixteen permitted representations of T, P and Q. From each, we run S, L, L, S and then, from a fresh start, L, S, S, L. The replacement argument in Chapter 11 is a proof on paper. The existing formal tape proofs use the original switch interface.')
    b.h('Checking a simulated path')
    b.p('Two simulated runs of the direct DECJZ circuit in '+b.ref('decjz','Chapter 8')+' reached the specified exit with the correct stored word. In both runs the control marble crossed an outlet reserved for the helper. A comparison restricted to the exit and word would have accepted both paths.')
    b.ix('Five views','Checkpoint')
    b.p('The marble circuit for the instruction flip(x) changes x from 0 to 1 or from 1 to 0. To check how it does so, we compare five descriptions of the operation at defined points called <b>checkpoints</b>. The observer records the actual state without intervening in the run.')
    b.block(readout([
             ('MarbleC','A statement changes a named variable. Check the value and the next statement.'),
             ('Marbly','A numbered instruction acts on a bit or selects its successor. Compare after that instruction finishes.'),
             ('UMC','The inlet and stored bit at a numbered switch determine the next inlet along fixed wires.'),
             ('VTech semantics','Local rules for a composite component implement the visit. Compare its exit and all retained state.'),
             ('VTech physics','Gravity, contact, joints and drives move the bodies in a proposed geometry. Observe crossings and settling.')],58))
    b.p('An independent interpreter evaluates the source. The audit compares the resulting variables and control flow with the compiled instructions. At each instruction boundary it checks the successor and the complete switch state, including temporary storage and the stored program. A correct value of x alone would miss a jump to the wrong instruction.')
    b.p('The device model assumes that each arriving marble triggers the stipulated response. In the mechanical simulation the parts must achieve the transfer by contact and motion. A marble can miss a catch or jam. The DECJZ experiment tests a directly wired circuit. We have no connected mechanical demonstration of a complete compiled program.')
    b.h('Recording the next visit')
    b.ix('Cursor','Site')
    b.p('To resume a run from a known store we need the number of the next switch, or site, and its inlet. A single integer called the <b>cursor</b> records both. Number sites from zero. At site i the Branch inlet S has cursor 2i and the Blind inlet L has cursor 2i + 1. Negative values denote terminal exits.')
    b.ix('Next-arm convention')
    b.note('Local rule  /  One ideal visit',
       'Let q be the next arm, the complement of the displayed pose. Entry through S selects arm q and entry through L selects arm 2. Both replace q by 1 − q at this site alone. The fixed wire from the selected arm gives the next cursor. On S the old value of q equals the new displayed pose.')
    b.p('The first visit of the '+b.ref('trace-bit','flip program')+' ends at cursor 48, or site 24 through S. Visit 49 enters a copy of x at site 57 through L. Visit 50 is the first Branch on a data bit. At site 56 it takes arm 0, changing q from 0 to 1 and the displayed pose from 1 to 0. The outgoing wire leads to cursor 123. Since 123 = 2 × 61 + 1, the next visit enters site 61 through L.')
    b.p('The first instruction takes 94 visits and the halt takes 16. Under the schedule that gives C priority and defers inactive helpers, these 110 visits correspond to 672 completed device contacts. The helpers still owe 98 contacts. This count measures pending device actions. It gives no duration.')
    b.ix('Schedule')
    b.h('Counting visits across schedules')
    b.p('A <b>schedule</b> selects a marble to advance when several are eligible. The audit runs each fresh input three times, giving priority to control, giving priority to helpers and using a reproducible mixture. The last column counts the ideal visits once per input.')
    rows=[(k.upper() if k not in ['bit','loop','adder','jump'] else k.capitalize(),r['cases'],r['cases']*3,f'{r["totalVisits"]:,}') for k,r in data.items()]
    cases=sum(r['cases'] for r in data.values())
    visits=sum(r['totalVisits'] for r in data.values())
    assert (cases,visits)==(88,59810)
    rows.append(('All programs',cases,3*cases,f'{visits:,}'))
    b.block(table(['Program','Inputs','Fresh runs','Ideal visits'],rows,[1.2,.9,1.1,1.2],rh=21,fs=10.8,mono=[1,2,3],highlight=[len(rows)-1]))
    b.p('The three schedules give 3 × 59,810 = 179,430 fresh program crossings. Returning control to the entrance after HALT while retaining the data gives 106,230 further crossings. For example, a loop that consumed all three tickets starts its second run with zero. The 38 direct circuit inputs add 3,660 crossings. The total is 289,320 crossings over 126 input cases.')
    b.ix('Coverage')
    b.p('For each of 8,432 observed outputs, the audit copies the state just before its first use, disconnects or redirects that wire and checks that the next crossing fails. This test covers only wires reached by the examples. The six-switch theorem covers arbitrary request sequences on one specified ideal circuit.')
    b.h('What the parts must do')
    b.ix('Lean')
    b.p('Lean checks deductions from explicit definitions. For example, the barrel rule retains a single marble until the second arrives. The proof may use that rule regardless of the waiting time. To apply the proof to a physical barrel we need evidence that it retains the first marble throughout the intended range of delays.')
    b.ix('Physical qualification')
    b.p('Vary the delay between C and B and record whether both are captured and released. Measure their landing points after each sorter. Check the rocker with each material, the wheel under load and the joints after reassembly. Repeat requests with the same helpers to detect incomplete returns. The full set of conditions remains unverified for stock parts.')
    b.p('The distinction already matters at the first loop. If every lap tips the rocker once, an initial 0 and a final 1 imply an odd number of laps. A missed contact breaks that inference. Even with perfect contacts the same observation cannot distinguish one lap from three. The first limitation concerns the mechanism. The second follows from the two states of the rocker.')
    b.exercise(1,'The eighth visit ends at 229. Without seeing the bit, can you predict the next inlet and outlet?',
        '229 = 2 × 114 + 1, so the next visit is to site 114 through L. Blind always uses arm 2. To say what bit it leaves we still need the old bit. To name the next cursor we need the destination of arm 2.')
    b.exercise(3,'A reviewer checks only runs for which the final tape can be decoded. Could that check miss a false halt?',
        'Yes. A defective line could halt with malformed output on a nonhalting input. Discarding undecodable runs would hide that event. First prove equivalence for reaching a terminal without any decoding condition. Then prove that all genuine halting outputs decode correctly. These are separate clauses of the fixed result.')
    b.sources([('Stack',GIT+'research/verified-stack/README.md'),('Audit',AUDIT+'README.md'),
        ('Raw runs',AUDIT+'evidence/crossings.json.gz'),('Processor',GIT+'research/vtech/papers/umc-course/engine/bit-cpu.mjs')])
