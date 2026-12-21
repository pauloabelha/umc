"""Render the vector diagrams and compile the fifth edition of Universal Computation in a Marble Run."""

import re
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

import typst

sys.dont_write_bytecode = True

import replay
from drawing import (
    FONT,
    ROOT,
    arrow,
    box,
    center,
    cup,
    diamond,
    dot,
    gray,
    ink,
    line,
    marble,
    navy,
    pale,
    plate,
    red,
    right,
    rocker,
    rule,
    shape,
    table,
    tag,
    teal,
    text,
    token,
    white,
)


def observations():
    """Read only completed trials. Keep the illustrated data tied to check.sh."""
    lines = (ROOT / "results.txt").read_text(encoding="utf8").splitlines()
    assert lines[-1].startswith("All five complete terminal records agree.")
    window, writers, trials = None, {}, []
    for row in lines:
        fields = row.split()
        if row.startswith("Writer 0, fixed-line window"):
            window = fields[-1]
        elif row.startswith("schedule"):
            bit, calls, tape = (fields[i].rstrip(",") for i in (3, 5, 7))
            assert tape == "1" + bit
            assert writers.setdefault(int(bit), calls) == calls
        elif row.startswith(("ID(", "NOT(")):
            program, bit = fields[0].split("(")
            bit = int(bit[0])
            invert = program == "NOT"
            trials.append(
                ("Negation" if invert else "Identity", str(bit), str(bit ^ invert), fields[3], fields[9])
            )
    assert len(trials) == 4 and len(writers) == 2 and window and len(window) == 10
    return window, writers, trials


WINDOW, WRITERS, TRIALS = observations()


def short_and_long():
    # Select actual extremal paths, then use the resulting state for the next call.
    first = min(replay.histories(["BB000"]), key=len)
    second = max(replay.histories(["B" + first[-1][1:]]), key=len)
    for path in (first, second):
        replay.audit_path("T", path[0][1:], path)
    assert [len(p) - 1 for p in (first, second)] == [10, 14] and second[-1][1:] == "B000"
    return first, second


def bits(x, y, word, active=(), color=teal):
    for j, digit in enumerate(word):
        xj = x + (j - 1) * 25
        hot = j in active
        box(xj - 11, y - 13, 22, 26, color if hot else pale, 2.2)
        center(xj, y + 4.6, digit, "Mono", 13.8, white if hot else ink)


def counter():
    """The two requests reach the very same local configuration."""
    for i, (sign, col, val, reason) in enumerate(
        (
            ("+ 1", teal, "110", "Carry into the next digit"),
            ("− 1", red, "100", "Finish at the first digit"),
        )
    ):
        y = 43 + i * 71
        text(50, y + 4, sign, "Title", 13, col)
        bits(128, y, "101", (2,), col)
        arrow((174, y), (216, y), c=col)
        marble(194, y, 8)
        bits(265, y, "100", (2,), col)
        if i == 0:
            arrow((310, y), (377, y), c=col)
            bits(423, y, val, (1,), col)
            center(265, y - 22, "First turn", "Bold", 10, gray)
            center(423, y - 22, "Second turn", "Bold", 10, gray)
            center(128, y - 22, "Starting at five", "Bold", 10, gray)
            center(348, y + 27, reason, "Bold", 10.2, col)
        else:
            line(310, y, 350, y, red, 1.6)
            line(350, y - 6, 350, y + 6, red, 2.3)
            text(362, y + 4, reason, "Bold", 10.2, col)


def wraps():
    for y, first, middle, last, n in ((29, "+ 1", "001", "− 1", 0), (88, "− 1", "111", "+ 1", 1)):
        for j, w in enumerate(("000", middle, "000")):
            x = 91 + 137 * j
            bits(x, y, w, range(3) if j == 1 else (), red if n else teal)
        for x, t in ((132, first), (269, last)):
            arrow((x, y), (x + 54, y), c=ink, th=1.25)
            center(x + 27, y - 7, t, "Bold", 10.5, ink)
        text(420, y + 4, ("No overflow", "One overflow")[n], "Bold", 11, teal if not n else red)


def identity():
    """The lever is blind to the difference. Its downstream sorters need not be."""
    for j, seq in enumerate(("ch", "hc")):
        x = 158 + 236 * j
        center(x, 14, ("S followed by T", "T followed by S")[j], "Title", 12)
        for i, who in enumerate(seq):
            sign = 2 * i - 1
            c = red if who == "c" else teal
            side = x + sign * 68
            center(side, 37, ("First", "Second")[i], "Sans", 10.4, gray)
            marble(side, 53, 9, who)
            arrow((side, 65), (side, 69), (x + sign * 5, 75), c=c, th=1.45)
            arrow((x + sign * 18, 102), (side, 109), (side, 118), c=c, th=1.45)
            marble(side, 129, 9, who)
        dot(x, 75, 2.2, ink)
        arrow((x, 75), (x, 84), c=ink, th=1.35, head=3.3)
        rocker(x, 96, 1.0, 1)
        center(x, 55, "D", "Bold", 10.5)
        center(x, 132, "Left        Right", "Bold", 10, gray)
    line(276, 7, 276, 139)


def copies():
    for j, (sign, path, mid, stop, carry, col) in enumerate(
        (
            ("+ 1", ("T at M", "S at P"), "10", "0   finish", "1   carry", teal),
            ("− 1", ("T at P", "S at M"), "01", "1   finish", "0   borrow", red),
        )
    ):
        y = 43 + j * 65
        text(52, y + 4, sign, "Title", 13, col)
        for a, w in enumerate(("11", mid, "00")):
            x = 106 + a * 118
            if j == 0:
                center(x, 15, "P     M", "Mono", 10, gray)
            for k, v in enumerate(w):
                active = (a == 1 and k == 1 - j) or (a == 2 and k == j)
                box(x - 23 + k * 25, y - 12, 21, 24, col if active else pale, 2)
                center(x - 12.5 + k * 25, y + 4, v, "Mono", 12, white if active else ink)
            if a < 2:
                arrow((x + 27, y), (x + 90, y), c=col)
                center(x + 58, y - 8, path[a], "Bold", 10, col)
        for k, lab in enumerate((stop, carry)):
            go = j != k
            c = col if go else rule
            end = y + (-13 if k == 0 else 13)
            arrow((369, y), (389, end), (414, end), c=c, th=1.55 if go else 1.0)
            text(425, end + 4, lab, "Bold", 10.6, col if go else gray)


def lever():
    for i, (x, side, t, b) in enumerate(
        (
            (125, 1, "Last exit right", "0"),
            (276, 0, "First marble goes left", "1"),
            (427, 1, "Next goes right", "0"),
        )
    ):
        center(x, 204, t, "Bold", 10.7)
        line(x, 220, x, 249, gray, 1.1, (2, 2))
        for sign in [-1, 1]:
            line(x + sign * 17, 220, x + sign * 17, 234, rule, 3)
            line(x + sign * 17, 234, x + sign * 43, 266, rule, 3)
            line(x + sign * 15, 282, x + sign * 51, 295, gray, 2)
        rocker(x, 264, 1.7, side)
        if i == 0:
            marble(x, 225, 8.6)
            arrow((x, 238), (x, 249), c=red, th=1.3, head=4)
        else:
            sign = 2 * side - 1
            marble(x + sign * 36, 280, 8.7)
            arrow((x + sign * 47, 282), (x + sign * 59, 286), c=red, head=4)
        center(x, 322, "Stored bit  " + b, "Mono", 10, teal)
        if i < 2:
            arrow((x + 64, 244), (x + 86, 244), c=gray, th=1.2)


def prefix():
    for x, lab, count in [(65, "First trial", 7), (65, "Second trial", 4)]:
        y = 328 if count == 7 else 365
        text(x, y + 4, lab, "Bold", 10.4)
        for j in range(count):
            token(167 + 32 * j, y, "LR"[j % 2], gray if j < 4 else red, 10)
    for j in range(4):
        line(167 + j * 32, 340, 167 + j * 32, 352, gray, 0.9, (2, 2))
    line(151, 389, 279, 389, gray)
    center(215, 409, "Common prefix cancels", "Bold", 9.8, gray)
    line(284, 389, 379, 389, red)
    center(331, 409, "Three extra", "Bold", 9.8, red)
    text(396, 331, "Two extra left", "Bold", 10.6, red)
    text(396, 348, "One extra right", "Bold", 10.6, red)


def room():
    # A port repeated as B means a wire back to the same physical barrel.
    for x, who, lab, col in [(68, "c", "Control", red), (153, "h", "Helper", teal)]:
        marble(x, 202, 7, who)
        text(x + 12, 205, lab, "Bold", 10, col)
    diamond(247, 202, "", size=8)
    text(261, 205, "Sorter", "Bold", 10)
    rocker(343, 202, 0.65, 1)
    text(360, 205, "Lever", "Bold", 10)
    cup(430, 202, 0.65, "")
    text(446, 205, "Barrel", "Bold", 10)
    line(61, 222, 491, 222)
    # Upper branch. Shared feed to X, then private phase levers C and H.
    token(70, 289, "T", red)
    arrow((81, 289), (107, 289), c=red)
    cup(127, 289, 1.07)
    arrow((145, 289), (181, 289))
    diamond(196, 289, "X")
    arrow((210, 289), (252, 256), (281, 256), c=red)
    arrow((210, 289), (252, 322), (281, 322), c=teal)
    for y, name, col in [(256, "C", red), (322, "H", teal)]:
        rocker(303, y, 1.02, 1)
        center(303, y + 23, name, "Bold", 10, col)
    arrow((324, 256), (366, 241), (444, 241), c=red)
    arrow((324, 256), (366, 273), (444, 273), c=red)
    arrow((324, 322), (366, 310), (444, 310), c=teal)
    arrow((324, 322), (325, 350), (267, 350), (267, 378), c=teal)
    for x, y, col, t in [
        (390, 236, red, "1st"),
        (390, 267, red, "2nd"),
        (390, 304, teal, "2nd"),
        (275, 344, teal, "1st"),
    ]:
        center(x, y, t, "Bold", 9.5, col)
    for x, y in [(458, 241), (458, 310), (458, 455), (78, 455)]:
        token(x, y, "B", navy)
    text(452, 276, "Through", "Bold", 10, red)
    # Lower branch. S and H both reach the only inlet to D.
    token(70, 364, "S", red)
    arrow((81, 364), (245, 364), (267, 364), c=red)
    dot(267, 364, 2.8, ink)
    line(267, 368, 267, 377, ink, 1.8)
    rocker(267, 398, 1.15, 1)
    center(267, 426, "D", "Bold", 11)
    for sign, sorter, label in [(-1, "L", "Left"), (1, "R", "Right")]:
        x = 267 + sign * 109
        arrow((267 + sign * 23, 398), (x - sign * 16, 398))
        diamond(x, 398, sorter)
        endpoint = 78 if sign < 0 else 458
        arrow((x + sign * 15, 398), (endpoint - sign * 15, 398), c=red)
        center(endpoint, 401, label, "Bold", 10.4, red)
        arrow((x, 414), (x, 455), (endpoint - sign * 14, 455), c=teal)
    center(267, 463, "Both helper routes return to B", "Sans", 10, teal)


def meetings():
    tag(62, 186, "FIRST RELEASE")
    right(489, 186, "SECOND RELEASE", "Mono", 9.1, teal)
    for x in [101, 372]:
        line(x, 202, x, 331, rule, 1, (3, 3))
    for y, who, col in [(225, "c", red), (300, "h", teal)]:
        arrow((111, 263), (129, y), (157, y), c=col)
        marble(141, y, 6.8, who)
        for x, t in [(173, "X"), (225, "C" if who == "c" else "H")]:
            token(x, y, t, col, 10.5)
            arrow((x + 12, y), (x + 37, y), c=col)
        arrow((383, 263), (400, y), (419, y), c=col)
        token(434, y, "X", col)
        arrow((446, y), (460, y), c=col, head=4.1)
        token(475, y, "C" if who == "c" else "H", col)
    line(262, 225, 340, 225, red, 1.4, (3, 3))
    center(300, 216, "Waits at B", "Bold", 10.2, red)
    token(276, 300, "D", navy, 13)
    arrow((291, 300), (308, 300), c=teal)
    diamond(323, 300, "L/R", size=14)
    center(276, 332, "One flip", "Bold", 10.2, teal)
    for y, col in [(225, red), (300, teal)]:
        arrow((340, y), (355, 263), c=col)
    cup(94, 263, 1.03)
    cup(372, 263, 1.03)


def cost():
    # A stripe means a control contact and a green dot means a helper contact.
    for row, path in enumerate(short_and_long()):
        y = 548 + row * 32
        text(49, y + 3, "T" + str(row + 1), "Mono", 10, ink)
        for j, (a, b) in enumerate(zip(path, path[1:])):
            x = 94 + 21 * j
            if a[:2] == "BB":
                token(x, y, "B", navy, 7.4)
            else:
                marble(x, y, 6.8, "c" if a[0] != b[0] else "h")
        right(501, y + 4, ("10 + 2 = 12 + 0", "14 + 0 = 12 + 2")[row], "Mono", 10.3, ink)


def selector():
    arrow((68, 263), (145, 263), c=teal)
    center(91, 248, "From X", "Bold", 10, teal)
    for x, d in [(168, "1"), (306, "0")]:
        rocker(x, 263, 1.04, 1)
        token(x, 231, d, navy, 9)
    arrow((190, 263), (282, 263), c=teal)
    arrow((330, 263), (433, 263), c=teal)
    token(449, 263, "H", teal, 12)
    for x in (235, 376):
        center(x, 251, "Right", "Bold", 10, teal)
    arrow((168, 277), (168, 305), c=ink)
    cup(168, 319, 0.9)
    text(176, 295, "Left", "Bold", 9.8)
    arrow((306, 277), (306, 342), (107, 342), (107, 267), c=ink)
    text(316, 297, "Left", "Bold", 9.8)
    text(316, 316, "Try again", "Sans", 10.2)
    dot(107, 263, 2.5, teal)


def loads():
    for i, (controls, helpers, lab, status) in enumerate(
        [
            (0, 3, "All helpers alone", "HOLD"),
            (1, 2, "One helper short", "HOLD"),
            (1, 3, "Full group", "RELEASE"),
        ]
    ):
        x = 125 + 151 * i
        center(x, 201, lab, "Bold", 10.7)
        if i:
            line(x - 75, 195, x - 75, 334, rule, 0.7)
        shape(
            [(x - 50, 239), (x - 37, 280), (x + 37, 280), (x + 50, 239)], fill=white, stroke=navy, th=2.4
        )
        balls = "c" * controls + "h" * helpers
        for j, who in enumerate(balls):
            marble(x + (j - (len(balls) - 1) / 2) * 19, 269, 9.2, who)
        center(x, 304, "(" + str(controls) + ", " + str(helpers) + ")", "Mono", 10.7)
        center(x, 334, status, "Mono", 10.2, teal if i == 2 else red)


def caller():
    text(61, 231, "Caller 2", "Bold", 10.7, red)
    arrow((104, 228), (141, 228), c=red)
    token(157, 228, "2", red, 11)
    arrow((172, 228), (242, 228), c=red)
    center(205, 218, "Set flag", "Bold", 9.5, red)
    token(259, 228, "S", navy, 12)
    arrow((274, 228), (438, 228), (438, 270), (401, 270), c=red)
    center(360, 217, "Read 0, leave 1", "Bold", 10.1, red)
    for i, x in enumerate((383, 293, 203)):
        token(x, 270, str(i), teal if i == 2 else gray, 12)
        center(x, 295, "Hit" if i == 2 else "Miss", "Bold", 9.5)
        if i < 2:
            arrow((x - 15, 270), (x - 74, 270), c=red)
    arrow((188, 270), (151, 270), c=red)
    right(142, 273, "Return (2, 0)", "Bold", 10.1, red)


def writers():
    for row, b in enumerate((0, 1)):
        y = 213 + row * 59
        text(64, y + 4, "Write " + str(b), "Bold", 11, ink)
        for i, (leftbit, rightbit, head) in enumerate([(0, 0, 0), (1, 0, 1), (1, b, 0)]):
            x = 146 + 83 * i
            for j, digit in enumerate((leftbit, rightbit)):
                xp = x + 23 * j
                box(xp, y - 11, 22, 24, white, 2, stroke=red if j == head else rule, th=1.3)
                center(xp + 11, y + 5, str(digit), "Mono", 11.5, red if j == head else ink)
            if i < 2:
                arrow((x + 52, y), (x + 74, y), c=gray, th=1.1, head=4.6)
        right(484, y + 4, WRITERS[row] + " calls", "Title", 13, teal)


def window():
    for i, ch in enumerate(WINDOW):
        x = 86 + 42 * i
        c = teal if i < 5 else red
        box(x - 18, 244, 36, 37, white, 2, stroke=c)
        center(x, 267, ch, "Mono", 15, c)
        center(x, 301, str(i - 5), "Mono", 9.5, gray)
    for x, t, c in [(169, "Program book", teal), (381, "Input", red)]:
        center(x, 229, t, "Bold", 10.8, c)
    arrow((296, 203), (296, 238), c=red)


def tags():
    tag(62, 205, "RULES")
    for j, t in enumerate(("1 gives 2", "2 gives 2 3", "3 halts")):
        center(183 + j * 125, 205, t, "Bold", 11.3, ink)
    line(62, 220, 490, 220)
    for i, word in enumerate(((2, 2, 2), (2, 2, 3), (3, 2, 3))):
        y = 249 + i * 54
        text(65, y + 4, ("Start", "After one", "After two")[i], "Bold", 10.5, gray)
        for j, letter in enumerate(word):
            x = 169 + j * 45
            if i < 2:
                c = red if j < 2 else teal
            else:
                c = red if j == 0 else navy
            box(x - 15, y - 13, 30, 26, white, 3, stroke=c)
            center(x, y + 4, str(letter), "Mono", 12, c)
        if i < 2:
            line(154, y + 16, 229, y + 16, red, 1.1)
            arrow((259, y + 15), (259, y + 24), (169, y + 24), (169, y + 38), c=teal, th=1.2, head=4)
            text(312, y + 4, "Delete two, append 2 3", "Bold", 10.6, ink)
        else:
            text(312, y + 4, "Rule 3 ends the run", "Bold", 10.6, red)


def stock():
    for i, (x, t) in enumerate(
        [(156, "M-18    /    Mixed loads"), (392, "M-56    /    Two usable paths")]
    ):
        center(x, 203, t, "Bold", 10.8)
    line(272, 194, 272, 322)
    for i, x in enumerate((99, 207)):
        for j, who in enumerate(("ch", "hc")[i]):
            marble(x - 10 + 20 * j, 232, 8.6, who)
        arrow((x, 246), (x, 257), c=gray, head=4)
        cup(x, 274, 1.25)
        center(x, 313, "Control first" if i == 0 else "Helper first", "Bold", 9.7, ink)
    marble(316, 240, 9)
    marble(339, 240, 9, "h")
    line(304, 251, 353, 251, gray, 1.6)
    arrow((353, 251), (391, 251), (456, 269), c=red, th=1.5, dash=(3, 3))
    arrow((353, 251), (353, 294), (394, 294), c=teal, th=1.5, dash=(3, 3))
    text(461, 272, "F7?", "Bold", 10.3, red)
    text(401, 298, "H7?", "Bold", 10.3, teal)
    center(392, 223, "Common feed", "Sans", 10.1, ink)


def trials():
    table(
        296,
        [56, 150, 213, 284, 406],
        [("Program", "Input", "Output", "Room calls", "Pending"), *TRIALS],
        ht=21,
    )


def flag():
    """A worked query computed from the ten triples in the actual Lean flag."""
    import flag_audit

    initial, wires, send, ask = flag_audit.parse(ROOT.parent / "universality" / "Flag.lean")
    route, target, restored = flag_audit.trace(wires, ask[0], initial[1])
    assert (target, restored) == (3335, initial[0])
    assert route == [0, 13, 14, 3, 15, 12]
    # The same query accounts for the extra traversal in the first writer.
    set_path, _, _ = flag_audit.trace(wires, send, initial[0])
    miss, _, _ = flag_audit.trace(wires, ask[0], initial[0])
    assert (len(set_path), len(miss), len(route)) == (18, 10, 6)
    visit = len(set_path) + 1 + len(route)
    costs = [visit + i * len(miss) for i in range(4)]
    first, _, read, restore = costs
    halt = read + restore
    assert [int(WRITERS[bit]) for bit in (0, 1)] == [first + read + restore + halt, first + read + halt]
    bits = initial[1].copy()
    rows = [("Port", "Room", "Call", "Bit before", "Bit after", "Next port")]
    for i, port in enumerate(route):
        site, through = divmod(port, 2)
        old = bits[site]
        bits[site] ^= 1
        nxt = wires[site][2 if through else old]
        name = "T" if through else "S"
        rows.append(tuple(map(str, (port, site, name, old, 1 - old, nxt))))
        x = 83 + i * 65
        token(x, 251, str(port), red if through else teal, 14)
        center(x, 287, name, "Bold", 11, red if through else teal)
        arrow((x + 18, 251), (x + 45, 251), c=gray, th=1.15)
    text(458, 254, "Hit 0", "Bold", 10.5, red)
    assert bits == restored
    table(328, [53, 111, 177, 242, 333, 424], rows, ht=22, sz=10.6)


def programs():
    """Read lengths from the evaluated books, not from the layout."""
    records = (ROOT.parent / "universality" / "verification.log").read_text(encoding="utf8").splitlines()
    lengths = [
        tuple(map(int, r.strip("()").split(", ")[:2]))
        for r in records
        if r.startswith("(") and ", 60, " in r
    ]
    assert lengths == [(13351, 60), (13605, 60), (12440, 60)]
    for x, lab in ((133, "Program"), (278, "Input"), (434, "Outcome")):
        center(x, 14, lab, "Bold", 10.5, gray)
    for i, (n, m) in enumerate(lengths):
        y = 41 + 37 * i
        x = 219 - 150 * n / max(row[0] for row in lengths)
        box(x, y - 12, 219 - x, 24, teal, 2)
        center((219 + x) / 2, y + 3.7, f"{n:,} symbols", "Bold", 10.7, white)
        box(227, y - 12, 100, 24, pale, 2)
        center(277, y + 3.7, "60 symbols", "Bold", 10.7)
        arrow((338, y), (375, y), c=ink, th=1.35)
        marble(352, y, 7.9)
        if i < 2:
            for j, ch in enumerate(("1", str(i))):
                box(391 + 24 * j, y - 12, 21, 24, white if j == 0 else red, 2, stroke=red)
                center(401.5 + 24 * j, y + 4, ch, "Mono", 12.2, red if j == 0 else white)
            text(447, y + 4, "Halts", "Bold", 10.5)
        else:
            text(388, y + 4, "Runs forever", "Bold", 11, red)
    arrow((222, 5), (222, 23), c=red, th=1.6)
    line(222, 26, 222, 132, red, 0.8, (1, 2))


def merge():
    for y, t in [(333, "State A"), (398, "State B")]:
        text(78, y + 4, t, "Bold", 10.8)
        arrow((137, y), (161, y), (204, 365), c=red)
    dot(205, 365, 3, ink)
    arrow((206, 365), (273, 365), c=ink)
    marble(237, 365, 8.2)
    rocker(298, 365, 1.17, 1)
    center(297, 401, "Bit 0", "Bold", 10.4, teal)
    arrow((322, 365), (349, 339), (390, 339), c=teal)
    arrow((322, 365), (349, 391), (390, 391), c=gray, th=1.1, dash=(3, 3))
    text(399, 342, "Read 0", "Bold", 10.7, teal)
    text(399, 394, "Read 1", "Bold", 10.7, gray)
    center(236, 327, "Shared inlet", "Sans", 10.1, gray)


PLATES = [
    (merge, 312, 414),
    (programs, 0, 136),
    (counter, 0, 150),
    (wraps, 0, 115),
    (prefix, 306, 421),
    (identity, 0, 145),
    (lever, 185, 334),
    (room, 184, 479),
    (meetings, 171, 347),
    (cost, 531, 598),
    (copies, 0, 143),
    (selector, 214, 353),
    (loads, 188, 349),
    (caller, 206, 303),
    (writers, 188, 296),
    (window, 193, 313),
    (tags, 190, 380),
    (stock, 187, 328),
    (trials, 278, 393),
    (flag, 230, 472),
]


def check_bridge():
    """Check the bank sizes from the table, then replay both paths on the literal wires."""
    import audit

    # The high write must remember whether a low write still lies ahead.
    assert audit.SYMBOLS == "0y1A"
    high, low = set(), set()
    for symbol, commands in audit.PRINTED.items():
        for command in commands:
            if command == "HALT":
                continue
            target = command[1:]
            change = audit.SYMBOLS.index(symbol) ^ audit.SYMBOLS.index(command[0])
            if change & 2:
                high.add((target, bool(change & 1)))
            if change & 1:
                low.add(target)
    assert high == {("L3", True), ("R2", True), ("R6", False)}
    assert low == {"L1", "L3", "L4", "R2", "R5", "R6", "R7"}

    def size(readers, writes):
        return 2 * readers * ((readers - 1) + 2 * readers + len(writes))

    wires, banks, entries, _ = audit.parse(audit.locate(None))
    split = size(7, high)
    assert (split, size(14, low)) == (322, 1344)
    assert split + size(14, low) == len(wires) == 1666
    columns = list(zip(*banks))
    assert columns[:split].count((0, 0, 1, 1)) == 14
    assert columns[split:].count((0, 1, 0, 1)) == 28
    assert columns.count((1, 1, 1, 1)) == 1624

    # At every checkpoint compare all room bits, including all auxiliaries.
    ready = dict(zip(audit.SYMBOLS, banks))

    def follow(port, phases):
        bits = ready["A"].copy()
        for calls, high_bank, symbol, destination in phases:
            for _ in range(calls):
                assert 0 <= port < audit.BOUNDARY
                assert (port // 2 < split) == high_bank
                port = audit.advance(wires, bits, port)[-1]
            assert bits == ready[symbol] and port == destination

    assert (entries[1], entries[6]) == (45, 13)
    assert (audit.EXITS[3339 - audit.BOUNDARY], audit.EXITS[3337 - audit.BOUNDARY]) == ("R6", "R2")
    follow(entries[1], [(264, True, "A", 693), (652, False, "A", 89), (154, True, "y", 3339)])
    follow(
        entries[6],
        [(264, True, "A", 673), (652, False, "A", 21), (154, True, "y", 689), (364, False, "0", 3337)],
    )


def check_sources(source):
    """Catch a moved source file or a renamed theorem before publication."""
    for target in re.findall(r'#link\s*\(root\s*\+\s*"([^"]+)"', source):
        path = ROOT.parent / target.partition("#")[0]
        if not path.is_file():
            raise FileNotFoundError(path)
    locations = {"u": ROOT.parent / "universality", "ob": ROOT}
    for group, file, names in re.findall(r'#(ob|u)\("([^"]+)",\s*"([^"]+)"\)', source):
        path = locations[group] / f"{file}.lean"
        code = path.read_text(encoding="utf8")
        for name in names.split(" · "):
            short = name.rsplit(".", 1)[-1]
            if f"theorem {short} " not in code:
                raise ValueError(f"{path.name} is missing {name}")


def main():
    sys.path.insert(0, str(ROOT.parent / "universality"))
    check_bridge()
    with TemporaryDirectory() as directory:
        draft = Path(directory)
        paper = draft / "paper.typ"
        source = (ROOT / "paper.typ").read_text(encoding="utf8")
        check_sources(source)
        paper.write_text(source, encoding="utf8")
        for draw, top, bottom in PLATES:
            with plate(draft / f"{draw.__name__}.pdf", top, bottom):
                draw()
        pdf, warnings = typst.compile_with_warnings(
            str(paper), timestamp=0, ignore_system_fonts=True, font_paths=[str(FONT)]
        )
        if warnings:
            raise ValueError([str(w) for w in warnings])
        (ROOT / "Two-Meetings.pdf").write_bytes(pdf)


if __name__ == "__main__":
    main()
