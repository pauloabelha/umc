"""Shared arithmetic, universality and the evidence behind the worked traces."""
from functools import lru_cache
import subprocess
from layout import *

PRIMITIVES = GIT + 'research/vtech/papers/umc-course/primitives/'
UNIVERSAL = GIT + 'research/shared-toggle/universality/'
AUDIT = SOURCE + 'audit/'
PROOF = AUDIT + 'Boards.lean'
MINSKY = 'https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf'


@lru_cache
def wiring(module):
    """Read the same tables that supply the simulator, including its public entries."""
    source = f"import * as board from './{module}.mjs'; console.log(JSON.stringify(board))"
    board = json.loads(subprocess.check_output(
        ['node', '--input-type=module', '-e', source], cwd=COURSE / 'primitives'))
    exits = {i: name.capitalize() for name, i in board['exits'].items()}
    exits.update({board['exits']['inc']: 'Incremented', board['exits']['dec']: 'Decremented'})

    def dest(cursor):
        if cursor < 0:
            return exits[cursor]
        return board['names'][cursor // 2] + ('.S' if cursor % 2 == 0 else '.L')

    rows = [(name, *map(dest, board['wiring'][3*i:3*i+3]))
            for i, name in enumerate(board['names'])]
    entries = ', '.join(key.upper() + ' at ' + dest(cursor)
                        for key, cursor in board['entries'].items())
    return entries, rows, table(['Switch', 'S gives 0', 'S gives 1', 'L gives 2'], rows,
                          [.78, 1.28, 1.28, .85], rh=29, mono=[0, 1, 2, 3],
                          highlight=range(1, len(rows), 2))


def paired_wiring():
    """Contract V.L → U.S and U.L → V.S for each pair on page 57."""
    _, rows, _ = wiring('fixed-wiring-six')
    ports = {}
    for name, _, _, blind in rows:
        pair, member = name.split('.')
        assert blind == pair + ('.U.S' if member == 'V' else '.V.S')
        ports[name+'.L'] = pair + ('.P' if member == 'V' else '.Q')
    result = []
    for u, v in zip(rows[::2], rows[1::2]):
        outputs = [ports.get(d, d) for d in (*u[1:3], *v[1:3])]
        result.append([u[0][0], *outputs])
    return result


def pairs(x, y):
    """Two translations of the same bit, starting from equal physical poses."""
    rect(x, y, A, 148, sand)
    for i, (name, first, last, result) in enumerate([
        ('P', 'V.L', 'U.S', 'Finish INC'),
        ('Q', 'U.L', 'V.S', 'Borrow from B')
    ]):
        v = y + 43 + i * 74
        text(x+15, v, name, 16, 'Code', rust)
        for j, (u, label, pose) in enumerate([
            (83, 'Start', '00'), (185, first, '01' if not i else '10'), (287, last, '11')
        ]):
            text(x+u, v-12, label, 10.2, 'Bold', gray, 'mid')
            text(x+u, v+11, pose, 16, 'Code', ink, 'mid')
            arrow(x+u+28, v+4, x+u+68, v+4, teal)
        text(x+368, v-12, last[0]+' reports 1', 10.2, 'Bold', pine)
        text(x+368, v+10, result, 13.5, 'Bold')
    rule(x+12, y+74, x+A-12, y+74)


def counter():
    page(47, 'Shared counter   /   Two entrances', 'Can we put a ticket back?',
         'Give the machine two buttons. One adds a ticket. The other takes one if it can. Start at 10 and watch the low bit A.',
         table(['Request', 'Before', 'After A', 'What has to happen next?'], [
             ('INC', '10', '11', 'Stop. We have three.'),
             ('DECJZ', '10', '11', 'Visit B. We need one.')], [1.1, .84, .84, 2.7], rh=27, mono=[1, 2]),
         section('Give each request its own last switch',
                 'A’s right arm has a single destination. Replace A with two Shared Bits, U and V. Keep their poses equal between calls. Flip the first through Blind (L), then the other through Branch (S). We can choose which switch gets the last word.'),
         (148, pairs),
         para('Read the two digits above as UV, two copies of A. In both rows A becomes 1. Only U reports the result on path P. Only V reports it on path Q. Now we can wire U for carry and V for borrow.'),
         task=('Change the starting pose', 'Trace both rows from UV = 11. Which path must carry to the high bit? Which stops here?', 55),
         more=[('Shared Bit', 20), ('Four switches', 58)])
    page(48, 'Shared counter   /   Repair', 'Who asked for the increment?',
         'We have a pair for A and a pair for B. When subtraction wraps to 11, we can reuse INC to get back to 00. Follow two requests.',
         table(['Request', 'Through INC', 'Exit we owe'], [
             ('Add to 11', '11 → 10 → 00', 'Overflow'),
             ('Repair after DECJZ at 00', '11 → 10 → 00', 'Zero')], [1.65, 1.17, 1], rh=30, mono=[1]),
         section('Save one fact before the paths join',
                 'Give a third pair, R, the job of remembering a repair. Start R at 0. A borrow past B enters R through P. This sets R to 1 before the marble reaches INC. A normal addition goes straight to INC, leaving R at 0.'),
         para('Connect the overflow arm of INC to R.Q. A visit to Q flips R just as a visit to P does. Read the shaded rows together, then the two white rows.'),
         table(['Journey', 'Entry', 'R before', 'R after', 'Destination'], [
             ('Repair', 'R.P', 0, 1, 'Add one via A.P'),
             ('Repair', 'R.Q', 1, 0, 'Zero'),
             ('Addition', 'R.Q', 0, 1, 'Clear R via R.P'),
             ('Addition', 'R.P', 1, 0, 'Overflow')],
             [1, .75, .92, .8, 1.71], rh=27, mono=[1, 2, 3], highlight=[0, 1]),
         task=('Cut one wire', 'Let R.Q report Overflow immediately when it flips to 1. The first exit looks right. Which fact about R will now be false on the next call?', 49),
         more=[('The first merge', 12), ('Switch table', 57)])
    page(49, 'Shared counter   /   Fixed wiring', 'One board, two instructions',
         'For INC enter A.P. For DECJZ enter A.Q. Follow the column for the entrance you used and the new common pose of the pair.',
         table(['Pair', 'P gives 0', 'P gives 1', 'Q gives 0', 'Q gives 1'], paired_wiring(),
             [.54, 1, 1.24, 1.32, 1], rh=27, mono=[0], highlight=[2]),
         para('<b>DECJZ at zero.</b> Read each group as BA followed by R. At the borrow, mark the repair. At the overflow, clear the mark and take Zero.'),
         seq(['00 0', '01 0', '11 0', '11 1', '10 1', '00 1', '00 0'],
             ['Start', 'A.Q', 'B.Q', 'R.P', 'A.P', 'B.P', 'R.Q'], 76, accent=3),
         para('<b>INC at three.</b> This time the marble reaches R.Q with R clear. It must make one extra visit to R.P before it can leave by Overflow.'),
         seq(['11 0', '10 0', '00 0', '00 1', '00 0'],
             ['Start', 'A.P', 'B.P', 'R.Q', 'R.P'], 76, accent=3),
         para('Ordinary successes skip R. Every exit leaves all pairs equal within themselves and R clear. That is exactly how the next call needs to start.'),
         task=('Keep calling', 'Start at 11 and ask for INC, DECJZ and INC. Predict all three exits before you run the board.', 55),
         more=[('Six switches', 57), ('Lean proof', PROOF)])


def theory():
    page(50, 'Universality   /   Capacity', 'Can we count beyond three?',
         'A two-bit board wraps after three. A longer board postpones the problem. To discuss arbitrary computations, we need a rule for adding memory.',
         section('Arithmetic can store more than one count',
                 'Here is a classical trick. Pack three counters into one number. Use one factor of two for each unit of x, three for each unit of y and five for each unit of z. Start with one, the empty product.'),
         table(['x', 'y', 'z', 'Factors', 'Packed value'], [
             [0, 1, 1, '3 × 5', 15],
             [1, 1, 1, '2 × 3 × 5', 30],
             [2, 1, 1, '2 × 2 × 3 × 5', 60]],
             [.47, .47, .47, 1.68, 1.15], rh=27, mono=[0, 1, 2, 3, 4], highlight=[1]),
         para('Unique prime factorization lets us recover each count. Add one to x by doubling the number. To take one away, check whether the number is even. An odd number tells us x is already zero.'),
         section('Can a machine with only INC and DECJZ double?',
                 'Start with an empty scratch counter. Take one from the packed counter and add two to scratch. Repeat until the first counter reports Zero. Move scratch back one unit at a time. The labels on the tracks tell us which loop we are in.'),
         task=('Try it on paper', 'A packed value of 45 leaves a remainder when divided by two. What must the machine put back before it reports Zero for x?', 55),
         more=[('Minsky', MINSKY), ('Our proof route', 51)])
    page(51, 'Universality   /   The proof', 'How far can one step take us?',
         'Suppose a machine replaces a 0 with a 1 and moves right. Somewhere in our switches there must be a changed symbol, a new head position and a way to carry on.',
         seq(['write 1', 'visits', 'read next'], ['Source step', 'Fixed wires', 'Next boundary'], 78),
         readout([
             ('Start', 'Encode the program, input and initial head position. Blank cells all use the same rule.'),
             ('Advance', 'Reach the first next checkpoint after finitely many visits. Decode the correct successor and preserve the rest of the tape.'),
             ('Stop', 'Only a source halt may produce a successful stop. Reaching the edge of a finite board signals lack of space.')], 55),
         section('Two ways to build the line',
                 'In one Lean proof, the program determines the wiring of each repeated cell. In the other, a fixed interpreter reads the program from its own tape. Both can simulate any binary Turing machine using two-inlet switches and a uniform supply of blank cells. The proofs work with tape machines directly.'),
         para('Every halting run fits in some finite stretch of the line and every extension of that stretch. Different runs can need different lengths. The theorem concerns the ideal machine. A kit still has to deliver every promised transition.'),
         task=('Think about the order of the words', 'Why does “each halting run fits on some board” leave room for a program that will exhaust any board you give it?'),
         more=[('Proof guide', UNIVERSAL+'README.md'), ('Direct compiler', UNIVERSAL+'Direct.lean'),
               ('Fixed interpreter', UNIVERSAL+'Full.lean')])
    page(52, 'Verification   /   The stack', 'Where did the answer come from?',
         'Follow one flip down the five views. An observer may compare the result at each boundary. It must leave the next move to the machine.',
         readout([
             ('MarbleC', 'A statement changes a named variable. Compare its value and next statement with the compiled instruction sequence.'),
             ('Marbly', 'An instruction changes a bit or selects its successor. Look for that same data and successor after the switch traversal.'),
             ('UMC', 'The marble enters a numbered switch. The inlet, stored bit and outgoing wire determine its next address.'),
             ('VTech semantics', 'A room of connected devices carries out the switch visit. Check the outlet and the state left for the next visit.'),
             ('VTech physics', 'In a modeled assembly, gravity, contact, joints and drives move the marbles. Measure the crossings and settling times.')], 60),
         section('Where to start',
                 'A wired DECJZ starts with its switches. A programmed DECJZ starts with source code. Both can be followed down to device rules. A physical run needs a connected installation of its own. The compiled examples still lack that evidence.'),
         para('Try the two versions. The direct board repairs a borrow. The program can test for zero before subtracting.', size=11.5, leading=16),
         task=('Look inside one instruction', 'The program on page 25 flips one data bit. Why do the first eight visits go to four different switches?', 53),
         more=[('Direct DECJZ', 21), ('Programmed DECJZ', 45), ('Stack guide', GIT+'research/verified-stack/README.md')])


def traces(data):
    bit = data['bit']
    events = [(i, e['site'], e['entrance'], e['old'], e['bit'], e['out'], e['next'])
              for i, e in enumerate(bit['first'], 1)]
    page(53, 'Verification   /   Switch trace', 'Read the next address',
         'The first eight visits of the Bit program read part of the instruction. Sites 24 to 27 work together to read one bit of its operation code.',
         para('The runner records q, the complement of the rocker pose. Both entrances flip q. Branch (S) takes the arm numbered by the old q. Blind (L) takes arm 2. Each arm leads to a fixed address.'),
         table(['Visit', 'Site', 'Inlet', 'Old q', 'New q', 'Arm', 'Address'], events,
               [.82, .8, .85, .92, 1, .87, 1.19], rh=25, mono=range(7), highlight=[0, 1]),
         section('Walk from row 1 to row 2',
                 'Divide the address by two. The whole part gives the site. A remainder of 0 means S and 1 means L. So 48 sends us to site 24 through S. On the fifth visit we return there through L, with q still at the value left by visit 2.'),
         para(f'The first Branch on a data bit comes at visit {bit["dataVisit"]["visit"]}. The next instruction starts after {bit["steps"][0]["visits"]} visits. HALT brings the total to {bit["visits"]}.', size=11.5, leading=16),
         task=('Predict visit 9', 'Decode the last address. Which site and inlet must appear next? What information do you still need to predict the outlet?', 55),
         more=[('Bit program', 25), ('Local rule', PROOF), ('Trace generator', GIT+'research/vtech/papers/umc-course/editions/2026-12-28/programs.mjs')])
    rows = [(k.upper() if k not in ['bit', 'loop', 'adder', 'jump'] else k.capitalize(),
             r['cases'], r['cases']*3, f'{r["totalVisits"]:,}') for k, r in data.items()]
    cases = sum(r['cases'] for r in data.values())
    visits = sum(r['totalVisits'] for r in data.values())
    rows.append(('All programs', cases, 3*cases, f'{visits:,}'))
    page(54, 'Verification   /   Coverage', 'What counts as one test?',
         'Each input starts one fresh run under each of three ways of scheduling the marbles. Count the ideal switch visits once per input, across the full program.',
         table(['Program', 'Inputs', 'Fresh runs', 'Ideal visits'], rows, [1.2, .9, 1.1, 1.2],
               rh=21, fs=10.8, mono=[1, 2, 3], highlight=[len(rows)-1]),
         section('Now try the same board again',
                 'The audit also puts control back at the program entrance after HALT and keeps the data. Including those second runs and 38 direct circuit inputs, it covers 126 inputs and records 289,320 switch crossings.'),
         para('These are comparisons of executions. The separate Lean proof on page 57 covers arbitrary sequences of valid requests on one ideal board.', size=11.5, leading=16),
         task=('Remove a wire', 'The audit cuts each of 8,432 observed board outputs in turn. Why would this test miss a defect on a route that no example takes?'),
         more=[('Audit guide', AUDIT+'README.md'), ('Raw runs', AUDIT+'evidence/crossings.json.gz'), ('Physical stress', 60)])


def index(items, dy):
    """Every row, including the description, opens its cited page or source."""
    def paint(x, y):
        for i, (label, detail, dest) in enumerate(items):
            v = y + i*dy
            internal = isinstance(dest, int)
            rule(x, v, x+A, v)
            text(x, v+18, f'{dest:02}' if internal else '↗', 11.4, 'Code', rust)
            text(x+30, v+18, label, 11.5, 'Bold', pine, limit=108)
            h, draw = para(detail, A-149, 11.5, 15.5, 'Text')
            if h > dy-4:
                raise ValueError((label, h, dy))
            draw(x+149, v+5)
            link(x, v, A, dy, dest)
    return len(items)*dy, paint


def reading():
    page(55, 'Reference   /   Answers', 'Check your predictions',
         'Read the exit and the state together. If your answer differs, tap the row to return to the experiment and look for the first point where the paths diverge.',
         index([
             ('Tickets', 'Two tickets give two successful exits, then Zero. The display reads 01, 00, 00 after the three requests.', 2),
             ('Bit', 'From 1 the rocker tips left to 0, then right to 1. Its starting pose is restored after two visits.', 6),
             ('A full lap', 'See the original marble cross the return at the inlet. A flip alone can survive a cut further down the track.', 7),
             ('Barrel', 'If B sticks before D, C must wait. An exit through arm 2 would break the promise of the second meeting.', 14),
             ('Sorter', 'Far, near, near, far. Without the magnet C loses the pull that carries it over the gap. Check where it lands.', 15),
             ('Second meeting', 'C can leave only after the second release. That requires B to return through D, whichever marble moves first.', 19),
             ('Shared Bit', 'S flips D to 0 and takes exit 0. L restores D to 1. Control leaves through exit 2.', 20),
             ('Broken return', 'Start D at 1. The helper tips it to 0 and gets stuck at S0. The second release cannot happen.', 23),
             ('Program loop', 'After three flips x is 1 and laps is 0. Re-enter with those values and the guard skips the body.', 26),
             ('Paired bit', 'From UV = 11 both paths finish at 00. P carries to B. Q ends the subtraction at A.', 47),
             ('Three calls', 'From 11, INC takes Overflow to 00. DECJZ reports Zero at 00. INC leaves by Incremented with 01.', 49),
             ('Packing', 'Restore 45. If scratch holds 22 pairs, put back two for each pair and one for the remainder.', 50),
             ('Visit 9', '229 = 2 × 114 + 1. Enter site 114 through L. The outlet is 2 even if we have never seen the stored bit.', 53)
         ], 41),
         more=[('First experiment', 2), ('Evidence', 54), ('Final challenge', 60)])
    page(56, 'Reference   /   Reading', 'Where the ideas came from',
         'Follow the same question through a few different machines. What must a part remember when two paths meet, and where can we find that memory later?',
         index([
             ('Bickford', 'Marble Runs and Turing Machines (2014). Study the drawings. Which structures move the marble and which keep a record of its visit?', 'https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/'),
             ('Pitt', 'Turing Tumble Is Turing-Complete (2023). Compare the parts available in a different marble computer.', 'https://arxiv.org/abs/2110.09343'),
             ('Ani and others', 'Trains, Games, and Complexity (2023). See how changing the local rules of a component changes the whole puzzle.', 'https://erikdemaine.org/papers/GadgetsIO_TCS/'),
             ('Minsky', 'Computation, Finite and Infinite Machines (1967). Trace how a few small instructions can manipulate an encoding.', MINSKY),
             ('Cocke & Minsky', 'Universality of Tag Systems with P = 2 (1964). The fixed interpreter uses their way of encoding machine steps.', 'https://research.ibm.com/publications/universality-of-tag-systems-with-p-2'),
             ('VTech', 'The Tip &amp; Swirl challenge shows accumulation and tipping. We still need to measure when the tray releases and when it can hold another marble.', 'https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges')
         ], 68),
         section('Three routes into this project',
                 'Start with FUN Student for the full construction. FUN gives the shorter argument about the barrel. Stack follows the engineering work from a program to a network of components.'),
         more=[('FUN Student', ROOT+'book/FUN-Student.pdf'), ('FUN', ROOT+'book/FUN.pdf'), ('Stack', ROOT+'book/Stack.pdf'), ('Proof guide', UNIVERSAL+'README.md')])


def tables():
    entries, _, six = wiring('fixed-wiring-six')
    page(57, 'Reference   /   Six Shared Bits', 'Expand the three pairs',
         'Here are the actual destinations in the simulator. Start with matching poses in each pair and both R switches at 0. Enter '+entries+'.',
         six,
         para('Read A.V.L as the Blind inlet of switch V in pair A. S chooses the column for the new pose, while L always uses the last column. Every visit flips just the named switch.'),
         section('Follow INC from 01',
                 'Enter A.V.L. The last column leads to A.U.S. Both low copies are now 0, so follow the first S column to B.V.L. It takes us to B.U.S. Both high copies become 1. The marble leaves at Incremented with 10.'),
         para('The Lean theorem <b>arbitrary_calls</b> passes the entire outgoing store into the next call. This is why we can use the same board again without setting R by hand.', size=11.5, leading=16),
         task=('Check the price of repair', 'From 00, how many Shared Bit visits does DECJZ use? Count two visits for each pair along the route on page 49.', 49),
         more=[('Source table', PRIMITIVES+'fixed-wiring-six.mjs'), ('Lean proof', PROOF)])
    entries, _, four = wiring('bidirectional-two-bit')
    page(58, 'Reference   /   Four Shared Bits', 'Can we leave out the repair?',
         'Keep only two pairs. This board can still count up and down if we accept wraparound in both directions. Enter '+entries+'.',
         four,
         para('P and M here name the two copies, one that decides the plus path and one that decides the minus path. Start them equal. The opening Blind visit flips the copy that will stay silent.'),
         section('Start empty and subtract',
                 'The first visit changes A.P. The second changes A.M and takes arm 1 into B.P.L. After B.M takes arm 1, the word reads 11 and the marble leaves at Underflow.'),
         seq(['00', '01', '11', '00'], ['Start', 'Low pair', 'Underflow', 'Now INC'], 77),
         para('The four switches are ready after Underflow. They remember three tickets. Requiring the empty machine to remain empty changes the job we have asked them to do.', size=11.6, leading=16),
         task=('Change the contract', 'Try two subtractions from 00. Compare the four-switch result with two requests on the six-switch board.', 57),
         more=[('Source table', PRIMITIVES+'bidirectional-two-bit.mjs'), ('Lean proof', PROOF)])


def reference(data):
    counter()
    theory()
    traces(data)
    reading()
    tables()
