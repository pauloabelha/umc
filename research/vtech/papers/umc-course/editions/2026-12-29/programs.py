"""Chapter 10. The same examples also supply the appendix."""
from flow import *
from traces import gate_table, decisions, listing, ISA


def models(x,y):
    rect(x,y,A,186,sand)
    for image,left,top,w,h in [('parts.png',0,8,329,168),('bank-dec-annotated.png',342,21,150,143)]:
        L.c.drawImage(str(COURSE/'images'/image),x+left,H-y-top-h,w,h,mask='auto')
    rule(x+329,y+14,x+329,y+172)


def programs(b,data):
    b.chapter('programs','Programs')
    b.ix('Reading without erasing')
    b.p('Ask a rocker whether it holds a 1. Then ask it again. Whatever answer you got the first time, the second one contradicts it. How can a machine made of these things ever read the same instruction twice?')
    b.p('The one-bit loop gave us half an answer. Two visits restore the original digit. Unfortunately the returning marble is now at the same hole, so we have erased the answer as neatly as we have restored the digit.')
    b.block(seq(['0','1','0'],['Stored bit','Read and flip','Restore'],76))
    b.p('Try this with a pair of equal copies. Enter by P, the plus path from the shared counter. If the pair now reports 1, it used to be 0. Send that marble back through P to restore the pair. If it reports 0, send it back through Q instead. Have we succeeded?')
    b.p('Trace the first case. The second P reports 0. But that is the very arm already wired to start a Q return in the other case. A drawing in which that arm sometimes means “finished” quietly changes the wiring. We need a place to keep the answer while we put the digit back.')
    b.p('We can borrow the trick we used for the repair flag. A second pair can remember that we are still in the middle of a read. We need such a read even to find out which operation to perform.')
    b.h('What an instruction asks for')
    b.ix('Variable','Address')
    b.p('Suppose we call a bit <i>x</i> and say “flip x, then stop”. The name x gives us a way to refer to a value that may change. We call it a <b>variable</b>. The machine needs the number of its storage position, its <b>address</b>. In this example x has address 0. A second bit called frame, at address 1, starts at 1 and is to be left alone.')
    b.ix('MarbleC','Compiler','Marbly','Instruction')
    b.p('The small language on the left is MarbleC. A compiler translates its statements into the simpler instructions on the right, in a language called Marbly. An instruction tells the machine one action to take and, unless it stops, which instruction to enter next. I0 means instruction zero.')
    b.block(listing(data['bit'],'Bit'))
    b.lesson('bit')
    b.p('In TGL 0, I1, I1, the 0 is the address of x. TGL means toggle, or flip. The two I1s are destinations. Use the first if the bit <i>was</i> 0, the second if it was 1. Here we go to I1 either way. There HALT ends the run. We can predict the result without knowing the wiring. Since x starts at 0, both x and frame should finish at 1.')
    b.ix('TEST','TGL','JMP','HALT')
    b.p('If we want to choose a route and preserve the bit, we write TEST. A jump, JMP, simply transfers control to the named instruction. In this table k is a bit address, and U and V stand for instruction labels.')
    b.block(table(['Marbly','Effect','Where next?'],[
             ('TEST k, U, V','Read bit k','If 0 go to U, if 1 go to V'),
             ('TGL k, U, V','Flip bit k','If old 0 go to U, else V'),
             ('JMP U','Leave the data alone','Go to U'),
             ('HALT','Leave the data alone','Leave the program')],[1,1.25,1.6],rh=25,mono=[0]))
    b.ix('Next-arm convention')
    b.p('Be careful about “old”. On the direct board a rocker reports its new position. In the processor we store the number of the arm it will take <i>next</i>, the opposite of its present position. If the left end is down, that number is 1. Tip the rocker. It goes right and reports 1 as promised. The next arm is now 0. The two descriptions agree on the motion.')
    b.ix('Reading without erasing')
    b.h('How to read a bit and put it back')
    b.p('A processor is a circuit that repeatedly fetches and executes instructions. It must read the bits that tell it which action to take. In the '+b.ref('trace-bit','first eight visits')+' of our little program, four switches cooperate to read one such bit. Number the switches so we can follow them. The two storage switches are 24 and 25. Switches 26 and 27 form a return pair.')
    b.p('Call the storage pair D and the return pair R. Use the next-arm convention for both. Each traversal of a pair flips both copies and reports the old digit. Start R at 1. In the table D.P means take path P through D. The number after it is the answer given on that path. Each column after the first accounts for two switch visits.')
    b.block(table(['Old D','First','Second','Third','Fourth'],[
        ('1','D.P → 1','R.Q → 1','D.Q → 0','R.P → 0'),
        ('0','D.P → 0','D.Q → 1','R.P → 1','R.Q → 0')],[.75,1,1,1,1],mono=[0,1,2,3,4],rh=28,highlight=[0]))
    b.p('Take the top row first. The machine visits 25 and 24, then 26 and 27. It returns through 24 and 25, then 27 and 26. Both digits have been restored. If we change just the starting digit to 0 for a separate trial, we get the bottom row. All four switches are again restored, but now we leave by the 0 arm of R.Q instead of the 0 arm of R.P.')
    b.note('Proof  /  Fixed destinations',
       'Find the two appearances of R.Q. When it reports 1, the marble goes to D.Q. When it reports 0, the read is finished with answer 0. Similarly R.P reporting 1 leads to R.Q and R.P reporting 0 finishes with answer 1. Neither output of D.P or D.Q has two destinations. The initial state of R is recovered in both cases.')
    b.p('That is the missing detail in “put the digit back”. The circuit must restore the digit while keeping a choice of places for the reader to go. The '+b.ref('checks','address calculation')+' lets us check the chosen opening without asking the compiler what answer it intended.')
    b.h('When can we stop asking questions?')
    b.ix('Gate','AND')
    b.p('Give a safe two keys. Let a and b be 1 when the corresponding key is present, 0 otherwise. Start a separate answer bit y at 0. We want y to become 1 exactly when both keys are present. A rule that computes a bit from other bits is called a logic gate. This one is AND.')
    b.p('Test a. If it is 0, we can go straight to HALT. Otherwise test b. A 1 there takes us to the only instruction that flips y. In the diagram a small 0 or 1 beside a path is the answer to the test we just made. Orange follows the highlighted input in the table.')
    b.block(decisions(data['and']))
    b.block(gate_table('and',data['and']))
    b.lesson('and')
    b.p('We started this run with a present and b absent. No data changed. It would be quite wrong to conclude that nothing happened. The processor had to ask both questions to establish that the door should stay locked.')
    b.ix('OR')
    b.p('Now let either key open the safe. This rule is OR. If a is present we can flip y immediately. If a is absent we need b to decide. Notice that when both keys are present we still flip y just once. Two independent instructions to flip y, one for each key, would lock the safe again.')
    b.block(decisions(data['or']))
    b.block(gate_table('or',data['or']))
    b.lesson('or')
    assert (data['and']['visits'],data['or']['visits'])==(264,282)
    b.note('Cost  /  The question we skipped',
        'With a = 1 and b = 0, AND runs TEST, TEST, HALT. Their costs in ideal switch visits are 112 + 136 + 16 = 264. OR runs TEST, TGL, HALT, costing 112 + 154 + 16 = 282. One fewer test costs eighteen more visits here because the action replacing the test is more expensive on this route.')
    b.ix('IF','Conditional branch')
    b.h('Choose between two actions')
    b.p('Instead of deciding whether to ring a bell, decide <i>which</i> bell to ring. An IF statement chooses one action when its test is true and another when it is false. We call that choice a conditional branch. Start each bell’s own bit at 0 and flip it when the bell rings.')
    b.block(decisions(data['if']))
    b.block(table(['a','Instruction after TEST','left','right'],[
             ('0','I1   ·   flip left',1,0),('1','I3   ·   flip right',0,1)],[.8,2,1,1],mono=[0,2,3],highlight=[1],rh=26))
    b.lesson('if')
    b.p('Both branches end at I2. Joining the tracks is harmless here because the chosen bell has already rung. Run the same branch twice and the bit returns to 0. The bell records precisely what the first loop recorded, the parity of its visits.')
    b.h('Arrange for exactly three trips')
    b.ix('Loop guard','Bounded loop')
    b.p('Give our first marble three tickets. Before each trip it must show that it has at least one left. On each trip it flips x and gives up one ticket. To express this in MarbleC we use <b>while</b>. The condition checked before each trip is called the guard. The sign != means “is different from”, and two minus signs subtract one.')
    b.block(listing(data['loop'],'Loop'))
    b.lesson('loop')
    b.ix('Unsigned word')
    b.p('The letters u4 specify a four-bit word with no sign, called an unsigned word. Its four positions have weights 1, 2, 4 and 8, so it holds a number from 0 through 15. The addresses for laps are 0 through 3, beginning with the low digit. Address 4 belongs to x. A single 1 proves we can take another trip. Proving we have finished needs all four tests.')
    b.block(table(['laps','Bits, high to low','Addresses tested','Decision'],[
             ('3','0011','0','Take a trip'),('2','0010','0, 1','Take a trip'),
             ('1','0001','0','Take a trip'),('0','0000','0, 1, 2, 3','Halt')],
             [.7,1.4,1.4,1.1],mono=[0,1,2],highlight=[3]))
    b.p('Follow the listing when two tickets remain. I0 sees 0. I1 sees 1 and jumps to I5, which flips x. I6 borrows through the low zero, setting it to 1. I7 clears the next digit and returns to I0. We have turned 0010 into 0001. Now I0 alone is enough to admit us.')
    b.block(seq(['3, 0','2, 1','1, 0','0, 1'],['laps, x','First trip','Second trip','Third trip'],76))
    b.ix('Loop invariant')
    b.note('Proof  /  Termination',
        'At the guard, laps plus the number of completed trips is three. Each permitted trip decreases the nonnegative count by one. The guard prevents a subtraction at zero, so wraparound is impossible. Exactly three trips occur. On re-entry after HALT, without reloading variables, all four tests see zero and x remains 1.')
    b.ix('Addition')
    b.h('Addition with one ticket missing')
    b.p('Put two tickets in your left pocket and three in your right. Move them one by one into the left pocket. At the instant your hand is between pockets, count only the tickets in the pockets. You will find four. Have you just disproved conservation of tickets?')
    b.block(seq(['2, 3','3, 2','4, 1','5, 0'],['a, b','Move 1','Move 2','Move 3'],77))
    b.p('Call the pockets a and b. In the '+b.ref('trace-adder','addition program')+' we write b-- to subtract from b and a++ to add to a. After a positive test, I5 begins the subtraction. I9 begins the increment. The fact that control has reached the second operation says that we still owe a ticket. The marble’s position plays the part of your hand.')
    b.block(table(['Where we stop','a','b','a + b'],[
             ('Before the first move',2,3,5),('After subtracting',2,2,4),('After adding',3,2,5)],
             [2.8,.75,.75,1],mono=[1,2,3],highlight=[1]))
    b.lesson('adder')
    b.ix('Loop invariant')
    b.note('Invariant and proof  /  Addition',
        'At every return to I0, a + b equals its initial value. The guard requires b positive. A complete move decreases b by one and increases a by one, preserving the sum. Therefore b reaches zero and a is the original sum. The sixteen allowed input pairs use numbers from 0 to 3. Their largest sum is 6, binary 110. Three result bits suffice. Both variables here have four, so no overflow invalidates the proof.')
    b.ix('Dedicated adder')
    b.p('A separate machine does the same addition with five data rockers. Three form a group called the sum bank S. For our inputs S will finish between 000 and 110. The other two hold B, the count still to transfer. The left drawing shows the 208-part model. At right a borrow passes from the low rocker B0 to the high rocker B1.')
    b.block((186,models))
    b.p('This machine tries DEC instead of testing first. Every successful subtraction sends the marble to INC on S and back. The final attempt from zero takes the Underflow track and leaves B at 11. Read the last two entries carefully.')
    b.block(seq(['2, 3','3, 2','4, 1','5, 0','5, 3'],['S, B','Move 1','Move 2','Move 3','Underflow'],71))
    b.p('Both machines report five. Give them another turn without replenishing either bank and the difference matters. The program sees zero and halts. The dedicated machine sees three more units to transfer. A correct sum on the first run did not settle whether the machines could replace one another.')
    b.note('Evidence  /  Dedicated adder',
        'All sixteen input pairs passed the local device rules in the separate adder model. Twenty-one connections, including eight approaches to collectors, still require qualification. The drawings show the dedicated machine. The program runs on a separate processor.')
    b.sources([('Marbly rules',ISA),('Dedicated adder',GIT+'research/vtech/lab/COLLECTOR-ADDER2.md')])
    b.h('Exercises on programs')
    b.ix('NOT','NAND')
    b.exercise(1,'NOT should reverse a. NAND should reverse the result of AND. Starting with y = 0, when should each flip y? What happens if both NAND inputs are the same?',
      'NOT flips y exactly for a = 0. NAND flips it for 00, 01 and 10, leaving it at 0 for 11. With equal inputs, only 00 and 11 occur, so the result is NOT. Applying that tied-input NAND to a NAND result gives AND. Reusing y without clearing it toggles the earlier answer whenever a flip is requested. See the '+b.ref('trace-not','NOT')+' and '+b.ref('trace-nand','NAND')+' runs.')
    b.exercise(1,'A forward jump goes to a later label called done, skipping flip(x) before HALT. Start x at 1. Why might there be just two instructions in the listing?',
      'No path reaches the flip. A label names a destination and costs no separate instruction here. The compiler emits JMP I1 and HALT. No data bit changes, so x stays 1. Starting at 0 would leave 0. The '+b.ref('trace-jump','jump listing')+' shows the omitted source line beside the two instructions.')
    b.exercise(2,'Trace four-bit INC from 3 and four-bit DEC from zero. Which old digit sends each operation onward?',
      'INC takes 0011 through 0010 and 0000 to 0100. An old 1 carries. DEC takes 0000 through 0001, 0011 and 0111 to 1111. An old 0 borrows. The top digit has no higher neighbour. See '+b.ref('trace-inc','INC')+' and '+b.ref('trace-dec','DEC')+'.')
    b.exercise(2,'The programmed DECJZ tests n first, toggling a flag z instead of subtracting at zero. Take n = z = 0 and issue two requests without clearing anything. How do we recognise the second Zero?',
      'Neither request subtracts. Each checks all four digits, then flips z. It goes 0 to 1 to 0. Compare the value before and after the request. The change, not the final level alone, identifies Zero. See the '+b.ref('trace-decjz','guarded program')+'.')
    b.exercise(3,'Add 0 and 2. Send control through each adder a second time without changing its data. Predict both sums.',
      'The program stops at a = 2, b = 0 and stays there on re-entry. The dedicated adder ends at S = 2, B = 3 because the last DEC underflowed. Re-entry moves those three units into S. It finishes at S = 5 and B = 3. Neither run overflows the sum bank.')
