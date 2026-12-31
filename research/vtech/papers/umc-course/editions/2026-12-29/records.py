"""Reproducible records for the Shared Bit, paired registers and release trials."""
from functools import lru_cache
import gzip
import json
import subprocess
from flow import *
from rf import rf_sockets

PRIMITIVES = GIT + 'research/vtech/papers/umc-course/primitives/'
ROOM = GIT + 'research/vtech/papers/umc-course/engine/room-topology.mjs'
AUDIT = SOURCE + 'audit/'
PROOF = AUDIT + 'Boards.lean'


@lru_cache
def wiring(module):
    """Read the same tables that supply the simulator, including its public entries."""
    source = f"import * as board from './{module}.mjs';" + '''
        import assert from 'node:assert/strict';
        import {crossSL} from '../engine/sl-network.mjs';
        for (const op of Object.keys(board.entries)) {
          for (let n = 0; n < 4; n++) {
            const {wire, initial, entry} = board.initial(n, op);
            assert.deepEqual([...wire], board.wiring);
            assert.equal(entry, board.entries[op]);
            let cursor = entry;
            for (let i = 0; cursor >= 0 && i < 12; i++)
              cursor = crossSL(wire, initial, cursor).next;
            assert.deepEqual({value: board.decode(initial), exit: cursor}, board.expected(n, op));
          }
        }
        console.log(JSON.stringify(board));
    '''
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
    """Contract V.L → U.S and U.L → V.S for each of the three pairs."""
    entries, rows, _ = wiring('fixed-wiring-six')
    assert entries == 'INC at A.V.L, DECJZ at A.U.L'
    ports = {}
    for name, _, _, blind in rows:
        pair, member = name.split('.')
        assert blind == pair + ('.U.S' if member == 'V' else '.V.S')
        ports[name+'.L'] = pair + ('.P' if member == 'V' else '.Q')
    result = []
    for u, v in zip(rows[::2], rows[1::2]):
        outputs = [ports.get(d, d) for d in (*u[1:3], *v[1:3])]
        result.append([u[0][0], *outputs])
    assert result == [
        ['A', 'B.P', 'Incremented', 'Decremented', 'B.Q'],
        ['B', 'R.Q', 'Incremented', 'Decremented', 'R.P'],
        ['R', 'Overflow', 'A.P', 'Zero', 'R.P'],
    ]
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


def register_table():
    return table(['Pair', 'P gives 0', 'P gives 1', 'Q gives 0', 'Q gives 1'], paired_wiring(),
                 [.54, 1, 1.24, 1.32, 1], rh=27, mono=[0], highlight=[2])


@lru_cache
def releases():
    """Rebuild the DECJZ timings and the signed grid from the revised-wheel records."""
    def archive(name):
        with gzip.open(LAB / 'discharge' / (name + '.jsonl.gz')) as f:
            return [json.loads(row) for row in f]

    logs = archive('board')
    series = [r['history'] for r in logs if r['stage'] == 'series']
    start, first = series[0][:2]
    last = first['events'][-1]
    assert last['id'] == 'helper@R1' and last['port'] == 'R1/merge3.out'
    times = [f"{(v - start['tick']) / 960:.2f} s"
             for v in (first['exitTick'], last['tick'], first['tick'])]
    assert times == ['149.93 s', '176.02 s', '177.52 s']
    assert [h['status'] for run in series for h in run[1:]] == ['pass'] * 14
    assert [r['history'][-1]['status'] for r in logs
            if r['stage'] in ('cut', 'removed')] == ['fail'] * 37
    extended = archive('extended')[0]['history'][1:]
    assert len(extended) == 8 and all(h['exit'] == 'zero' and h['status'] == 'pass'
                                      for h in extended)
    assert extended[-1]['tick'] == 1364245

    # The signed archive holds four additional pairs per profile, control first.
    points = {}
    for r in [s for s in logs if s['stage'] in ('series', 'validation', 'factor')] + archive('signed')[4:]:
        opts = r['opts']
        if opts['word'] != 1 or opts.get('delay', 0) not in (-.25, 0, .25):
            continue
        pos = (opts.get('offset', 0) * 40, opts.get('delay', 0))
        assert pos not in points
        a, b = r['history'][1:3]
        assert a['status'] == 'pass' and a['exit'] == 'decremented' and a['word'] == 0
        assert b['exit'] == 'zero' and b['word'] == 0
        if b['status'] == 'pass':
            points[pos] = 'Pass'
            continue
        assert b['status'] == 'fail' and b['cause'] == 'trace mismatch'
        # A crossing of S0.helper by B would be entirely normal. Inspect C alone.
        ports = [e['port'] for e in b['events'] if e['material'] == 'C']
        if 'R0/S0.helper' in ports:
            points[pos] = 'Extra S0.helper'
        else:
            assert ports.count('R0/merge3.out') == 3
            assert any(l == r == 'R0/merge3.out' for l, r in zip(ports, ports[1:]))
            points[pos] = 'Extra merge3.out'
    assert len(points) == 9 and {k: v for k, v in points.items() if v != 'Pass'} == {
        (0, -.25): 'Extra S0.helper', (1, -.25): 'Extra merge3.out'}
    rows = [[label, *(points[i, j] for j in (-.25, 0, .25))]
            for i, label in [(-1, '−1 mm'), (0, 'Centred'), (1, '+1 mm')]]
    return times, table(['Release', '−0.25 s', '0 s', '+0.25 s'], rows,
                        [1.1, 1.6, .85, .85], rh=29, highlight=[1, 2])


@lru_cache
def room_tables():
    """Follow actual contacts, including the two remaining after the first exit."""
    source = """
        import {LeafNet} from './audit/leaf-net.mjs';
        import {roomEdges, elaborateRoom} from '../../papers/umc-course/engine/room-topology.mjs';
        // q = 0 means pose D = 1. Cursor 1 enters the Blind inlet.
        const room = new LeafNet([-2,-3,-4], [0], 1, {
            terminalCount: 3, priority: 'control', idle: 'hold'
        });
        const log = [];
        const exit = room.step(e => log.push(e));
        const firstExit = log.length;
        while (room.stages[0]) room.idleOne(0, e => log.push(e));
        const routes = elaborateRoom().routes.map(({from,to}) => [from,to]);
        console.log(JSON.stringify({log, firstExit, exit, roomEdges, routes}));
    """
    data = json.loads(subprocess.check_output(['node', '--input-type=module', '-e', source], cwd=LAB))
    events = data['log']
    assert len(events) == 12 and data['firstExit'] == 10 and data['exit']['out'] == 2
    assert [e['device'] for e in events] == list('BXCXHD') + ['S0'] + list('BXCXH')
    contacts = [
        'Both present', 'Release pair', 'X sorts C', 'C rocker tips left', 'X sorts B',
        'H tips left', 'D tips left', 'S0 returns B', 'Release pair', 'X sorts C',
        'C rocker tips right', 'X sorts B', 'H tips right',
    ]
    places = {'barrel': 'Barrel', 'sorter': 'X', 'mouth': 'D', 'arm0': 'S0', 'out2': 'Exit 2'}
    rows = []
    for i, state in enumerate([events[0]['before']] + [e['room'] for e in events]):
        control = 'C rocker' if state['control'] == 'phase' else places[state['control']]
        helper = 'H' if state['helper'] == 'phase' else places[state['helper']]
        poses = ' '.join(str(1 - state[key]) for key in ('cPhase', 'hPhase', 'bit'))
        rows.append((str(i), contacts[i], control, helper, poses))
    assert rows[5][3:] == ('D', '0 0 1') and rows[6][3:] == ('S0', '0 0 0')
    assert rows[10][2:] == ('Exit 2', 'X', '1 0 0') and rows[12][2:] == ('Exit 2', 'Barrel', '1 1 0')
    trace = table(['Step', 'Contact', 'Control C', 'Helper B', 'C H D'], rows,
                  [.58, 1.95, 1.22, 1.2, .9], rh=23.7, fs=10.8, mono=[0, 4], highlight=[5, 6, 10])

    # Check both the logical destinations and the passive join named in the text.
    assert {e['from']: e['to'] for e in data['roomEdges']} == {
        'S.out': 'D.in', 'L.out': 'B.in', 'B.out': 'X.in',
        'X.control': 'C.in', 'X.helper': 'H.in',
        'C.return': 'B.in', 'C.exit': 'Lexit.in',
        'H.data': 'D.in', 'H.return': 'B.in',
        'D.left': 'S0.in', 'D.right': 'S1.in',
        'S0.control': '0.in', 'S0.helper': 'B.in',
        'S1.control': '1.in', 'S1.helper': 'B.in'}
    links = dict(data['routes'])
    assert (links['S.out'], links['H.data'], links['merge4.out']) == (
        'merge4.left', 'merge4.right', 'D.in')
    ports = table(['From', 'Choice', 'Next stop'], [
        ['S or L', 'Branch or Blind', 'D or barrel'],
        ['Barrel', 'Pair released', 'Both to X'],
        ['X', 'C or B', 'C rocker or H'],
        ['C rocker', 'New 0 or 1', 'Barrel or exit 2'],
        ['H', 'New 0 or 1', 'D or barrel'],
        ['D', 'New 0 or 1', 'S0 or S1'],
        ['S0', 'C or B', 'Exit 0 or barrel'],
        ['S1', 'C or B', 'Exit 1 or barrel']],
        [1.1, 1.5, 1.6], rh=24.5, highlight=[5])
    return trace, ports


def _paths(trips, h=51):
    """One row per traveller. Each column is the next stop on its own path."""
    def paint(x,y):
        for i,(who,stops) in enumerate(trips):
            v=y+h*i
            colour=blue if who=='B' else rust
            rect(x,v,A,h-3,ice if who=='B' else peach)
            dot(x+26,v+h/2-2,13,colour)
            text(x+26,v+h/2+2,who,12,'Code',white,'mid')
            stride=(A-52)/len(stops)
            for j,s in enumerate(stops):
                u=x+46+stride*(j+.5)
                text(u,v+h/2+2,s,12,'Bold',ink,'mid',stride-24)
                if j:
                    a=u-stride/2
                    arrow(a-8,v+h/2-2,a+8,v+h/2-2,colour,1.4)
    return h*len(trips),paint


def wires(b):
    b.chapter('wires', 'Wiring tables')
    b.anchor('room-trace')
    b.ix('Shared Bit', 'Blind', 'Contact')
    b.h('When does the low bit change?')
    b.lesson('direct-shared')
    b.p('The repair of 11 begins with a Blind request at A. In this run the control marble C advances whenever possible. Each row gives the state after one contact. The last column records the positions of the control rocker C, the helper rocker H and the data rocker D.')
    trace, ports = room_tables()
    b.block(trace)
    b.p('At step 5 the helper has reached D, but D still reads 1. The contact at step 6 changes D to 0 and the word to 10. The helper then returns by way of S0. At step 10 the control marble leaves for the high bit. Two contacts remain in this Shared Bit. X sorts the helper and H directs it back to the barrel.')
    b.sources([('Shared Bit wiring', ROOM), ('Order tests', AUDIT + 'README.md')])

    b.h('Two paths through the same rocker')
    b.ix('Merge', 'Sorter', 'Branch', 'Blind')
    b.p('The join merge4 accepts C from S on a Branch request and B from H.data on a Blind request. Both marbles reach D by the same track. S0 and S1 separate them again. Each sorter sends C to the corresponding public exit and B to the barrel.')
    b.block(_paths([('C', ['S', 'merge4', 'D', 'S0 or S1', '0 or 1']),
                    ('B', ['H.data', 'merge4', 'D', 'S0 or S1', 'Barrel'])]))
    b.block(ports)
    b.p('Seven active parts appear here. Five passive joins feed D and the barrel. '
        'Count each switch or sorter visit once. Count the barrel once per release. '
        'A Branch takes two contacts. A complete Blind trip takes twelve across both marbles.')
    b.p('Removing the return from S0 leaves a specific failure. In a Blind request starting at 1, B clears D and reaches S0. The stored value is correct, but B cannot rejoin C at the barrel. C never reaches exit 2.')
    b.sources([('Wiring', ROOM), ('Cuts', AUDIT + 'README.md'),
               ('Two barrels', SOURCE + 'relay/README.md')])

    b.anchor('six-wires')
    b.ix('Six switches', 'Fixed wiring')
    b.h('Six Shared Bits in three pairs')
    b.lesson('direct-fixed-counter')
    entries, _, six = wiring('fixed-wiring-six')
    b.p('Start with equal poses in each pair and both R switches at 0. Enter ' + entries + '. '
        'Read A.V.L as the Blind inlet of switch V in pair A. On S, choose the column '
        'for the new pose. On L, take the last column. Each visit flips just one switch.')
    b.block(six)
    b.p('For INC from 01, A.V.L clears V and A.U.S clears U. The new 0 at A.U selects B.V.L. This visit sets V in the high pair and B.U.S sets U. The new 1 at B.U selects Incremented. The final word is 10.')
    b.p('The diagram gives the high pair first and the low pair second, each in the order UV. The copies disagree between the first and second visits to a pair.')
    b.block(seq(['00 11', '00 10', '00 00', '01 00', '11 00'],
                ['Start', 'A.V.L', 'A.U.S', 'B.V.L', 'B.U.S'], 77))
    b.p('DECJZ at 00 makes six visits to pairs, two switches per visit. When it finishes, '
        'the next request inherits all six poses. The Lean theorem <b>arbitrary_calls</b> '
        'checks this for every finite sequence of requests on the ideal board.')
    b.sources([('Six switches', PRIMITIVES + 'fixed-wiring-six.mjs'), ('Lean proof', PROOF)])

    b.anchor('four-wires')
    b.ix('Four switches', 'Underflow')
    b.h('Subtraction with four Shared Bits')
    b.lesson('direct-bidirectional')
    entries, _, four = wiring('bidirectional-two-bit')
    b.p('Remove the repair pair and allow subtraction to wrap around. Enter ' + entries + '. '
        'Here P and M name the two copies of each digit. Start them equal. '
        'The Blind exit is fixed. The new value of the copy visited through Branch determines the next track.')
    b.block(four)
    b.p('Subtract from 00. First A.P flips. Then A.M flips and takes arm 1 into B.P.L. '
        'After B.M takes arm 1 the word reads 11. The marble leaves at Underflow.')
    b.block(seq(['00', '01', '11', '00'], ['Start', 'Low pair', 'Underflow', 'Now INC'], 77))
    b.p('The copies now agree, but they represent three. A second withdrawal from an initially empty machine distinguishes this circuit from the six-switch counter.')
    b.block(table(['Board', 'First exit', 'Word', 'Second exit', 'Word'], [
        ['Four switches', 'Underflow', '11', 'Decremented', '10'],
        ['Six switches', 'Zero', '00', 'Zero', '00']],
        [1.35, 1.25, .65, 1.4, .65], rh=27, mono=[2, 4], highlight=[1]))
    b.p('The four-switch circuit permits the second withdrawal. The six-switch circuit restores zero before accepting it.')
    b.sources([('Four switches', PRIMITIVES + 'bidirectional-two-bit.mjs'), ('Lean proof', PROOF)])
    rf_sockets(b)
