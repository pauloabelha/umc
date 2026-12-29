"""The direct circuits. All page numbers are physical PDF page numbers."""
from layout import *
from layout import text as t

BOARDS=SOURCE+'audit/Boards.lean'
ROOM=GIT+'research/vtech/papers/umc-course/engine/room-topology.mjs'
LABS=SOURCE+'discharge/README.md'
def cover(c):
    mark(1,'Universal Marble Computer')
    rect(0,0,W,H,sand)
    logo(M+7,46)
    t(M+28,49,'PAULO ABELHA',10.5,'Bold',pine)
    t(W-M,49,'FIXED WIRING EDITION     /     2026',10,'Bold',pine,'right')
    rule(M,70,W-M,70,ink)
    for i,s in enumerate(['Universal','Marble','Computer']):
        t(M-4,153+74*i,s,78,'Bold')
    dot(M+width('Computer','Bold',78)+10,294,9,orange)
    photo('direct-loop',M+106,318,A-106,348)
    rule(M,697,W-M,697,ink)
    t(M,732,'From one bit to a universal machine',23,'Bold')
    t(M,763,'A student course in computing with marbles',14,'Body',pine)
    t(M,806,'Read the book   →',11,'Bold',rust)
    link(M,780,140,42,2)
    t(W-M,806,'Open the simulator   ↗',11,'Bold',pine,'right')
    link(W-M-175,780,175,42,ROOT)
    c.showPage()

def contents(c):
    mark(3,'Contents')
    logo(M+6,33)
    t(M+26,36,'UNIVERSAL MARBLE COMPUTER',9.2,'Bold',pine)
    rule(M,50,W-M,50)
    t(M,104,'Choose a starting point',31,'Bold')
    t(M,135,'Tap a title to turn the page. Open lesson takes you to the simulator.',12.7,'Text')
    y=165
    for heading,items in [
        ('01   /   Build a machine',[(4,'Parts & connections','What can a component remember?'),(6,'Bit & Loop','Follow one marble around a return.'),(8,'Count, add & subtract','See which wire changes INC into DEC.'),(11,'The empty machine','Find the decision a merge erases.'),(13,'The barrel','Make a request wait for a repair.'),(15,'The magnetic sorter','Let the marble carry the distinction.'),(18,'Shared Bit','Use two entrances to change one rocker.'),(21,'Two-bit DECJZ','Handle zero and leave the board reusable.')]),
        ('02   /   Write a program',[(24,'Bit & bounded loop','Read MarbleC beside the compiled code.'),(28,'NOT, AND, OR & NAND','Change the answer and preserve the inputs.'),(36,'IF & addition','Take one branch. Move units between banks.'),(41,'Jump, INC & DECJZ','Follow an instruction to its successor.'),(47,'A shared counter','Put a ticket back on the same board.')]),
        ('03   /   Check the construction',[(50,'Universality','Find the assumption that lets memory grow.'),(52,'The five views','Check the same computation at each scale.'),(55,'Answers & sources','Check a prediction or inspect a proof.'),(57,'Wiring tables','Compare six switches with four.'),(59,'Two experiments','Run DEC in code, then test a physical repair.'),(61,'Two-barrel Shared Bit','Can we remove both phase rockers?')])]:
        t(M,y+14,heading,13.6,'Bold',pine)
        y+=24
        for n,a,b in items:
            rule(M,y,W-M,y)
            t(M,y+17,f'{n:02}',11,'Code',rust)
            t(M+35,y+17,a,11.5,'Bold',ink)
            t(M+211,y+17,b,11.1,'Text',gray)
            link(M,y,A,25,n)
            y+=26
        y+=17
    rule(M,789,W-M,789)
    t(M,811,'Open the virtual booklet  ↗',10.2,'Bold',pine)
    link(M,791,180,30,ROOT)
    t(W-M,811,'03',11,'Code',ink,'right')
    c.showPage()

def poses(x,y):
    rect(x,y,A,115,sand)
    for j in range(2):
        u=x+126+j*254
        d=17*(1-2*j)
        rule(u-56,y+56+d,u+56,y+56-d,ink,7)
        dot(u,y+56,6,teal)
        dot(u+(1-2*j)*33,y+24,9)
        t(u,y+99,['0    left end down','1    right end down'][j],11,'Bold',pine,'mid')
    arrow(x+231,y+56,x+275,y+56,rust)
    t(x+253,y+40,'one visit',10,'Bold',rust,'mid')

def borrow(bit,flip):
    rows=[]
    for n in range(4):
        a=n^1
        second=(a&1)==flip
        end=a^2 if second else a
        path=f'{n:02b}   →   {a:02b}'+(f'   →   {end:02b}' if second else '')
        rows.append((f'{n:02b}',path,'A then B' if second else 'A only',bit if second and (end>>1)==flip else 'Normal'))
    return table(['Start BA','After each flip','Visit','Exit'],rows,[.75,1.8,1,1],rh=28,highlight=[0 if flip else 3],mono=[0,1])

def first(c):
    cover(c)
    page(2,'An experiment','The last ticket',
         'A machine has one ticket left. You press the button. I press it just after you. What does the machine have to remember?',
         seq(['01','00','00'],['One left','You get it','I get none'],98),
         para('After each press the display reads zero. Yet only one of us gets a ticket. If we look at the display alone, we have lost the difference between the two requests.'),
         section('Give the machine two exits','Drop a marble to ask for a ticket. One exit means “take one”. The other means “already empty”. Even when the final count is identical, we can tell what happened by catching the marble.'),
         section('Now take away the operator','Fix every track before the first drop. Nobody may move a track, replace a missing marble or restore the count between requests. We need a part that remembers the last visit, and a way to use it again.'),
         task=('Your first prediction','Suppose the count is two. Which exit should you hear on each of three successive drops?',55),
         more=[('Follow the story',ROOT+'research/vtech/papers/umc-course/DECJZ.html'),('Meet the rocker',6)])
    contents(c)
    page(4,'Parts   /   Geometry','What does a track do?',
         'A marble rolls off a track. To continue, it needs another track in the right place, facing the right way, at a height it can reach.',
         plate('simple-loop',[('Gravity','A descent pays for motion. A passive track cannot keep restoring lost height.'),('Power','The wheel carries the marble up. The next descent starts at its outlet.')],203,.53),
         section('Build in cubes','We write width × depth × height in unit cubes. To raise a mounting point by one level, add a coloured 1 × 1 × 1 support underneath. The table gives estimates of the free span between mounts.'),
         table(['Track','Reserved span','Drop in levels'],[['T-06','1 × 1 × 1','0'],['T-07','2 × 1 × 1','0'],['T-08','1 × 1 × 2','1'],['T-15','3 × 1 × 3','2']],[1,1.5,1],rh=23,mono=[1]),
         para('The dimensions come from assembly grids. A matching span still leaves the socket fit, support and arrival speed to check.',size=11.4,leading=16),
         task=('Try it','A loop loses three levels per lap. What must the wheel restore if the marble is to arrive at the same height?',7),
         lab='simple-loop',more=[('Track estimates',SOURCE+'compact/README.md')])
    page(5,'Components   /   A common rule','What can a part remember?',
         'Imagine a box with labelled openings. Describe what goes in, what comes out and what stays inside. Now draw a larger box around two of them.',
         seq(['Rail A','Rail B','out'],['in','A.out → B.in','B.out'],75),
         section('Leaf or composite?','A leaf supplies a local rule. A composite names its children and the wires between them. Join one outlet to one inlet. When two paths need one inlet, put a Merge there. The two rails above have one public inlet and one public outlet.'),
         table(['Local rule','What to record'],[
          ['Arrivals','For each inlet, list the marbles arriving this round.'],
          ['State','Record poses, held marbles and unfinished trips.'],
          ['Transition','Use the arrivals and state to find emissions and next state.'],
          ['Readiness','Say when another request can enter.']],[1,3.8],rh=29),
         para('Each marble keeps its identity. B means normal and C means control. Every inlet accepts either type. An empty list means no arrival. A part can require a particular order or pair. A wire simply carries the marble.'),
         task=('Open any component','Choose Structure to see its children. Open Semantics and change an arrival. Can an empty outlet mean that a marble is still inside?',13),
         more=[('Component library',SOURCE+'library/README.md'),('Transition code',GIT+'src/assembly.js')])
    page(6,'Memory   /   Bit','One rocker remembers',
         'Put the left end down. Drop one marble. The right end goes down and the marble leaves on the right. Drop another and watch the left end return.',
         plate('direct-bit',[('M-08   /   leaf','One inlet and two outlets. The lowered end stores the pose.'),('Placement','The planned envelope is 4 × 3 × 3 cubes. The hinge and stops are estimates.')],194),
         (115,poses),
         table(['Old pose','Arrival','New pose','Exit'],[['0   left down','B or C','1   right down','Right'],['1   right down','B or C','0   left down','Left'],['Either','None','Unchanged','None']],[1.2,.8,1.1,.7],rh=24),
         para('Read the new pose after the rocker settles. We call a change from 0 to 1 or from 1 to 0 a flip. The same rule applies on every visit.',size=11.8,leading=17),
         task=('Try two drops','Start at 1. Predict the two exits. Run twice without Reset, then choose Inside to see what moved.',55),
         more=[('Rocker evidence',SOURCE+'m08/README.md'),('Ideal proof',BOARDS)])
    page(7,'Feedback   /   Loop and One-Bit Loop','What changes on the way round?',
         'In both runs the very same marble comes back. Only the second run has a rocker to remember that it was here.',
         duo([('simple-loop','Loop  ·  no bit',RUN+'simple-loop'),('direct-loop','One-Bit Loop',RUN+'direct-loop')],181),
         para('<b>Loop.</b> One wheel, four turns, three straights and a ramp close the path. Count a lap at the wheel intake. No new request is needed.'),
         para('<b>One-Bit Loop.</b> Both arms of the Bit return to the same inlet. Join the arms first and they can share a single wheel. Read the pose at each completed return.'),
         table(['Lap','0','1','2','3','4'],[['Start at 0','0','1','0','1','0'],['Start at 1','1','0','1','0','1']],[2,1,1,1,1,1],rh=25,mono=[1,2,3,4,5]),
         para('The model drops two levels from the funnel lip to the Bit outlet and one on the return ramp. A custom three-level wheel restores all three. The original short wheel raises the marble only one level in this scale.',size=11.5,leading=16.5),
         task=('Disconnect the return','The first drop can still flip the Bit. Which observation would prove that a full lap took place?',55),
         lab='simple-loop',more=[('One-Bit Loop',RUN+'direct-loop'),('Return proof',SOURCE+'audit/Transport.lean')])
    page(8,'Counting   /   Two-bit counter','How do two rockers count to four?',
         'Call the low bit A and the high bit B. Read them as BA. In the word 10 the left digit is worth two, and the right digit is worth one.',
         plate('direct-counter',[('A   /   every lap','A new 1 sends the marble home. A new 0 sends it to B.'),('B   /   on a carry','Both arms of B send the marble back to A.')],201),
         seq(['00','01','10','11','00'],['Start','Lap 1','Lap 2','Lap 3','Lap 4']),
         section('Where did 00 come from?','Start at 01. A flips first, leaving 00. Its left arm sends the marble to B. Now B flips and the count reads 10. If you read the bits halfway round, you would announce the wrong number.'),
         para('The installed model uses 13 short wheels. A plan with two taller lifts balances the heights. It still needs room for the turns and a physical test. Some surfaces in the current model intersect.',size=11.3,leading=16),
         task=('Stop after one pass','Cut the return and catch the marble instead. How could you tell whether the count wrapped around?',9),
         more=[('Wiring',SOURCE+'loop/assembly.mjs'),('Ideal proof',BOARDS)])
    for n,dec in [(9,False),(10,True)]:
        page(n,'Arithmetic   /   '+('DEC' if dec else 'INC'),
             'When must we borrow?' if dec else 'Which arm carries the one?',
             'Subtract one from 10. A flips up to 1. That gains one unit, so B must lose two. The result is 01.' if dec else 'Add one to 01. Flipping A clears a unit. Flipping B adds two. Together they give us exactly one more than we had.',
             plate('direct-dec' if dec else 'direct-inc',[
                ('From A to B','New 1 takes the right arm into B.' if dec else 'New 0 takes the left arm into B.'),
                ('Finish at A','New 0 leaves by the left arm. B stays put.' if dec else 'New 1 leaves by the right arm. B stays put.')],195),
             borrow('Underflow' if dec else 'Overflow',int(dec)),
             section('An empty count leaves a trace' if dec else 'Where the carry ends',
               'Only 00 takes the underflow track. By the time the marble reaches it, both bits have changed to 1. The path tells us that we started empty, but the display now promises three tickets.' if dec else 'Each old 1 clears and sends the carry onward. The first old 0 becomes 1 and the marble leaves. If both bits clear, the high rocker sends the marble to Overflow. This is the counter with its return cut open.'),
             task=('Keep the board as it is','At 00, press DEC twice. Which words do you see after each completed press? Would you trust this ticket machine?',11) if dec else ('Change one connection','Compare the two starting words 01 and 10. To subtract instead, which arm of A would have to reach B?',10),
             more=[('Rocker wiring',SOURCE+'m08/board.mjs'),('Ideal proof',BOARDS)])


ROLES=SOURCE+'mechanisms/contracts.mjs'
SORTER=GIT+'research/vtech/lab/m56/'
EVIDENCE=SOURCE+'connected/README.md'


def visits(trips,h=75):
    """One row per traveller. Each column is the next stop on its own path."""
    def paint(x,y):
        for i,(who,stops) in enumerate(trips):
            v=y+h*i
            colour=blue if who=='B' else rust
            rect(x,v,A,h-3,ice if who=='B' else peach)
            dot(x+26,v+h/2-2,13,colour)
            t(x+26,v+h/2+2,who,12,'Code',white,'mid')
            stride=(A-52)/len(stops)
            for j,s in enumerate(stops):
                u=x+46+stride*(j+.5)
                t(u,v+h/2+2,s,12,'Bold',ink,'mid',stride-24)
                if j:
                    a=u-stride/2
                    arrow(a-8,v+h/2-2,a+8,v+h/2-2,colour,1.4)
    return h*len(trips),paint


def repair():
    page(11,'The problem   /   DECJZ','Two ways to see zero',
         'The first press buys the last ticket. The second should report “empty”. A plain DEC would give us three new tickets. Try it twice starting at 00.',
         seq(['00','11','10'],['Empty','Underflow','Next DEC'],76,1),
         section('Write the promise before building the machine',
           'DECJZ means <b>decrement or jump if zero</b>. When a ticket is available, take one. Otherwise leave the count alone and send the marble out through Zero.'),
         table(['Start BA','After plain DEC','Required BA','Required exit'],[
           ['00','11','00','Zero'],['01','00','00','Decremented'],
           ['10','01','01','Decremented'],['11','10','10','Decremented']],
           [1,1.45,1.3,1.6],rh=29,highlight=[0,1],mono=[0,1,2]),
         section('One tempting wire','Only the top row needs repair. We know exactly when to start it, because the marble is on the underflow track. From 11 we must flip A and then B. Connect that track back to A.'),
         task=('Predict before you turn','Follow the repair from 11. What will A do if we let it use the same exit as an ordinary decrement?',12),
         more=[('Compare DEC',10),('The finished board',21)])
    page(12,'A lost distinction   /   Merge','The wire that forgets',
         'Drop a marble through either inlet. The Merge takes two routes down to one. The marble keeps its material. The outgoing track carries no record of the inlet.',
         plate('merge',[('Two inlets','Left or right admits B or C. Test one arrival at a time.'),('One outlet','The same marble leaves. An empty Merge keeps no bit.')],168,.46),
         table(['How we arrived','BA at A','After A','Where to go now'],[
             ['Fresh request','11','10','Finish here'],['Repair after underflow','11','10','Continue to B']],
             [1.65,.8,.85,1.4],rh=32,mono=[1,2],highlight=[1]),
         section('Cover the first column with your hand','Suppose both paths carry the same kind of marble. At A, both visits look identical. Even a perfect rocker must make the same choice twice. Yet one visit must stop and the other must keep going.'),
         para('What if a <b>different marble</b> did the repair? We could recognise it after the merge. First we need a way for the request to wait for its helper.'),
         task=('Name the missing information','Does the machine need the entire history of the run, or only the distinction between these two jobs?',13),
         more=[('Local rules',ROLES),('Shared entry',23)])
    page(13,'A meeting   /   Barrel M-18','Wait for the other marble',
         'Put one ordinary marble B in the barrel. It stays there. Send a metal-core control marble C down the same inlet. Their combined weight tips the tray.',
         plate('barrel',[('The tray','M-18 pivots about its hinge. The first arrival can be either material.'),('The receiver','Both marbles roll onto T-08. They leave by the same outlet.')],190),
         table(['Tray before','Arrival','Out','Tray after'],[
             ['Empty','B','None','Holds B'],['Empty','C','None','Holds C'],
             ['Holds B','C','B and C','Empty'],['Holds C','B','B and C','Empty']],
             [1.2,1,1,1.25],rh=25,mono=[1],highlight=[2]),
         para('The rule covers mixed pairs. It makes no prediction for two of one kind. It leaves the discharge order open. Before another pair, the tray must swing back and the receiver must clear.'),
         para('In the model, gravity and a counterweight turn the tray. To check a real M-18, measure the tipping load and how long each marble stays alone.',size=11.5,leading=16),
         task=('Change the order','If C gets there first, what keeps it from leaving before B arrives?',14),
         more=[('Tray experiment',SOURCE+'m18/README.md'),('Local rules',ROLES)])
    page(14,'A meeting   /   Two releases','How long should control wait?',
         'Imagine giving C a long scenic detour. It works until a slow helper takes longer. There is a better clock for this job. Use the helper’s own return.',
         section('First release','Both marbles leave together. Arrange two paths. Send C back to the barrel. Send B through the data rocker D before it can return.'),
         visits([('C',['Barrel','Short route','Barrel']),('B',['Barrel','Flip D','Barrel'])],57),
         section('Second release','Whichever marble gets back first stays in the tray. Only now can C go on to the next job. B goes home, ready to help again.'),
         visits([('C',['Barrel','Exit 2','Next job']),('B',['Barrel','Home route','Barrel'])],57),
         para('Two meetings give us a useful guarantee. If the second release happens, the helper has already passed through D. We still owe a way to separate the two marbles and to tell the two releases apart.'),
         task=('A test of the claim','If B gets stuck before D, should C still be able to leave by exit 2? What would that tell us about the barrel?',55),
         more=[('Follow the contacts',19),('Barrel evidence',SOURCE+'m18/README.md')])
    page(15,'A distinction   /   Magnetic sorter','Let the marble carry its job',
         'The Merge erased the inlet. It did nothing to the metal inside a marble. Place a magnet over the common track. Can that give us two paths again?',
         visits([('B',['Normal','Merge','Sorter','Near']),('C',['Control','Merge','Sorter','Far'])],72),
         table(['Arrival at X','Material','Outlet','State kept'],[
             ['B','Ordinary plastic','Helper','None'],['C','Metal core','Control','None']],
             [1,1.45,1,1],rh=31,mono=[0]),
         section('Why a second rocker would be risky','Try the order B, C and then C, B. A rocker alternates by visit. Its first exit is always set by its starting pose. A sorter routes each marble by material, so the first exit changes when the order changes.'),
         section('One detail matters','A sorter can recover the job only if we assigned different materials before the paths joined. Sorting two identical control marbles will never tell us which inlet each used.'),
         task=('Reverse the arrivals','Predict the four exits for C, B, B, C. Then try it again with the magnet removed.',55),
         more=[('Sorter rule',ROLES),('See the part',16)])
    page(16,'Magnetic sorter   /   VTech M-56','From a strip to two usable exits',
         'A magnetic zipline gives a metal-core marble a path under a sloping bar. A sorter needs one more thing. Both kinds of marble must land on usable tracks.',
         figure('magnetic','M-56 in the simulator. The bar, the lower channel and the end receiver have separate jobs.',206),
         readout([('M-56 and two clips','Two clips hold the bar in its working orientation. The model estimates the field along its underside.'),
                  ('B   /   near','B falls away into a lower T-17 path. A lip too close to the landing point can stop the marble.'),
                  ('C   /   far','C follows the bar and transfers to a straight B-01 receiver. A gap can cost us the handoff.')],55),
         para('The plans identify the piece and its mounting. The two receivers are proposed placements. We still need the clip clearances, field strength and landing heights. The support shells do not collide in this model.',size=11.5,leading=16.5),
         task=('Check the manufacturer drawings','Open 571600 at page 3 for the two paths and 571603 at page 7 for the two mounting clips. Which dimensions would you measure first?',17),
         more=[('571600  ·  p. 3','https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=3'),
               ('571603  ·  p. 7','https://www.vtech.co.uk/assets/data/products/%7B6A28158E-9641-49D0-BC3F-A8B8A3FB8E87%7D/manuals/571603-Magnetic-Dino-full-manual-2025-UPDATE-FINAL.pdf#page=7')])
    page(17,'Magnetic sorter   /   Evidence','Does it work twice?',
         'Watch a simulated pair. Both marbles are in flight together for part of the run. A slow first marble can change what happens to the second.',
         seq(['0.00 s','0.50 s','0.63 s','0.88 s'],['B enters','C enters','B is past near','C is past far'],90),
         para('The times come from samples of one run. The experiment counts crossings at the outlets. Gravity, collisions and magnetic attraction decide where each marble goes.'),
         table(['What varied','Passed','What was counted'],[
             ['Eight factors, three settings each','2,845 / 6,561','Settings sorting both'],
             ['Neighbours of the chosen setting','477 / 486','Launches'],
             ['Four factors changed together','128 / 128','Launches'],
             ['All four-marble orders','320 / 320','Marbles'],
             ['Long runs, tighter entry range','238 / 240','Marbles']],
             [2.3,1.22,1.52],rh=28,highlight=[4],mono=[1]),
         section('A failure you can erase by starting over','In the wider stream test, all four failed arrivals passed when replayed alone. An earlier B could stall at the lip and get knocked free by its successor. A fresh track hides that encounter.'),
         task=('Keep the history','If the first marble clears the outlet, is the entire room ready? Look for the helper on the next three pages.',18),
         more=[('Test record',SORTER+'README.md'),('Raw trace',SORTER+'replay-trace.json')])
    page(18,'Shared Bit   /   Remembering the release','Two small memories for one job',
         'A sorter knows which marble arrived. It cannot know whether this is the first meeting or the second. Give each traveller a rocker of its own.',
         visits([('C',['Barrel','X','C rocker','Return or exit']),('B',['Barrel','X','H rocker','D or home'])],62),
         section('Start both phase rockers at 1','The first visit tips a rocker to 0. The second tips it back to 1. The control rocker is labelled C on the board. H belongs to the helper. Each counts only its own traveller.'),
         table(['Release','New C','Control goes to','New H','Helper goes to'],[
             ['First','0','Barrel','0','D, then barrel'],['Second','1','Exit 2','1','Barrel directly']],
             [1,.75,1.5,.75,1.55],rh=32,mono=[1,3],highlight=[0]),
         section('Why the data changes once','B can reach D only on the first trip. On the second trip the right arm of H sends B home. It can take a long time to get there, but it cannot touch D again on that trip.'),
         task=('Swap the order','Let B reach H before C reaches its rocker. Which arm will H select? Would that change if C moved first?',19),
         more=[('Room wiring',ROOM),('See the assembly',20)])
    rows=[
      ('0','Both present','Barrel','Barrel','1 1 1'),
      ('1','Release pair','X','X','1 1 1'),
      ('2','X sorts C','C rocker','X','1 1 1'),
      ('3','C rocker tips left','Barrel','X','0 1 1'),
      ('4','X sorts B','Barrel','H','0 1 1'),
      ('5','H tips left','Barrel','D','0 0 1'),
      ('6','D tips left','Barrel','S0','0 0 0'),
      ('7','S0 returns B','Barrel','Barrel','0 0 0'),
      ('8','Release pair','X','X','0 0 0'),
      ('9','X sorts C','C rocker','X','0 0 0'),
      ('10','C rocker tips right','Exit 2','X','1 0 0'),
      ('11','X sorts B','Exit 2','H','1 0 0'),
      ('12','H tips right','Exit 2','Barrel','1 1 0')]
    page(19,'Shared Bit   /   One possible order','The instant A changes',
         'After underflow the count is 11. Repair A first. Let control move first after each release. Read across each row after the contact. The last column gives the three rocker poses.',
         table(['Step','Contact','Control C','Helper B','C H D'],rows,
             [.58,1.95,1.22,1.2,.9],rh=23.7,fs=10.8,mono=[0,4],highlight=[5,6,10]),
         para('At step 5 the helper has reached D. Only at step 6 does the count change to 10. S0 is the sorter under the left arm. It sends B back to the barrel for the second meeting. Passive joins are omitted.'),
         para('At step 10 control can leave for the high bit. B still owes two contacts. It will pass through X and H on its way home.',size=11.5,leading=16.5),
         task=('Find the guarantee','Which event forces the flip at step 6 to happen before control leaves, even if we let the helper move first?',55),
         more=[('Room wiring',ROOM),('Order tests',SOURCE+'audit/README.md')])
    page(20,'Shared Bit   /   The component','Two entrances share one bit',
         'Stand back. We can now use the entire room as one part. Send a control marble C to either inlet. Both flip the same data rocker D.',
         figure('direct-shared','One Shared Bit in the candidate assembly. Eight wheels recirculate the marbles. One B lives here.',195),
         table(['Inlet','Old D','Who flips D','New D','Where C leaves'],[
             ['S   Branch','0','C','1','1   Right'],['S   Branch','1','C','0','0   Left'],
             ['L   Blind','0','B','1','2   Fixed'],['L   Blind','1','B','0','2   Fixed']],
             [1.2,.75,1.25,.8,1.45],rh=27,mono=[1,2,3],highlight=[2,3]),
         para('<b>Branch</b> tells the outside world the new value. <b>Blind</b> always sends C out the same way. B visits the selected arm in private and returns home. No one switches a track between calls.'),
         para('For a physical repeat, wait for the helper to settle and both phase rockers to return to 1. Leave D exactly where the last operation put it.',size=11.5,leading=16.5),
         task=('Try both jobs','Start D at 1. Enter S and then L. Which two exits does C take, and what is the final value of D?',55),
         more=[('Inside the room',23),('Two barrels',61),('Return bank',SOURCE+'joint-room/README.md')])
    page(21,'The complete circuit   /   Two-bit DECJZ','Give each bit its own helper',
         'Connect two Shared Bits. A is the low bit, B the high bit. There are three marbles in play during a request. Each room keeps its own ordinary helper. One control marble travels between them.',
         figure('direct-decjz','Two rooms in one simulation. The model uses 27 powered wheels, eight in each room and eleven between them. A smaller arrangement may be possible.',166),
         board_map(),
         para('Start at A.S. A new 0 at either Branch exit ends the subtraction. A new 1 at A sends the borrow to B.S. If B also becomes 1, follow the lower path. Control visits both Blind inlets, then leaves at Zero.'),
         task=('The test from page 12','Start at 11. Follow A.S. Now start at 00 and stop when you reach 11. At which inlet is control this time?',22),
         more=[('Connections',SOURCE+'connected/contract.mjs'),('Proof',BOARDS),('Stress test',60)])
    page(22,'Two-bit DECJZ   /   Reuse','Ask twice after the last ticket',
         'Start at 10 with both helpers home. Send four requests into the same machine. Keep the tracks, rocker poses and resident marbles between them.',
         table(['Request','Start','Control visits','Exit','End'],[
            ['1','10','A.S   B.S','Decremented','01'],
            ['2','01','A.S','Decremented','00'],
            ['3','00','A.S   B.S   A.L   B.L','Zero','00'],
            ['4','00','A.S   B.S   A.L   B.L','Zero','00']],
            [.9,.7,2.3,1.5,.65],rh=29,mono=[1,2,4],highlight=[2]),
         section('Slow down request three','The labels show who flips each data rocker. The words 11 and 10 are steps in a repair. Neither is a completed answer.'),
         seq(['00','01','11','10','00'],['Start','C at A','C at B','A’s helper','B’s helper'],82,2),
         section('The next request is the test','Once both helpers get home, a fourth press must make the same trip. In one simulation the same two helpers completed eight consecutive empty requests. The eighth finished ready at tick 1,364,245, including preparation.'),
         para('That success depends on the release conditions. Two small changes to the launch produced incorrect paths even with the expected exit.',size=11.4,leading=16),
         task=('Go to the evidence','Would you accept a run if you saw the correct word and caught the control marble at Zero? See what a third observation reveals.',60),
         more=[('All four starts',LABS),('Ideal proof',BOARDS)])
    page(23,'Wiring   /   Inside one Shared Bit','Where the job survives the merge',
         'Find the join called merge4. Its output feeds D. At that point a control marble means Branch and an ordinary helper means Blind. D has no need to store the job.',
         visits([('C',['S','merge4','D','S0 or S1','0 or 1']),('B',['H.data','merge4','D','S0 or S1','Barrel'])],51),
         table(['From','Choice','Next stop'],[
             ['S or L','Branch or Blind','D or barrel'],
             ['Barrel','Pair released','Both to X'],
             ['X','C or B','C rocker or H'],
             ['C rocker','New 0 or 1','Barrel or exit 2'],
             ['H','New 0 or 1','D or barrel'],
             ['D','New 0 or 1','S0 or S1'],
             ['S0','C or B','Exit 0 or barrel'],
             ['S1','C or B','Exit 1 or barrel']],
             [1.1,1.5,1.6],rh=24.5,highlight=[5]),
         para('Seven active parts do the work. Five passive merges join the incoming tracks at D and the barrel. In the ideal model, a Branch takes two active contacts. A full Blind trip takes twelve across the two marbles.'),
         para('Control may leave before the last two contacts. The semantic model records the unfinished trip so that the next request inherits it.',size=11.4,leading=16.5),
         task=('Break a connection','Disconnect the return from S0. Which starting value makes a Blind visit fail? Use the row for D.',55),
         more=[('Wiring',ROOM),('Cuts',SOURCE+'audit/README.md'),('Two barrels',61),('Programs',24)])


def board_map():
    """Draw the labelled DECJZ routes only if they match the live builder."""
    import subprocess
    edges=json.loads(subprocess.check_output([
        'node','--input-type=module','-e',
        """import {boardComponent} from './connected/contract.mjs';
        console.log(JSON.stringify(boardComponent(0).wires.map(w=>[w.from,w.to])))"""
    ],cwd=LAB))
    if sorted(edges)!=sorted([
        ['direct-decjz.in','R0.S'],['R0.0','join0.left'],['R1.0','join0.right'],
        ['join0.out','direct-decjz.decremented'],['R0.1','R1.S'],['R1.1','R0.L'],
        ['R0.Lexit','R1.L'],['R1.Lexit','direct-decjz.zero']
    ]):
        raise ValueError('DECJZ diagram out of date')

    def paint(x,y):
        # Two entrances to each room, with the fixed return below the borrow.
        rect(x,y,A,172,sand)
        y+=18
        for u,label in [(111,'A'),(317,'B')]:
            for v,entry,bg in [(38,'S',mist),(112,'L',peach)]:
                rect(x+u-30,y+v-16,60,32,bg,5)
                t(x+u,y+v+5,label+'.'+entry,14,'Code',ink,'mid')
            rule(x+u,y+22,x+u,y+9,teal,1.4)
        arrow(x+111,y+9,x+162,y+9)
        arrow(x+317,y+9,x+266,y+9)
        rule(x+162,y+9,x+266,y+9,teal,1.4)
        dot(x+214,y+9,3.5,teal)
        rule(x+214,y+9,x+214,y-6,teal,1.4)
        arrow(x+214,y-6,x+377,y-6)
        t(x+386,y-2,'Decremented',11,'Bold',pine)
        for u in [111,317]:
            t(x+u-9,y+20,'0',10,'Code',pine,'right')
        t(x+14,y+42,'Start',11,'Bold',pine)
        arrow(x+50,y+38,x+80,y+38)
        arrow(x+142,y+38,x+286,y+38)
        t(x+214,y+33,'1   borrow',10.5,'Bold',pine,'mid')
        rule(x+317,y+55,x+317,y+75,rust)
        rule(x+317,y+75,x+111,y+75,rust)
        arrow(x+111,y+75,x+111,y+95,rust)
        t(x+214,y+69,'1   underflow',10.5,'Bold',rust,'mid')
        arrow(x+142,y+112,x+286,y+112,rust)
        t(x+214,y+107,'2   fixed',10.5,'Bold',rust,'mid')
        arrow(x+348,y+112,x+424,y+112,rust)
        t(x+386,y+107,'2   fixed',10.5,'Bold',rust,'mid')
        t(x+433,y+116,'Zero',11,'Bold',rust)
        t(x+111,y+144,'Low bit',10,'Bold',gray,'mid')
        t(x+317,y+144,'High bit',10,'Bold',gray,'mid')
    return 172,paint


def evidence():
    """Read events at the ports. Keep failed runs when computing the grid."""
    import gzip

    def archive(name):
        with gzip.open(LAB/'discharge'/(name+'.jsonl.gz')) as f:
            return [json.loads(row) for row in f]

    logs=archive('board')
    series=[r['history'] for r in logs if r['stage']=='series']
    start,first=series[0][:2]
    last=first['events'][-1]
    assert last['port']=='R1/merge3.out'
    times=[f"{(v-start['tick'])/960:.2f} s" for v in (first['exitTick'],last['tick'],first['tick'])]
    nominal=[h['status'] for run in series for h in run[1:]]
    assert nominal==['pass']*14
    extended=archive('extended')[0]['history'][1:]
    assert len(extended)==8 and all(h['exit']=='zero' and h['status']=='pass' for h in extended)
    assert extended[-1]['tick']==1364245
    # The signed archive stores four additional pairs per profile, control first.
    points={}
    for r in [s for s in logs if s['stage'] in ('series','validation','factor')]+archive('signed')[4:]:
        p=r['opts']
        if p['word']==1 and p.get('delay',0) in [-.25,0,.25]:
            pos=(p.get('offset',0)*40,p.get('delay',0))
            assert pos not in points
            a,b=r['history'][1:3]
            assert a['status']=='pass' and a['exit']=='decremented'
            assert b['exit']=='zero' and b['word']==0
            points[pos]=b['status']
    assert len(points)==9 and {k for k,v in points.items() if v=='fail'}=={(0,-.25),(1,-.25)}
    rows=[]
    for i,label in [(-1,'−1 mm'),(0,'Centred'),(1,'+1 mm')]:
        cells=['Pass' if points[i,j]=='pass' else ('Extra S0.helper' if i==0 else 'Extra merge3.out')
               for j in [-.25,0,.25]]
        rows.append([label]+cells)
    page(60,'Final experiment   /   Physical DECJZ','The right answer by the wrong route',
         'Watch the first empty request. At the Zero exit the display says 00. Freeze the simulation. The high bit’s helper is still on its way home.',
         seq(times,['C exits at Zero','Last helper at collector','Ready for another drop'],80),
         para('These are simulated seconds since admission. The board passed all 14 ordinary requests across four starting words. Now start at 01, vary the release position and wheel timing, and ask twice at each setting.'),
         table(['Release','−0.25 s','0 s','+0.25 s'],rows,[1.1,1.6,.85,.85],rh=29,highlight=[1,2]),
         para('Every first request decremented. The table shows the second. Twice C crossed an extra port in the low room. Both times it still reached Zero with 00. Watching just the exit and the bits would have counted two false successes.'),
         para('The revised wheel cleared a jam. Complete paths fell from <b>17/18 to 16/18</b>. Removing a connection or lift prevented success in all 37 probes. Real tray dwell, wheel clearance and receiver fit still need measurements.',size=11.6,leading=17),
         task=('Back to the ticket machine','If two customers both see zero, what else would you watch? Check who got a ticket, how the machine changed, and whether it can serve the next person.',2),
         more=[('Raw results',LABS),('Wiring',21),('Proof',BOARDS)])
