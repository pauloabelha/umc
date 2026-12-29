"""What grows, what the two Lean constructions show, and what a run tests."""
import gzip
from flow import *
from writers import writer_tapes, writer_inputs

U=GIT+'research/shared-toggle/universality/'
MINSKY='https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf'
AUDIT=SOURCE+'audit/'


def universal(b):
    b.chapter('universal','Universality')
    b.ix('Universality')
    b.p('Build a counter the length of the room. Can you now tell me how many laps the first marble has made? Only if we have some agreement about how long I was allowed to leave it running.')
    b.p('A long board postpones the difficulty. Even the six-switch counter we proved could answer any number of requests still stores just four different counts. “You may ask again” and “you may store a larger number” are different promises.')
    b.ix('Finite-state machine')
    b.note('Bound  /  A fixed board',
        'Consider one ideal control marble with P possible positions and N binary switches. There are at most P × 2<super>N</super> combinations of position and stored values. With fixed deterministic rules and no fresh inputs, a repeated complete combination forces the same future. This argument counts discrete states. It does not count every possible speed or shaft angle in the mechanical model.')
    b.ix('Unbounded memory')
    b.p('Allow a builder to repeat a standard section of track as far as the computation requires. The rule for constructing the next section must be given in advance. The builder may supply blank storage. The builder may not decide what answer to put there.')
    b.h('What two counters would buy us')
    b.ix('Prime encoding')
    b.p('Imagine that each counter can hold any nonnegative whole number. Keep INC and DECJZ. Provide a finite program whose tracks specify where to go after each increment and which of two instructions to enter after a decrement or a zero test. Can two such counters do the work of three?')
    b.p('Use the first counter to store a product. For every unit of x include a factor of two, for every unit of y a factor of three and for every unit of z a factor of five. Three empty counters are represented by the number one, the product of no factors. Writing information in this form is an <b>encoding</b>.')
    b.block(table(['x','y','z','Factors','Packed value'],[
             [0,1,1,'3 × 5',15],[1,1,1,'2 × 3 × 5',30],[2,1,1,'2 × 2 × 3 × 5',60]],
             [.47,.47,.47,1.68,1.15],rh=27,mono=[0,1,2,3,4],highlight=[1]))
    b.p('The number of twos in the factorization is unambiguous. To increase x by one, double the product. That sounds like cheating. We have no instruction for doubling. We do have a second counter, initially empty, to use as temporary storage.')
    b.p('Take one from the product and put two into the second counter. Repeat until the first counter reports Zero. Move the contents back one at a time. The first counter now holds twice its old value and the second is empty again.')
    b.p('To try to decrease x, remove units in pairs, storing one unit in the second counter for each complete pair. If the first removal of a pair fails, the product was even. Transfer back the quotient. If the second removal fails, the product was odd. We have learned that x was zero, but in the course of learning it we have destroyed the number.')
    b.p('Where is the odd unit? It is in the distinction between the two places at which the marble could have heard Zero. On the second path put one unit back and then two for every complete pair. Only after that restoration may we report that x was zero. This is the same obligation we had at the ticket office.')
    b.note('Invariant  /  Division by a fixed prime',
        'For divisor p, after removing complete groups and part of the next one, the original product equals the remaining count plus p times the temporary count plus the partial group size. That last number is less than p, so a finite choice of program locations can record it. A nonzero remainder requires restoration. Exact division removes one factor of p.')
    b.ix('Minsky, counter machines')
    b.p('A register here is a counter. Minsky’s two-register theorem says that with suitably encoded inputs a finite program operating on two unbounded registers can simulate a Turing machine. Packing explains how two registers can take the place of any fixed finite number of them. Assign a different prime to each register. Unique factorization keeps one register’s increments from changing any of the others. Our two-bit board has no way to store even the first product in the table. A proof about it cannot silently assume an unlimited counter.')
    b.h('What we can prove about the marble')
    b.ix('Tape')
    b.p('There is another way to give memory room to grow. Lay out a line of squares numbered in both directions from zero. Each holds a 0 or a 1. This line is the <b>tape</b>. A pointer called the head singles out one square. The machine also has a finite list of internal states.')
    b.ix('Turing machine','Configuration')
    b.p('Look up the current state and the bit under the head in a table. An entry tells us to write a bit, move one square left or right, and take a specified next state. A halt entry stops with the scanned bit untouched. This is the binary Turing machine we shall simulate. Its state, head position and entire tape together form a <b>configuration</b>.')
    b.p('To simulate this machine on a marble track we have to say how to start, which moments correspond to whole steps and how to read the result. Call the whole journey that carries out one table entry a transaction. Suppose it delivers every right answer but sometimes stops when the original machine would have run forever. We should have proved only half of what we wanted.')
    b.ix('Direct compilation','Terminal')
    b.note('Statement  /  Direct compilation',
        'For each finite binary machine table M there is a line of identical switch circuits built from M. For an initial configuration c, put the marble at the inlet for its head position and state. Load its tape into the store, with every temporary mark clear and all other switches in their specified starting positions. The marble reaches a terminal, an exit with no next move, exactly when M halts from c. The exit gives the absolute head position and final state. The store represents the entire final tape with all auxiliary markers restored. Nonhalting is equivalent to paths of every finite length.')
    b.h('Build one square')
    b.ix('Site')
    b.p('Each square has a single switch that holds its symbol. We call a particular numbered switch a <b>site</b>. For this construction the bit at a site means the arm it will take on the next Branch visit. Reading the symbol flips it. We also need to know which instruction asked for it. All the incoming paths lead to the same switch. We have met that difficulty before.')
    b.ix('Return marker')
    b.p('Give each possible caller a marker at this square. A caller is a particular way of entering the common calculation. On the way in, set just that caller’s marker. After visiting the symbol switch, follow one of two lanes determined by the old bit. Run along the row of markers in order. At a clear marker stay in the same lane and go on. At the set marker clear it and take the continuation wired for that caller and lane.')
    b.p('This separates two pieces of information. Which path the marble is on says what it read. Which marker is set says who asked. The marker must itself be built from switches. Otherwise we could have hidden a second kind of memory in the word “marker”.')
    b.note('Construction  /  The marker',
        'Two copies of the mark serve the two lanes. Each copy needs paths for setting, restoring a missed test and clearing the other copy on a hit. Two auxiliary pairs per copy supply those paths. That makes ten sites. The verified local table checks a set operation, a miss on either lane and a hit on either lane. A miss restores the clear marker. A hit restores both copies and their auxiliary switches.')
    b.p('Now suppose the instruction says to write 1 and the square held 0. In the act of discovering the 0 we have already written the 1. We can go straight to the next square. If the instruction says to keep the 0, we must go round a second time. A second caller, reserved for that state, gives the second trip its own way out.')
    b.p('On the second trip the reported bit is the opposite of the original one. The wiring for this caller therefore looks up the opposite of the reported bit. No third trip is needed. A halt is a particularly important example. We must put the symbol back before leaving by the terminal.')
    b.block(table(['Scanned','Instruction','First flip','Second flip','Final bit'],[
        ['0','Write 1','0 → 1','None','1'],
        ['0','Write 0','0 → 1','1 → 0','0'],
        ['0','Halt','0 → 1','1 → 0','0']],[.94,1.17,1,1.25,.85],rh=23,mono=[0,2,3,4]))
    b.ix('Invariant','Halting')
    b.note('Invariant  /  At each simulated boundary',
        'The marble is at the first inlet for the source state in the square under the head. Each symbol switch holds its tape bit. Every marker is clear, including its prescribed auxiliary values. A step touches the current square, restores its markers, and reaches the correct neighbouring inlet. On halt the terminal replaces that inlet and the tape is preserved.')
    b.note('Proof  /  From the machine to the line',
        'The initial encoding satisfies the invariant. The two cases for a write give exactly the required next symbol, and all other squares keep their values. The selected continuation supplies the correct state and move. Induction on the number of source steps gives a corresponding switch path. A final halt transaction leaves the required terminal and store.')
    b.ix('Reflection')
    b.note('Proof  /  From the line to the machine',
        'Take any finite path to a terminal. The local rules are deterministic. Its beginning must agree with the entire prescribed first transaction, since no earlier terminal can continue to that transaction’s endpoint. A halt transaction accounts for the terminal immediately. A moving transaction uses a positive number of visits and restores the invariant. Apply the same argument to the strictly shorter remaining path. This rules out a spurious halt, even at an invalid terminal.')
    b.p('If the source goes on forever, each step contributes at least one visit. We can follow as many visits as we like. Conversely a halted path has no longer continuation, and deterministic wiring provides no alternative path. This explains why the theorem also says something about computations that never return an answer.')
    b.ix('Cost of a simulated step')
    b.note('Cost  /  Direct circuit',
        'Number the n states from zero and let s be the current state. Two ten-site markers per state and the symbol site give 20n + 1 switch sites per square, excluding passive wires. For caller i, setting the marker costs 18 visits, reading the symbol one, passing i clear markers 10i and clearing the set marker six. That gives 25 + 10i visits. The first caller is 2s. A changed bit costs 25 + 20s. Keeping the bit, including on halt, also uses caller 2s + 1 and costs 60 + 40s in total. These are construction costs, with no claim of minimality.')
    b.ix('Two writers')
    b.h('Which program did I run?')
    b.p('I have run one of two programs for you. The tape was blank when I began. The head is back at square 0, the machine has stopped in state 1 and you can see a 1 under the head. Can you tell which program I chose?')
    b.p('Here are the two programs. Each starts in state 0, writes 1, moves right and enters state 1. In state 1 the machine halts if it reads a 1. If it reads a 0 it writes a digit, moves left and stays in state 1. <b>Writer 0</b> writes 0 on that last move. <b>Writer 1</b> writes 1. That is the only difference in their tables.')
    b.ix('Two writers')
    b.block(writer_tapes())
    b.p('Cover the two orange squares with your thumb. Even if I let you watch the head move, you see it go right and come back in both runs. Lift your thumb and you know the answer. This is why we asked the direct compiler to preserve the whole tape. A proof about the last bit under the head would let a faulty compiler use Writer 0 for both programs.')
    b.p('On the direct board there is another way to find out. Watch the marble in square 1. The first visit to its symbol switch changes the blank to 1. Writer 1 can leave at once. Writer 0 must go back to undo the change. We gave those two machines different wiring at precisely the place that decides whether to go back.')
    b.h('Can the wiring stay the same for every program?')
    b.ix('Universality')
    b.p('Let us make the test harder. You choose the wiring of the repeated cell. <i>After</i> you have fixed every connection I get to choose the program. I may set the switches that hold its instructions. I must use the same blank input and drop the marble into the same opening. How can it take a different route?')
    b.p('We have already made a circuit that can read an instruction, restore it and take one of two paths. Now we need a fixed circuit that can do this for an entire table, however long the table may be. A machine that reads another machine’s instructions and carries them out is an <b>interpreter</b>. We call it <b>universal</b> for a class of machines if it can simulate every one of them, with definite procedures for preparing the input and reading the result. Neither procedure may require us to know the answer in advance.')
    b.ix('Fixed interpreter')
    b.note('Statement  /  Fixed interpreter',
        'One ideal line works for all the binary tables above and all initial tapes with only finitely many nonblank squares. Supply a bound covering the initial nonblank squares. The encoded program and input are a finite inscription. The start is always cell 0, inlet 13. The marble reaches its halt exit exactly when the source machine stops. This holds before anyone tries to read the answer. The reader returns the final state and the entire tape relative to the final head. An absolute position is not part of this answer.')
    b.p('To see how we can dispense with an absolute address, stand on the square under the head. Read the bits to your left as a binary integer L, nearest bit worth one. Do the same on the right to get R. Keep the scanned bit separately. Blank squares are zeros, so a tape with finitely many ones needs only two finite integers and that one bit.')
    b.p('Write w and move right. The bit you wrote becomes the nearest bit on the left. The old left bits are now twice as far along in place value, so the new left number is 2L + w. The old right number supplies its low bit to the head and loses that bit by whole-number division by two. A move to the left exchanges the roles.')
    b.ix('Tag system')
    b.p('The difficulty now is to make a single piece of wiring obey many different tables. The construction of Cocke and Minsky turns the table into rules for changing a string, a finite sequence of symbols. We can use one fixed procedure for looking up a rule. Each time, read the first symbol, strike out the first two and append the string specified by that first symbol. This is a deletion-two <b>tag system</b>. A special symbol in first place means stop. Running short of symbols does not count as a stop.')
    b.p('Here is a little example from Minsky. Use the digits 1, 2 and 3 as names for symbols. When you read 1, append 2. When you read 2, append 23. When you read 3, stop. Start with three copies of 2.')
    b.block(seq(['222','223','323'],['Initial string','Leave 2, append 23','Leave 3, append 23'],73))
    b.p('There was a 3 at the end of the second string. It could do nothing there. One deletion later the very same 3 is at the front, where it can stop the machine. We can make a choice simply by arranging which member of a pair is read and which is thrown away.')
    b.ix('Parity')
    b.h('The first loop again')
    b.p('How can that help us move right on the tape? We must extract the low bit of R. It is zero when R is even and one when R is odd. We have arrived at the question we asked of the first rocker.')
    b.p('In one pass of the construction a heading S is followed by R copies of a letter s, then by two different symbols D1 and D0. Read the spaces in the middle column as the boundaries between pairs. The first member of each pair chooses the rule.')
    b.block(table(['R','Beginning of the string in pairs','Which D chooses?'],[
        [2,'S s     s D1     D0 …','D0'],
        [3,'S s     s s      D1 D0','D1']],[.48,2.35,1.45],mono=[0,1,2],rh=27,highlight=[1]))
    b.p('For two units the last s takes D1 away with it. For three units D1 gets to speak. Every two more units insert one whole pair and leave the decision unchanged. Thus the next table entry can depend on the bit we just read.')
    b.note('Invariant  /  A move to the right',
        'For R equal to 2r or 2r + 1, exactly r copies of s stand first in a pair. Each supplies one unit to the new right count. The two D rules select the new scanned bit. In the even case an extra padding symbol restores the alignment. On the other side each old unit supplies two units, and the heading supplies w more. The completed counts are 2L + w and r. For a left move the construction rotates the two blocks into the opposite order and back.')
    b.h('How does the machine find a rule?')
    b.p('The number of different letters in the tag rules can grow when we give the simulated machine more states. We cannot add another fork to the interpreter for every new letter. We can, however, give a letter a number and write that many identical marks. The machine can find a rule by counting off places as it crosses the table.')
    b.p('Take our little example again. Lay out the rules in the order 1, 2, 3 and give each letter to be appended one place. The first rule appends 2, so it occupies place 1. The second appends 23 and occupies places 2 and 3. The stop rule therefore starts at place 4. To ask for that rule we write four marks. The length of a run of marks tells the machine where to start looking.')
    b.ix('Minsky, tape machine','Fixed interpreter')
    b.p('This is where Minsky enters a second time. His seven-state tape machine interprets the tag rules. Its tape has four symbols. We put the rule book to the left of cell 0 and the data from cell 0 to the right. During a search the machine makes trips between the two, marking its progress. A longer rule book takes more tape. The same seven states suffice to search it.')
    b.p('Now we can fasten the wires. For each of the seven states there are four symbols the interpreter might find when it enters a cell. The marble circuit for a cell handles those 28 cases. The verified construction uses 1,666 switches per cell. On every completed move it restores the temporary switches before handing control to the neighbouring cell.')
    b.note('Proof outline  /  The fixed line',
        'At the completed stages of the encoding, the two numbers and the scanned bit represent the source tape relative to its head. The tag and interpreter simulations advance that representation by finite, positive runs. The switch implementation returns the interpreter to its prescribed entry conditions. Determinism forces each simulated prefix on any proposed terminal run. Thus halting is established before decoding. On an actual halt the reader identifies the complete output block and recovers exactly the reported relative configuration.')
    b.ix('Two writers','Program inscription')
    b.h('Cover the program')
    b.p('Give me your finished track. I will try both writers on it. For each run I prepare the tape afresh. I put a screen over the negative addresses so you cannot see which program I have loaded. The screen hides the program from you. The marble is free to go behind it.')
    b.p('The tape of the machine we are simulating starts blank. Why should we have to write anything on the data side at all? We must tell the interpreter that the head is scanning a blank in state 0 and that both sides of the tape are empty. In this encoding you will see four runs of marks. Count them before I release the marble.')
    b.block(writer_inputs())
    b.p('The runs have lengths 20, 4, 28 and 4, each preceded by one delimiter. That makes 60 cells. You can check them one by one before the second drop. All sixty agree. Behind the screen Writer 0 occupies 13,351 cells and Writer 1 occupies 13,605. In both trials the marble starts at cell 0, inlet 13.')
    b.ix('Output codes')
    b.h('Read the result without lifting the screen')
    b.p('When the machine stops, start at cell 0 and go right. Skip any blanks. Look for one mark followed by two delimiters. That is where the answer begins. Count the marks up to each new delimiter. Here are the two possible records. In which one did the machine have an extra unit on its right to report?')
    b.block(table(['Record','Run lengths in the answer','After checking pairs'],[
        ['A','18   18    8    8   10   10','18    8   10'],
        ['B','18   18    8    8','18    8']],[.65,2.57,1.65],rh=26,mono=[1,2],highlight=[0]))
    b.p('The machine writes each code twice. Check that the two copies agree, then keep one. In both records the first number, 18, tells us that the machine stopped in state 1 over a 1. There is our unhelpful observation again. Now look at the 8. It separates the count on the left of the head from the count on the right.')
    b.ix('Output codes','Two writers')
    b.p('Between the header and the 8, each 6 contributes one unit to L. After the 8, each 10 contributes one unit to R. There are no sixes in either record. Record A has one 10, so R is 1. The square immediately to the right of the head holds a 1. You have caught me running Writer 1. Record B came from Writer 0.')
    b.note('Check  /  Why the reader can keep the screen down',
        'The codes for output letters occupy fixed places before the instructions that vary from program to program. The code for state q scanning bit b is 12 + 4q + 2b. With q = b = 1 it is 18. The codes 6, 8 and 10 also have fixed meanings. Changing the later instructions cannot shift these positions. Four and six count runs of marks in the two answers. Counting the cells occupied by those marks would give different numbers.')
    b.ix('Finite intervals')
    b.p('A halting run visits finitely many squares. Give it a finite strip wide enough for that run, the initial inscription and the readout, and any larger strip works too. Running off a short strip is a separate outcome. It means we ran out of track. That is different from reaching the halt exit.')
    b.p('For the two writers we can say something stronger. Keep whichever strip reaches farther to the left and extend it, if necessary, to cover the other strip on the right. On that one strip either writer can finish, and the same reader can distinguish their answers. The proof establishes that such a strip exists. The lengths of the two programs alone do not tell us how much working space to build.')
    b.p('Now I put a third program behind the screen. The sixty cells of data are the same again. This program writes a 1 and moves right at every step. Watch L grow through 1, 3, 7, 15. Each move doubles it and adds one. The line keeps needing more space, yet the program never asks to halt. For each halting computation there is a long enough strip. There is no one finite strip for all computations.')
    b.exercise(2,'The packed product is 45. Trace the attempt to decrease the exponent of two. Why is it wrong to return 22?',
        'There are 22 complete pairs and one remaining unit. Failure on the second removal records the odd remainder. The exponent of two is zero. Restore one plus twice 22, giving 45, and empty the temporary register before reporting Zero. Returning 22 would alter the other exponents.')
    b.exercise(3,'The two writers use states 0 and 1. Their three transactions start in states 0, 1 and 1. Compute the two direct costs and explain why matching just the last scanned bit proves too little.',
        'The first write changes a blank and costs 25. The last halt costs 100. At the neighbouring blank, writing 0 costs 100 and writing 1 costs 45. The totals are 225 and 170. Both halt at square zero over 1 in state 1, but square one differs. The direct theorem recovers it as part of the entire tape.')
    b.exercise(3,'I uncover a third answer. After checking the pairs you read 18, 6, 8, 10, 10. Where are the ones on the simulated tape? Could this be either writer?',
        'The header gives state 1 scanning a 1. One 6 gives L = 1, so the nearest square to the left holds a 1. Two tens give R = 2. Its low bit is 0 and its next bit is 1. The ones are at offsets −1, 0 and +2 from the head. Neither writer puts a 1 to the left. A run of ten marks adds a unit to the number R, so two such runs do not mean two adjacent ones.')
    b.sources([('Minsky, chapter 14',MINSKY),('Proof map',U+'README.md'),('Marker',U+'Flag.lean'),('Return lanes',U+'Dispatch.lean'),
       ('Step costs',U+'Design.lean'),('Site count',U+'Footprint.lean'),('Direct compiler',U+'Direct.lean'),('Two writers',U+'Writers.lean'),
       ('Two programs on one strip',U+'Examples.lean'),('Rule addresses',U+'Book.lean'),('Output codes',U+'Codes.lean'),('Reader',U+'UniversalRead.lean'),('Worked example',GIT+'research/vtech/papers/umc-course/editions/2026-12-29/WritersCheck.lean'),
       ('Tag rules',U+'Binary.lean'),('Parity pass',U+'CockeMachine.lean'),('Minsky example',U+'examples.py'),('Fixed interpreter',U+'Full.lean'),('Finite strips',U+'Line.lean'),('Illustrated proof',U+'UMC-Universality.pdf')])


def checks(b,data):
    b.chapter('checks','From proof to plastic')
    b.p('Suppose the last marble arrives at the right cup, every visible bit is right and the proof has been checked. Could the machine still be wrong? That happened when the control marble crossed the helper’s outlet in '+b.ref('decjz','Chapter 8')+'. The proof and the experiment had answered different questions.')
    b.ix('Five views','Checkpoint')
    b.p('Take one operation we can follow closely, the program that flips x. Mark a place where an observer can compare two accounts of the run. Call it a checkpoint. The observer may report a disagreement. If it intervenes to put the marble on the expected track, the test has lost its value.')
    b.block(readout([
             ('MarbleC','A statement changes a named variable. Check the value and the next statement.'),
             ('Marbly','A numbered instruction acts on a bit or selects its successor. Compare after that instruction finishes.'),
             ('UMC','The inlet and stored bit at a numbered switch determine the next inlet along fixed wires.'),
             ('VTech semantics','Local rules for a room of devices implement the visit. Compare its exit and all retained state.'),
             ('VTech physics','Gravity, contact, joints and drives move the bodies in a proposed geometry. Observe crossings and settling.')],58))
    b.p('The first two descriptions let us ask whether the compiler translated the statement correctly. A separate interpreter runs the source. At the next comparison we check the instruction result, the next instruction and the full switch state, including temporary storage and the program itself. A variable can come out right even when the next instruction is wrong.')
    b.p('At the fourth view, called the device semantics, each part follows its specified rule when marbles arrive. A simulated mechanical part can instead miss a catch or jam. The fifth view has to earn every handoff by motion. A direct DECJZ starts with its wiring. A program with the same name starts with text. We have no connected mechanical demonstration of a complete compiled program here.')
    b.h('Where the marble is')
    b.ix('Cursor','Site')
    b.p('To tell another person exactly where to resume a calculation, give the number of the switch, or site, and the entrance to use there. The program that follows the marble packs those two facts into one integer called the <b>cursor</b>. Number the sites from zero. For site i, write 2i for Branch and 2i + 1 for Blind. Negative numbers name terminal exits and are never divided into a site and an inlet.')
    b.ix('Next-arm convention')
    b.note('Local rule  /  One ideal visit',
       'Let q be the next arm, the complement of the displayed pose. On S take arm q, on L take arm 2. In either case replace q by 1 − q at just that site. Read the next cursor from the fixed destination of the chosen arm. On S the old q is the new pose. No outside calculation selects a route.')
    b.p('In the '+b.ref('trace-bit','flip program')+' the first visit ends at cursor 48. That sends the marble to site 24 through S. At visit 49 it has reached one copy of x at site 57 through L. Visit 50 is the first Branch on a data bit. It reaches site 56, changes q from 0 to 1 and takes arm 0. The displayed pose goes from 1 to 0. Its next cursor is 123, which means site 61 through L.')
    b.p('It takes 94 visits to complete the first instruction and another 16 to halt. Under the rule that lets C move first and holds inactive helpers, the same 110 visits account for 672 completed device contacts with another 98 pending. Those 98 are actions still owed by helpers. They are neither a count of marbles nor an elapsed time.')
    b.ix('Schedule')
    b.h('What was counted')
    b.p('A schedule decides which traveller moves when several are eligible. The audit tries a preference for control, a preference for helpers and a reproducible mixture. In the table each fresh input therefore has three runs. The visits column counts the ideal path once per input.')
    rows=[(k.upper() if k not in ['bit','loop','adder','jump'] else k.capitalize(),r['cases'],r['cases']*3,f'{r["totalVisits"]:,}') for k,r in data.items()]
    cases=sum(r['cases'] for r in data.values())
    visits=sum(r['totalVisits'] for r in data.values())
    assert (cases,visits)==(88,59810)
    rows.append(('All programs',cases,3*cases,f'{visits:,}'))
    b.block(table(['Program','Inputs','Fresh runs','Ideal visits'],rows,[1.2,.9,1.1,1.2],rh=21,fs=10.8,mono=[1,2,3],highlight=[len(rows)-1]))
    b.p('Now return control to the entrance after HALT, keeping the data. The loop that spent its three tickets must spend none on its second run. Across the three schedules there are 179,430 fresh program crossings and 106,230 on re-entry. The 38 direct circuit inputs contribute another 3,660 crossings over their runs. That makes 126 distinct input cases and 289,320 crossings.')
    b.ix('Coverage')
    b.p('The audit also interrupts 8,432 observed outputs, one at a time. This tests whether those particular passages matter. A path never visited by the examples cannot be challenged that way. The theorem for arbitrary sequences on the six-switch counter makes a stronger statement within a much narrower domain.')
    b.h('What the parts must do')
    b.ix('Lean')
    b.p('Lean is the proof checker used here. It checks deductions from definitions. If a barrel is defined to keep a lone marble, a proof can use that fact every time the rule applies. A real barrel does not acquire the property by being given the same name.')
    b.ix('Physical qualification')
    b.p('Measure how long a single C stays in the tray, then let B arrive late. Measure both landing points below the magnet. Check the rocker with both materials, the wheel under load and the joints after rebuilding the track. Repeat a whole request with the very same helpers. These are ways to look for a failure of the assumptions on which the ideal result depends. Stock parts have yet to pass that whole test.')
    b.p('Go back to the green funnel. This time I tell you that I started with the left end down. When the marble returns you find the right end down. You can now answer one question exactly. The number of completed laps is odd. To tell me which odd number, you will have to show me where the machine kept the rest of the count.')
    b.exercise(1,'The eighth visit ends at 229. Without seeing the bit, can you predict the next inlet and outlet?',
        '229 = 2 × 114 + 1, so the next visit is to site 114 through L. Blind always uses arm 2. To say what bit it leaves we still need the old bit. To name the next cursor we need the destination of arm 2.')
    b.exercise(3,'A reviewer checks only runs for which the final tape can be decoded. Could that check miss a false halt?',
        'Yes. A defective line could halt with malformed output on a nonhalting input. Discarding undecodable runs would hide that event. First prove equivalence for reaching a terminal without any decoding condition. Then prove that all genuine halting outputs decode correctly. These are separate clauses of the fixed result.')
    b.sources([('Stack',GIT+'research/verified-stack/README.md'),('Audit',AUDIT+'README.md'),
        ('Raw runs',AUDIT+'evidence/crossings.json.gz'),('Processor',GIT+'research/vtech/papers/umc-course/engine/bit-cpu.mjs')])
