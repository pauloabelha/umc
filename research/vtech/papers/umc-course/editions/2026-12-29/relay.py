"""The two-barrel Shared Bit, drawn from the same semantic ports as the reader."""
import json
import math
import subprocess

from layout import (A, GIT, LAB, SOURCE, arrow, blue, dot, gray, ink,
                    para, pine, rect, rule, rust, sand, table, teal, text, white)


def relay_examples():
    """Read the same 14 routes and four runs as the UMC layer."""
    return json.loads(subprocess.check_output([
        'node', '--input-type=module', '-e',
        """import {relayEdges} from './relay/wiring.mjs';
        import {roomSession} from './relay/semantic.mjs';
        const results = [];
        for (const inlet of ['S', 'L']) {
          for (const pose of [0, 1]) {
            const run = roomSession(pose);
            const flips = [];
            let state;
            for (let i = 0; i < 32; ++i) {
              state = run.step(i === 0 ? inlet : undefined);
              for (const {from, token} of state.paths)
                if (from.startsWith('D.')) flips.push(token.material);
              if (state.ready) break;
            }
            if (!state.ready || state.marbles.B !== 'B1' || flips.length !== 1)
              throw Error('Expected one flip and a complete helper return');
            results.push([inlet, pose, flips[0], state.pose, state.exit]);
          }
        }
        console.log(JSON.stringify([relayEdges, results]))""",
    ], cwd=LAB))


def relay_map(edges):
    # Socket positions in this schematic only. Dots are passive joins.
    inputs = {
        'D.in': (145, 53), 'B1.in': (44, 168), 'B2.in': (235, 168),
        'X1.in': (125, 168), 'X2.in': (380, 168),
        'S0.in': (235, 93), 'S1.in': (375, 93),
        '0.in': (183, 107), '1.in': (469, 107), 'Lexit.in': (469, 168),
    }
    outputs = {
        'S.out': (rust, (31, 53)), 'L.out': (rust, (26, 168)),
        'B1.out': (teal, (103, 168)), 'B2.out': (teal, (327, 168)),
        'X1.control': (rust, (165, 168)), 'X1.helper': (blue, (145, 154)),
        'X2.control': (rust, (420, 168)),
        'X2.helper': (blue, (400, 182), (400, 202), (44, 202)),
        'D.left': (teal, (290, 67)), 'D.right': (teal, (320, 67)),
        'S0.control': (rust, (215, 107)), 'S1.control': (rust, (395, 107)),
        'S0.helper': (blue, (235, 121)), 'S1.helper': (blue, (375, 121), (375, 141)),
    }
    if sorted(a for a, _ in edges) != sorted(outputs) or {b for _, b in edges} != set(inputs):
        raise ValueError('Unmapped socket in the two-barrel Shared Bit')

    def paint(x, y):
        rect(x, y, A, 216, sand)
        for u, colour, label in [(16, rust, 'C   Control'), (144, blue, 'B   Helper'),
                                 (267, teal, 'Shared path'), (402, ink, 'Merge')]:
            if colour == ink:
                dot(x+u+10, y+17, 3.5, ink)
            else:
                arrow(x+u+1, y+17, x+u+20, y+17, colour)
            text(x+u+28, y+21, label, 10.4, 'Bold', gray)
        for source, dest in edges:
            colour, *path = outputs[source]
            if source in ('S0.helper', 'S1.helper'):
                path.append((235, 141))
            path.append(inputs[dest])
            segments = list(zip(path, path[1:]))
            for (a, b), (u, v) in segments:
                rule(x+a, y+b, x+u, y+v, colour, 1.6)
            # Set the arrow back from each join so the head stays visible.
            (a, b), (u, v) = max(segments, key=lambda p: math.dist(*p))
            f = .60 if dest in ('D.in', 'B1.in', 'B2.in') else 1
            arrow(x+a, y+b, x+a+f*(u-a), y+b+f*(v-b), colour)
        for u, v, end in [(145, 53, 283), (44, 168, 59), (235, 168, 283)]:
            arrow(x+u, y+v, x+end, y+v, teal)
            dot(x+u, y+v, 3.3, ink)
        dot(x+235, y+141, 3.3, ink)
        for label, u, v in [('D', 305, 53), ('B1', 81, 168), ('B2', 305, 168),
                             ('S0', 235, 107), ('S1', 375, 107), ('X1', 145, 168),
                             ('X2', 400, 168)]:
            sorter = label[0] in 'SX'
            half = 20 if sorter else 22
            rect(x+u-half, y+v-14, 2*half, 28, white if sorter else pine, 6)
            text(x+u, y+v+5, label, 14, 'Code', pine if sorter else white, 'mid')
        for name, u, v in [('L', 15, 168), ('S', 15, 53), ('0', 171, 107),
                           ('1', 483, 107), ('2', 483, 168)]:
            text(x+u, y+v+5, name, 14, 'Code', rust, 'mid')

    return 216, paint
