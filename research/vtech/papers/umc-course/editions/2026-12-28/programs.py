"""Worked programs. Listings and instruction boundaries come from programs.mjs."""
import layout
from layout import *
from layout import text as t

COURSE_SRC = GIT+'research/vtech/papers/umc-course/'
ENGINE = COURSE_SRC+'engine/'
ISA = ENGINE+'vertical-slices/engines/marbly.mjs'
AUDIT = SOURCE+'audit/README.md'
ADDER = GIT+'research/vtech/lab/COLLECTOR-ADDER2.md'


def listing(run):
    """Show every emitted instruction. Emphasise those entered in this run."""
    source = run['source'].splitlines()
    code = run['assembly'].splitlines()
    used = {f"I{s['pc']}" for s in run['steps']}
    spacing = 13 if len(code)>9 else 15
    h = 45+spacing*max(len(source),len(code))

    def paint(x,y):
        rect(x,y,A,h,sand)
        for i,(name,lines) in enumerate([('MarbleC   /   source',source),('Marbly   /   compiler output',code)]):
            u = x+i*A/2
            t(u+14,y+21,name,11,'Bold',pine)
            for k,s in enumerate(lines):
                active = not i or s.partition(':')[0] in used
                t(u+14,y+42+k*spacing,s,10.8,'Code' if i and active else 'Mono',
                  ink if active else gray,limit=A/2-28)
        rule(x+A/2,y+12,x+A/2,y+h-12)
    return h,paint


def checkpoints(run):
    steps = run['steps']
    rows = []
    for i,s in enumerate(steps):
        if len(steps)>6 and 3<=i<len(steps)-2:
            if i==3:
                skipped = steps[3:-2]
                visits = sum(t['visits'] for t in skipped)
                rows.append(['…','…',f'{len(skipped)} steps omitted',f'{visits:,}'])
            continue
        values = []
        for name,meta in run['variables'].items():
            value = (s['data'] >> meta['offset']) & ((1<<meta['width'])-1)
            values.append(f'{name}={value}')
        destination = 'HALT' if s['halt'] else f"I{s['next']}"
        rows.append([f"I{s['pc']}",destination,'   '.join(values),f"{s['visits']:,}"])
    assert sum(s['visits'] for s in steps)==run['visits']
    assert steps[-1]['halt'] and steps[-1]['data']==run['final']
    return table(['Entered','Next','Data after this instruction','UMC visits'],rows,
                 [.85,.85,2.8,1.1],rh=22 if len(rows)>4 else 26,
                 fs=10.6,mono=[0,1,2,3],highlight=[len(rows)-1])


def sample(data,n,key,title,deck,task,*notes):
    run = data[key]
    v = run['dataVisit']
    if v:
        assert v['old']==v['out'] and v['bit']==1-v['old']
        event = (f"Visit {v['visit']} enters S at site {v['site']} for data bit {v['dataIndex']}. "
                 f"Its bit flips {v['old']}→{v['bit']}. Arm {v['out']} leads to cursor {v['next']}.")
    else:
        event = 'No Branch visit reads a program data bit. Control still crosses switches to execute the jump and reach HALT.'
    counts = (f"{run['sites']:,} switches expand to {run['sites']*7:,} active devices. Giving C priority leaves "
              f"{run['contacts']:,} completed contacts and {run['debt']:,} still pending.")
    lesson = 'jump-source' if key=='jump' else key
    page(n,'Program   /   '+key.upper()+'   /   worked trace',title,deck,
         listing(run),checkpoints(run),*notes,
         readout([(f"{run['visits']:,} UMC visits",event),('VTech semantics',counts)],54),
         task=task,more=[('Source',COURSE_SRC+'lessons/'+lesson+'.mjs'),('Trace checks',AUDIT)])


def opening(data):
    page(24,'Part two   /   Programming','Can we read without changing?',
         'The rocker changes every time a marble passes. Suppose a program needs to ask the same question twice. How can the second answer agree with the first?',
         seq(['0','1','0'],['Stored bit','Read and flip','Restore'],86),
         section('Save the answer in the path',
                 'Use the first exit to choose a return path. On that path, flip the bit back. The marble can still take a different way forward for each answer. This is the idea behind a non-destructive read.'),
         section('Read a program',
                 'MarbleC names the variables. Its compiler gives each bit an address starting at 0. Marbly names the instructions I0, I1 and so on. For both TEST and TGL, the <b>old</b> value chooses the next instruction.'),
         table(['Marbly','Effect','Where next?'],[
             ('TEST k, U, V','Read bit k','If 0 go to U, if 1 go to V'),
             ('TGL k, U, V','Flip bit k','If old 0 go to U, else V'),
             ('JMP U','Leave the data alone','Go to U'),
             ('HALT','Leave the data alone','Leave the program')],
             [1,1.25,1.6],rh=25,mono=[0]),
         para('In each listing, bold instructions ran on the printed input. The table counts ideal UMC switch visits. A VTech contact is one local device action. Neither count measures seconds.',size=11.4,leading=16),
         task=('Read ahead','If the two destinations of TGL are the same, what can the instruction still change?',25),
         more=[('Instruction rules',ISA),('Shared Bit',20)])
    sample(data,25,'bit','A flip with a witness',
           'Bit 0 is x. Bit 1, called frame, starts at 1. The first instruction flips x and goes to I1 either way. If frame changes, the machine has touched something it should have left alone.',
           ('Follow a single visit','Use cursor 123 to identify the next switch and entrance.',53),
           para('A switch stores the arm it will take next. This is the opposite of its rocker’s present pose. On visit 50 the rocker tips from 1 to 0 and the switch stores 1 for next time.'))
    page(26,'Program   /   Loop','How many laps are left?',
         'A track can bring the marble back forever in an ideal loop. Give it three tickets instead. Each trip costs one ticket and flips x once.',
         seq(['3, 0','2, 1','1, 0','0, 1'],['laps, x','First trip','Second trip','Third trip'],89),
         section('Test before you go',
                 'The variable laps is an unsigned four-bit number, written u4. Each of its digits has a separate address. The first 1 we find proves that we still have a ticket. To prove we have none, we must inspect all four.'),
         table(['laps','Bits, high to low','Addresses tested','Decision'],[
             ('3','0011','0','Take a trip'),('2','0010','0, 1','Take a trip'),
             ('1','0001','0','Take a trip'),('0','0000','0, 1, 2, 3','Halt')],
             [.7,1.4,1.4,1.1],mono=[0,1,2],highlight=[3]),
         section('Why it stops',
                 'The test lets us subtract only from a positive count. Each trip makes that count smaller. Even after the last trip the machine must return to the test once more to discover that it is done.'),
         task=('Predict the last trip','Find the instruction that flips x. Which four instructions send the marble there?',27),
         more=[('Compare the direct loops',7)])
    sample(data,27,'loop','One last test',
           'I0 to I3 inspect the counter. Any 1 leads to I5, which flips x at address 4. I6 starts the subtraction. Follow the first trip and the last two instructions below.',
           ('Enter a second time','Send control back to I0 without reloading the data. All four tests now see 0. The count stays at 0 and x stays at 1.',26))


def decisions(run):
    """Unfold the two levels of TESTs in the emitted Boolean program."""
    ops = {}
    for s in run['assembly'].splitlines():
        label,_,body = s.partition(': ')
        ops[label] = body.replace(',','').split()
    names = {str(v['offset']):k for k,v in run['variables'].items()}

    centers = [150,355] if sum(op[0]=="TEST" for op in ops.values())==1 else [68,246,426]

    def paint(x,y):
        rect(x,y,A,150,sand)

        def draw(label,level,vertical,active):
            op,*args = ops[label]
            center = x+centers[level]
            baseline = y+vertical
            color = rust if active else gray
            if op=='TEST':
                k,*choices = args
                delta = 36 if not level else 17
                for bit,next_label in enumerate(choices):
                    chosen = active and (run['initial']>>int(k))&1==bit
                    hue = rust if chosen else gray
                    v = vertical + (2*bit-1)*delta
                    u = x+centers[level+1]-54
                    arrow(center+52,baseline,u,y+v,hue,2 if chosen else 1)
                    t((center+52+u)/2,y+v+(-1 if bit==0 else 10),bit,10.5,'Code',hue,'mid')
                    draw(next_label,level+1,v,chosen)
                text = 'Test '+names[k]
            else:
                assert op in ('TGL','HALT')
                text = 'Flip '+names[args[0]] if op=='TGL' else 'Leave y'
            rect(center-49,baseline-13,98,26,peach if active else white,5)
            t(center,baseline+4,text,11,'Bold',color,'mid')

        draw('I0',0,75,True)
    return 150,paint


def gates(data):
    lessons = [
        (28,'not','What if a is false?',
         'A gate turns a question about bits into a bit of its own. Keep a for the next question and give the answer a fresh place, y. Start y at 0.',
         'A copy with the opposite value',
         'If a is 0, flip y. If a is 1, leave y alone. Now y is the opposite of a. We keep an unused bit b at address 1 so the next three gates can all use the same places for a, b and y.',
         'On a second visit','Try a = 0 twice without clearing y. Why does the same test give a different final y?',
         'Where the answer goes','TEST reads a at address 0. The first exit leads to I1, which flips y at address 2. The original a is still available after HALT.',
         'Keep the inputs','A second flip returns y to 0. A fresh answer needs a fresh 0 or a rule that writes over the previous answer.',30),
        (30,'and','When do we need both keys?',
         'A safe needs two keys. If the first key is missing, there is no reason to check for the second one. A missing key is enough to settle the question.',
         'One path reaches the flip',
         'Only the lower path through both tests reaches the instruction that changes y. For the printed input, a is 1 and b is 0. The machine does inspect b, even though y ends where it started.',
         'Change one input','Set a to 0. Which instructions disappear from the run, even if b is 1?',
         'A test that changes no data','I0 sends us to I2 because a is 1. Bit b is 0, so I2 goes to I1. The right answer here is 0. The switch visits tell us how the machine found it.',
         'Use just one key','With a = 0 the path is I0, I1. How would you change the rule so either key opens the safe?',32),
        (32,'or','Is one key enough?',
         'Now either key opens the safe. A first key is enough to stop looking. If both keys are present we still open the safe just once.',
         'Skip a question',
         'Use the same inputs as for AND. Once the machine sees a = 1 it can flip y immediately. With a = 0 the first key is missing and the second key decides the answer.',
         'Two keys','For a = 1 and b = 1, count the visits to the instruction that changes y.',
         'The question we skipped','I0 reads a and jumps straight to I3. That saves a test of b. Even if both keys are present, I3 flips the answer once and then goes to I2.',
         'Compare with AND','For a = 1 and b = 0, OR executes fewer tests. Does it also use fewer UMC switch visits? Compare the totals.',31),
        (34,'nand','Which answer should we reverse?',
         'Return to the safe that needs both keys. This time the light should come on if the door stays locked. The answer is the opposite of AND.',
         'Reuse the questions',
         'NAND asks exactly the questions AND asked. Change the destination of each final answer. Every path that once left y alone now flips it. The path that once flipped y now leaves it alone.',
         'Tie the inputs together','Feed the same bit to both inputs. Read only the first and last rows. Which earlier gate have you made?',
         'Same tests, different destinations','A 1 at a sends the marble to I3. A 0 at b sends it to I1, which flips y. The compiler reverses the choices without adding an instruction for NOT.',
         'Build another gate','NAND of two equal bits gives NOT. Apply it to the result of a NAND and you recover AND.',28),
    ]
    for n,key,title,deck,label,body,tag,trial,example,walk,challenge,question,ref in lessons:
        run = data[key]
        rows = []
        for a in range(2):
            for b in range(1 if key=='not' else 2):
                answer = int({'not':not a,'and':a and b,'or':a or b,'nand':not(a and b)}[key])
                rows.append([a,b if key!='not' else 'unused','Flip y' if answer else 'Leave y',answer])
        assert len(rows)==run['cases']
        selected = run['input'][0]*(len(rows)//2)+sum(run['input'][1:])
        assert rows[selected][-1]==run['final']>>2
        page(n,'Program   /   '+key.upper(),title,deck,
             decisions(run),
             para('The orange path follows the highlighted input below. Every row begins with y = 0.',
                  size=11.1,leading=15,font='Text',color=gray),
             table(['a','b','Action','Final y'],rows,[.8,.8,1.5,1],mono=[0,3],highlight=[selected],rh=28),
             section(label,body),task=(tag,trial,n+1),more=[('Instruction rules',24)])
        sample(data,n+1,key,example,walk,(challenge,question,ref))


def branching(data):
    page(36,'Program   /   IF','Two doors, one decision',
         'A gate asked whether to change y. Now give the machine two different jobs. One route rings the left bell and the other rings the right bell.',
         decisions(data['if']),
         section('Remember which bell rang',
                 'Give each bell a bit, initially 0. Flip the bit each time that bell rings. The first trip leaves exactly one 1. On a second trip the same bell rings again and its bit returns to 0.'),
         table(['a','Instruction after TEST','left','right'],[
             ('0','I1   ·   flip left',1,0),('1','I3   ·   flip right',0,1)],[.8,2,1,1],mono=[0,2,3],highlight=[1],rh=28),
         para('The highlighted route starts at a = 1. The final bits record whether each bell has rung an odd number of times. A quiet room and two rings of the same bell can leave exactly the same record.'),
         task=('Look at the exits','Which instruction do both routes share once their work is done?',37),
         more=[('Compare OR',32)])
    sample(data,37,'if','A common destination',
           'A single test chooses between I1 and I3. Each flips a different bit. Only after the selected bell has rung do the two routes meet at I2.',
           ('Combine two jobs','What if we want both actions, in order, every time we take a trip?',38))
    page(38,'Program   /   Two-bit addition','Move one ticket at a time',
         'You have two tickets in one pocket and three in the other. Move one at a time into the first pocket. When the second pocket is empty, how many do you have?',
         seq(['2, 3','3, 2','4, 1','5, 0'],['a, b','Move 1','Move 2','Move 3'],88),
         section('What stays the same?',
                 'At each return to the test, a + b is still five. During a move, however, the machine subtracts before it adds. For one moment the missing ticket is in your hand.'),
         table(['Where we stop','a','b','a + b'],[
             ('Before the first move',2,3,5),('After subtracting',2,2,4),('After adding',3,2,5)],
             [2.8,.75,.75,1],mono=[1,2,3],highlight=[1]),
         section('How many bits?',
                 'Each input fits in two bits, from 0 to 3. Their sum can reach 6, written 110, which needs three bits. The program uses a four-bit word for each pocket. All sixteen input pairs fit without wrapping.'),
         task=('Follow the first move','Locate the two instructions that carry the first ticket from b to a. When can you safely read the total?',39),
         more=[('Compare a dedicated adder',40)])
    sample(data,39,'adder','From two pockets to two words',
           'Bits 4 to 7 hold b. After a positive test, I5 begins a borrow. I9 starts a carry into a. At the next I0 the transfer is complete.',
           ('Try the largest inputs','Three plus three needs a third result bit. Where does a dedicated machine put it?',40))
    dedicated()


def dedicated():
    def models(x,y):
        rect(x,y,A,186,sand)
        for image,left,top,w,h in [('parts.png',0,8,329,168),('bank-dec-annotated.png',342,21,150,143)]:
            layout.c.drawImage(str(COURSE/'images'/image),x+left,H-y-top-h,w,h,mask='auto')
        rule(x+329,y+14,x+329,y+172)
    page(40,'Comparison   /   Dedicated adder','Same sum, different leftovers',
         'Give the whole job to five rockers. Start the sum bank S with the first input. Put the second input in the two-rocker bank B. Let one marble do the work.',
         (186,models),
         para('Left, the separate 208-part adder model. Right, a borrow from B0 reaches B1. The three rockers in S can hold a result from 000 to 110 for these inputs.',size=10.8,leading=15,font='Text',color=gray),
         seq(['2, 3','3, 2','4, 1','5, 0','5, 3'],['S, B','Move 1','Move 2','Move 3','Underflow'],73),
         para('Each successful DEC on B sends the marble to INC on S and back. The final DEC on zero fails, leaving B at 11. The program tests first and leaves b at 0. Both give five, but the leftover counts differ.'),
         para('All sixteen pairs passed the dedicated model’s semantic checks. Twenty-one connections still need qualification, including eight approaches to collectors.',size=11.7,leading=17),
         task=('Compare what is visible','Start each machine with 0 + 2. Run each a second time without refilling either bank. Will both sums still agree?',38),
         more=[('Dedicated model',ADDER),('Underflow',10)])


def finish(data):
    page(41,'Program   /   Jump','Can a line be there and do nothing?',
         'A sign says “go straight to the exit”. There is a switch between the sign and the exit on the plan. Must the marble touch it?',
         seq(['x = 1','goto','done','x = 1'],['Start','Jump','Label','Halt'],86),
         section('Follow the destination',
                 'A label gives a name to a place in the program. A jump sends control to that place. In the UMC machine a position along the wiring tells us which instruction to enter next.'),
         table(['Source line','Reached?','Why?'],[
             ('goto done;', 'Yes','First action after setting up x'),
             ('flip(x);','No','The jump skips this action'),
             ('done:', 'Yes','Names the target of the jump'),
             ('halt();','Yes','Ends this run')],[1,1,2.25],mono=[0],highlight=[1],rh=27),
         section('A small language',
                 'This version of MarbleC accepts jumps to later labels at the outermost level. The compiler walks the reachable code. An instruction with no way in can disappear from the listing.'),
         task=('Predict before compiling','How many Marbly instructions do you expect? What happens to the label and the skipped flip?',42),
         more=[('Forward jumps',ENGINE+'marblec-forward.mjs')])
    sample(data,42,'jump','Where did the flip go?',
           'The listing has only a jump and a halt. No path leads to the flip, so the compiler left it out. The label done now names the entry to I1. The jump still executes.',
           ('Change the start','Set x to 0 and follow both instructions again. What is the final value? Which part of the route depends on x?',41),
           para('A final value of 1 alone could also mean two flips that cancel. Check the intermediate values and the path as well. Here neither instruction has a data address.'))
    page(43,'Program   /   INC','How far does a carry travel?',
         'Take three tickets and add one. The new digit we need is worth four. To reach it we must clear two smaller digits first.',
         seq(['0011','0010','0000','0100'],['Start','Flip bit 0','Flip bit 1','Flip bit 2'],89),
         section('Branch on the old digit',
                 'TGL flips the addressed bit. An old 1 becomes 0 and passes the carry to the next digit. An old 0 becomes 1 and finishes the job. That is the same decision the two-bit board made with an exit track.'),
         table(['Start','Addresses flipped','Final','Value'],[
             ('0000','0','0001',1),('0011','0, 1, 2','0100',4),
             ('0111','0, 1, 2, 3','1000',8),('1111','0, 1, 2, 3','0000',0)],
             [1,1.8,1,1],mono=[0,1,2,3],highlight=[3]),
         section('Where did sixteen go?',
                 'The word has only four places. A carry beyond bit 3 falls outside it. This program keeps the low four bits, so adding one to 15 leaves 0.'),
         task=('Read the route','Which Marbly instruction handles the last carry? Compare its two destinations.',44),
         more=[('Direct INC',9),('Programmed DEC',59)])
    sample(data,44,'inc','Three flips to add one',
           'From 3 the first two flips send control onward. I3 finds an old 0 and stops the carry. I4 handles bit 3 when needed. Both of its paths end at I1.',
           ('Turn the rule around','To subtract, should a borrow continue through an old 0 or an old 1? Compare the destinations of TGL.',59))
    page(45,'Program   /   DECJZ','Can we avoid the repair?',
         'Return to the ticket machine. The direct circuit found out it was empty by trying to take a ticket. This time we can ask first.',
         readout([('Direct board','Try DEC. On underflow the two-bit count has become 11. Flip both digits back before leaving by Zero.'),
                  ('Program','Inspect the four bits of n. If they are all zero, flip the flag z. Otherwise subtract one from n.')],66),
         table(['Initial n','Tested addresses','Final n','Final z'],[
             (0,'0, 1, 2, 3',0,1),(1,'0',0,0),(2,'0, 1',1,0),(8,'0, 1, 2, 3',7,0)],
             [1,1.75,1,1],highlight=[0,1],mono=[0,1,2,3]),
         section('Two ways to report zero',
                 'Each row starts with z = 0. The first two rows both finish with n = 0. On the board the marble leaves by different exits. Here both paths lead to HALT and the flag tells us which path ran.'),
         para('The flag <b>flips</b> on each empty request. If we reuse the machine without clearing z, we must look for a change in z to tell whether that request found an empty count.'),
         task=('Run it twice','Begin with n = 0 and z = 0. How many times does the machine visit the subtraction path?',46),
         more=[('Direct DECJZ',21),('Ordinary DEC',59)])
    sample(data,46,'decjz','Four questions before zero',
           'Each TEST finds 0. I4 flips z at address 4. No subtraction runs. A single 1 in n would have sent control to I6 instead.',
           ('Return to the machine','A second empty request flips z back to 0. Could one board offer both subtraction and addition without changing a single track?',47))


def programs(data):
    opening(data)
    gates(data)
    branching(data)
    finish(data)


def decrement(data):
    sample(data,59,'dec','Borrow all the way through',
           'Start at 3. Its lowest bit is 1, so one flip is enough to reach 2. Start at 0 instead and the borrow travels through four old zeros. The word wraps from 0000 to 1111, or 15.',
           ('Separate two meanings of zero','Compare ordinary DEC with guarded subtraction at n = 0. Can this program tell a caller that the ticket machine was empty?',45),
           seq(['0000','0001','0011','0111','1111'],['Try zero','After I0','After I1','After I2','After I3'],74))
