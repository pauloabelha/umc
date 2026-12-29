"""Program appendix. Render the same executions checked by programs.mjs."""
from flow import *
from flow import text as t

COURSE_SRC = GIT + 'research/vtech/papers/umc-course/'
ENGINE = COURSE_SRC + 'engine/'
ISA = ENGINE + 'vertical-slices/engines/marbly.mjs'
AUDIT = SOURCE + 'audit/'
GENERATOR = COURSE_SRC + 'editions/' + HERE.name + '/programs.mjs'


def listing(run, label):
    """Show every emitted instruction. Emphasise those entered in this run."""
    source = run['source'].splitlines()
    code = run['assembly'].splitlines()
    used = {f"I{s['pc']}" for s in run['steps']}
    spacing = 13 if len(code)>9 else 15
    h = 45+spacing*max(len(source),len(code))

    def paint(x,y):
        rect(x,y,A,h,sand)
        for i,(name,lines) in enumerate([(label+'   /   MarbleC source',source),('Marbly   /   compiler output',code)]):
            u = x+i*A/2
            t(u+14,y+21,name,11,'Bold',pine)
            for k,s in enumerate(lines):
                active = not i or s.partition(':')[0] in used
                t(u+14,y+42+k*spacing,s,10.8,'Code' if i and active else 'Mono',
                  ink if active else gray,limit=A/2-28)
        rule(x+A/2,y+12,x+A/2,y+h-12)
    return h,paint


def checkpoints(run, label):
    steps = run['steps']
    rows = []
    for s in steps:
        values = []
        for name,meta in run['variables'].items():
            value = (s['data'] >> meta['offset']) & ((1<<meta['width'])-1)
            values.append(f'{name}={value}')
        destination = 'HALT' if s['halt'] else f"I{s['next']}"
        rows.append([f"I{s['pc']}",destination,'   '.join(values),f"{s['visits']:,}"])
    assert sum(s['visits'] for s in steps)==run['visits']
    assert steps[-1]['halt'] and steps[-1]['data']==run['final']
    return table(['Entered','Next',label+'   /   Data after this instruction','UMC visits'],rows,
                 [.85,.85,2.8,1.1],rh=20 if len(rows)>6 else 24,
                 fs=10.6,mono=[0,1,2,3],highlight=[len(rows)-1])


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


def gate_table(key, run):
    """The highlighted row must agree with the actual execution."""
    rows = []
    for a in range(2):
        for b in range(1 if key == 'not' else 2):
            answer = int({'not': not a, 'and': a and b, 'or': a or b,
                          'nand': not (a and b)}[key])
            rows.append([a, b if key != 'not' else 'unused', 'Flip y' if answer else 'Leave y', answer])
    assert len(rows) == run['cases']
    selected = run['input'][0] * (len(rows) // 2) + sum(run['input'][1:])
    assert rows[selected][-1] == run['final'] >> run['variables']['y']['offset']
    return table(['a', 'b', 'Action', 'Final y'], rows, [.8, .8, 1.5, 1],
                 mono=[0, 3], highlight=[selected], rh=28)


def sample(b, key, run):
    """Show all checkpoints, including the intermediate steps of both loops."""
    label = key.capitalize() if key in ('bit', 'adder', 'jump', 'loop') else key.upper()
    b.block(listing(run, label))
    b.lesson(key)
    b.block(checkpoints(run, label))
    b.lesson(key)
    # Keep the old subtotal while exposing all the steps it used to stand for.
    if key in ('loop', 'adder'):
        steps = run['steps']
        assert steps[2]['next'] == 0 and [s['pc'] for s in steps[-2:]] == [3, 4]
        middle = steps[3:-2]
        cost = sum(s['visits'] for s in middle)
        b.p(f"Check the {label.lower()} count. The first trip takes three instructions. Set those aside, "
            f"and set aside the final test and HALT. The {len(middle)} instructions "
            f"in between account for {cost:,} visits.")
    v = run['dataVisit']
    if v:
        assert v['entrance'] == 'S' and v['old'] == v['out'] and v['bit'] == 1 - v['old']
        event = (f"Visit {v['visit']} enters S at site {v['site']} for data bit {v['dataIndex']}. "
                 f"The switch changes q from {v['old']} to {v['bit']}. "
                 f"Arm {v['out']} leads to cursor {v['next']}.")
    else:
        assert key == 'jump'
        event = ('No Branch visit reads a program data bit. The marble still crosses '
                 'switches to execute the jump and reach HALT.')
    counts = (f"{run['sites']:,} switches use {run['sites']*7:,} active devices. "
              f"Giving C priority leaves {run['contacts']:,} contacts complete "
              f"and {run['debt']:,} still pending.")
    b.block(readout([(f"{run['visits']:,} UMC visits", event), (label + '  /  VTech semantics', counts)], 55))
    b.lesson(key)
    module = 'jump-source' if key == 'jump' else key
    links = [(label + ' source', COURSE_SRC + 'lessons/' + module + '.mjs'),
             ('Trace checks', AUDIT + 'README.md')]
    if key == 'jump':
        links.append(('Forward jumps', ENGINE + 'marblec-forward.mjs'))
    b.sources(links)


def first_visits(b, run):
    events = run['first']
    assert len(events) == 8
    assert [e['site'] for e in events] == [25, 24, 26, 27, 24, 25, 27, 26]
    assert events[0]['next'] == 48 and events[4]['entrance'] == 'L'
    for first in events[:4]:
        second, = (e for e in events[4:] if e['site'] == first['site'])
        assert second['old'] == first['bit'] and second['bit'] == first['old']
    for left, right in zip(events, events[1:]):
        assert left['next'] == 2 * right['site'] + int(right['entrance'] == 'L')
    rows = [(i, e['site'], e['entrance'], e['old'], e['bit'], e['out'], e['next'])
            for i, e in enumerate(events, 1)]
    b.h('What happens before x changes?')
    b.lesson('bit')
    b.p('Read down the site column. The first eight visits go to just four different switches. '
        'Sites 24 to 27 read one bit of the operation code for I0. Each switch flips twice. '
        'You can check that each finishes with the very same q it had at the start.')
    b.block(table(['Visit', 'Site', 'Inlet', 'Old q', 'New q', 'Arm', 'Next cursor'], rows,
                  [.82, .8, .85, .92, 1, .87, 1.55], rh=25, mono=range(7), highlight=[0, 1]))
    b.p('A cursor locates a switch entrance. It differs from a data address such as 0 for x and an instruction label such as I0. Divide 48 by two. The quotient gives '
        'site 24 and the remainder, zero, selects S. On visit 5 we come back to site 24 '
        'through L. The value we left there on visit 2 is waiting for us.')
    address = events[-1]['next']
    site, port = divmod(address, 2)
    assert (site, port) == (114, 1)
    b.p(f'<b>Predict visit 9.</b> The last cursor is {address} = 2 × {site} + {port}. '
        f'The remainder 1 takes us to the Blind inlet L at site {site}. '
        'We can predict the outlet, arm 2, without knowing the old bit. '
        'To predict the new bit we still need the old one.')
    v = run['dataVisit']
    dest, inlet = divmod(v['next'], 2)
    assert (v['visit'], dest, inlet, v['old']) == (50, 61, 1, 0)
    b.p(f"The first Branch on a data bit comes at visit {v['visit']}. The rocker tips "
        f"from 1 to 0, so q changes from 0 to 1. Cursor {v['next']} takes us to site "
        f"{dest} through L. After {run['steps'][0]['visits']} visits the machine can finally "
        f"enter I1. Executing HALT brings the total to {run['visits']}.")
    b.sources([('Local rule', AUDIT + 'Boards.lean'), ('Trace generator', GENERATOR)])


def jump(b):
    b.p('Look for flip(x) on both sides of the listing. The author wrote the line. '
        'Could the marble get there?')
    b.block(seq(['x = 1', 'goto', 'done', 'x = 1'], ['Start', 'Jump', 'Label', 'Halt'], 86))
    b.block(table(['Source line', 'Reached?', 'Why?'], [
        ('goto done;', 'Yes', 'First action after setting up x'),
        ('flip(x);', 'No', 'The jump skips this action'),
        ('done:', 'Yes', 'Names the target of the jump'),
        ('halt();', 'Yes', 'Ends this run')], [1, 1, 2.25], mono=[0], highlight=[1], rh=27))
    b.p('This version of MarbleC accepts jumps to later labels at the outermost level. '
        'The compiler follows reachable paths. It drops the unreachable flip and gives '
        'the destination named done the label I1. The jump itself survives.')
    b.p('Seeing x = 1 at the end would also fit a story in which two flips cancelled. '
        'Check the operands. Neither surviving instruction addresses x. Try starting at 0. '
        'The route stays the same and x stays at 0.')


def increment(b):
    b.p('Watch the number shrink while the machine adds one. To make room for a four, '
        'the marble first clears a one and a two.')
    b.block(seq(['0011', '0010', '0000', '0100'],
                ['Start', 'Flip bit 0', 'Flip bit 1', 'Flip bit 2'], 89))
    b.block(table(['Start', 'Addresses flipped', 'Final', 'Value'], [
        ('0000', '0', '0001', 1), ('0011', '0, 1, 2', '0100', 4),
        ('0111', '0, 1, 2, 3', '1000', 8), ('1111', '0, 1, 2, 3', '0000', 0)],
        [1, 1.8, 1, 1], mono=[0, 1, 2, 3], highlight=[3]))
    b.p('Each TGL sends the carry onward if it saw an old 1. In the run from 3, '
        'I3 finds an old 0, flips it and stops the carry. If we reach I4, both exits '
        'go to I1. There is no fifth place for a carry, so 15 plus one wraps to 0.')


def decrement(b):
    b.p('Which destination of TGL has to change to make the borrow travel through zeros? '
        'Start at zero and follow the first destination on each line. Each old 0 turns '
        'into a 1. The four-bit word wraps to 15.')
    b.block(seq(['0000', '0001', '0011', '0111', '1111'],
                ['Try zero', 'After I0', 'After I1', 'After I2', 'After I3'], 74))
    b.p('Now start at 3, as in the listing. The lowest bit is already 1. '
        'I0 clears it and sends us straight to I4 with 2 left. '
        'Where could we put a test to prevent the wrap we just saw?')


def guarded(b):
    b.p('Ask for a ticket from an empty machine. At what point does each design '
        'discover that the answer must be no?')
    b.block(readout([
        ('Direct board', 'Try DEC. On underflow the two-bit count has become 11. Flip both digits back before leaving by Zero.'),
        ('Program', 'Inspect the four bits of n. If they are all zero, flip the flag z. Otherwise subtract one from n.')], 60))
    b.block(table(['Initial n', 'Tested addresses', 'Final n', 'Final z'], [
        (0, '0, 1, 2, 3', 0, 1), (1, '0', 0, 0), (2, '0, 1', 1, 0), (8, '0, 1, 2, 3', 7, 0)],
        [1, 1.75, 1, 1], highlight=[0, 1], mono=[0, 1, 2, 3]))
    b.p('Each row begins with z = 0. The first two finish with n = 0. '
        'A single 1 sends us to I6 to subtract. Four zeros lead to I4, which flips '
        'z at address 4. Both paths eventually lead to HALT. The direct board '
        'reports the difference by its exit.')
    b.p('Try two empty requests without clearing z. The first flips it to 1 and the '
        'second flips it back to 0. Neither runs the subtraction. To detect an empty '
        'request on a reused machine, watch for a <b>change</b> in z.')


def traces(b, data):
    b.chapter('traces', 'Program traces')
    b.p('Pick a line in the right half of a listing. Can you find it in the table below? '
        'The bold Marbly instructions ran on the input at left. A line may occur several '
        'times in the table. Each row gives the data after that instruction and counts '
        'the ideal UMC switch visits it took.')
    b.p('A switch stores q, the complement of the rocker’s pose. Both inlets flip q. '
        'Branch (S) takes the arm numbered by the old q. Blind (L) always takes arm 2. '
        'At the device level each switch has seven active devices. We count their '
        'actions as contacts. In these runs C has priority and inactive helpers wait. Some helpers may still be on their way home at HALT. '
        'Neither count measures elapsed time.')
    b.sources([('Instruction rules', ISA), ('Room wiring', ENGINE + 'room-topology.mjs'),
               ('Trace generator', GENERATOR)])

    titles = {
        'bit': 'Bit  /  A flip with a witness',
        'loop': 'Loop  /  One last test',
        'not': 'NOT  /  Where the answer goes',
        'and': 'AND  /  A test that changes no data',
        'or': 'OR  /  The question we skipped',
        'nand': 'NAND  /  Same tests, different destinations',
        'if': 'IF  /  Where the paths meet',
        'adder': 'Addition  /  From two pockets to two words',
        'jump': 'Jump  /  Where did the flip go?',
        'inc': 'INC  /  Three flips to add one',
        'dec': 'DEC  /  How far does a borrow travel?',
        'decjz': 'DECJZ  /  Four questions before zero',
    }
    assert set(data) == set(titles)
    for key, title in titles.items():
        run = data[key]
        b.anchor('trace-' + key)
        b.ix(title.split('  /  ')[0])
        b.h(title)
        b.lesson(key)
        if key == 'bit':
            b.p('Address 0 holds x. Address 1 holds a bit called frame, initially 1. '
                'I0 flips x and goes to I1 either way. Keep an eye on frame. '
                'Any change there would expose a write outside x.')
        elif key == 'loop':
            b.p('I0 through I3 ask whether any bit of laps is 1. Each yes leads to I5, '
                'which flips x at address 4. I6 starts the subtraction. Look for the last '
                'trip back to I0. This time the machine must ask all four questions.')
        elif key == 'not':
            b.p('Begin with y = 0. I0 tests a at address 0. If a is 0, I1 flips y '
                'at address 2. Otherwise y stays put. We leave b at address 1 unused '
                'so that all four gates can share the same arrangement of bits.')
            b.block(decisions(run))
            b.block(gate_table(key, run))
            b.p('Follow the orange path for a = 0. Now enter again without clearing y. '
                'The very same path gives the opposite answer. A second flip undoes '
                'the first. A fresh answer requires a fresh zero or a way to overwrite y.')
        elif key == 'and':
            b.p('The input is a = 1, b = 0. At I0 the first bit sends us to I2. '
                'The second sends us to I1. No data bit has changed at HALT. '
                'Try a = 0 instead. I0 leads straight to I1, even if b = 1.')
        elif key == 'or':
            b.p('Keep a = 1 and b = 0. I0 sends us straight to I3 to flip y, then '
                'to I2. Even with both inputs at 1, the machine flips y just once.')
            b.p(f"Which run costs more? OR skips a test, yet uses {run['visits']:,} "
                f"UMC visits against {data['and']['visits']:,} for AND. "
                'Compare what the two programs do in the middle row.')
        elif key == 'nand':
            b.p('Take the decision tree for AND and exchange the two possible actions '
                'at its leaves. Every path that left y alone now flips it. Every path '
                'that flipped y now leaves it alone. Again we begin with y = 0.')
            b.block(decisions(run))
            b.block(gate_table(key, run))
            b.p('On the orange path a = 1 takes us to I3. Then b = 0 takes us to I1, '
                'which flips y. The compiler needs no extra NOT instruction. '
                'Tie the two inputs together. The first and last rows give NOT. '
                'Apply that trick to the answer of a NAND and you recover AND.')
        elif key == 'if':
            b.p('From I0 we can ring the left bell at I1 or the right bell at I3. '
                'Trace the route with a = 1. Both paths end at I2, but by then the '
                'chosen bit has flipped. A second trip with the same input flips it back.')
        elif key == 'adder':
            b.p('Bits 4 to 7 hold b. I5 begins a borrow from b and I9 starts a carry '
                'into a. At the first return to I0, the first transfer is complete. '
                'Follow the next transfer. Which intermediate row would give the '
                'most surprising total if you stopped too soon?')
        elif key == 'jump':
            jump(b)
        elif key == 'inc':
            increment(b)
        elif key == 'dec':
            decrement(b)
        elif key == 'decjz':
            guarded(b)
        sample(b, key, run)
        if key == 'bit':
            first_visits(b, run)
        elif key == 'loop':
            b.p('Start again at I0 without reloading the data. All four tests now see 0. '
                'The machine leaves laps at 0 and x at 1.')
