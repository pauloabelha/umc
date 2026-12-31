"""Main text, chapters 1 through 9."""
from flow import *
from opening import pair, states, beside, chain
from circuits import BOARDS, ROOM, LABS, ROLES, SORTER, visits, poses, borrow, board_map
from records import register_table, pairs, releases
from relay import relay_map, relay_examples
from component_records import emit, transport_section
from concurrency import merge_order,timing
from rf import last_ticket, exchange, rf, rf_guard


def first(b, data):
    b.chapter('loop','The one-bit loop')
    b.block((254,pair))
    b.lesson('direct-loop')
    b.ix('Loop','Output string')
    b.p('The marble run circuit above can run a program that writes the string <font name="Code">01010101…</font>')
    b.p('Let a turn to the right write 0 and a turn to the left write 1. The sequence of turns is the output of the program. To keep a copy of the string, we would need a separate recorder.')
    b.ix('Rocker','Inlet and outlet','State')
    b.p('Rocker A has two states: 0 (left down) and 1 (right down). M denotes any marble, ordinary B or metal-cored C. Each arrival reverses A. The last column names the outlet and marble type. Marbles of the same type are fungible.')
    # Decode the observed outlet independently of the rocker state.
    output = [int(arm == 0) for _,_,_,arm in data['loop']]
    assert output == [a for _,a,_,_ in data['loop']] == [0,1,0,1]
    assert all(after == 1 - a for _,a,after,_ in data['loop'])
    b.add(transition_grid([('Inlets',[('in',[''])]),('State before',[('A',[''])]),
        ('State after',[('A',[''])]),('Outlets',[('Port : marble',[''])])],
        [['M',a,d,'left: M' if not arm else 'right: M']
         for _,a,d,arm in data['loop']]),15,'opening-table')
    b.ix('Lap')
    b.p('Both outlets lead to a motorised wheel. It lifts the marble back to the inlet, completing one lap. The Universal Marble Computer (UMC) diagram shows how the return paths implement repetition. As long as each return succeeds, the circuit writes A, replaces A by 1 − A and repeats the operation.')
    b.p('How many laps has the marble completed? Suppose A started at 0 and we find it at 1 as the marble returns. One lap would have produced <font name="Code">0</font>. Three laps would have produced <font name="Code">010</font>. Both leave A at 1.')
    b.p('Can subsequent turns distinguish these two runs? In each case the marble is at the same inlet with A at 1. Its next turn must be left, writing 1 and restoring A to 0. The two runs agree again. The same argument applies at every later return.')
    b.ix('Parity')
    b.p('Each pair of laps restores the starting position. An odd number of laps reverses it. The rocker therefore records the <b>parity</b> of the lap count, provided we know its initial position.')
    b.ix('Bit')
    b.p('Two possible states store one <b>bit</b> of information. That one bit suffices to determine the next digit of a string of unlimited length.')
    b.block((126,states))
    b.ix('Finite-state machine')
    b.p('Each circle represents a state. Each arrow specifies the digit emitted and the next state for one arrival. This is a <b>finite-state machine</b>. It has finitely many states, and its present state and input determine its output and next state.')
    b.ix('Invariant')
    b.note('Invariant and proof  /  Counting at the inlet',
           'An invariant is a statement that holds at each return. After n laps the rocker is in its initial state if n is even and in the other state if n is odd. This holds at n = 0. Each lap reverses both the state and the parity of n, so it preserves the relation. Both paths must return the marble to the inlet.')
    b.h('Where is the bit stored?')
    b.ix('Rocker')
    b.p('Replacing the marble with an identical one between visits leaves the output unchanged. Tipping the rocker once by hand between visits makes the next digit repeat the previous one.')
    b.ix('Component','Wheel','Tracks')
    b.p('A <b>Component</b> is described by its inlets, outlets, retained state and response to an arrival. The Wheel raises the marble. The Bit is the rocker. Tracks connect the two. To treat a group of parts as one Component, specify its external openings and the state it retains.')
    b.ix('Wire')
    b.note('Definition  /  An ideal rule',
           'For each state and allowed arrival, specify the next state and what leaves each outlet. A wire delivers a marble from one outlet to a specified inlet. The rule assumes successful delivery and leaves the travel time unspecified.')
    b.note('The component contract',
        'Every component has a finite set of named inlets I and outlets O, an internal state s, and a transition T. One arrival a consists of one marble at one named inlet: neither arrival order nor a previously held marble is an inlet. The deterministic case is T(s, a) = (s′, e), where e lists the emitted marbles at the named outlets. In general T specifies the set of possible (s′, e) pairs under the admissible schedules. A composite owns children and directed wires, not a new hidden rule. Expand its transition into the same local events. For an asynchronous circuit we also state the admission and readiness conditions; different schedules may have different internal traces. M is polymorphic over the two admitted material types B and C: a generic row stands for both, with the same state and outlet. We name B or C only when the material matters or the protocol restricts it. This is a semantic contract, not an assertion of physical equivalence. The pose bit is always 0 for left down and 1 for right down.')
    b.note('State is a type',
        'Each component chooses a logical state space S. In the present kit, Bool and Marble are the atomic logical state types; the rest is structure over them. A track retains nothing: S has one possible value. A rocker retains one pose: S = {0, 1}. A two-marble barrel can retain no marble, B or C: its state is an optional marble. A FIFO would instead retain an ordered list; where order is unobservable, a collection suffices. The state of a composite is a named product of its children’s states together with marbles at pending internal sockets. A leaf has one local state value; a composite has the named collection of its child states. The two poses A = 0 and B = 0 remain distinct entries. A marble in transit belongs to a named transport component or socket, never to invisible global state. At a ready boundary we may project out the fixed auxiliary state. The physical state also includes positions, velocities and mechanism poses; the semantic state is the observation that the contract preserves.')
    emit(b,'track')
    emit(b,'ramp')
    emit(b,'lift')
    transport_section(b)
    b.ix('Bit')
    b.p('Disconnect the return paths and put a cup under each outlet. With the left end down, the first marble goes into the right cup. It leaves the right end down, so a second marble goes into the left cup.')
    b.lesson('direct-bit')
    b.block((115,poses))
    b.p('Every admitted marble M tips the rocker once; the material does not enter its logical rule. With no arrival, the rocker retains its state.')
    assert [(r[0],r[1]) for r in data['bit']]==[(0,1),(1,0)]
    emit(b,'direct-bit')
    b.p('Two returning tracks sometimes need to meet. The M-03 bowl is a leaf with two inlets and one outlet; it retains no logical state. Either arrival reaches the same common outlet. Two T-08 descending tracks can feed the bowl. This composite is called a Merge.')
    emit(b,'merge')
    b.lesson('merge')
    merge_order(b)
    b.ix('Return path','Loop without a bit')
    b.p('Now remove the Bit and keep the return path. Four bends, three straight tracks and a ramp lead back to the wheel. Compare successive arrivals at the wheel intake. In this model the wheel lifts each marble in the same way. No part of the loop changes its response from one lap to the next.')
    b.ix('Loop without a bit')
    b.block(duo([('simple-loop','Loop without a bit',RUN+'simple-loop'),('direct-loop','One-bit loop',RUN+'direct-loop')],189))
    b.lesson('simple-loop')
    emit(b,'simple-loop')
    b.p('The M-08 funnel is a leaf with a drop inlet, a return inlet and one outlet to the rocker. It stores nothing. The level Y collector is a two-inlet Merge with one outlet. They are the feed and join interfaces of the installed model.')
    b.p('In the one-bit loop the two arms join before the wheel. A marble arriving at the wheel has the same route ahead of it in either case, but the rocker retains its position. Starting A at 0 gives the string <font name="Code">01010101…</font> and starting it at 1 gives <font name="Code">10101010…</font>. The program is fixed by the wiring. Changing the initial state changes the output.')
    b.p('Each row gives A at successive arrivals. Read a column to find the digit that the next visit will write.')
    b.block(table(['Lap','0','1','2','3','4'],[[f'Start at {rows[0][1]}',rows[0][1],*[v[2] for v in rows]]
         for rows in [data['loop'],data['reverse']]],[2,1,1,1,1,1],rh=25,mono=[1,2,3,4,5]))
    emit(b,'direct-loop')
    b.p('Removing the ramp exposes an assumption in the count. The marble can tip the rocker once and yet fail to complete a lap. A visit counts as a lap only when the marble returns to the inlet.')
    b.exercise(1,'Start at 1. Which exits do the first two visits use? If the rocker starts at 0 instead, which exit does visit 101 use?',
       'From 1 the first visit leaves 0 and goes left. The second restores 1 and goes right. From 0, fifty pairs restore the original position, so visit 101 tips right.')
    b.exercise(2,'Suppose the return from the left fork is broken. Can the marble still complete one lap? How would you test both arms?',
       'Yes. Starting at 0, the first turn is right and the marble returns. The second turn is left and the marble fails to return. Starting one trial in each state tests the two return paths separately.')
    b.sources([('Rocker trials',SOURCE+'m08/README.md'),('Return path',SOURCE+'compact/README.md'),
        ('Loop proof',BOARDS),('Transport proof',SOURCE+'audit/Transport.lean')])


def two(b,data):
    b.chapter('two','The two-bit loop')
    b.ix('Loop','Counter')
    b.p('A second rocker can distinguish one lap from three if it changes position once in every pair of laps. If the marble passes through both on every lap, starting them at 0 gives the sequence 00, 11, 00, 11. Only two of the four possible states occur.')
    b.p('The first rocker already separates odd from even visits. Starting at 0 it sends the marble right on odd visits and left on even ones. Connect its left outlet to the second rocker. Return its right outlet directly to the inlet. Both outlets of the second rocker also return there. The second rocker now counts <i>pairs</i> of laps.')
    b.p('Label the rockers A and B in order of arrival. In this diagram B denotes the second rocker. A changes on every lap. B changes only when A goes from 1 to 0. After one lap B is still 0. After three it is 1.')
    b.lesson('direct-counter')
    b.ix('Binary notation','Word BA')
    b.p('Starting from 00, A records whether a lap is left unpaired. B records whether the number of completed pairs is odd. Write the two digits as a <b>word</b> BA. A is the low bit, worth one unit, and B the high bit, worth two. The value in binary notation is therefore 2B + A.')
    b.block(seq([f'{n:02b}' for n in [0]+[r[1] for r in data['counter']]],['Start','Lap 1','Lap 2','Lap 3','Lap 4']))
    b.p('The second lap begins at 01. When A tips, the word becomes 00. At that instant the marble is on the path to B. At the beginning of the run the word was also 00, but the marble was at A. Only after B tips and the marble returns to A is the new count, 10, available at the same point in the circuit.')
    emit(b,'direct-counter')
    b.h('The fourth return')
    b.ix('Wraparound','Modulo four')
    b.p('On the fourth lap A changes from 1 to 0, sending the marble to B. B also changes from 1 to 0. The transition from 11 to 00 is called <b>wraparound</b>. A third bit would be needed to represent four as 100.')
    b.p('Every four laps restore the initial word and return the marble to the same inlet. Six laps and ten laps therefore leave the same word as two laps, namely 10. More generally, write the lap count as 4q + r, where r is 0, 1, 2 or 3. The q complete groups of four leave the board unchanged. Its value is the remainder r. The board counts <b>modulo four</b>.')
    b.ix('Invariant')
    b.note('Invariant  /  Exactly four records',
       'At each return the value 2B + A equals the lap count modulo four. The four transitions above preserve this equality, including the transition from 3 to 0. All four remainders occur. A counter with fewer than four states at the inlet would have to give the same reading for at least two of them.')
    b.exercise(2,'Can two different initial words produce the same sequence of turns at A alone? What other observation separates them?',
        'Yes. From 00 and 10, A starts at 0 and alternates identically. Watch B when A next tips left. From 00 the first visit to B tips right, from 10 it tips left. The two high bits are now distinguishable.')
    b.sources([('Counter assembly',SOURCE+'loop/assembly.mjs'),('Counter geometry',SOURCE+'loop/README.md')])


def arithmetic(b,data):
    b.chapter('inc','Increment')
    b.p('A counter for admissions to a venue must advance once per person. In a closed loop the count would continue to advance between admissions.')
    b.p('Cut the three return paths to A. Each person releases one marble at A. Collect it at the exit before admitting the next person. The rockers retain their positions between admissions.')
    b.ix('Requests','Increment (INC)','INC')
    b.p('One <b>request</b> lasts from entry at A to an exit. The operation of adding one is called <b>increment</b>, or INC. Starting at 01, A tips from 1 to 0. Its left outlet leads to B, which tips from 0 to 1. The final word is 10.')
    b.lesson('direct-inc')
    b.ix('Carry')
    b.p('When A changes from 0 to 1, the value increases by one. When A changes from 1 to 0, the value decreases by one. The required correction is two units, the weight of B. This transfer to the next digit is a <b>carry</b>.')
    b.ix('Overflow')
    b.p('If B is already 1, the carry clears it. Only 11 can send a marble to the left outlet of B. That outlet therefore identifies <b>Overflow</b>. The other two outlets can share the Normal cup.')
    b.block(borrow('Overflow',0))
    emit(b,'direct-inc')
    b.p('Starting at 00, each fourth admission sends one marble to Overflow. The word alone cannot distinguish four admissions from eight. The accumulated marbles in the Overflow cup can.')
    b.note('Cost  /  Counting visits',
       'Count one visit each time a rocker is tipped. INC costs one visit when A starts at 0, two when it starts at 1. In a longer chain each low 1 clears and passes the carry on. The first 0 ends the chain. A word made entirely of ones uses every rocker and overflows.')
    b.exercise(2,'Start at 00 with an empty Overflow cup. Later the word is 10 and the cup holds three marbles. How many admissions have there been?',
        'Each marble in the initially empty Overflow cup accounts for four admissions. The word 10 represents two more. If the cup has kept every overflow, the total is 3 × 4 + 2 = 14.')
    b.sources([('Carry and borrow',SOURCE+'m08/board.mjs')])
    b.chapter('dec','Decrement')
    b.ix('Decrement (DEC)','DEC')
    b.p('A departure requires the counter to subtract one. This operation is called <b>decrement</b>, or DEC. If A starts at 1, tipping it to 0 subtracts one and the operation is complete.')
    b.ix('Borrow')
    b.p('Starting at 10, tipping A increases the value from two to three. We must now subtract two. Tipping B from 1 to 0 gives 01. This is the familiar <b>borrow</b> in subtraction. We split a pair into two units, remove one and retain the other.')
    b.p('The <i>right</i> outlet of A carries the borrow to B. A marble takes that outlet precisely when A changes from 0 to 1. The local rule for either rocker is the same as in INC. The connection between them has changed.')
    b.lesson('direct-dec')
    b.ix('Underflow')
    b.p('A borrow arriving at B can itself require a borrow. This happens when B is 0. There is no higher digit, so we reserve the right outlet of B for <b>Underflow</b>.')
    b.block(borrow('Underflow',1))
    emit(b,'direct-dec')
    for key in ['inc','dec']:
        for n,after,out in data[key]:
            assert after==(n+(1 if key=='inc' else -1))%4 and out==int(n==(3 if key=='inc' else 0))
    b.p('The first row shows what happens at zero. A changes 00 to 01, and B changes 01 to 11. The result is correct for subtraction modulo four, since −1 and 3 differ by four. For an occupancy counter the same transition would record three people in an empty venue. The Underflow exit identifies the error, but the digits have already changed.')
    b.note('Proof  /  The borrow',
        'Suppose the word ends in k zeros and has a 1 to their left. Clearing that 1 subtracts 2<super>k</super>. Setting all k lower bits adds 2<super>k</super> − 1, the sum of their weights. The net change is −1. If every bit was 0, all become 1 and the borrow reaches Underflow.')
    b.exercise(1,'Apply DEC twice, starting at 00. Give the exit and final word for each request.',
        'The first marble changes 00 to 01 to 11 and reaches Underflow. The second finds A at 1, clears it and stops at Normal with 10. The first result became the second input.')


def empty(b):
    b.chapter('empty','The empty machine')
    b.ix('Last ticket')
    b.p('A two-bit counter can record how many tickets remain in a machine that holds up to three. Suppose there is one ticket left and two customers make successive requests. The display should read zero after each request. Only the first request should release a ticket.')
    b.p('Connect the Normal exit of DEC to the dispenser. The first request changes 01 to 00 and releases the last ticket. The second follows the Underflow track and releases nothing, but it changes 00 to 11. A third request would now follow the Normal track, as if three tickets remained.')
    b.ix('Zero exit','DECJZ')
    b.p('The machine must report whether a ticket was available <i>before</i> the request. For a positive count it subtracts one and takes the <b>Decremented</b> exit. At zero it leaves the count unchanged and takes the <b>Zero</b> exit. That track can lead to another operation. The choice of a different continuation at zero gives the instruction its name, <b>decrement or jump if zero</b> (DECJZ).')
    b.block(table(['Start BA','After plain DEC','Required BA','Required exit'],[
        ['00','11','00','Zero'],['01','00','00','Decremented'],
        ['10','01','01','Decremented'],['11','10','10','Decremented']],
        [1,1.45,1.3,1.6],rh=27,highlight=[0,1],mono=[0,1,2]))
    b.lesson('direct-problem')
    b.h('Returning the marble to A')
    b.p('Only the first row requires a correction. The Underflow track identifies that row exactly. The marble reaches it after changing both digits from 0 to 1. A second visit to each rocker would restore 00. Consider connecting Underflow to the inlet of A.')
    b.block(seq(['00','01','11','10'],['Start empty','A tips','Underflow at B','Back to A'],83))
    b.p('The returning marble clears A, leaving 10. It takes the left arm to Decremented. Both the count and the exit are wrong. To complete the repair, that arm would have to lead to B.')
    b.p('Now consider a fresh request with three tickets available. The marble enters A with the same word 11 and leaves by the same left arm. Here 10 is the correct result. A further visit to B would clear the high bit and reduce the count from three to zero in a single sale.')
    b.ix('Merge')
    b.p('The two tracks meet at a junction called a <b>Merge</b>. For a single arrival at either inlet, the same marble leaves by the common outlet. The junction stores no record of the inlet used.')
    b.lesson('merge')
    b.block(table(['How we arrived','BA at A','After A','Where to go now'],[
         ['Fresh request','11','10','Finish here'],['Repair after underflow','11','10','Continue to B']],
         [1.65,.8,.85,1.4],rh=30,mono=[1,2],highlight=[1]))
    b.p('The first column distinguishes the requests, but the junction has removed precisely that information. After the join, the position of the marble and both stored digits are identical in the two cases.')
    b.ix('Fixed wiring')
    b.p('With <b>fixed wiring</b>, each outlet has one permanent destination. A rocker can change which outlet the marble takes. Redirecting the track by hand after an underflow would require an operator to remember which request was in progress.')
    b.h('Returning the marble to B')
    b.p('A return to B encounters the same obstruction. The repair starts at 11. Clearing B leaves 01, so the marble must continue to A. Compare an ordinary subtraction from 10. The first visit sets A, leaving 11, and sends the marble to B. Clearing B again leaves 01. This time the subtraction is complete, and the marble must go directly to Decremented.')
    b.ix('Merge')
    b.note('Proof  /  What the merge loses',
        'Assume one marble of a fixed kind. Each part determines its next state and outlet from its present state and the inlet used. It cannot observe the time or the path before that inlet. If two runs have the same stored states and the marble enters the same inlet, the next state and outlet agree. Fixed wiring then gives the same next inlet. Repeating this argument forces the entire continuation to agree. This rules out both proposed returns. A circuit that retains another distinction can escape the argument.')
    last_ticket(b)
    b.p('An ordinary subtraction must flip A and choose a path according to its new value. The repair must flip A and continue to B by a fixed path. In the proposed arrangement the rocker has no way to identify which of these two operations was requested.')
    b.p('A Merge preserves the material of the marble. Suppose a metal-cored marble carries each request. For subtraction it tips A itself. For repair it waits while an ordinary plastic marble tips A. A device that separates the two materials after A could route them differently. The metal-cored marble must then wait until the plastic one has completed the flip.')
    b.exercise(1,'Starting with two tickets, give the exit and final word for each of three successive requests. Which requests leave the same word?',
        'From 10, the first sale leaves 01 and the second 00. Both take Decremented. The third takes Zero and still leaves 00. The last two words agree but their exits differ.')
    b.exercise(3,'Suppose a fork can distinguish two incoming lanes inside a common housing. Does the argument for identical continuations still apply?',
        'If the choice of lane affects the outgoing path, the two lanes act as distinct inlets. The argument requires the same inlet and the same stored state. It applies only after the lanes have merged in a way that removes this distinction.')
    b.sources([('Illustrated repair',ROOT+'research/vtech/papers/umc-course/DECJZ.html'),('Local rules',ROLES)])


def waiting(b):
    b.chapter('barrel','Waiting')
    b.p('A longer track can delay the metal-cored marble while the plastic marble travels to the rocker. To guarantee a correct repair, the delay must exceed the time needed to reach and tip the rocker.')
    b.p('In the ideal model each trip may take any positive finite time, independently of the other trip. For any proposed detour, fix a time T for the metal-cored marble to traverse it. A delay longer than T before the plastic marble reaches the rocker is still allowed. The metal-cored marble would leave too early.')
    b.p('A delay would suffice if we knew an upper bound on the time to complete the flip and a strictly larger lower bound on the duration of the detour. Measuring two typical travel times establishes neither bound. A marble arriving just after a pocket of the lifting wheel passes may have to wait for the next one.')
    b.p('A different arrangement can enforce the order of the two events even when neither travel time is known. Hold the first marble until the other one returns along a track that passes through the rocker.')
    b.ix('Barrel M-18','M-18','Helper marble B','Control marble C')
    b.p('The ordinary marble B is the <b>helper</b>. The metal-cored marble C carries the request and is called the <b>control</b> marble. We model the M-18 barrel as a hinged tray that holds either marble alone and tips under the combined load.')
    b.lesson('barrel')
    b.p('If B arrives first, the tray holds it until C arrives. If C arrives first, the tray holds C until B arrives. The tray then releases both onto a common track. The rule specifies which marbles leave, while allowing either one to leave first.')
    b.p('The M-18 tray is the stateful leaf: one inlet, one outlet, and occupancy as its state. The receiver is a descending T-08 track; it has no logical memory.')
    emit(b,'barrel')
    b.ix('Mixed pair')
    b.note('Rule  /  One of each',
           'The circuit contains one B and one C. The rule need only cover the four cases shown. It makes no prediction for two marbles of the same kind. A physical tray must also clear its outlet and return to its holding position before reuse.')
    b.p('A hinged tray responds to load. It has no independent means of checking that the two marbles are of different kinds. In a simulation of the M-18, two ordinary marbles remained in the tray and two metal-cored marbles discharged it. The circuit must therefore ensure that no second control marble enters while the first is still present.')
    b.p('Even with the correct pair, tipping the tray need not discharge both marbles. In the simulated sequence BC, BC, CB, the first two pairs passed through a tapered tray. Both marbles of the third pair wedged at the narrow end with the tray fully tipped. A wider outlet let the pair pass. The ideal rule requires both marbles to leave, so a test must observe both crossings.')
    b.ix('Two meetings')
    b.h('Why the marbles meet twice')
    b.p('Initially B rests in the tray. The arrival of C releases B to begin the repair. At that instant the rocker is still unchanged. If C could leave the circuit at this release, it could do so before B reached the rocker.')
    b.ix('Data rocker D')
    b.p('Let D denote the rocker that stores the data bit. After the first release, route C back to the barrel and B through D. Connect both outlets of D to the barrel. Each row of the diagram gives the order of events for one marble. The two rows need not advance at the same rate.')
    b.block(visits([('C',['Barrel','Short route','Barrel']),('B',['Barrel','Flip D','Barrel'])],55))
    b.p('If C arrives first, the tray holds it until B returns. If B arrives first, the flip has already occurred and B waits for C. In either case the second release follows the flip. At that release C may proceed to exit 2. B must return to the tray without visiting D again.')
    b.block(visits([('C',['Barrel','Exit 2','Next job']),('B',['Barrel','Home route','Barrel'])],55))
    b.note('Proof  /  What a release guarantees',
           'There is only one B. Between releases every route available to B crosses D exactly once. The second release requires B to have completed such a route. Hence exactly one flip precedes the departure of C, provided the indicated paths are followed. If B jams, the second release may never occur. The order of events alone does not guarantee completion.')
    b.p('The two diagrams specify the required routes. A single outlet from the tray must still serve both marbles on both releases. The routing therefore has to distinguish the two marbles and the two stages of the operation.')
    b.h('Separating the marbles by material')
    b.p('An alternating rocker below the barrel would send the first marble towards D and the second back to the tray. That assignment is correct if B leaves first. If C leaves first, both routes are wrong.')
    b.block(visits([('B',['Normal','Merge','Sorter','Near']),('C',['Control','Merge','Sorter','Far'])],57))
    b.ix('Magnetic sorter','Sorter')
    b.p('A <b>magnetic sorter</b> X uses a property that survives the join. The plastic marble B falls away at the near end of a magnetic strip. Attraction to the metal core of C keeps it against the strip long enough to reach the far outlet. The ideal rule assigns an outlet by material alone.')
    b.ix('Material')
    b.p('For this use of the sorter, each role must correspond to a different material before the tracks meet. With identical marbles both arrivals would take the same outlet, irrespective of their routes to the join.')
    b.ix('M-56')
    b.p('In the M-56 candidate model, B falls into a lower track and C travels under the strip to the far receiver.')
    b.lesson('magnetic')
    b.p('The M-56 strip is the separating leaf: one inlet, two outlets, no retained logical state. The other leaves are the T-17 lower catch and B-01 far receiver, both transport paths with one inlet and one outlet.')
    emit(b,'magnetic')
    timing(b)
    b.ix('Simulation')
    b.p('A mechanical simulation tests whether a particular geometry produces the specified exits. It computes the motion under gravity, magnetic attraction and collisions. The test records which openings each marble actually crosses.')
    b.block(seq(['0.00 s','0.50 s','0.63 s','0.88 s'],['B enters','C enters','B is past near','C is past far'],74))
    b.p('In this run C entered the sorter before B had passed the near outlet. A delay at that outlet could affect both marbles. A trial that starts each marble in an empty apparatus cannot reveal this interaction.')
    b.block(table(['What varied','Passed','What was counted'],[
             ['Eight factors, three settings each','2,845 / 6,561','Settings sorting both'],
             ['Neighbours of the chosen setting','477 / 486','Launches'],
             ['Four factors changed together','128 / 128','Launches'],
             ['All four-marble orders','320 / 320','Marbles'],
             ['Long runs, tighter entry range','238 / 240','Marbles']],
             [2.3,1.22,1.52],rh=26,highlight=[4],mono=[1]))
    b.p('In an earlier series, 236 of 240 marbles reached the required outlet. All four failures disappeared when the marbles were tested separately. In one failure mode B lodged at the lip. The next arrival dislodged B and missed its own outlet. Resetting the apparatus removed the obstruction. The last row of the table uses a narrower range of entry conditions, wider spacing and new random samples. Two metal-cored marbles reached the end of the strip but missed the required crossing. Because several conditions changed together, the difference between 236 and 238 cannot be attributed to any one change.')
    b.exercise(1,'Predict the exits for C, B, B, C. Could an alternating rocker reproduce this sequence? What would removing the magnetic field change?',
        'The exits are far, near, near, far. An alternating rocker cannot produce successive near exits. Without magnetic attraction C loses the means of crossing the gap. In the field-off trials both kinds took the near route.')
    b.exercise(2,'Suppose B jams just before D. Where does C stop? Would replacing the second meeting with a long detour preserve the same guarantee?',
        'C remains in the tray because B cannot return. A detour of any finite duration would eventually let C leave without a flip. The second meeting prevents that error even when the request never finishes.')
    b.sources([('Barrel trials',SOURCE+'m18/README.md'),('Sorter experiments',SORTER+'README.md'),('Sampled run',SORTER+'replay-trace.json')])


def shared(b):
    b.chapter('shared','The Shared Bit and the RF-bit')
    b.p('A single barrel and two alternating rockers can route the same pair of marbles differently on successive releases. The sorter X already separates the marbles by material. Its control outlet carries C twice, first on the way back to the barrel and then on the way to exit 2.')
    b.p('The required destinations alternate. Place a rocker on the control outlet of X and start it at 1. The first visit tips it to 0 and returns C to the barrel. The next visit restores 1 and sends C to exit 2. A third visit would again return C to the barrel, as the next request requires.')
    b.ix('Phase rockers')
    b.p('B also needs alternating routes. If both marbles passed through a single rocker once per release, their two visits would restore its initial position after <i>each</i> release. Even with B always first, B would take the same route both times. Instead, give B a separate rocker H, initially at 1. These <b>phase rockers</b> each record the visits of one marble.')
    b.block(visits([('C',['Barrel','X','C rocker','Return or exit']),('B',['Barrel','X','H rocker','D or home'])],55))
    b.p('New C and New H give the positions of the control and helper rockers after the visit. H at 0 directs B through D. H at 1 returns B to the tray directly.')
    b.block(table(['Release','New C','Control goes to','New H','Helper goes to'],[
             ['First','0','Barrel','0','D, then barrel'],['Second','1','Exit 2','1','Barrel directly']],
             [1,.75,1.5,.75,1.55],rh=29,mono=[1,3],highlight=[0]))
    b.p('The two rockers can disagree temporarily. For example, B can get back to the tray before C reaches its rocker. B cannot reach H again until the tray releases both marbles. By then C has also passed its rocker. Thus each rocker changes exactly once between the two releases.')
    emit(b,'phase')
    b.h('Two ways to change the same bit')
    b.p('The repair now flips D once and sends C to a fixed exit. An ordinary subtraction must also flip D, but its exit must report the new value. For this operation, lead C directly to D. The direct track and the track from H now share the inlet of D.')
    b.p('The material of the marble identifies the operation after the join. Place a sorter S0 on the left arm of D and another, S1, on the right. S0 sends C to exit 0 and S1 sends C to exit 1. Both sorters send B back to the barrel. Thus when D starts at 1, either marble clears D and reaches S0. Only C can leave by exit 0.')
    b.p('If D starts at 0, either marble sets D to 1 and reaches S1. C must leave by exit 1 to signal the new value, while B must return to the barrel. Sorting on S0 alone would leave these two routes indistinguishable.')
    b.ix('Branch','Blind')
    b.p('The direct inlet S is called <b>Branch</b> because the new value of D selects the exit. The inlet L leading to the barrel is called <b>Blind</b>. On this route C always leaves by exit 2, whichever value D takes. H.data denotes the path from the helper rocker to D.')
    b.block(visits([('C',['S','Join','D','S0 or S1','0 or 1']),('B',['H.data','Join','D','S0 or S1','Barrel'])],50))
    b.ix('Shared Bit','Public exit')
    b.p('The two inlets act on a single stored digit D. The assembled <b>Shared Bit</b> has two inlets, S and L, and three outlets, 0, 1 and 2. C enters and leaves; B remains inside the component.')
    b.ix('Shared Bit','Branch','Blind')
    b.block(table(['Inlet','Old D','Who flips D','New D','Where C leaves'],[
             ['S   Branch','0','C','1','1   Right'],['S   Branch','1','C','0','0   Left'],
             ['L   Blind','0','B','1','2   Fixed'],['L   Blind','1','B','0','2   Fixed']],
             [1.2,.75,1.25,.8,1.45],rh=26,mono=[1,2,3],highlight=[2,3]))
    b.lesson('direct-shared')
    b.p('The one-barrel candidate model uses eight powered wheels to return the marbles to the required heights. Each Shared Bit retains its own helper.')
    emit(b,'direct-shared')
    b.ix('Contact','Readiness','Public exit')
    b.p('A <b>contact</b> is one action of an active part. In the '+b.ref('room-trace','record of one repair')+', B reaches D at step 5 and tips it at step 6. C leaves at step 10. At that instant B still has to pass X and H. In another order of events, X could have sorted B before C left, leaving only H. If B also passed H, it would already be home.')
    b.note('Invariant and cost  /  One barrel',
        'At full readiness B is in the tray and both phase rockers show 1. Only D may have changed. From readiness to readiness, Branch takes two contacts, at D and one sorter. Blind takes twelve. Two releases, four visits to X, four to the phase rockers, one to D and one to S0 or S1 account for all twelve. At the public exit B may still require zero, one or two of these contacts. The ideal model retains this unfinished return. Physical trials wait for the mechanisms to settle.')
    b.p('If the next request starts as C leaves, Branch can proceed because B’s return bypasses D. Blind must wait for the same B to reach the tray.')
    b.h('A separate barrel for each meeting')
    b.ix('Two-barrel design')
    b.p('The phase rockers distinguish two releases from the same outlet. A second barrel makes that distinction by location. The first release always occurs at B1 and the second at B2. Each outlet can therefore have its own fixed pair of routes.')
    b.p('Initially B waits in B1. C enters at L and releases the pair. X1 sends C directly to B2 and B through D. The helper outlets of S0 and S1 both lead to B2. Whichever marble reaches B2 first must wait for the other.')
    edges,results=relay_examples()
    b.ix('Two-barrel design')
    relay_map(edges) # Check the source sockets; use the common wiring grammar below.
    b.lesson('direct-shared&layer=umc&returns=relay')
    b.p('The release at B2 requires B to have passed through D. X2 sends C to exit 2 and B home to B1. On a Branch request C visits D directly and leaves through S0 or S1, without disturbing B. The four outcomes can now be compared with those of the one-barrel Shared Bit.')
    rows=[]
    for inlet,old,who,new,exit_id in results:
        assert (new,who,exit_id)==(1-old,'C' if inlet=='S' else 'B',str(new) if inlet=='S' else 'Lexit')
        rows.append(['S   Branch' if inlet=='S' else 'L   Blind',old,who,new,'2' if exit_id=='Lexit' else exit_id])
    b.block(table(['Inlet','Old D','Who flips D','New D','Exit of C'],rows,[1.2,.75,1.25,.8,1.45],rh=23,highlight=[2,3],mono=[1,2,3,4]))
    emit(b,'relay')
    b.p('The two circuits agree on every row. Replacing two phase rockers with a barrel and sorter leaves seven active parts. Blind now takes eight contacts from readiness to readiness. There are two releases, two visits to each of X1 and X2, one to D and one to S0 or S1. The contact count gives no bound on travel time. The two-barrel design still requires physical tests.')
    exchange(b)
    rf(b)
    b.exercise(1,'Start with D at 1 and apply S followed by L. Repeat from the same initial position in the reverse order. Which observation distinguishes the two runs?',
        'S then L gives exits 0 and 2. L then S gives 2 and 1. The Branch exit distinguishes them. The final position is 1 in both cases because each run flips D twice.')
    b.exercise(2,'In the one-barrel Shared Bit the return from S0 is broken. For which initial D does Blind fail? Why can C no longer reach exit 2?',
        'Begin at 1. B tips D to 0 and reaches S0. The broken track prevents B from returning for the second release. C can reach the tray but cannot leave at exit 2, regardless of the order in which B and C left the first time.')
    b.sources([('One-barrel wiring',ROOM),('Return paths',SOURCE+'joint-room/README.md'),
               ('Two-barrel wiring',SOURCE+'relay/wiring.mjs'),('Contact orders',SOURCE+'relay/test.mjs'),('Relay proof',GIT+'research/shared-toggle/universality/Relay.lean')])


def guard(b):
    b.chapter('decjz','Decrement or jump if zero')
    rf_guard(b)
    b.ix('DECJZ')
    b.p('Return to the conflict at A. Starting with 11, a sale clears A and ends at 10. Starting with 00, the ordinary subtraction first produces 11. The machine must then clear A and continue to B to restore 00. The distinction between the two visits to A is the inlet used.')
    b.p('A fresh request enters the Branch inlet A.S. The return from underflow enters the Blind inlet A.L. These inlets change the same digit but have distinct exits. Either Shared Bit design implements this rule. The mechanical simulation uses the one-barrel design.')
    b.p('At A.S a new 0 ends the subtraction. A new 1 sends the borrow to B.S. A new 0 there also ends the subtraction. These two 0 exits can join at Decremented because both require the same continuation.')
    b.p('For example, a sale from 10 changes A to 1 and B to 0. The control marble follows A.S and B.S, then reaches Decremented with 01 stored. It never enters the repair track.')
    b.ix('Zero exit','DECJZ')
    board_map() # Check the source sockets.
    emit(b,'direct-decjz')
    b.lesson('direct-decjz')
    b.p('The only route to exit 1 of B requires both rockers to have changed from 0 to 1. The word began at 00 and is now 11. Connect exit 1 of B to A.L. The helper in A clears the low bit, leaving 10. Only after that flip can C take exit 2 of A to B.L. The helper in B clears the high bit. Exit 2 of B now leads to Zero.')
    b.block(seq(['00','01','11','10','00'],['Start','C at A','C at B','A’s helper','B’s helper'],82,2))
    b.p('In the word BA, B denotes the high Shared Bit. Inside each Shared Bit, B denotes its own ordinary helper marble. Only C travels between the two components.')
    b.note('Proof and cost  /  Four possible words',
       'From 01 and 11, A.S alone clears A and reports Decremented, leaving 00 and 10 respectively. From 10, A.S sets A and B.S clears B, leaving 01 at Decremented. From 00, two Branch visits and two Blind visits restore 00 and report Zero. These four cases exhaust the inputs and require one, two or four Shared Bit visits.')
    b.h('Two routes through an empty machine')
    b.p('Both designs take the same request, store the same final count and choose the same exit. Listen to the sequence of operations while C is inside. On the second row a sale is attempted and undone. On the first row the first FLIP track is never reached.')
    b.block(table(['Design','Visits at zero','Word BA during the call','Shared Bits'],[
        ['Read first','A.READ   B.READ','00   00   00','4'],
        ['Subtract first','A.S   B.S   A.L   B.L','00   01   11   10   00','2']],
        [1.35,2,2.1,1.15],rh=26,fs=10.3,mono=[1,2,3]))
    b.p('The physical trials below concern the second row. The RF-bit circuit has been run as a composition of ideal components. Its connecting tracks still require a layout.')
    b.h('Readiness for the next request')
    b.p('Start with two tickets and make four requests without resetting any part. The third and fourth requests should follow the same route. The fourth tests whether the first repair left the machine able to repeat it.')
    b.block(table(['Request','Start','Control visits','Exit','End'],[
        ['1','10','A.S   B.S','Decremented','01'],['2','01','A.S','Decremented','00'],
        ['3','00','A.S   B.S   A.L   B.L','Zero','00'],['4','00','A.S   B.S   A.L   B.L','Zero','00']],
        [.9,.7,2.3,1.5,.65],rh=27,mono=[1,2,4],highlight=[2]))
    b.p('The candidate assembly uses two one-barrel Shared Bits. Eight powered wheels in each component and eleven between them give 27 wheels in this layout.')
    times,grid=releases()
    b.ix('Simulation tick','Readiness')
    b.p('In the first simulated request from 00, C crossed Zero while the high Shared Bit’s helper was still returning. The three times below are measured from admission. One simulation tick is 1/960 of a second.')
    b.block(seq(times,['C exits at Zero','Last helper at collector','Ready for another drop'],77))
    b.p('In a longer run the same two helpers completed eight consecutive requests from 00. The machine was ready again at tick 1,364,245, including preparation. All 14 requests in the series covering the four initial words passed. Those runs used particular release conditions.')
    b.h('Detecting an incorrect path')
    b.ix('False successes','Release timing')
    b.p('Starting from 01, the simulator ran two requests at each of nine combinations of release position and drive timing. The first request always sold the last ticket. Every second request ended at Zero with the word 00. The table compares the paths taken on the second requests with the prescribed sequence of openings.')
    b.block(grid)
    b.p('At a drive offset of −0.25 s the wheels were a quarter of a second behind. With the drop centred, C crossed S0.helper, an opening reserved for the helper. With the drop shifted by +1 mm, C crossed the junction outlet merge3.out twice in succession before the first release and once before the second. The intended route crosses it once before each release. Both departures from the prescribed route occurred in the low Shared Bit. A test confined to the final word and exit would have accepted both.')
    b.p('At the same drive offset, the earlier wheel jammed at −1 mm. The revised wheel cleared that jam, but the number of correct paths across the eighteen requests fell from 17 to 16. In 37 further trials, removing a connection or lift prevented success in every case. These tests establish that the removed parts mattered on the tested routes. They cannot exclude other failures.')
    b.exercise(2,'C has reached Zero while the high helper is still returning. What follows about the word, the route and readiness for a new request?',
        'In the ideal circuit Zero implies the repaired word 00. On a physical board the observed crossing alone establishes neither the word nor the path. Check the digits and the sequence of ports separately. The helper must still return before the Shared Bit is fully ready.')
    b.sources([('DECJZ connections',SOURCE+'connected/contract.mjs'),('Failed and successful paths',LABS)])


def register(b):
    b.chapter('register','The shared counter')
    b.ix('Shared counter')
    b.p('Six Shared Bits can store a two-bit count and perform both INC and DECJZ. This allows a ticket machine to accept returns as well as sell tickets. Both operations must update the same word so that a returned ticket becomes available for the next sale.')
    b.p('Consider the word 10. If both operations enter the Branch inlet of A, both change the low digit to 1 and take the same exit. Their required continuations differ.')
    b.block(table(['Request','Before','After A','What has to happen next?'],[
         ('INC','10','11','Stop at 11.'),('DECJZ','10','11','Clear B to reach 01.')],
         [1.1,.84,.84,2.7],rh=27,mono=[1,2]))
    b.p('Assigning one operation to Blind would give it a separate exit, but that exit would reveal nothing about the new digit. Both operations need to distinguish the two possible results. We can provide two sets of Branch exits by storing two copies of each digit, provided every update changes both copies.')
    b.ix('Pairs of switches','Paths P and Q')
    b.p('Let U and V hold equal copies of A. The increment path P visits V through Blind, then U through Branch. The decrement path Q visits U through Blind, then V through Branch. The figure shows UV, two copies of <i>one</i> digit.')
    b.block((148,pairs))
    b.p('From UV = 00 both paths produce 11. On P the marble leaves U by exit 1 and finishes the increment. On Q it leaves V by exit 1 and carries the borrow to B. The two exits have independent tracks. No other request may read the pair between visits, when its copies disagree.')
    b.ix('Four switches')
    b.p('With a second pair for B, the '+b.ref('four-wires','four-switch board')+' supports addition and subtraction modulo four. Subtracting from 00 still leaves 11 at Underflow. Another subtraction would leave 10, although the machine had no tickets to sell.')
    b.lesson('direct-bidirectional')
    emit(b,'direct-bidirectional')
    b.h('Using increment to repair underflow')
    b.p('Adding one to 11 restores 00. Routing Underflow to INC therefore repairs the word, but the resulting exit is also used by an ordinary increment from 11.')
    b.block(table(['Request','Through INC','Required exit'],[
         ('Add to 11','11 → 10 → 00','Overflow'),('Repair after DECJZ at 00','11 → 10 → 00','Zero')],
         [1.65,1.17,1],rh=30,mono=[1]))
    b.ix('Repair flag R')
    b.p('Add a third pair R as a <b>repair flag</b>, initially 0. Before the paths join, route the final borrow through R.P. This sets R to 1 and leads to INC. An ordinary increment starts at INC with R still 0.')
    b.p('Route the final carry from INC through R.Q. A new 0 means R was 1. The repair is complete, the flag is clear and this exit leads to Zero. A new 1 means R was 0. The operation was an ordinary increment, but reading the flag has just set it.')
    b.block(table(['Journey','Entry','R before','R after','Destination'],[
        ('Repair','R.P',0,1,'Add one via A.P'),('Repair','R.Q',1,0,'Zero'),
        ('Addition','R.Q',0,1,'Clear R via R.P'),('Addition','R.P',1,0,'Overflow')],
        [1,.75,.92,.8,1.71],rh=27,mono=[1,2,3],highlight=[0,1]))
    b.p('To clear the flag, connect the 1 exit of R.Q to R.P. This time R.P changes 1 to 0. Its 0 exit is available because the repair uses its 1 exit. Connect the 0 exit to Overflow. Both exceptional paths now restore the flag.')
    b.ix('Six switches')
    b.block(register_table())
    b.lesson('direct-fixed-counter')
    emit(b,'direct-fixed-counter')
    b.p('A.P denotes entry to pair A by path P. The new value shared by the two copies selects the column for that path. In each trace the first two digits give BA and the last gives R. An empty sale follows the six pair visits below.')
    b.block(seq(['00 0','01 0','11 0','11 1','10 1','00 1','00 0'],['Start','A.Q','B.Q','R.P','A.P','B.P','R.Q'],76,3))
    b.p('An increment from 11 reaches R for the first time after clearing both digits. The last visit restores the flag.')
    b.block(seq(['11 0','10 0','00 0','00 1','00 0'],['Start','A.P','B.P','R.Q','R.P'],76,3))
    b.ix('Store')
    b.note('Invariant and proof  /  Repeated calls',
       'The store assigns a value to each switch. Assume initially that the two copies in each pair agree and R is clear. Each pair visit flips both copies, preserving agreement. Increments without overflow and sales from positive counts skip R. The two exceptional paths restore R to 0. Thus every request produces the required word and exit and restores the conditions for the next request. Induction covers any finite sequence of requests.')
    b.ix('Six switches')
    b.note('Cost  /  Six against four',
       'Each pair visit takes two Shared Bit visits. On the '+b.ref('six-wires','six-switch board')+' an empty sale takes twelve switch visits and an increment from 11 takes eight. Four switches suffice for the wrapping operations. These counts do not establish a minimum for the guarded counter.')
    b.exercise(1,'Trace P and Q separately from UV = 11 in the low pair. Then start the six-switch counter at BA = 11 and apply INC, DECJZ, INC.',
        'Both paths leave UV = 00. P reports 0 through U and carries to B. Q reports 0 through V and stops. The three requests give Overflow with 00, Zero with 00 and Incremented with 01. R is clear at all three exits.')
    b.exercise(3,'Omit the final R.P on an ordinary overflow. Construct a sequence in which the first answer is correct and the next one fails.',
        'Start at 11 and increment. The result is 00 at Overflow, but R remains 1. Apply DECJZ. The final borrow enters R.P and clears R. Its 0 exit leads to Overflow, bypassing the repair. The word remains 11 instead of 00.')
