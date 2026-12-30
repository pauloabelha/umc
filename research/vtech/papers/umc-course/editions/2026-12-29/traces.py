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
        b.p(f"The first iteration takes three instructions. The last two instructions are "
            f"the test at I3 and HALT at I4. The {len(middle)} instructions between these "
            f"two groups account for {cost:,} switch visits.")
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
    b.p('The first eight visits read one bit of the operation code for I0. '
        'Each of the four switches at sites 24 through 27 changes twice. '
        'For example, site 25 changes from 1 to 0 on visit 1 and from 0 to 1 on visit 6. '
        'The same comparison at each site verifies that the read restores all four bits.')
    b.block(table(['Visit', 'Site', 'Inlet', 'Old q', 'New q', 'Arm', 'Next cursor'], rows,
                  [.82, .8, .85, .92, 1, .87, 1.55], rh=25, mono=range(7), highlight=[0, 1]))
    b.p('A cursor identifies a switch entrance. A data address such as 0 identifies a bit, '
        'and an instruction label such as I0 identifies an operation. Divide cursor 48 by two. '
        'The quotient 24 gives the site and the remainder 0 selects S. '
        'Cursor 49 returns to site 24 through L on visit 5, where q is still 0 from visit 2.')
    address = events[-1]['next']
    site, port = divmod(address, 2)
    assert (site, port) == (114, 1)
    b.p(f'The cursor after visit 8 is {address} = 2 × {site} + {port}. '
        f'The remainder 1 selects the Blind inlet L at site {site} for visit 9. '
        'This determines the outlet, arm 2, for either initial value of q. '
        'The new value is 1 − q, so predicting it requires the former value.')
    v = run['dataVisit']
    dest, inlet = divmod(v['next'], 2)
    assert (v['visit'], dest, inlet, v['old']) == (50, 61, 1, 0)
    b.p(f"The first Branch visit to a data switch occurs at visit {v['visit']}. The rocker tips "
        f"from 1 to 0, so q changes from 0 to 1. Cursor {v['next']} selects L at site "
        f"{dest}. The processor enters I1 after {run['steps'][0]['visits']} visits. "
        f"Executing HALT brings the total to {run['visits']}.")
    b.sources([('Local rule', AUDIT + 'Boards.lean'), ('Trace generator', GENERATOR)])


def jump(b):
    b.p('The source contains flip(x), but the preceding jump always transfers control '
        'to the label after it. No execution can reach the flip.')
    b.block(seq(['x = 1', 'goto', 'done', 'x = 1'], ['Start', 'Jump', 'Label', 'Halt'], 86))
    b.block(table(['Source line', 'Reached?', 'Why?'], [
        ('goto done;', 'Yes', 'First action after setting up x'),
        ('flip(x);', 'No', 'The jump skips this action'),
        ('done:', 'Yes', 'Names the target of the jump'),
        ('halt();', 'Yes', 'Ends this run')], [1, 1, 2.25], mono=[0], highlight=[1], rh=27))
    b.p('This version of MarbleC accepts jumps to later labels at the outermost level. '
        'The compiler follows the reachable paths. It omits the unreachable flip, '
        'assigns I1 to the instruction at done and emits the jump to I1.')
    b.p('Observing x = 1 at the end cannot distinguish zero flips from two. '
        'The listing resolves the ambiguity. Neither instruction addresses x, '
        'so the same route preserves x for either initial value.')


def increment(b):
    b.p('To increment 0011, the program clears the bits of weight 1 and 2 before setting '
        'the bit of weight 4. The net change is −1 − 2 + 4 = 1.')
    b.block(seq(['0011', '0010', '0000', '0100'],
                ['Start', 'Flip bit 0', 'Flip bit 1', 'Flip bit 2'], 89))
    b.block(table(['Start', 'Addresses flipped', 'Final', 'Value'], [
        ('0000', '0', '0001', 1), ('0011', '0, 1, 2', '0100', 4),
        ('0111', '0, 1, 2, 3', '1000', 8), ('1111', '0, 1, 2, 3', '0000', 0)],
        [1, 1.8, 1, 1], mono=[0, 1, 2, 3], highlight=[3]))
    b.p('An old 1 propagates the carry. Starting at 3, I3 encounters the first 0, '
        'sets it and ends the carry. At I4 both arms lead to I1. For 1111 the carry '
        'therefore leaves the four-bit word at 0000.')


def decrement(b):
    b.p('For a decrement, an old 0 propagates the borrow. The first destination of '
        'each TGL leads to the next digit until I3. Starting from 0000, all four '
        'digits change to 1. The result is 15.')
    b.block(seq(['0000', '0001', '0011', '0111', '1111'],
                ['Start', 'After I0', 'After I1', 'After I2', 'After I3'], 74))
    b.p('In the listing n starts at 3. Its lowest bit is 1, so I0 clears it and '
        'branches directly to I4. The result is 2. A separate test before the first '
        'toggle can exclude the wraparound at zero.')


def guarded(b):
    b.p('A request at zero must preserve the count. The direct board detects '
        'underflow after attempting DEC. The program tests for zero first.')
    b.block(readout([
        ('Direct board', 'Try DEC. On underflow the two-bit count has become 11. Flip both digits back before leaving by Zero.'),
        ('Program', 'Inspect the four bits of n. If they are all zero, flip the flag z. Otherwise subtract one from n.')], 60))
    b.block(table(['Initial n', 'Tested addresses', 'Final n', 'Final z'], [
        (0, '0, 1, 2, 3', 0, 1), (1, '0', 0, 0), (2, '0, 1', 1, 0), (8, '0, 1, 2, 3', 7, 0)],
        [1, 1.75, 1, 1], highlight=[0, 1], mono=[0, 1, 2, 3]))
    b.p('Every row starts at z = 0. A single 1 among the digits of n selects I6, '
        'the start of the decrement. Four zeros select I4, which flips z at address 4. '
        'For n = 0 and n = 1 the final count is the same. The flag distinguishes '
        'the outcomes, as the two exits do on the direct board.')
    b.p('On two consecutive requests at zero, z changes from 0 to 1 and back to 0. '
        'Neither request decrements n. On a reused machine the test for Zero is a '
        '<b>change</b> in z between entry and exit.')


def traces(b, data):
    b.chapter('traces', 'Program traces')
    b.p('Each listing gives the MarbleC source on the left and the compiled Marbly '
        'instructions on the right. Bold type identifies the instructions executed '
        'for this input. Each row of the trace gives the data after one instruction '
        'and the number of ideal UMC switch visits it required.')
    b.p('A switch stores q, the complement of the rocker’s position. Both inlets flip q. '
        'Branch (S) takes the arm numbered by the old q. Blind (L) always takes arm 2. '
        'In the one-barrel model each switch has seven active devices. One action by a device '
        'counts as one contact. These traces give priority to C and hold idle helpers. '
        'Some helpers may still be returning at HALT. Neither count measures elapsed time.')
    b.sources([('Instruction rules', ISA), ('Shared Bit wiring', ENGINE + 'room-topology.mjs'),
               ('Trace generator', GENERATOR)])

    titles = {
        'bit': 'Bit  /  Changing one address',
        'loop': 'Loop  /  Testing the final zero',
        'not': 'NOT  /  Initialising the output',
        'and': 'AND  /  A test that changes no data',
        'or': 'OR  /  A test omitted',
        'nand': 'NAND  /  Same tests, different destinations',
        'if': 'IF  /  Where the paths meet',
        'adder': 'Addition  /  Between two transfers',
        'jump': 'Jump  /  Unreachable code',
        'inc': 'INC  /  Three flips to add one',
        'dec': 'DEC  /  How far does a borrow travel?',
        'decjz': 'DECJZ  /  Four tests for zero',
    }
    assert set(data) == set(titles)
    for key, title in titles.items():
        run = data[key]
        b.anchor('trace-' + key)
        b.ix(title.split('  /  ')[0])
        b.h(title)
        b.lesson(key)
        if key == 'bit':
            b.p('Address 0 holds x. Address 1 holds frame, initially 1. '
                'I0 flips x and transfers control to I1 for either starting value. '
                'Both rows should therefore show frame = 1.')
        elif key == 'loop':
            b.p('Instructions I0 through I3 test successive bits of laps. Any 1 selects '
                'I5, which flips x at address 4. I6 begins the subtraction. At the final '
                'return to I0 all four tests are required to establish that laps = 0.')
        elif key == 'not':
            b.p('Start at y = 0. I0 tests a at address 0. If a = 0, I1 flips y at '
                'address 2. If a = 1, y remains 0. Address 1 is reserved for b, so '
                'the four gates use the same arrangement of bits.')
            b.block(decisions(run))
            b.block(gate_table(key, run))
            b.p('For a = 0 the orange path flips y to 1. Re-entering with the same data '
                'flips y back to 0. To compute NOT on each run the circuit must initialise y '
                'to zero or overwrite it with the required result.')
        elif key == 'and':
            b.p('With a = 1 and b = 0, I0 branches to I2 and I2 branches to I1. '
                'Both tests preserve the data. If a = 0, I0 leads directly to I1 '
                'regardless of b, so only one test is executed.')
        elif key == 'or':
            b.p('With a = 1 and b = 0, I0 branches to I3 to flip y, then I3 leads to I2. '
                'As b is never tested on this path, setting b to 1 would give the same result.')
            b.p(f"OR uses {run['visits']:,} visits and AND uses {data['and']['visits']:,}. "
                'The difference is in the second instruction. The toggle costs 154 visits '
                'and the test it replaces costs 136.')
        elif key == 'nand':
            b.p('NAND uses the same tests as AND. Exchanging the two actions at the '
                'leaves of the decision tree complements each output, '
                'provided y starts at 0.')
            b.block(decisions(run))
            b.block(gate_table(key, run))
            b.p('On the orange path a = 1 selects I3. Then b = 0 selects I1, which '
                'flips y. No separate NOT is required. If both inputs are tied to a '
                'single bit, only the first and last rows can occur. The resulting '
                'function is NOT. Applying it to the output of another NAND gives AND.')
        elif key == 'if':
            b.p('At I0, a = 0 selects I1 to flip left and a = 1 selects I3 to flip right. '
                'The paths join at I2 after the selected bit has changed. A second run '
                'with the same input reverses the change.')
        elif key == 'adder':
            b.p('Addresses 4 to 7 hold b. The second transfer starts at a = 3, b = 2. '
                'I5 and I6 change b from 2 through 3 to 1. I9, I10 and I11 change a '
                'from 3 through 2 and 0 to 4. At the next entry to I0 the sum is '
                '5 again. Within that transfer it ranged from 1 to 6.')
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
            b.p('Re-entering at I0 with the final data produces four zero tests followed '
                'by HALT. The variables retain their values, laps = 0 and x = 1.')
