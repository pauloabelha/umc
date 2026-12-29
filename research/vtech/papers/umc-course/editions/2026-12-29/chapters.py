"""Main text, chapters 1 through 9."""
from flow import *
from opening import pair, states, beside, chain
from circuits import BOARDS, ROOM, LABS, ROLES, SORTER, visits, poses, borrow, board_map
from records import register_table, pairs, releases
from relay import relay_map, relay_examples


def first(b, data):
    b.chapter('loop','The one-bit loop')
    b.p('There it goes again. The marble drops through the green funnel, takes the right fork and rides the wheel back up. It has been going round since before you came in. <b>How many laps has it made?</b>')
    b.block((254,pair))
    b.lesson('direct-loop')
    b.ix('Loop','Rocker','Inlet and outlet','State')
    b.p('Under the funnel a little bar A rocks on a pivot. Its position, or <b>state</b>, is 0 with the left end down and 1 with the right end down. The marble B arrives at the top opening, the inlet, tips A and leaves on the newly lowered side. Each row shows one visit. The unused outlet is marked <font name="Mono">∅</font>.')
    b.block(semantics(['in'],['A  (before → after)'],['Left','Right'],
        [[m,f'{a} → {d}',m if not arm else '∅',m if arm else '∅'] for m,a,d,arm in data['loop']],
        repeat=True,rh=24,number=True,weights=[1,1.75,1,1]))
    b.ix('Lap')
    b.p('Follow the first row back to the drawing. In the model a motor turns the wheel and gives the marble back the height it lost on the way down. In the Universal Marble Computer (UMC) drawing we have left out the wheel and all the bends. What matters here is where the two paths lead. From the inlet round to that same inlet is one lap.')
    b.p('Suppose the record began with A at 0. The first visit leaves the right end down, so the next visit sends the marble left. At the third visit the bar and the marble are just as they were at the first. We could copy the first two rows as often as we pleased. The dots save us an infinite amount of writing.')
    b.p('Now suppose you missed the beginning. All I tell you is that A started at 0. Look as the marble comes back to the inlet, just before it touches A. You see 1. One lap would do it. So would three, or five, or a hundred and one. If I leave you watching for another hour, will you be able to tell which it was?')
    b.ix('Parity','Bit')
    b.p('Try beginning two laps later. Everything you will see at the fork is identical, however patiently you watch. What you <i>can</i> tell me is whether the count is odd or even. That property is called <b>parity</b>. A memory that can distinguish just two possibilities stores one <b>bit</b> of information. Without the starting position even the parity of the elapsed count would be in doubt.')
    b.p('Now turn the question round. How much of the past do you need in order to predict the next turn? Knowing which end is down settles it. Knowing only that the marble has arrived leaves two possible answers. One bit is enough, and we can see why we need it.')
    b.block((126,states))
    b.ix('Finite-state machine')
    b.p('Each circle shows a state of A. Follow one arrow for each visit. A device whose next state and response are determined by its present state and input, with only finitely many states to choose from, is a <b>finite-state machine</b>. Our two circles describe the turns of the marble. To predict the time of its arrival we would have to know considerably more.')
    b.ix('Invariant')
    b.note('Invariant and proof  /  Counting at the inlet',
           'An invariant is a statement that remains true each time we reach a specified point. After n complete laps, A equals its starting value for even n and the other value for odd n. This holds at zero. One more lap reverses both the parity and the rocker, preserving the statement. The argument assumes that each turn leads back to the inlet.')
    b.h('Take the machine apart')
    b.ix('Rocker')
    b.p('The marble moves, the wheel moves and the rocker moves. Which of them remembers the last turn? Catch the marble on its way back and substitute another just like it. The alternation continues. Now let the original marble return, but secretly tip the rocker once while it is away. You will see the same turn twice.')
    b.ix('Component','Wheel','Tracks')
    b.p('We can describe a part by what can enter it, what it retains and what it sends out. We call such a part a <b>Component</b>. The Wheel takes a marble from a lower track to a higher one. The Bit is the rocker we just tested. The tracks lead a marble from one part to the next. A whole connected group can itself be a Component if we say which openings are accessible from outside.')
    b.ix('Wire')
    b.note('Definition  /  An ideal rule',
           'For each allowed arrival and present state, specify the next state and what leaves by each outlet. This is a rule for an ideal Component. It assumes the motion succeeds. A wire joining an outlet to an inlet means that what leaves the first arrives at the second. The table for A records these events without saying how long they take.')
    b.ix('Bit')
    b.block(beside('direct-bit','Lift the Bit out. Its left and right outlets are now ends of the journey. With the left end down, the approaching marble tips the right end down and leaves on the right. The next marble finds the bar where the first one left it.'))
    b.lesson('direct-bit')
    b.block((115,poses))
    b.p('We shall also use marbles with a metal core, marked C. An ordinary marble is marked B. Either kind tips the bar once. An empty inlet leaves the bar alone. The table records the rule for an isolated Bit, one arrival at a time.')
    assert [(r[0],r[1]) for r in data['bit']]==[(0,1),(1,0)]
    b.block(table(['Old pose','Arrival','New pose','Exit'],[['0   left down','B or C','1   right down','Right'],
        ['1   right down','B or C','0   left down','Left'],['Either','None','Unchanged','None']],[1.2,.8,1.1,.7],rh=25))
    b.ix('Return path','Loop without a bit')
    b.p('Do the opposite experiment. Keep a return path and leave the Bit out. Four turns, three straight tracks and a ramp bring the marble back to the wheel. You can still tell where it is on the track. Each time it passes the wheel intake, though, you find exactly the same record of earlier laps. There is none.')
    b.ix('Loop without a bit')
    b.block(duo([('simple-loop','Loop without a bit',RUN+'simple-loop'),('direct-loop','One-bit loop',RUN+'direct-loop')],189))
    b.lesson('simple-loop')
    b.p('In the one-bit construction the two arms join before the wheel. That is why one wheel can serve both. The marble has lost its choice of routes by the time it gets there, but the rocker still points to the side it took. Read the two rows below as two separate starts, with no adjustment during a run.')
    b.block(table(['Lap','0','1','2','3','4'],[[f'Start at {rows[0][1]}',rows[0][1],*[v[2] for v in rows]]
         for rows in [data['loop'],data['reverse']]],[2,1,1,1,1,1],rh=25,mono=[1,2,3,4,5]))
    b.p('Take out the ramp. The first turn still looks perfect. Only when the marble fails to reappear do we notice what was missing from our first account. A turn is an event at the Bit. A lap requires the return as well.')
    b.exercise(1,'Begin at 1. Which two exits come first? Begin at 0 instead. Which exit comes on visit 101?',
       'From 1 the first visit leaves 0 and goes left. The second restores 1 and goes right. From 0, fifty pairs restore the original position, so visit 101 tips right.')
    b.exercise(2,'One wire is cut just beyond the left fork. Can a single successful lap certify the loop?',
       'No. Start at 0 and the first lap uses the intact right arm. The second visit tips left, but no second lap finishes. Observe the same marble crossing the inlet again from both possible starting positions to test both arms.')
    b.sources([('Rocker trials',SOURCE+'m08/README.md'),('Return path',SOURCE+'compact/README.md'),
        ('Loop proof',BOARDS),('Transport proof',SOURCE+'audit/Transport.lean')])


def two(b,data):
    b.chapter('two','The two-bit loop')
    b.ix('Loop','Counter')
    b.p('Suppose we want to distinguish the first lap from the third. Put a second rocker below the first and send every marble through both. Start them together. After one lap they both show 1. After two they both show 0. We have bought a second rocker and gained nothing.')
    b.p('The second rocker ought to count <i>pairs</i> of laps. How can we tell it when a pair is complete? The first rocker already tells us. Starting from 0 it sends every second visit out on the left. Lead only that arm to the second rocker. Return the right arm directly, and return both arms of the second rocker to the first.')
    b.block(beside('direct-counter','Call the first rocker A and the second B. Here B labels a rocker, not the travelling marble. A changes on every lap. B changes only when A goes from 1 to 0. All three ways home end at A.',187))
    b.lesson('direct-counter')
    b.ix('Binary notation','Word BA')
    b.p('A tells us whether a lap is left unpaired. B tells us whether the number of completed pairs is odd. Write their positions as a <b>word</b>, BA, with B on the left. Count two for B and one for A. This way of writing numbers with zeros and ones is called binary notation. We call A the low bit and B the high bit.')
    b.block(seq([f'{n:02b}' for n in [0]+[r[1] for r in data['counter']]],['Start','Lap 1','Lap 2','Lap 3','Lap 4']))
    b.p('Watch the second lap very closely. We start at 01. The instant A tips, the word becomes 00. If you happened to look then, you might think the machine had lost your first lap. But the marble is on the way to B. The pair is still to be recorded. Only after B tips and the marble returns may we read 10.')
    b.h('What did the fourth lap erase?')
    b.ix('Wraparound','Modulo four')
    b.p('The fourth lap clears A and then B. The pair of pairs would need a third rocker. In its absence we have returned to 00, an effect called <b>wraparound</b>. Six laps and ten laps both leave the word 10. On division by four they leave the same remainder, two. The board counts <b>modulo four</b>.')
    b.p('The two histories have more in common than the same display. At the instant of return the marble is at the same inlet and every part that can affect a future turn is in the same state. If we put a bell on every exit now, the two performances will agree note for note. We could have counted the bells from the beginning, of course. We would have supplied the missing memory ourselves.')
    b.ix('Invariant')
    b.note('Invariant  /  Exactly four records',
       'Start at 00. At return n the word represents the remainder of n on division by four. The four transitions in the diagram prove the induction step, including the wrap. All four words occur. Fewer than four states would force two different remainders to share an answer.')
    b.exercise(2,'Can two different initial words produce the same sequence of turns at A alone? What other observation separates them?',
        'Yes. From 00 and 10, A starts at 0 and alternates identically. Watch B when A next tips left. From 00 the first visit to B tips right, from 10 it tips left. The two high bits are now distinguishable.')
    b.sources([('Counter assembly',SOURCE+'loop/assembly.mjs'),('Counter geometry',SOURCE+'loop/README.md')])


def arithmetic(b,data):
    b.chapter('inc','Increment')
    b.p('You want to count people entering a room. The two-bit loop is a very poor doorman. By the time the second person arrives it may have counted the first one several times.')
    b.p('Cut all the tracks that used to bring the marble back to A. Let each person drop one marble. It travels exactly the route that one lap used to take, until we catch it on a cut track. The next person supplies the next marble. Nobody touches either rocker.')
    b.ix('Requests','Increment (INC)','INC')
    b.block(beside('direct-inc','A request begins when a marble enters A. It ends at an exit. The operation of adding one is called <b>increment</b>, or INC. Begin at 01 and follow the left outlet of A into B. The word goes through 00 before finishing at 10.',180))
    b.lesson('direct-inc')
    b.ix('Carry')
    b.p('Why the left outlet? If A was 0, flipping it adds one and we can stop. If A was 1, flipping it <i>subtracts</i> one. To come out one ahead, we must add two. That unpaid two is the carry. The marble on its way to B is how the machine delivers it.')
    b.ix('Overflow')
    b.p('Keep the track from B’s left arm separate. It is used only when both digits clear, so we can hear the missing four fall into a different cup. Call that cup <b>Overflow</b>. The other two ends can share the Normal cup.')
    b.block(borrow('Overflow',0))
    b.p('Catch a marble at Overflow and you can tell me more than the new word 00 tells you by itself. If we started at 00, somebody just completed a group of four. It might be the fourth person or the eighth. Once you empty the cup and forget which one it was, the old ambiguity returns.')
    b.note('Cost  /  Counting visits',
       'Count one visit each time a rocker is tipped. INC costs one visit when A starts at 0, two when it starts at 1. In a longer chain each low 1 clears and passes the carry on. The first 0 ends the chain. A word made entirely of ones uses every rocker and overflows.')
    b.exercise(2,'How could you distinguish eight admissions from four with this board, without watching the digits?',
        'Start at 00, keep the Overflow cup separate and do not empty it. One marble reaches it for every four admissions. Two marbles there mean eight completed admissions if the choice is four or eight. The cup itself is extra storage.')
    b.sources([('Carry and borrow',SOURCE+'m08/board.mjs')])
    b.chapter('dec','Decrement')
    b.ix('Decrement (DEC)','DEC')
    b.p('Somebody leaves the room. Could we run the marble backwards? At the common cup we would immediately have to choose which of two paths to take. There is a much simpler way to subtract one, or <b>decrement</b> the count.')
    b.ix('Borrow')
    b.p('Start at 10. The first rocker has no unit to give us. We tip it anyway. The display goes up to 11, an increase of one when we wanted a decrease of one. We now owe a decrease of two. Lower B from 1 to 0 and the word becomes 01. We have borrowed a pair and put one of its units back.')
    b.block(beside('direct-dec','This time the <i>right</i> outlet of A feeds B. A new 1 means a borrow. A new 0 means we found a unit to remove and are finished. The two rockers obey exactly the same local rule as before.',178))
    b.lesson('direct-dec')
    b.ix('Underflow')
    b.p('At B the right outlet now means that the borrow has run off the end of the word. Give it a separate cup called <b>Underflow</b>. Read the first row slowly. Both local actions were lawful.')
    b.block(borrow('Underflow',1))
    for key in ['inc','dec']:
        for n,after,out in data[key]:
            assert after==(n+(1 if key=='inc' else -1))%4 and out==int(n==(3 if key=='inc' else 0))
    b.p('We asked for one less than zero and got three. On a dial with four marks, moving one place backwards from zero really does land on three. For the number of people in a room, the very same result is absurd. The choice of what a counter ought to do at the end of its range belongs to the problem we give it.')
    b.note('Proof  /  The borrow',
        'Let k count the zeros at the low end of the word. At the first 1, removing a unit of weight 2<super>k</super> and setting the k lower digits adds back 2<super>k</super> − 1. The net change is −1. With no such 1, all the digits become 1 and the final borrow is still outstanding.')
    b.exercise(1,'Start at 00. Ask the unmodified DEC board twice. Where does each marble land?',
        'The first marble changes 00 to 01 to 11 and reaches Underflow. The second finds A at 1, clears it and stops at Normal with 10. The first result became the second input.')


def empty(b):
    b.chapter('empty','The empty machine')
    b.ix('Last ticket')
    b.p('There is one ticket left. You press the button. As soon as the machine is ready again I press it. What should the display say after each of us? Zero, both times. Yet only one of us is going to the concert.')
    b.p('If we attach the ticket dispenser to the Normal cup of DEC, you get the ticket and I get none. That seems quite satisfactory until a third customer comes along. My marble has left 11 on the board. The third customer will get a ticket that never existed.')
    b.ix('Zero exit','DECJZ')
    b.p('We must keep two promises at once. A successful request takes one ticket and sends the marble out through <b>Decremented</b>. A request that finds the machine empty leaves the count at zero and takes a different exit, <b>Zero</b>. We can use the second track to lead to a different operation. This is why the instruction is called <b>decrement or jump if zero</b>, abbreviated DECJZ.')
    b.block(table(['Start BA','After plain DEC','Required BA','Required exit'],[
        ['00','11','00','Zero'],['01','00','00','Decremented'],
        ['10','01','01','Decremented'],['11','10','10','Decremented']],
        [1,1.45,1.3,1.6],rh=27,highlight=[0,1],mono=[0,1,2]))
    b.lesson('direct-problem')
    b.h('Send the marble back')
    b.p('Only one row is wrong. Better still, the marble that finds the wrong answer has a track all to itself. Every time it reaches Underflow we know the word is 11. All we have to do is tip each rocker once more. Let us send that marble back to A.')
    b.block(seq(['00','01','11','10'],['Start empty','A tips','Underflow at B','Back to A'],83))
    b.p('A tips left and the marble falls into the cup marked Decremented. We still owe a visit to B. Perhaps we were foolish to let the left arm of A end at that cup. Let us connect it to B instead.')
    b.p('Before we move the track, put three real tickets into the machine and try to sell one. This customer also arrives at A with the word 11. The left arm must now end at the cup. Sending it on to B would sell one ticket and erase all three.')
    b.ix('Merge')
    b.block(beside('merge','To lead a fresh request and a returning marble to the same opening, we need a junction. This <b>Merge</b> accepts either inlet and delivers the same marble at its single outlet. Once the marble leaves, the ideal junction retains no record of which way it came.',155))
    b.lesson('merge')
    b.block(table(['How we arrived','BA at A','After A','Where to go now'],[
         ['Fresh request','11','10','Finish here'],['Repair after underflow','11','10','Continue to B']],
         [1.65,.8,.85,1.4],rh=30,mono=[1,2],highlight=[1]))
    b.p('Cover the first column with your hand. The two rows are now the same right up to the point where they demand different answers. You have just done to the table what the Merge did to the machine.')
    b.ix('Fixed wiring')
    b.p('We could promise to move the track only when we see an underflow. But then <i>we</i> would be remembering what happened. In a machine with <b>fixed wiring</b> every outlet has its destination before the first marble is released. Moving a rocker is allowed by its rule. Moving its track is our intervention.')
    b.h('Try the other end first')
    b.p('Why start the repair at A? Start it at B instead. The word is 11. B tips to 0, leaves 01 and sends the marble to Decremented. To see why we cannot simply redirect that outlet either, subtract one from 10 in the ordinary way. A tips right, leaving 11, and hands the marble to B. There we are again, at the same opening with the same word, this time obliged to stop after B.')
    b.ix('Merge')
    b.note('Proof  /  What the merge loses',
        'Assume one traveller of a fixed kind, the same inlet, identical retained state, and parts that cannot observe time or the incoming lane, and a deterministic rule, meaning one possible result for each allowed input and state. Equal situations give the same next outlet and state. Repeating the argument gives the same entire continuation. The two requests above require different continuations. This rules out these merged returns under those assumptions. It places no lower bound on all possible subtraction circuits.')
    b.p('Think of the marble in the first row as carrying a question, “Which arm did I take?” In the other row we want to give an order, “Tip this rocker and let me continue, whichever arm went down.” The trouble is that after the join we cannot tell which job the marble is doing.')
    b.p('There is something a junction need never take away from a marble. A marble that went in with a piece of metal inside it comes out with the metal still there. We could let a second, ordinary marble do the tipping, while the first waits. But if it is to announce that the repair is finished, what can make it wait <i>long enough</i>?')
    b.exercise(1,'Begin with two tickets. What must the machine report on three requests, including the last two words?',
        'From 10, the first sale leaves 01 and the second 00. Both take Decremented. The third takes Zero and still leaves 00. The last two words agree but their exits differ.')
    b.exercise(3,'Suppose a fork can distinguish two incoming lanes even after they enter the same housing. Does the argument with the covered column apply?',
        'Only if the lanes have really become indistinguishable before the choice. If their positions determine the outgoing path, lane is part of the input. The two rows differ in a column we suppressed, and the equal-situation premise fails. Whether real lanes stay separate is a further mechanical question.')
    b.sources([('Illustrated repair',ROOT+'research/vtech/papers/umc-course/DECJZ.html'),('Local rules',ROLES)])


def waiting(b):
    b.chapter('barrel','Waiting')
    b.p('Give the metal-core marble a very long track. While it rolls down the track, an ordinary marble can tip the rocker and get back. How long should we make the track?')
    b.p('Time the trip. Add a generous margin. Now imagine the ordinary marble arriving just too late to catch a pocket of the wheel. It has to wait for the next one. If we lengthen the other track again we have to ask the same question about the next delay. We would need a bound on how late the ordinary marble could be.')
    b.p('What would you do if you were standing there yourself? You would hold the metal marble until you saw the other one come back. That gives us a much more useful specification for a piece of machinery.')
    b.ix('Barrel M-18','M-18','Helper marble B','Control marble C')
    b.block(beside('barrel','Let the ordinary marble B be the <b>helper</b>. The metal-core marble C carries the request, so we call it the <b>control</b> marble. The hinged tray in the M-18 barrel is to hold either one alone and to tip when they meet.',175))
    b.lesson('barrel')
    b.p('Put B in the tray. No marble comes out. Send C down the same opening. Under the rule we want, the load tips the tray and both leave by a common track. If C had arrived first we would get the same pair. The order in which the two roll out is a different matter. We have made no promise about it.')
    b.block(table(['Tray before','Arrival','Out','Tray after'],[
             ['Empty','B','None','Holds B'],['Empty','C','None','Holds C'],
             ['Holds B','C','B and C','Empty'],['Holds C','B','B and C','Empty']],
             [1.2,1,1,1.25],rh=25,mono=[1],highlight=[2]))
    b.ix('Mixed pair')
    b.note('Rule  /  One of each',
           'Only the four cases shown are specified. We use one B and one C. The two-marble rule says nothing about BB or CC. Before reuse the tray must return to its holding position and the way out must clear. These are assumptions to test on a mechanism.')
    b.ix('Two meetings')
    b.h('Why we need two meetings')
    b.p('There is a small catch. At the first meeting we have merely let the helper out. It has done no work yet. If we let the control marble leave for the next job as well, it could arrive there before the rocker moved.')
    b.ix('Data rocker D')
    b.p('Call the rocker that holds our number D, for data. Lead C back to the barrel. Give B a route through D, then bring it back to the same barrel. Below, each row follows one marble. The horizontal distances say nothing about which one arrives first.')
    b.block(visits([('C',['Barrel','Short route','Barrel']),('B',['Barrel','Flip D','Barrel'])],55))
    b.p('If C is first it must wait. If B is first it has already tipped D. In either case the second release certifies that the work has been done. We can now let C out by a fixed exit, which we number 2, and return B to its starting place.')
    b.block(visits([('C',['Barrel','Exit 2','Next job']),('B',['Barrel','Home route','Barrel'])],55))
    b.note('Proof  /  What a release guarantees',
           'After the first release there is just one helper. Its only path back passes through D. A second release requires that helper to be back. Thus the flip precedes any authorised departure of C. This proves the order of the events if they occur. A stuck helper can prevent the second release altogether.')
    b.p('We have taken two liberties in these drawings. We have drawn different paths for marbles that roll out of the same tray. Worse, we have drawn different paths for the same marble on its two trips. How much of this can we manage with a magnet?')
    b.h('Which marble came out?')
    b.p('A rocker below the tray would alternate. Suppose we arrange for the first exit to lead to D. That works when B comes out first. Interchange the order of departure and C goes to D. The rocker has answered “Which came first?” We needed it to answer “Which is B?”')
    b.block(visits([('B',['Normal','Merge','Sorter','Near']),('C',['Control','Merge','Sorter','Far'])],57))
    b.ix('Magnetic sorter','Sorter')
    b.p('An ordinary marble rolls away under the near end of a magnetic strip. The metal core in C lets the strip carry it farther before it falls. This is the rule for a <b>magnetic sorter</b>. Label this one X. We can now put both travellers on the same stretch of track and separate them again.')
    b.ix('Material')
    b.block(table(['Arrival at X','Material','Outlet','State kept'],[
             ['B','Ordinary plastic','Helper','None'],['C','Metal core','Control','None']],
             [1,1.45,1,1],rh=29,mono=[0]))
    b.p('We have to decide which material will do which job <i>before</i> the paths meet. If we send identical marbles down both paths, a magnet beyond the join will tell us nothing about their origin.')
    b.ix('M-56')
    b.block(figure('magnetic','The proposed M-56 arrangement. B falls into a lower track. C travels under the strip to the far receiver.',185))
    b.lesson('magnetic')
    b.ix('Simulation')
    b.p('So far we have described the exits we want. To see how much that leaves out, look at a mechanical simulation. Here a computer follows the moving bodies under gravity, magnetic attraction and collisions. It records which openings the marbles actually cross. It can lose a marble.')
    b.block(seq(['0.00 s','0.50 s','0.63 s','0.88 s'],['B enters','C enters','B is past near','C is past far'],74))
    b.p('These are four samples from one simulated run. At the second sample C has entered while B is still in the apparatus. A lip that slows B can affect C. Testing each object alone misses precisely that possibility.')
    b.block(table(['What varied','Passed','What was counted'],[
             ['Eight factors, three settings each','2,845 / 6,561','Settings sorting both'],
             ['Neighbours of the chosen setting','477 / 486','Launches'],
             ['Four factors changed together','128 / 128','Launches'],
             ['All four-marble orders','320 / 320','Marbles'],
             ['Long runs, tighter entry range','238 / 240','Marbles']],
             [2.3,1.22,1.52],rh=26,highlight=[4],mono=[1]))
    b.p('In an earlier set of long runs, 236 of 240 marbles crossed the right opening. The four that failed all passed when tried alone. An earlier B could lodge at the lip, get knocked free by its successor and spoil the successor’s passage. Starting over removed the obstruction we needed to see. The last row uses a narrower range, wider spacing and fresh random choices. Two metal marbles reached the end of the strip but missed the required crossing. Several things changed together, so the two counts cannot tell us which change helped.')
    b.exercise(1,'Send C, B, B, C through a working sorter. Predict the exits. What did switching off the field do in the model?',
        'With the field on the sequence is far, near, near, far. Without attraction C loses the means of crossing the gap. In the field-off trials both kinds took the ordinary route. A rocker set to alternate cannot give two successive near exits.')
    b.exercise(2,'Suppose the helper wedges just before D. What should happen to C? Would an arbitrarily long detour do as well?',
        'C must stay at the second meeting point because no B can arrive. Any finite delay that eventually releases C can release it without the flip. Waiting for the actual return preserves order even in a run that never finishes.')
    b.sources([('Barrel trials',SOURCE+'m18/README.md'),('Sorter experiments',SORTER+'README.md'),('Sampled run',SORTER+'replay-trace.json')])


def shared(b):
    b.chapter('shared','One bit, two entrances')
    b.p('Set the two control marbles from our drawings side by side. Of course we cannot. It is the very same C on both trips. It has the same metal core, and X will send it down exactly the same track. We still owe an explanation of how C ever gets out.')
    b.p('The two occasions must alternate. We know a piece of apparatus that keeps precisely that much history. Put a rocker on the C path just after X. Start it at 1. The first visit tips it to 0 and leads C back to the barrel. The second tips it to 1 and sends C out at exit 2.')
    b.ix('Phase rockers')
    b.p('Can we use that rocker for B as well? If both marbles pass through it once per release, the second undoes the first flip. Even the choice of which one sees 0 would depend on their order. Give B its own rocker H, also starting at 1. Each rocker now counts visits by just one traveller. We call them <b>phase rockers</b> because they distinguish the two stages of a job.')
    b.block(visits([('C',['Barrel','X','C rocker','Return or exit']),('B',['Barrel','X','H rocker','D or home'])],55))
    b.p('The drawing calls the control rocker C too. In the next table the digits belong to the rockers. Position 0 on H sends B through D. Position 1 leads it home without another flip of D.')
    b.block(table(['Release','New C','Control goes to','New H','Helper goes to'],[
             ['First','0','Barrel','0','D, then barrel'],['Second','1','Exit 2','1','Barrel directly']],
             [1,.75,1.5,.75,1.55],rh=29,mono=[1,3],highlight=[0]))
    b.p('Suppose B gets a splendid start and reaches the barrel again before C has even reached its rocker. It cannot get another visit to H until C is back too. The barrel forces the two separate counts to agree at their next meeting.')
    b.h('Let the same rocker answer two questions')
    b.p('We have made a rather elaborate machine for tipping D once. The reason for all this trouble is that we also want to be able to tip D the old way. Give C a second way into the machine, straight to D. That path and the helper’s path must join. This is exactly where our ticket machine came to grief.')
    b.p('Put a sorter under <i>each</i> arm of D. The one on the left is S0 and the one on the right S1. If C tips D, the sorter lets it leave through the corresponding arm, 0 or 1. If B tips D, either sorter returns it to the barrel. Think back to the column we covered with a finger. On a fresh request at 11 it is C that tips A and leaves by 0. In the repair it is B that tips A and returns to the barrel. We have put the missing column back into the machine.')
    b.ix('Branch','Blind')
    b.p('Call the direct inlet <b>Branch</b>, marked S. It reports the new position. Call the inlet through the barrel <b>Blind</b>, marked L. It always leads C to exit 2. The arm of H that sends the helper to D is marked H.data.')
    b.block(visits([('C',['S','Join','D','S0 or S1','0 or 1']),('B',['H.data','Join','D','S0 or S1','Barrel'])],50))
    b.ix('Shared Bit','Room','Public exit')
    b.p('Both entrances change exactly the same stored bit. Enclose the apparatus in one room. Only the two entrances and three exits are accessible from outside. We call these openings public. We can now use this whole Component as a switch. We call it a <b>Shared Bit</b>.')
    b.ix('Shared Bit','Branch','Blind')
    b.block(table(['Inlet','Old D','Who flips D','New D','Where C leaves'],[
             ['S   Branch','0','C','1','1   Right'],['S   Branch','1','C','0','0   Left'],
             ['L   Blind','0','B','1','2   Fixed'],['L   Blind','1','B','0','2   Fixed']],
             [1.2,.75,1.25,.8,1.45],rh=26,mono=[1,2,3],highlight=[2,3]))
    b.lesson('direct-shared')
    b.block(figure('direct-shared','One proposed room in the mechanical simulation. Eight wheels lift the travellers. One ordinary helper stays assigned to this room.',201))
    b.ix('Contact','Readiness','Public exit')
    b.p('How soon could we use the room again? In the '+b.ref('room-trace','record of one repair')+', a contact means one action of an active device. The helper reaches D at step 5 and tips it at step 6. Control leaves at step 10. B is at X, still waiting to be sorted. Suppose X sorts B just before C leaves. Then only H remains. If B also passes H before C leaves, the helper is already home at the public exit.')
    b.note('Invariant and cost  /  One barrel',
        'At full readiness B is home, both phase rockers show 1 and only D may have changed. Counting from readiness back to readiness, Branch takes two contacts and Blind takes twelve. When C leaves on Blind, B may still need two contacts, one or none. The model carries any unfinished work into the next call. In a physical trial we wait for the helper and mechanisms to settle.')
    b.h('A different place for the second meeting')
    b.ix('Two-barrel design')
    b.p('We used two rockers to tell us which meeting was taking place. Why hold both meetings in the same barrel? Put a second barrel B2 beyond the first, B1. When a pair comes out of B1 there is no longer any question which meeting it was.')
    b.p('Start B in B1. Enter at L. The first sorter X1 sends C to B2 and B through D. Both arms under D send the helper to B2. Cover the lower right corner of the drawing until you are sure both travellers can reach it. Whichever one you trace first has to wait there.')
    edges,results=relay_examples()
    b.ix('Two-barrel design')
    b.block(relay_map(edges))
    b.lesson('direct-shared&layer=umc&returns=relay')
    b.p('When B2 tips, X2 sends C out through 2 and B back to B1. On a Branch request C goes straight through D and out, as before. The barrel that released the pair now supplies the information formerly stored in the two phase rockers.')
    rows=[]
    for inlet,old,who,new,exit_id in results:
        assert (new,who,exit_id)==(1-old,'C' if inlet=='S' else 'B',str(new) if inlet=='S' else 'Lexit')
        rows.append(['S   Branch' if inlet=='S' else 'L   Blind',old,who,new,'2' if exit_id=='Lexit' else exit_id])
    b.block(table(['Inlet','Old D','Who flips D','New D','Exit of C'],rows,[1.2,.75,1.25,.8,1.45],rh=23,highlight=[2,3],mono=[1,2,3,4]))
    b.p('The four results agree. We have traded two phase rockers for a barrel and a sorter, keeping seven active parts. Count the contacts on Blind. Two releases, two trips through X1, two through X2, one flip at D and one visit to S0 or S1 make eight. The shorter count tells us nothing about travel time. The second tray and its tracks still need physical tests.')
    b.exercise(1,'Start D at 1 and ask for S followed by L. Repeat in the opposite order from the same starting pose. Which observation distinguishes the runs?',
        'S then L gives exits 0 and 2. L then S gives 2 and 1. Both flip D twice, leaving it at 1. The exits distinguish the runs. The final position alone cannot.')
    b.exercise(2,'In the one-barrel room the return from S0 is broken. Which initial D makes Blind fail, and what prevents C from getting out?',
        'Begin at 1. B tips D left to 0 and reaches S0. With no return the second pair cannot form. C can reach the tray but cannot leave at 2. Reversing the order after the first release makes no difference.')
    b.sources([('One-barrel wiring',ROOM),('Return paths',SOURCE+'joint-room/README.md'),
               ('Two-barrel wiring',SOURCE+'relay/wiring.mjs'),('Contact orders',SOURCE+'relay/test.mjs'),('Relay proof',GIT+'research/shared-toggle/universality/Relay.lean')])


def guard(b):
    b.chapter('decjz','Decrement or jump if zero')
    b.ix('DECJZ')
    b.p('Put three tickets in the machine and stop the marble just above A. Put no tickets in a second machine and let its marble run until the borrow has passed B. Both displays read 11. Previously we had nowhere to send the second marble except to a place the first could also reach on an ordinary subtraction.')
    b.p('Replace each rocker by one Shared Bit. Either design gives us the same exits and the same change of bit. We use the one-barrel rooms for the simulation. The first marble is at the Branch inlet of A, which we write A.S. Lead the second to the Blind inlet A.L. The displays still agree. The locations of the two marbles now tell us everything we need to know.')
    b.p('Use the upper path in the drawing for an ordinary subtraction. A new 0 finishes it. A new 1 carries the borrow to B.S, where a new 0 also finishes it. The two successful paths can join because we want exactly the same thing from then on.')
    b.ix('Zero exit','DECJZ')
    b.block(board_map())
    b.lesson('direct-decjz')
    b.p('A new 1 at B means both digits had been zero. The lower path visits A.L and then B.L. A’s helper clears A. When C emerges at 2, that flip has already happened. B’s helper clears B. Only then does C get to the Zero exit. We have built the repair using fixed tracks.')
    b.block(seq(['00','01','11','10','00'],['Start','C at A','C at B','A’s helper','B’s helper'],82,2))
    b.ix('Room')
    b.p('Here B in the word BA names the high room. Inside <i>each</i> room there is an ordinary marble of type B. The rooms keep different helpers. One control marble travels between them, so there are three marbles involved in the complete request.')
    b.note('Proof and cost  /  Four possible words',
       'If A starts at 1, one Branch clears it and reports Decremented. This covers 01 and 11. From 10, Branch at A sets it and Branch at B clears it, leaving 01. From 00 the four visits above restore 00 and report Zero. The costs are one, two or four Shared Bit visits. The ideal switch rule makes the next request depend on the word just produced.')
    b.h('When is the machine ready?')
    b.p('Start with two tickets and ask four times. Requests three and four should make exactly the same trip. Replacing a helper or setting a rocker by hand between them would destroy the point of asking twice.')
    b.block(table(['Request','Start','Control visits','Exit','End'],[
        ['1','10','A.S   B.S','Decremented','01'],['2','01','A.S','Decremented','00'],
        ['3','00','A.S   B.S   A.L   B.L','Zero','00'],['4','00','A.S   B.S   A.L   B.L','Zero','00']],
        [.9,.7,2.3,1.5,.65],rh=27,mono=[1,2,4],highlight=[2]))
    b.block(figure('direct-decjz','Two one-barrel rooms in one simulated assembly. Eight powered wheels in each room and eleven between them give 27. The count belongs to this particular layout.',187))
    times,grid=releases()
    b.ix('Simulation tick','Readiness')
    b.p('Freeze the simulation at the instant C leaves by Zero. The high helper has yet to cross the last junction on its way home. These three times are measured from admission in the first empty run. A tick is one step of the simulator’s clock, here 1/960 of a second.')
    b.block(seq(times,['C exits at Zero','Last helper at collector','Ready for another drop'],77))
    b.p('The same two helpers completed eight empty requests in a longer run. The eighth finished ready at tick 1,364,245, including preparation. The ordinary series across the four starting words passed all 14 requests. That establishes what happened on those runs. Move the release very slightly and the picture changes.')
    b.h('The right answer by the wrong route')
    b.ix('False successes','Release timing')
    b.p('Set the count to 01. Ask twice. Repeat that experiment at nine combinations of release position and drive timing. Each first request sold the last ticket. On every second request the final word was 00 and C came out at Zero. By those two tests the machine worked perfectly.')
    b.block(grid)
    b.p('The table asks a third question about those second requests. <i>Which openings did C cross on the way?</i> At the −0.25 s drive offset, the wheels were a quarter-second behind. With the drop centred, C crossed S0.helper, an opening meant for the ordinary helper. At +1 mm with the same drive offset, C crossed the junction outlet merge3.out twice in succession before the first release. It passed once more before the second. We expected two crossings and got three. Both faults occurred inside the low room. Neither showed up in the answer.')
    b.p('The earlier wheel jammed at −1 mm at this same drive offset. A change to the wheel cleared the jam. Yet across these eighteen requests the old arrangement gave 17 correct paths and the revised one gave 16. Removing a connection or lift prevented success in all 37 further probes. Such tests can tell us that a particular connection matters. They cannot tell us that we have found all the ways the assembly might fail.')
    b.exercise(2,'Assume C has reached Zero but the high helper has not yet reached home. Which conclusions about the word, the route and a new request are justified?',
        'In the ideal circuit Zero implies the repaired word 00. A physical observation of Zero alone certifies only that crossing. Read the word, compare each traveller’s ports and check readiness separately. Waiting lets the outstanding return finish if it can. It cannot undo a wrong crossing.')
    b.sources([('DECJZ connections',SOURCE+'connected/contract.mjs'),('Failed and successful paths',LABS)])


def register(b):
    b.chapter('register','The shared counter')
    b.ix('Shared counter')
    b.p('A customer returns a ticket. We can build a machine that adds one and a machine that sells one. But if they each have their own count, returning a ticket to one of them will never make it available at the other.')
    b.p('Let both operations start at the same A and see what happens when there are two tickets. After A tips, both operations have the same problem we met at the Merge.')
    b.block(table(['Request','Before','After A','What has to happen next?'],[
         ('INC','10','11','Stop. We have three.'),('DECJZ','10','11','Visit B. We need one.')],
         [1.1,.84,.84,2.7],rh=27,mono=[1,2]))
    b.p('Could we send one operation through Blind? It would get its own exit, but then it would have no way to decide whether to visit B. What if we gave each operation a different last switch, so each had its own two exits? We would have two copies of a digit. How could we keep them in agreement?')
    b.ix('Pairs of switches','Paths P and Q')
    b.p('Let U and V be two Shared Bits holding copies of A. For the plus path P, change V silently through Blind and then ask U through Branch. For the minus path Q, change U silently and let V answer. The figures below read UV, two copies of <i>one</i> digit.')
    b.block((148,pairs))
    b.p('Start both at 0. Both become 1, but U’s right arm ends the increment and V’s right arm sends the borrow on to B. We may wire them differently because they are physically different arms. In the middle of either operation the two copies disagree. Nothing else is allowed to read the pair then.')
    b.ix('Four switches')
    b.p('Give B a pair too. With four Shared Bits we can already add and subtract on the very same counter if we allow both operations to wrap. On the '+b.ref('four-wires','four-switch board')+', subtracting from 00 leaves 11 and reports Underflow. The next subtraction produces 10. That is still the wrong behaviour at the ticket office.')
    b.lesson('direct-bidirectional')
    b.h('Borrow the incrementer')
    b.p('After underflow the count is 11. We already have an operation that clears both digits from there. Use INC. Its Overflow exit will tell us when the repair is complete. Or will it?')
    b.block(table(['Request','Through INC','Exit we owe'],[
         ('Add to 11','11 → 10 → 00','Overflow'),('Repair after DECJZ at 00','11 → 10 → 00','Zero')],
         [1.65,1.17,1],rh=30,mono=[1]))
    b.ix('Repair flag R')
    b.p('Before the two paths join, leave a mark. Use one more pair R as a flag. Start it at 0. Send the final borrow through R.P to set it to 1 on the way to INC. A genuine addition starts at INC directly, with R still clear.')
    b.p('When the increment overflows, go through R.Q. If R is now 0 it must have been 1. We were repairing, the mark has already been erased, and we can go to Zero. If R is now 1 it must have been 0. We owe the customer an Overflow, but we have also just set a spurious repair mark.')
    b.block(table(['Journey','Entry','R before','R after','Destination'],[
        ('Repair','R.P',0,1,'Add one via A.P'),('Repair','R.Q',1,0,'Zero'),
        ('Addition','R.Q',0,1,'Clear R via R.P'),('Addition','R.P',1,0,'Overflow')],
        [1,.75,.92,.8,1.71],rh=27,mono=[1,2,3],highlight=[0,1]))
    b.p('Go back through R.P. It now reports 0. That arm was free because the original repair entered R.P with R clear and used its other arm. We can wire this one straight to Overflow. There is no instruction anywhere to reset the flag from outside.')
    b.ix('Six switches')
    b.block(register_table())
    b.lesson('direct-fixed-counter')
    b.p('Read A.P as “visit pair A by path P”. The column is chosen by the new common value of the pair. In the following two runs each group of digits shows BA, a space, then R. First ask an empty machine to sell a ticket.')
    b.block(seq(['00 0','01 0','11 0','11 1','10 1','00 1','00 0'],['Start','A.Q','B.Q','R.P','A.P','B.P','R.Q'],76,3))
    b.p('Now add a ticket to three. The first visit to R is on the way out, and an extra visit is needed to remove the mark.')
    b.block(seq(['11 0','10 0','00 0','00 1','00 0'],['Start','A.P','B.P','R.Q','R.P'],76,3))
    b.ix('Store')
    b.note('Invariant and proof  /  Repeated calls',
       'The store assigns a value to each named switch. At each completed call all three pairs agree internally and R is clear. A pair always flips both copies. Ordinary successes skip R. The two exceptional paths above restore it. These cases prove one call correct and return the complete store required for the next call. Induction therefore covers any finite sequence of requests on this two-bit board.')
    b.ix('Six switches')
    b.note('Cost  /  Six against four',
       'Each pair visit takes two Shared Bit visits. On the '+b.ref('six-wires','six-switch board')+' an empty sale costs twelve visits, an increment from 11 costs eight. Four switches suffice for the wrapping operations just described. The comparison does not prove that six is the smallest possible guarded design.')
    b.exercise(1,'Follow P and Q from UV = 11 in the low pair. Then start the six-switch counter at BA = 11 and ask for INC, DECJZ, INC.',
        'Both paths leave UV = 00. P reports 0 through U and carries to B. Q reports 0 through V and stops. The three requests give Overflow with 00, Zero with 00 and Incremented with 01. R is clear at all three exits.')
    b.exercise(3,'Omit the last R.P on a genuine overflow. Give an observable failure even if the first answer is correct.',
        'Start at 11 and increment. The word becomes 00 and the exit says Overflow, but R is now 1. Ask for DECJZ. The final borrow sets R to 0 through R.P, whose 0 arm goes to Overflow. The repair never runs. The word is 11 instead of 00.')
