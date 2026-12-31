"""Chapter 10. The same examples also supply the appendix."""
from flow import *
from traces import gate_table, decisions, listing, ISA
from component_records import program_record


def models(x,y):
    rect(x,y,A,186,sand)
    for image,left,top,w,h in [('parts.png',0,8,329,168),('bank-dec-annotated.png',342,21,150,143)]:
        L.c.drawImage(str(COURSE/'images'/image),x+left,H-y-top-h,w,h,mask='auto')
    rule(x+329,y+14,x+329,y+172)


def programs(b,data):
    b.chapter('programs','Programs')
    b.ix('Reading without erasing')
    b.p('The first eight visits to the one-bit loop write 01010101 when the rocker starts at 0. A program may need to read one stored bit eight times. If it holds 0, the required sequence is 00000000.')
    b.p('Two visits restore the rocker. But the marble returns to the same inlet for either starting value. A program needs the read to restore the bit and leave the marble at a distinct exit for each result.')
    b.block(seq(['0','1','0'],['Stored bit','Read and flip','Restore'],76))
    b.p('The RF-bit can do this by preserving the relation between two poses. In the shared counter the two poses are copies. Both must be restored. Consider one such pair. On path P the pair flips and reports its new value. Suppose we connect exit 1 of P back to P and exit 0 of P to Q. Either return flips the pair a second time. The value is restored in both cases.')
    b.p('Start at 0. The first pass through P reports 1 and the second reports 0. At this point the read should end. Yet exit 0 of P already leads to Q, because a read starting at 1 uses that same exit on its first pass. One outlet would need two destinations.')
    b.p('A second pair can record the stage of the read. The processor below uses such a pair to read an instruction before executing it.')
    b.h('From a program to its instructions')
    b.ix('Variable','Address')
    b.p('The program flips a bit named <i>x</i> and stops. A <b>variable</b> is a name for a value that may change. Its <b>address</b> identifies the storage position. Here x occupies address 0. A second bit, frame, occupies address 1 and should remain 1.')
    b.ix('MarbleC','Compiler','Marbly','Instruction')
    b.p('The listing on the left is written in MarbleC. A <b>compiler</b> translates it into the Marbly instructions on the right. Each instruction specifies an operation and, unless it halts the machine, where execution continues. I0 and I1 label the two instructions in this program.')
    b.block(listing(data['bit'],'Bit'))
    b.lesson('bit')
    b.p('In TGL 0, I1, I1 the operation is a toggle, and 0 is the address of x. The first label applies if the old value of x was 0, the second if it was 1. Both labels are I1, so either value leads to HALT after the toggle. Here x starts at 0 and ends at 1. Address 1 is never written. Both final bits are therefore 1.')
    b.ix('TEST','TGL','JMP','HALT')
    b.p('For a single TEST we can connect the two READ exits of an '+b.ref('rf','RF-bit')+' to the two successors. A FLIP with its single Done exit can implement a toggle whose successors coincide, as they do here. If they differ, the marble must also carry the old value into the choice of successor. A second instruction using the same stored digit may require another pair of destinations. The wiring must preserve that distinction too.')
    b.p('The operand k is a bit address. U and V label instructions. Both TEST and TGL select a destination using the value at entry. Only TGL changes that value.')
    b.block(table(['Marbly','Effect','Where next?'],[
             ('TEST k, U, V','Read bit k','If 0 go to U, if 1 go to V'),
             ('TGL k, U, V','Flip bit k','If old 0 go to U, else V'),
             ('JMP U','Leave the data alone','Go to U'),
             ('HALT','Leave the data alone','Leave the program')],[1,1.25,1.6],rh=25,mono=[0]))
    program_record(b,data)
    b.ix('Next-arm convention')
    b.p('In the direct counter, a rocker with its left end down stores 0. A visit sends the marble right and leaves the rocker at 1. The processor uses the <b>next-arm convention</b>. Before that visit the next arm is 1. Afterwards it is 0. The chosen arm thus reports the old processor bit and the new rocker position. Chapter 1 assigned digits to the turns to read the old rocker position. A right turn there writes 0. The same turn here takes arm 1.')
    b.ix('Reading without erasing')
    b.h('Reading an instruction bit without erasing it')
    b.p('A processor is a circuit that reads and executes instructions. Before changing x this processor must read the operation code for I0. Its '+b.ref('trace-bit','first eight visits')+' read one bit of that code. Switches 24 and 25 store two equal copies of the bit, forming the pair D. Switches 26 and 27 form the return pair R, with both copies initially 1.')
    b.p('Each column after the first represents two switch visits. D.P enters switch 25 through Blind, then switch 24 through Branch. D.Q reverses their roles. R.P and R.Q follow the same rule for 26 and 27. Both copies flip, and the Branch outlet reports the old bit in the next-arm convention.')
    b.block(table(['Old D','First','Second','Third','Fourth'],[
        ('1','D.P → 1','R.Q → 1','D.Q → 0','R.P → 0'),
        ('0','D.P → 0','D.Q → 1','R.P → 1','R.Q → 0')],[.75,1,1,1,1],mono=[0,1,2,3,4],rh=28,highlight=[0]))
    b.p('For D = 1 the successive values of (D, R) are (0, 1), (0, 0), (1, 0) and (1, 1). The last step leaves through arm 0 of R.P. For D = 0 the values are (1, 1), (0, 1), (0, 0) and (0, 1). This time the last step leaves through arm 0 of R.Q. Each run restores both pairs.')
    b.p('The two paths through D.Q both lead to R.P. In the first row R has already changed to 0 by the time the marble reaches R.P, so this visit completes the read. In the second row R is still 1, so the same visit sends the marble to R.Q. The state of R determines which continuation is taken.')
    b.note('Proof  /  Fixed destinations',
       'On path D.P, arm 0 leads to D.Q and arm 1 to R.Q. Both arms of D.Q lead to R.P. At R.P, arm 0 completes the read with answer 1 and arm 1 leads to R.Q. At R.Q, arm 0 completes the read with answer 0 and arm 1 leads to D.Q. These eight destinations account for every transition in both rows.')
    b.p('The result survives in the marble’s position. In this processor the two exits lead to switch entrances numbered 229 for a stored 1 and 43 for a stored 0. The '+b.ref('checks','address calculation')+' in Chapter 12 explains how to identify those entrances.')
    b.h('When does one test suffice?')
    b.ix('Gate','AND')
    b.p('Suppose a safe requires two keys. Let a and b each be 1 when the corresponding key is present and 0 when it is absent. The output bit y should be 1 exactly when both inputs are 1. A rule that computes one bit from its inputs is a logic gate. This gate is AND.')
    b.p('Start with y = 0. When a is 0, both possible values of b give the same result, so the program can halt immediately. When a is 1, the result depends on b. Only b = 1 leads to the instruction that flips y. Each edge in the diagram gives the value observed by the preceding test.')
    b.block(decisions(data['and']))
    b.block(gate_table('and',data['and']))
    b.lesson('and')
    b.p('The orange path corresponds to the highlighted row, a = 1 and b = 0. The program tests both inputs and halts with all three bits unchanged. With a = 0 it would have reached the same output after one test.')
    b.ix('OR')
    b.p('If either key suffices, the gate is OR. Now a = 1 determines the answer and a = 0 requires a test of b. Both inputs may be 1. The first successful test leads to a single flip followed by HALT. Flipping y independently for each key would produce 0 in that case.')
    b.p('For a = 1 and b = 0 the program can skip the test of b, but it must now change the output. The two programs therefore execute the same number of instructions on this input. How much work does each instruction require?')
    b.block(decisions(data['or']))
    b.block(gate_table('or',data['or']))
    b.lesson('or')
    assert (data['and']['visits'],data['or']['visits'])==(264,282)
    b.note('Cost  /  Tests and switch visits',
        'For a = 1 and b = 0, AND executes TEST, TEST, HALT at a cost of 112 + 136 + 16 = 264 ideal switch visits. OR executes TEST, TGL, HALT at a cost of 112 + 154 + 16 = 282. Replacing the second test with a toggle on this route adds 18 visits. Counting the tests alone would reverse the comparison.')
    b.ix('IF','Conditional branch')
    b.h('Recording which branch ran')
    b.p('An IF statement chooses one of two actions according to the result of a test. This is a <b>conditional branch</b>. In the example two bits, left and right, record which action ran. Both start at 0. I0 tests a. A zero leads to I1, which flips left. A one leads to I3, which flips right.')
    b.block(decisions(data['if']))
    b.block(table(['a','Instruction after TEST','left','right'],[
             ('0','I1   ·   flip left',1,0),('1','I3   ·   flip right',0,1)],[.8,2,1,1],mono=[0,2,3],highlight=[1],rh=26))
    b.lesson('if')
    b.p('The two paths can join at I2 because the data already distinguish the outcomes. Run the program twice with the same input and no reset. The second flip restores the chosen bit to 0. Each bit records the parity of the number of times its branch ran.')
    b.h('Counting iterations')
    b.ix('Loop guard','Bounded loop')
    b.p('This program flips x exactly three times. It stores 3 in a variable called laps and tests whether laps differs from zero before each iteration. This condition is the <b>loop guard</b>. In MarbleC, while (laps != 0) repeats the enclosed instructions as long as the guard holds. Each iteration flips x and subtracts one from laps by executing laps--.')
    b.block(listing(data['loop'],'Loop'))
    b.lesson('loop')
    b.ix('Unsigned word')
    b.p('The type u4 denotes a four-bit <b>unsigned word</b>. Its digits have weights 1, 2, 4 and 8, so the possible values range from 0 to 15. Addresses 0 through 3 hold laps, lowest digit first. Address 4 holds x. One set bit establishes that laps is positive. Proving that laps is zero requires all four tests.')
    b.block(table(['laps','Bits, high to low','Addresses tested','Decision'],[
             ('3','0011','0','Continue'),('2','0010','0, 1','Continue'),
             ('1','0001','0','Continue'),('0','0000','0, 1, 2, 3','Halt')],
             [.7,1.4,1.4,1.1],mono=[0,1,2],highlight=[3]))
    b.p('With laps = 2 the word is 0010. I0 reads 0 and I1 reads 1, so I5 flips x. I6 sets the low bit to 1 and passes the borrow to I7. I7 clears the next bit, leaving 0001. Control returns to I0. This time the low bit alone establishes that another iteration is required.')
    b.block(seq(['3, 0','2, 1','1, 0','0, 1'],['laps, x','After 1','After 2','After 3'],76))
    b.ix('Loop invariant')
    b.note('Proof  /  Termination',
        'At each entry to I0, laps plus the number of completed iterations equals three. The guard permits a subtraction only at a positive value, and each iteration decreases that value by one. Hence the subtraction never wraps and the loop ends after three iterations. Re-entering I0 with the final data gives four zero tests and leaves x at 1.')
    b.ix('Addition')
    b.h('Where does the sum stay constant?')
    b.p('To add two unsigned words a and b, transfer one unit at a time from b to a. For a = 2 and b = 3, the successive pairs below all have sum 5. Each pair records the values at entry to the loop guard. The choice of observation point matters.')
    b.block(seq(['2, 3','3, 2','4, 1','5, 0'],['a, b','Move 1','Move 2','Move 3'],77))
    b.p('In the '+b.ref('trace-adder','addition program')+', the statement b-- begins at I5 and a++ begins at I9. At the first entry to I9 the subtraction is complete and the increment has yet to begin. The two words now hold 2 and 2. The same data at I0 would specify a sum of 4. At I9 the next operation adds the missing unit before control returns to I0.')
    b.block(table(['Where we stop','a','b','a + b'],[
             ('Before the first move',2,3,5),('After subtracting',2,2,4),('After adding',3,2,5)],
             [2.8,.75,.75,1],mono=[1,2,3],highlight=[1]))
    b.lesson('adder')
    b.ix('Loop invariant')
    b.note('Invariant and proof  /  Addition',
        'At I0 the sum equals its initial value. If b is positive, one complete iteration replaces (a, b) with (a + 1, b − 1), preserving that sum. Since b decreases to zero, a then equals the initial sum. Each input is between 0 and 3. The largest sum is 6, binary 110. Even three bits suffice for the result. Both words have four, so the increment cannot overflow.')
    b.ix('Dedicated adder')
    b.p('A <b>dedicated adder</b> implements the same transfers with five data rockers. Three store the running sum S, initially a. Two store the remaining count B, initially b. The model at left contains 208 parts. The detail at right shows the borrow path from the low rocker B0 to the high rocker B1.')
    b.block((186,models))
    b.p('This circuit begins each iteration by attempting DEC on B. A successful decrement sends the marble through INC on S and back to B. At B = 00, DEC changes both digits to 1 and takes the Underflow exit. The circuit stops before another increment of S.')
    b.block(seq(['2, 3','3, 2','4, 1','5, 0','5, 3'],['S, B','Move 1','Move 2','Move 3','Underflow'],71))
    b.p('Both machines produce 5. At termination the program has b = 0 and the dedicated adder has B = 3. Re-entering the program leaves 5 unchanged. Re-entering the circuit attempts three more transfers. In this example the third would overflow the three-bit sum. Equal first results therefore do not establish agreement on repeated use.')
    b.p('The specification determines which observations matter. If a new pair of inputs is loaded before each run and only the sum is read, both adders implement addition on the stated range. If the next operation can read the remaining count, the two machines are distinguishable even without running either of them again.')
    b.note('Evidence  /  Dedicated adder',
        'The model produced the correct sum on all sixteen input pairs under the local device rules. Twenty-one connections, including eight approaches to collectors, remain unqualified. These checks apply to the model. Physical operation still requires testing.')
    b.sources([('Marbly rules',ISA),('Dedicated adder',GIT+'research/vtech/lab/COLLECTOR-ADDER2.md')])
    b.h('Exercises on programs')
    b.ix('NOT','NAND')
    b.exercise(1,'NOT complements a. NAND complements the result of AND. Starting with y = 0, when should each program flip y? What function does NAND compute if its two inputs are equal?',
      'NOT flips y exactly for a = 0. NAND flips it for 00, 01 and 10, leaving it at 0 for 11. Equal inputs restrict the table to 00 and 11, so the result is NOT. Applying that operation to a NAND result gives AND. Reusing y without clearing it toggles the earlier answer whenever a flip is requested. See the '+b.ref('trace-not','NOT')+' and '+b.ref('trace-nand','NAND')+' runs.')
    b.exercise(1,'A forward jump goes to a later label called done, skipping flip(x) before HALT. Start x at 1. Why might there be just two instructions in the listing?',
      'No path reaches the flip. A label names a destination and costs no separate instruction here. The compiler emits JMP I1 and HALT. No data bit changes, so x stays 1. Starting at 0 would leave 0. The '+b.ref('trace-jump','jump listing')+' shows the omitted source line beside the two instructions.')
    b.exercise(2,'Trace four-bit INC from 3 and four-bit DEC from zero. Which old digit sends each operation onward?',
      'INC takes 0011 through 0010 and 0000 to 0100. An old 1 carries. DEC takes 0000 through 0001, 0011 and 0111 to 1111. An old 0 borrows. The top digit has no higher neighbour. See '+b.ref('trace-inc','INC')+' and '+b.ref('trace-dec','DEC')+'.')
    b.exercise(2,'The programmed DECJZ tests n first and flips a flag z when n is zero. Start at n = z = 0. Issue two requests without clearing either variable. How can the second Zero be detected?',
      'Both requests test all four bits and leave n unchanged. Each flips z, first from 0 to 1 and then from 1 to 0. A Zero is identified by the change in z across a request. Its final value alone is ambiguous. See the '+b.ref('trace-decjz','guarded program')+'.')
    b.exercise(3,'Add 0 and 2. Send control through each adder a second time without changing its data. Predict both sums.',
      'The program stops at a = 2, b = 0 and stays there on re-entry. The dedicated adder ends at S = 2, B = 3 because the last DEC underflowed. Re-entry moves those three units into S. It finishes at S = 5 and B = 3. Neither run overflows the sum bank.')
