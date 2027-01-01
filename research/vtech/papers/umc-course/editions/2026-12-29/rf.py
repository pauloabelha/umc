"""From the obstruction for unary switches to two ways to perform DECJZ."""
import subprocess
from flow import *
from rf_art import cups, encoding, parts, wiring

# These files are new to this revision. Keep the executable evidence fixed.
def evidence_at(commit):
    return GIT.replace('/main/', '/'+commit+'/')+'research/vtech/lab/booklet/library/'

EVIDENCE = evidence_at('2f53a3d7cc4b32d3056748723168dd26435b808f')


@lru_cache(None)
def observations():
    return json.loads(subprocess.check_output(['node','library/test-rf-bit.mjs','--records'],cwd=LAB))


def digit(xy):
    assert len(xy)==2
    return str(int(xy[0]!=xy[1]))


def word(s):
    return digit(s[:2])+digit(s[2:])


def project(record,decode):
    """Collapse rows only after all physical representatives agree on public behaviour."""
    results={}
    for e in record['examples']:
        key=decode(e['before']),e['inlet']
        item=decode(e['after']),e['exit']
        assert item==results.setdefault(key,item)
    assert len(results)==4
    return results


def grid(inlets,fields,rows):
    columns=lambda names:[(v,['']) for v in names]
    return transition_grid([('Inlets',columns(inlets)),('State before',columns(fields)),
                            ('State after',columns(fields)),('Outlets',columns(['Port : marble']))],rows,rh=25)


def last_ticket(b):
    b.h('Can another rocker remember the difference?')
    b.p('A third rocker could be in different positions on the two visits to A. The argument about the Merge would then no longer apply. We can try a more demanding test on the whole machine. Put in one ticket and keep asking for another.')
    b.block(table(['Request','First','Second','Third','Fourth','Thereafter'],[
        ['Tickets left','0','0','0','0','0'],['Exit','Decremented','Zero','Zero','Zero','Always Zero']],
        [1.1,1.4,1,1,1,1.3],rh=26,highlight=[1]))
    b.p('Trace the route that made the first sale. The first rocker on that route receives every request. It sends at least half of each even number of visits along the arm used in the sale. The next rocker on the route therefore keeps receiving marbles. So does the next. Follow the argument to the end of the route and the dispenser must eventually receive another marble.')
    b.ix('Alternation','Last ticket')
    b.note('Proof  /  A bound on the next sale',
        'Use identical marbles, fixed tracks, passive joins and ordinary alternating rockers. Admit one marble at a time and require every request to finish. Choose a simple path to Decremented by erasing loops from the first sale. If it contains k rockers, take any block of 2<super>k</super> further requests. The first rocker receives at least 2<super>k</super> visits. Its chosen arm supplies at least 2<super>k−1</super> to the next stage, and so on down to one at the exit. Other visits cannot decrease these bounds. With no rocker the path is taken every time.')
    b.p('Adding rockers can postpone the next sale. DECJZ requires the dispenser to stay silent indefinitely. This argument uses the fact that each arm keeps receiving marbles. The '+b.ref('exchange','cup experiment')+' will explain why even a device that remembers which visit it is making can fail to provide a shared bit.')


def exchange(b):
    b.anchor('exchange')
    b.h('What survives a change of order?')
    b.p('Put a cup under each outlet of the Shared Bit. Start with D at 0. Send C through Branch, collect it, then send it through Blind. Leave a mark on the cup at each arrival. Reset the apparatus to the same starting state, take a clean set of cups and reverse the two requests.')
    b.block(cups(['0','1','2'],observations()['D']['exchange'],'0'))
    b.p('Both runs tip D twice. In the first, C sets D and leaves at 1. In the second, the helper has already set D by the time C arrives there. C clears D and leaves at 0. Cover the two columns on the left. The marks in cups 0 and 1 still tell you which request came first.')
    b.ix('Abelian','Outlet counts')
    b.p('A component is <b>Abelian</b> when the following rule holds. Start it in any given state. Rearrange the same requests in any order. The final state and the number of arrivals at each outlet must stay the same. We count each material separately if the interface distinguishes them. Abelianness concerns these totals even if the sequence of arrivals changes. The Shared Bit fails this test even though the final positions of all its rockers agree.')
    b.p('For comparison, wire one entrance straight to the left cup and another straight to the right. Reversing the requests reverses the sound of the two impacts. Each cup still receives one marble. Anyone who comes into the room afterwards finds exactly the same evidence.')
    b.h('Why the cups agree for ordinary rockers')
    b.p('For each rocker, write on a slip the arms it will use on successive visits. A rocker might have the list left, right, left, right, and so on. A Merge always says out. With one kind of marble each part needs only its own list. Nothing on the list asks which track brought the marble there.')
    b.p('A loop complicates the count. If the first request goes round twice, could it use up entries on a list that the second request would otherwise have used? To find out, put a pencil mark at each requested entrance on a drawing. Move one mark at a time. You may finish one journey before moving the other mark at all. That gives exactly the run with one marble at a time.')
    b.ix('Abelian','Feedback')
    b.note('Proof  /  Exchange with feedback',
        'Take two completed runs with the same initial marks and lists. In the first run, stop just before any part would be used once more than its total in the second. Until then every part has used a prefix of its list in the second run. Hence each has sent at most as many marks to the chosen part. Counting the initial marks too, the chosen part has received at most what it used in the completed second run. It has already used that many. No mark is available for the extra visit. Interchange the runs to get equality. Equal list lengths used at each part give equal final states and equal cup counts.')
    b.p('The argument would work even if a rocker used a much longer list than left, right, left, right. It would work for a list that sent just the first arrival to a special exit. Such a list could sell the last ticket once. It would still fail the two-entrance test above. The last-ticket argument and the cup argument answer different questions.')
    b.h('Where the helper makes a difference')
    b.p('Keep the list of arms at D. On its first visit D still sends a marble to the right, on its second to the left. Now write the material beside each arm. The order of the requests determines which of those arms carries C.')
    b.block(table(['Requests','First visit to D','Second visit to D','Public Branch exit'],[
        ['S then L','C goes right','B goes left','1'],['L then S','B goes right','C goes left','0']],
        [1,1.45,1.55,1.4],rh=27,mono=[3],highlight=[1]))
    b.p('The sorters send B home on either arm. Only C registers a Branch result. The barrel holds C for a second meeting until B has actually made the Blind change. The phase rockers distinguish the two meetings. Each part now has a specific job in preserving the distinction that a Merge alone would lose.')
    b.p('A tally of visits to D still determines how often each arm is used. It no longer determines how many control marbles take that arm. This is the step in the proof that breaks. The experiment needs no race between requests. We waited for the helper to be home each time.')
    b.sources([('Exchange of serial requests',GIT+'research/shared-toggle/lean/Abelian.lean')])


def rf(b):
    r=observations()['RF']
    b.anchor('rf')
    b.ix('RF-bit','READ','FLIP')
    b.h('Can we ask without buying a ticket?')
    b.p('Suppose there is one ticket left. A customer asks whether the machine can still sell it. A second customer asks the same question. Both should hear yes. On a Shared Bit each Branch visit changes the answer to the next question. Exchanging the names of the two exits fixes the first answer only.')
    b.p('Give the question and the change separate inlets. A marble entering <b>READ</b> must leave at R0 or R1 according to the digit it found. The next customer must find that digit intact. A marble entering <b>FLIP</b> must change the digit and leave at Done in either case. We shall call this component a <b>read-or-flip bit</b>, or <b>RF-bit</b>.')
    b.h('Transition function')
    result=project(r,digit)
    rows=[]
    for inlet in ['READ','FLIP']:
        for d in '01':
            after,out=result[d,inlet]
            rows.append(['C' if inlet=='READ' else '','C' if inlet=='FLIP' else '',d,after,out+': C'])
    b.block(grid(['READ','FLIP'],['d'],rows))
    b.p('A single Shared Bit seems close. To read it, let C tip the rocker and use the new pose to infer the old one. Then send C through Blind to put the rocker back. Try this from each initial pose. In both cases C now emerges at exit 2. Restoring the pose has brought the two answers to the same track.')
    b.h('A digit that survives two changes')
    b.p('Put two Shared Bits side by side and name them X and Y. Look only at their data rockers. If the two lean the same way, call the digit 0. If they lean opposite ways, call it 1. The four drawings show the possible pairs XY. The digit is the parity of the number of 1s in XY.')
    b.ix('Parity encoding','RF-bit')
    b.block(encoding())
    b.p('Tip either rocker alone and agreement becomes disagreement, or the reverse. This gives us FLIP immediately. Tip both and the relation survives. This gives us a way to move the rockers during a READ. We still have to get the answer out.')
    b.p('Suppose we could finish a pair of visits with X at 0. Then Y alone would tell us the answer. In 00 the rockers agree. In 01 they differ. Make the last visit a Branch at Y and the marble will take the very exit we want.')
    b.p('Start with X.S. If X has just become 0, go to Y.S and finish. If X has become 1, we owe Y a change to complete the pair. Use Y.L for that change. Its fixed outlet brings C back to X.S. This time X must become 0, so C goes on to Y.S and reports the answer.')
    b.anchor('component-rf')
    b.ix('RF-bit','Shared Bit')
    b.h('Component · RF-bit')
    b.lesson('rf-bit')
    b.prose('J joins the initial READ track to the return from Y. Exit 2 of each Shared Bit is labelled Lexit. Follow the two Lexit tracks to their different destinations in the drawing or the '+b.ref('rf-sockets','wiring table')+'.',kind='heading')
    b.block(parts())
    b.block(wiring(r))
    b.note('Composition and interface',
        '<b>Composite.</b> X and Y are one-barrel Shared Bits. J is a Merge.<br/>'
        '<b>Inlets</b>  READ or FLIP admits C. <b>Outlets</b>  R0, R1 and Done return C.<br/>'
        '<b>State</b>  Each child retains its own state. At readiness the two data poses XY determine d. Each helper is home and all four phase rockers show 1. J retains nothing. The views show the separate assemblies. Heights and transfers between them remain open.')
    b.h('Two readings of the same digit')
    b.p('Begin at 10. The rockers disagree, so the answer should be 1. At X.S the control marble clears X. For a moment the rockers agree. At Y.S it sets Y and leaves at R1. The pair has moved from 10 to 01. The next customer finds both rockers reversed.')
    evidence={(e['before'],e['inlet']):e for e in r['examples']}
    for xy in ['10','01']:
        if xy=='01':
            b.p('Read again. X now starts at 0. Its first Branch sets it to 1, sending C to the barrel at Y.L. The helper there clears Y. At 10 the pair is complete. The return through J makes the rest of this journey identical to the entire first reading.')
        rec=evidence[xy,'READ']
        poses=[xy]
        for unit,material,old,new in rec['flips']:
            pair=list(poses[-1])
            assert pair['XY'.index(unit)]==str(old)
            pair['XY'.index(unit)]=str(new)
            poses.append(''.join(pair))
        assert poses[-1]==rec['after']
        b.block(seq(poses+['R1'],['Start XY']+rec['steps']+['Exit'],75))
    b.p('An observer who opens the machine halfway through a pair may see the opposite digit. The promise made by READ concerns the value when the operation is complete. We admit the next request only after C has left and the children are ready again.')
    b.h('Compose the child tables')
    rows=[]
    for xy in ['00','01','10','11']:
        read,flip=[evidence[xy,i] for i in ['READ','FLIP']]
        rows.append([xy,digit(xy),'  '.join(read['steps']),read['after'],read['exit'],flip['after']])
    b.block(table(['XY','d','READ visits','New XY','Exit','XY after FLIP'],rows,
                  [.55,.5,2.24,.87,.61,1.18],rh=26,fs=10.4,mono=range(6),highlight=[1,2]))
    b.p('The last column is a separate experiment starting from the first column. Every FLIP uses X.L alone and ends at Done. For example, from 01 it gives 11. The poses now agree. A subsequent READ returns R0 and leaves 00.')
    b.note('Invariant and cost  /  Every sequence of requests',
        'Each completed pair of visits complements both poses, preserving d. The first visit to X that leaves 0 ends the repetition, so READ takes two or four Shared Bit visits and leaves XY equal to 0d. FLIP takes one visit and changes d. Both operations return to a permitted representation with the helpers and phases restored. Applying the same reasoning after each return proves the table for every finite sequence of requests.')
    b.ix('Abelian','RF-bit')
    b.h('Which request came first?')
    b.p('Repeat the cup experiment with the RF-bit starting at 00. Compare a reading on each side of a flip with two readings after the flip. The extra reading at the end of both runs makes even the final pair of poses identical.')
    b.block(cups(['R0','R1','Done'],r['exchange'],'01'))
    b.p('Look only at the cups. If R0 has a mark, a customer saw the old digit. If it has none, both customers saw the new digit. The two runs agree on the number of requests of each kind, on the final value and on the position of every rocker. An Abelian network cannot give these two sets of counts.')
    minimum(b)
    b.ix('Minimality')
    b.note('A different minimum  /  States and ports',
        'Use any number of copies of one deterministic part, connected by wires and passive Merges. All memory is in the copies. Each arrival of one kind of marble gives one departure. Different inlets have disjoint sets of outlets. To make an RF-bit the part needs at least two states, since otherwise it remembers nothing. It needs at least two inlets, by the cup argument. Some inlet must choose between at least two outlets, or every path would be independent of state. The other inlet needs its own outlet. Both the Shared Bit and the RF-bit meet these bounds of two states, two inlets and three outlets. The bound on outlets uses the disjointness assumption.')
    b.p('Whether RF-bits alone can perform the work of the Shared Bits in a program is a separate question. The '+b.ref('reverse','return paths in Chapter 11')+' give a construction in that direction.')
    b.exercise(2,'From XY = 11 follow READ, FLIP, READ. Which steps require a helper to tip a data rocker?',
        'The first READ goes through X.S and Y.S to 00 and reports R0. FLIP uses X.L and leaves 10 at Done. The second READ uses X.S and Y.S to leave 01 at R1. Only the helper in X tips a data rocker, during FLIP.')
    b.exercise(3,'Could a single long list of arms give the last ticket away exactly once? Would this also let us build an RF-bit from such lists?',
        'A list beginning Decremented and continuing with Zero forever serves that particular initial count. It violates the alternating-arm hypothesis. Lists still obey the prefix argument, so a network of them cannot produce the two different cup counts of the RF-bit.')
    b.sources([('RF-bit and read-first DECJZ',EVIDENCE+'rf-bit.mjs'),
               ('Ready states and disconnections',EVIDENCE+'test-rf-bit.mjs'),
               ('Finite wiring search',EVIDENCE+'check-rf-minimum.mjs')])


def minimum(b):
    b.anchor('rf-minimum')
    b.ix('Minimality','Parity encoding')
    b.h('How many Shared Bits are necessary?')
    b.p('Allow only ideal Shared Bits, fixed wires and passive Merges. A wire may return to an earlier inlet. There is one travelling control marble, and no extra memory outside the Shared Bits. Count the Shared Bits and allow as many wires and Merges as we please.')
    b.note('Proof  /  Two are necessary and sufficient',
        'A READ must reach stored state to choose between R0 and R1. A FLIP must reach it to change the next answer. With one Shared Bit, all three public exits must therefore be reached from its three arms. Each arm has just one next destination after passive joins. All three are needed for the exits, leaving none for a return. A READ entering L always gives the same exit. A READ entering S twice gives different exits. Neither works. With no Shared Bit nothing can change. The construction with X and Y attains the bound.')
    b.p('Could a different wiring of two Shared Bits leave the digit on X and use Y merely to remember the way back? There are few enough possibilities to test this without stipulating how either rocker is used.')
    b.note('Finite check  /  The encoding is forced up to exchanging 0 and 1',
        'After contracting passive tracks, each of six arms leads to one of four inlets or three exits. READ and FLIP must start at distinct inlets because their exits differ. There are four choices of starting poses for logical zero. This gives 7<super>6</super> × 4 × 3 × 4 = 5,647,152 labelled choices. During a call, repeating the same poses at the same inlet means a loop. Between calls keep each reachable pair of poses and expected digit. Try both requests there, rejecting a loop or wrong exit. Stop when no new pair is found. Of the 16 surviving choices, every one uses all four poses and represents the digit by agreement or disagreement, possibly with the labels exchanged.')
    b.p('This minimum counts Shared Bits for the three outlets specified here. A different rule, such as asking FLIP to report the old digit on the same two tracks as READ, changes the wiring problem. The result places no lower bound on the number of barrels in a design built directly from loose parts.')



def rf_guard(b):
    r=observations()['Guard']
    b.ix('DECJZ','RF-bit')
    b.p('A customer puts a marble into a machine with two tickets left. The word is 10. The low digit A is 0. Should the marble leave at Zero? If we did that, no customer could ever buy the second ticket.')
    b.p('A reading of 0 at A tells us only that the count is even. Let that very outlet lead to the READ inlet of the high digit B. A second 0 establishes that the machine is empty. A 1 at either position proves that we can sell a ticket. The track on which C arrives tells us which position it was.')
    b.block(table(['Start BA','First answer','Next answer','Digits to flip','End BA'],[
        ['00','A gives 0','B gives 0','Neither','00'],
        ['01','A gives 1','Already decided','A','00'],
        ['10','A gives 0','B gives 1','B, then A','01'],
        ['11','A gives 1','Already decided','A','10']],
        [1,1.3,1.6,1.3,.9],rh=27,mono=[0,4],highlight=[0,2]))
    b.p('When A holds 1, clearing A subtracts one. When only B holds 1, clearing it subtracts two. We must then put one back by setting A. In each successful sale the final operation is the same, a flip of A. We can join the two tracks just before that operation.')
    b.p('Compare this Merge with the one that failed in '+b.ref('empty','Chapter 5')+'. There we needed to know which track C had taken after the tracks joined. Here the two possible histories require precisely the same remaining action and exit.')
    b.anchor('component-guard')
    b.ix('DECJZ','Merge')
    b.h('Component · DECJZ with two RF-bits')
    b.lesson('rf-decjz')
    b.p('Follow A.R0 to B.READ. A.R1 and B.Done meet at M. Follow the common outlet of M to see why the sale must finish with a flip of A.')
    b.block(parts(True))
    b.block(wiring(r,True))
    b.note('Composition and interface',
        '<b>Composite.</b> A and B are RF-bits. M is a Merge. The letters X, Y and J inside each RF-bit refer to the parts in '+b.ref('component-rf','its own drawing')+'.<br/>'
        '<b>Inlet</b>  in admits C. <b>Outlets</b>  Zero and Decremented return C.<br/>'
        '<b>State</b>  The high digit B and the low digit A each record disagreement in their own pair of data poses. The four resident helpers stay in their Shared Bits. Here B in a word names a digit. B on a track denotes an ordinary helper marble.')
    b.h('Transition function')
    result=project(r,word)
    rows=[]
    for ba in ['00','01','10','11']:
        after,out=result[ba,'in']
        rows.append(['C',*ba,*after,out+': C'])
    b.block(grid(['in'],['B','A'],rows))
    b.p('Follow the two cases that begin with A at 0. The words below record BA after each completed operation. On the first journey both readings give 0. On the second, the answer at B turns the marble back through the FLIP inlets.')
    for start in ['00','10']:
        e=next(e for e in r['examples'] if word(e['before'])==start)
        ba=list(start)
        states=[start]
        for visit in e['steps']:
            if visit.endswith('.FLIP'):
                k='BA'.index(visit[0])
                ba[k]='01'[1-int(ba[k])]
            states.append(''.join(ba))
        assert states[-1]==word(e['after'])
        b.block(seq(states+[e['exit']],['Start BA']+e['steps']+['Exit'],75))
    b.p('The second journey passes through 00 on the way to 01. Why does it continue? The marble is already on B.Done. That track leads to M and A.FLIP. The only track leading to Zero starts at B.R0. The position of C tells us which instruction is in progress, even when the digits alone would mislead us.')
    b.ix('Borrow','DECJZ')
    b.note('Construction  /  Any fixed number of digits',
        'Connect each R0 to READ on the next higher digit. The highest R0 leads to Zero. Each R1 leads to FLIP on its own digit. Each Done leads to FLIP on the next lower digit, using a Merge wherever two tracks meet. The lowest Done leads to Decremented. If the first 1 is in position k, counting from 0, clearing it removes 2<super>k</super>. Setting the k lower zeros adds 2<super>k</super> − 1. The net change is a loss of one. With no 1 the route uses only READ.')
    b.exercise(2,'Wire four RF-bits with A lowest and D highest. Start at 1000. Which digits are read, which are flipped, and when does the word equal 0000?',
        'Read A, B, C and D in that order. Flip D, C, B and A in that order. The successive words after the flips are 0000, 0100, 0110 and 0111. The first 0000 occurs on the path from D.Done, so the exit is Decremented.')
    b.h('Subtracting first')
    b.p('The circuit we have just traced uses four Shared Bits, two inside each RF-bit. With an empty machine no digit is flipped, although a READ may move several rockers. If we are willing to begin a subtraction before we know that it is allowed, we can halve the number of Shared Bits.')


@lru_cache(None)
def reverse_cases():
    return json.loads(subprocess.check_output(['node','library/test-shared-from-rf.mjs'],cwd=LAB))


def replace_switch(b):
    from rf_art import reverse_parts
    r=reverse_cases()
    b.anchor('reverse')
    b.ix('RF-bit','Shared Bit','Return marker')
    b.h('Can RF-bits run the same machine?')
    b.p('In Chapter 7 we built an '+b.ref('component-rf','RF-bit')+' out of two Shared Bits. That direction alone says nothing about running this tape with RF-bits. We need to go the other way. Can we replace a single site, leaving every track that enters and leaves it in place?')
    b.p('Let an RF-bit T store the data pose. Both Branch and Blind must flip T. Blind should then finish at exit 2. Branch must read T and report its new pose. But both requests reach the same track, T.Done. We have met the problem of the return path once again.')
    b.p('Set a marker P on the way in through Branch and leave it clear on the way in through Blind. At T.Done read P. A 0 ends the Blind visit. A 1 tells us to clear P and read T. The difficulty has moved to P. Setting and clearing P both use P.FLIP. How can its one Done track lead first to T.FLIP and later to T.READ?')
    b.p('Put a second marker Q beside P. Always flip the two in succession. Read Q just after the pair of flips, and read P just after the data flip. The two markers agree whenever either is read, but each has its own pair of answer tracks.')
    b.block(table(['Point in a Branch visit','PQ','Read here','Continuation'],[
        ['After setting both markers','11','Q gives 1','Flip T'],
        ['After flipping T','11','P gives 1','Flip P and Q'],
        ['After clearing both markers','00','Q gives 0','Read T']],
        [2.05,.53,1.15,1.35],rh=25,mono=[1],highlight=[1]))
    b.p('This is the return mechanism of Ani, Demaine, Hendrickson and Lynch, adapted from their Figure 7. They call it an edge duplicator. A single operation on T can now be used by two paths that need different continuations.')
    b.anchor('component-reverse')
    b.ix('Edge duplicator')
    b.h('Component · Shared Bit made from RF-bits')
    b.lesson('shared-from-rf')
    b.p('Enter at L on the left for Blind or at S on the right for Branch. On the Branch route, find the long return from Q.R1 to J. The second time C reaches Q.READ it takes the short track to T.READ.')
    b.block(reverse_parts())
    b.block(wiring(r,reverse=True))
    b.note('Composition and interface',
        '<b>Composite.</b> T, P and Q are RF-bits. J and K are Merges.<br/>'
        '<b>Inlets</b>  S or L admits one C. <b>Outlets</b>  0, 1 and Lexit return C.<br/>'
        '<b>State</b>  T holds the data. P and Q start and finish at 0. The drawings show how the children could themselves be expanded. The substitution counts ideal RF-bits as units.')
    b.h('Transition function')
    rows=[]
    for e in r['examples']:
        s=e['inlet']=='S'
        rows.append(['C' if s else '','' if s else 'C',e['before'],'00',e['after'],'00',e['exit']+': C'])
    b.block(grid(['S','L'],['T','PQ'],rows))
    b.p('Blind visits T.FLIP and P.READ. Since P is clear, the marble leaves at Lexit. Branch visits P.FLIP, Q.FLIP and Q.READ twice, once on each side of the same two visits that Blind makes. It ends with T.READ. These paths take two and nine RF operations respectively.')
    b.note('Proof  /  Replacing every site',
        'Represent the stored next arm of a tape switch by the complement of the data pose T. With T initially 1, for example, Branch clears it and reports 0, precisely the old next arm. Blind changes the same pose without reporting it. Both operations restore the markers. Replace each switch by a fresh copy, joining the corresponding ports. At every original boundary the data and position correspond again. Each visit takes a positive, bounded number of RF operations and has no internal terminal. Thus finite runs have the same terminal result and infinite runs remain infinite.')
    b.ix('Universality','RF-bit')
    b.p('The direct circuit can therefore use 3(20n + 1) ideal RF-bits per square. A two-state writer would use 123. This is a sufficient count. The same local replacement works wherever the fixed interpreter uses these switches. It adds a fixed amount of wiring per site and leaves the rule for extending the tape intact.')
    b.p('The resemblance to NAND is limited. NAND takes two present truth values. An RF-bit receives one request and retains a value for a later request. What makes it sufficient here is the explicit replacement of every switch, together with fixed routing and an extensible supply of tape squares. Detecting the order of two requests alone would prove much less.')
    b.exercise(2,'P and Q always agree when read. Could their READ tracks simply be joined before one shared marker?',
        'At 11 the answer 1 from Q must lead to T.FLIP. The same answer from P must lead to K to clear the markers. A common read with just one track for 1 loses the distinction. This rules out the proposed join. It does not establish a minimum of three RF-bits.')
    base=evidence_at('78f7f74c12076ec69963908015b693dc1f1e192d')
    b.sources([('Edge duplicator, §2.2 and Fig. 7','https://erikdemaine.org/papers/GadgetsIO_WALCOM2022/paper.pdf#page=10'),
               ('Switch replacement',base+'shared-from-rf.mjs'),('Replacement tests',base+'test-shared-from-rf.mjs')])


def rf_sockets(b):
    b.anchor('rf-sockets')
    b.ix('Fixed wiring')
    b.h('Connections at the RF-bit boundary')
    b.p('RF, Guard and Shared name the three enclosing components. Follow a row into a child, then use its transition table to select the next row.')
    units=[('RF-bit',observations()['RF']),('DECJZ',observations()['Guard']),
           ('Shared Bit',reverse_cases())]
    def paint(x,y):
        def group(u,v,title,record):
            w=(A-18)/2
            rect(u,v,w,24,pine)
            text(u+7,v+16,title,10.3,'Bold',white)
            v+=24
            rect(u,v,w,22,mist)
            for offset,name in [(7,'From socket'),(w/2+6,'To socket')]:
                text(u+offset,v+15,name,10,'Bold',pine)
            v+=22
            for start,end in record['wires']:
                text(u+7,v+15,start,10.1,'Code',ink,limit=w/2-11)
                text(u+w/2+6,v+15,end,10.1,'Code',ink,limit=w/2-11)
                rule(u,v+21,u+w,v+21,line,.75)
                v+=21
        group(x,y,*units[0])
        group(x,y+250,*units[1])
        group(x+(A+18)/2,y,*units[2])
        u=x+(A+18)/2
        text(u,y+348,'Return to the drawings',11.2,'Bold',pine)
        for i,(key,label) in enumerate([('component-rf','Two Shared Bits make one RF-bit'),
                ('component-guard','Two RF-bits perform DECJZ'),('component-reverse','Three RF-bits make a Shared Bit')]):
            para(b.ref(key,label),(A-20)/2,10.4,14,'Text')[1](u,y+359+28*i)
    b.block((464,paint))
    b.note('Connections under test',
        'A cut removes one outgoing connection. For each connection observed in the test runs, including the ones inside the children, the interpreter repeats a run that used it. The run must stop at the disconnection. The totals are '+str(units[0][1]['cuts'])+' cuts for the RF-bit, '+str(units[1][1]['cuts'])+' for DECJZ and '+str(units[2][1]['cuts'])+' for the reverse construction.')
