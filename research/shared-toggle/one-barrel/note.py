"""Build the illustrated second edition. Run python3 note.py from this folder."""

import sys

sys.dont_write_bytecode = True

import replay
from drawing import (
    ROOT,
    L,
    M,
    R,
    W,
    aqua,
    arrow,
    blend,
    box,
    butter,
    cap,
    center,
    cup,
    diamond,
    dot,
    flame,
    footer,
    gray,
    heading,
    ink,
    lean,
    line,
    marble,
    navy,
    panel,
    paper,
    para,
    red,
    right,
    rocker,
    rule,
    save,
    shape,
    table,
    tag,
    teal,
    text,
    title,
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


def cover():
    heading(1, "", "Two Meetings", cover=True)
    box(0, 0, W, 427, navy)
    text(L, 39, "UNIVERSAL MARBLE COMPUTER", "Mono", 9.4, aqua)
    right(R, 39, "RESEARCH PAPER   /   02", "Mono", 9.4, aqua)
    line(L, 53, R, 53, blend(navy, aqua, 0.32))
    text(L - 2, 116, "Two Meetings", "Title", 48, paper)
    text(L, 150, "One-inlet levers and universal marble computation", "Roman", 17.1, paper)
    # A time-expanded diagram. Each vertical section is a single instant.
    for x in (103, 276, 449):
        line(x, 198, x, 367, blend(navy, paper, 0.17), 0.7, (2, 4))
    for y, c in [(224, flame), (335, aqua)]:
        pts = [(103, 281), (131, 281, 166, y, 224, y), (328, y), (386, y, 421, 281, 449, 281)]
        shape(pts, stroke=blend(navy, c, 0.25), th=9)
        shape(pts, stroke=c, th=1.6)
        arrow((338, y), (352, y + (2 if y == 224 else -2)), c=c, head=5)
    # The data lever crosses only the lower path.
    line(253, 336, 300, 323, aqua, 7)
    line(276, 330, 271, 315, aqua, 6)
    dot(276, 330, 6, navy, butter, 1.4)
    dot(276, 330, 1.8, butter)
    for x in (103, 449):
        dot(x, 281, 40, navy, blend(navy, butter, 0.58), 0.8)
        shape([(x - 32, 269), (x - 24, 303), (x + 24, 303), (x + 32, 269)], stroke=butter, th=3.2)
        line(x - 35, 269, x - 29, 269, butter, 3.1)
        line(x + 29, 269, x + 35, 269, butter, 3.1)
        marble(x - 13, 282, 13.1)
        marble(x + 13, 288, 13.1, "h")
    marble(220, 224, 15)
    marble(315, 335, 14.7, "h")
    center(276, 201, "CONTROL", "Mono", 9.7, flame)
    center(276, 294, "One flip", "Italic", 15, paper)
    center(276, 368, "HELPER", "Mono", 9.7, aqua)
    for x, num, lab in [(103, "01", "First release"), (449, "02", "Second release")]:
        center(x, 220, num, "Mono", 11, butter)
        center(x, 348, lab, "Bold", 11.2, paper)
    center(M, 405, "One barrel, shown twice. Time runs from left to right.", "Sans", 10.6, paper)
    tag(L, 459, "A CONDITIONAL CONSTRUCTION FOR VTECH MARBLE RUSH")
    y = para(
        489,
        "A lever remembers which way the last marble went. Our computer needs a little more. It must sometimes change that memory and go on its way without taking either of the lever’s two exits.",
        s=12.2,
        lead=18,
    )
    y = para(
        y + 9,
        "Give the traveller a helper. The two marbles meet in a tipping barrel, separate, and meet there again. On the way back, only the helper crosses the lever. The second meeting tells the traveller that the change has taken place.",
        s=12.2,
        lead=18,
    )
    para(
        y + 10,
        "We prove in Lean that this arrangement implements a shared switch and transfers two universality constructions to an extensible marble run. The proof assumes precise laws for the parts. Whether the commercial pieces realize them remains open.",
        s=11.2,
        lead=16.3,
        limit=677,
    )
    footer(
        "one-barrel/README.md", "Reader’s guide", "Second edition   /   December 2026   /   Lean 4.24.0"
    )


def bit():
    heading(2, "The problem", "A bit with two callers")
    para(
        118,
        "Watch a marble fall into the green lever. If its predecessor went right, the lever now flips left and the marble goes left. The next marble goes right. We shall name the bit after the side the next marble will take.",
        limit=161,
    )
    panel(181, 341)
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
        center(x, 322, "Next bit  " + b, "Mono", 10, teal)
        if i < 2:
            arrow((x + 64, 244), (x + 86, 244), c=gray, th=1.2)
    cap(
        359,
        "Fig. 1    The observed rule of the green lever. A downward tilt marks the previous exit. The lone inlet gives a marble no choice about which state it will read.",
        limit=381,
    )
    title(413, "Two ways to use the same memory")
    para(
        438,
        "A sense call S takes the branch named by the old bit. A through call T always comes out at a third port. Both complement the bit. The two calls belong to the surrounding assembly. Every lever inside still has just one mouth.",
        limit=496,
    )
    table(
        503,
        [56, 151, 244, 368],
        [
            ("Bit before", "Call", "Control exits at", "Bit after"),
            ("0", "S", "Left", "1"),
            ("1", "S", "Right", "0"),
            ("0", "T", "Through", "1"),
            ("1", "T", "Through", "0"),
        ],
        ht=18,
        sz=10.4,
    )
    title(607, "A test one can do by hand")
    para(
        632,
        "Start at zero. Send S then T. The control goes left on S. Exchange the calls. Now T has already changed the bit when S arrives, so S goes right. Both orders restore zero. We will use this difference on page 9.",
        limit=683,
    )
    lean("OneBarrel", "direction", "Fig. 1   /   The bit is the next exit, with left equal to zero.")


def room():
    heading(3, "The construction", "The wiring of one room")
    para(
        117,
        "There is one travelling control marble for the whole board. For now, leave one helper in each room. A sorter routes each kind to a fixed outlet, even in a mixed burst. We draw the control in striped orange and a helper in plain green.",
        limit=160,
    )
    panel(180, 492)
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
    cap(
        511,
        "Fig. 2    Follow a letter to its piece. All four dark B terminals lead back to the one barrel. Each phase lever starts by sending left. Labels 1st and 2nd show the outlets it uses in succession. The drawing specifies connections and omits supports, lifts and track lengths.",
        limit=558,
    )
    title(583, "Start at S, then try T")
    y = para(
        608,
        "From S the control visits the data lever D. Whichever arm it takes, its sorter lets it leave on that side. The helper stays home.",
    )
    para(
        y + 3,
        "From T the control tips B with the waiting helper. X separates them. Each now encounters a private lever, C for the control and H for the helper. Trace only their first turns. Both paths lead back to B.",
        limit=683,
    )
    lean(
        "OneBarrel",
        "moveC  /  moveH  /  tick",
        "One barrel, three sorters and three single-inlet levers.",
    )


def causal():
    heading(4, "The local theorem", "What the second meeting proves")
    para(
        119,
        "The control may get back to the barrel almost immediately. What prevents it from leaving while the helper is still on its way to the data lever?",
        limit=148,
    )
    panel(164, 357)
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
    cap(
        376,
        "Fig. 3    Time runs rightward. Each row gives a local order, and either marble may lead. B waits for both. Beyond the last column C sends the control out and H returns the helper to B.",
        limit=408,
    )
    title(437, "Lemma 1    The flip lies strictly between the releases")
    y = para(
        462,
        "On the first release C sends the control back to B. H sends the helper to D. Each arm of D has a sorter, and both return the helper to B. The helper therefore flips D exactly once before it can rejoin the control.",
    )
    y = para(
        y + 5,
        "The barrel holds either marble alone. Its next release must follow the flip. On this second visit C sends the control out. H can only send the helper home. This last turn may still be pending when the control leaves.",
        limit=573,
    )
    line(L, 585, R, 585)
    tag(L, 606, "WHAT LEAN RECORDS")
    para(
        629,
        "An observer keeps only releases and contacts at D. For every possible ordering it sees exactly one control flip on S. On T it sees release, helper flip, release, in that order. It even checks the arm taken. A proof of the final bit alone would also have allowed three flips.",
        limit=681,
    )
    lean("OneBarrel", "meetings", "The observer reads successive positions. It never steers a marble.")


def short_and_long():
    # Select actual extremal paths, then use the resulting state for the next call.
    first = min(replay.histories(["BB000"]), key=len)
    second = max(replay.histories(["B" + first[-1][1:]]), key=len)
    for path in (first, second):
        replay.audit_path("T", path[0][1:], path)
    assert [len(p) - 1 for p in (first, second)] == [10, 14] and second[-1][1:] == "B000"
    return first, second


def cost():
    heading(5, "Immediate reuse", "The two missing contacts")
    para(
        118,
        "Stop the moment the control comes out. It is tempting to put the helper back in B. That would silently supply work the machine still has to do.",
        limit=153,
    )
    panel(163, 278)
    for x, t, loc, b in [
        (125, "At the sorter", "X", 2),
        (276, "At its lever", "H", 1),
        (427, "Home", "B", 0),
    ]:
        center(x, 186, t, "Bold", 10.6)
        if b == 2:
            diamond(x, 223, loc)
        elif b == 1:
            rocker(x, 224, 0.95, 0)
        else:
            cup(x, 222)
        marble(x - 24, 218, 6, "h")
        center(x, 260, f"d = {b}", "Mono", 11.5, teal)
        if b:
            arrow((x + 33, 221), (x + 104, 221), c=teal)
    cap(
        296,
        "Fig. 4    At a checkpoint the helper owes d more contacts. At X or H its lever still owes a right turn. The only possible continuation goes home, without touching D.",
        limit=318,
    )
    title(349, "Lemma 2    The next call can begin at once")
    y = para(
        373,
        "Another S goes straight to D, which the helper has finished with. Another T has to wait for the helper to get home. Thus all three positions are safe. Together with the two data tilts they give six possible checkpoints.",
        limit=414,
    )
    y = para(
        y + 3,
        "An S costs two contacts, at D and an arm sorter. Each release on T costs five, counting the barrel, two sorts at X and two private turns. Its first circuit also uses D and an arm sorter. So T costs twelve. If n contacts occur before exit,",
        limit=486,
    )
    center(M, 509, "n + work left over  =  cost of this call + work inherited", "Title", 13.1, teal)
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
    cap(
        608,
        "Fig. 5    Two consecutive through calls, starting at rest. Each B is a release. Every other mark is a contact by the marble shown. The two missing green contacts in the first row open the next.",
        limit=632,
    )
    para(
        652,
        "The unfinished work cancels between calls. With no intervening idle time, counting the last return gives exactly two contacts per S and twelve per T.",
        limit=680,
    )
    lean("OneBarrel", "reuse_cost", "The fourteen-contact bound is attained by the second row.")


def loads():
    heading(6, "The release law", "How heavy is enough?")
    para(
        118,
        "A real barrel might need more than two marbles. Let each room keep m helpers, with m positive. We need every proper part of the group to wait. The barrel must tip exactly when the control and all m helpers are together.",
        limit=159,
    )
    panel(176, 353)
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
    cap(
        372,
        "Fig. 6    Three critical loads when m = 3. Each label gives the number of controls first and helpers second. The barrel must empty completely and recover on its own after release.",
        limit=408,
    )
    title(435, "Lemma 3    Three loads suffice under monotonicity")
    y = para(
        461,
        "Suppose the trigger depends only on the two counts and adding a marble cannot turn it off. Then it suffices to check the full group and the two loads obtained by removing a single marble of either kind.",
    )
    para(
        y + 5,
        "Indeed, a proper load either has no control or lacks at least one helper. It is contained in one of the two loads that must wait. Monotonicity forces it to wait too. Necessity follows by testing the three loads themselves.",
        limit=571,
    )
    tag(L, 589, "AN EXAMPLE WITH ADDITIVE WEIGHTS")
    para(
        614,
        "Suppose the control weighs two units, each helper one, and the threshold is five. The left and middle loads weigh three and four. Only the right one reaches five. More generally, if the control is at least as heavy as a helper and too light to tip B alone, choose the least m that reaches threshold.",
        limit=681,
    )
    lean(
        "Load",
        "three_loads  /  additive_exact",
        "The hardware must still justify a model based on counts.",
    )


def selector():
    heading(7, "Scaling the room", "One helper from any group")
    para(
        118,
        "If two helpers went to H, they would take different routes. On each release we must choose exactly one, returning the others to B. The wiring is given by the binary expansion of m minus one.",
        limit=164,
    )
    panel(182, 363)
    tag(61, 205, "THREE HELPERS     /     3 − 1 = 10 IN BINARY")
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
    cap(
        380,
        "Fig. 7    Every lever initially sends left. Right carries to the next lever, and the last right goes to H. Left on a 1 goes to B. Left on a 0 goes back to the first lever. With one helper the chain is empty.",
        limit=424,
    )
    table(
        445,
        [54, 143, 242, 343],
        [
            ("Visit", "First lever", "Second lever", "Where it goes"),
            ("1", "Left", "—", "Barrel"),
            ("2", "Right", "Left", "Back to the start"),
            ("3", "Left", "—", "Barrel"),
            ("4", "Right", "Right", "Helper lever H"),
        ],
        ht=19,
        sz=10.25,
    )
    title(564, "Lemma 4    The last carry restores the chain")
    y = para(
        588,
        "First follow one trip at a time. An empty chain selects immediately. Let r count the returns to B before a chain resets on its final carry. Append a digit d. The old carry now takes the new lever’s left exit, adding d returns to B.",
    )
    para(
        y + 4,
        "Run the old cycle once more. Its carry now goes right and selects. The new count is 2r + d, just the rule for appending a binary digit. Thus m minus one go home and one reaches H. All levers are ready again.",
        limit=681,
    )
    lean(
        "Selector",
        "cycle  /  count  /  select_one",
        "A recycled helper accounts for the fourth visit by three marbles.",
    )


def order():
    heading(8, "Overlapping arrivals", "Why the order does not matter")
    para(
        118,
        "The table on page 7 followed one marble at a time. In a run with several helpers the second lever might turn while the first receives a fresh arrival. We must show that every such run ends, with exactly the same result.",
        limit=160,
    )
    panel(179, 343)
    # Local diamond of two enabled levers.
    for x, y, label in [(157, 202, "u"), (86, 261, "v"), (228, 261, "w"), (157, 320, "z")]:
        token(x, y, label, navy, 10)
    for x, y, u, v, lab, col in [
        (147, 211, 96, 251, "i", red),
        (168, 211, 218, 251, "j", teal),
        (96, 271, 147, 311, "j", teal),
        (218, 271, 168, 311, "i", red),
    ]:
        arrow((x, y), (u, v), c=col)
        center((x + u) / 2 + (-10 if x + u < 314 else 10), (y + v) / 2 + 3, lab, "Italic", 13, col)
    tag(275, 209, "TWO POSSIBLE CONTACTS")
    para(
        233,
        "At different levers, turning i then j gives the same state z as turning j then i. Each consumes a marble already waiting there. If both are at one lever, the two helpers are interchangeable.",
        x=275,
        w=214,
        s=10.5,
        lead=15.4,
        limit=326,
    )
    cap(
        362,
        "Fig. 8    A state specifies every lever orientation and the count at every port. Two distinct enabled moves can be completed in either order, including when their outgoing tracks meet.",
        limit=396,
    )
    title(425, "Lemma 5    Every order finishes in the same number of contacts")
    y = para(
        449,
        "Take the finite serial execution. An enabled contact must eventually occur there, since it stays enabled until used. Move its first occurrence to the front by exchanging adjacent contacts as in Fig. 8. The remaining execution is one step shorter. Induct on its length. This proves termination as well as agreement.",
    )
    para(
        y + 4,
        "Selection must come last. A final left turn would leave its lever unrestored. A final right turn would leave a marble awaiting the next contact. Only delivery into the selected outlet can complete the execution.",
        limit=578,
    )
    tag(L, 596, "THE EXACT COST")
    para(
        619,
        "Each extra lever doubles the number of trips. All but the last end in a left turn. Pair each left with a right and add one final delivery. For k levers the count is",
        limit=655,
    )
    center(M, 670, "2(2ᵏ − 1) + 1 = 2ᵏ⁺¹ − 1     •     seven contacts in Fig. 7", "Symbols", 11.8, teal)
    lean(
        "SelectorFlow",
        "exact_orders  /  selection_last",
        "Selector work grows at most linearly with the group size.",
    )


def bound():
    heading(9, "An obstruction", "Can waiting replace sorting?")
    para(
        118,
        "Consider a finite room in which every piece has a fixed sequence of destinations, indexed by departure number. A lever alternates. A barrel with one spout always sends to the same place, however it chooses when and whom to release.",
        limit=167,
    )
    title(200, "Proposition    The shared switch is impossible in this class")
    para(
        225,
        "Assume the room conserves marbles and holds at most h after each call. Start two trials with the same inventory and tilts. Supply the same number of marbles at each input. Count only positive excesses of the first trial over the second.",
        limit=275,
    )
    panel(294, 433)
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
    cap(
        452,
        "Fig. 9    Cancel the shorter departure prefix at every piece. An extra departure can pay for at most one extra arrival. Merging routes can only decrease the sum of positive excesses.",
        limit=484,
    )
    y = para(
        511,
        "Let D sum excess departures, I sum internal arrival excesses and X count the excess at the left exit. Fig. 9 gives the first inequality below. Conservation at each site gives the second, since a site can also spend stock the second run leaves there.",
        limit=567,
    )
    center(M, 590, "X + I  ≤  D  ≤  h + I", "Symbols", 16, teal)
    para(
        619,
        "Cancel I. Now compare repeated ST with repeated TS from zero. Each pair contributes one left exit in the first trial and none in the second. After h + 1 pairs this violates X ≤ h. A material sorter escapes the argument because its next destination depends on the marble.",
        limit=681,
    )
    lean(
        "Balance", "excess  /  no_shared", "The obstruction concerns this interface with no stray exits."
    )


def projection():
    heading(10, "Composition", "Erase only the return trips")
    para(
        118,
        "The control may cross thousands of rooms before coming back to this one. How can we replace a switch at every address without having to study every combination of helpers in flight?",
        limit=159,
    )
    panel(175, 369)
    # Draw a commuting square. The change in visible bits is the same in both rows.
    for x, v, stage in [(149, "0", "At X"), (403, "1", "Home")]:
        for y in (227, 329):
            for i, b in enumerate(("1", v, "0", "1")):
                color = teal if i == 1 else ink
                box(x - 53 + 27 * i, y - 13, 24, 26, white, 2, stroke=color, th=1.7 if i == 1 else 0.7)
                center(x - 41 + 27 * i, y + 4, b, "Mono", 11.5, color)
        center(x, 201, "Helper   /   " + stage, "Bold", 10)
        arrow((x, 248), (x, 308), c=gray, th=1.35)
        text(x + 10, 281, "Project", "Bold", 9.7, gray)
    for y, t, c in [(227, "One room call S", red), (329, "One ideal step", teal)]:
        arrow((218, y), (331, y), c=c)
        center(M, y - 10, t, "Bold", 10.3, c)
    center(M, 280, "Same exit, same bits", "Italic", 12.4, ink)
    cap(
        389,
        "Fig. 10    An S call at the second bit, with time for the old helper to get home. Only four bits are drawn. The projection keeps the control position and every bit. It forgets the stage of each return.",
        limit=425,
    )
    title(451, "Lemma 6    Every completed call agrees with one ideal step")
    y = para(
        476,
        "Keep the full state until the control leaves. Inactive helpers can finish returning without changing data. In the active room Lemmas 1 and 2 give the required bit and outlet. The outlet alone selects the next wire.",
    )
    y = para(
        y + 4,
        "For a batch, Lemmas 3–5 justify replacing the selector run by one delivery to H. Others are already committed to B. A later release must wait for all arrivals. The twelve-event count treats the entire selection as a single delivery.",
    )
    para(
        y + 4,
        "Induct on the number of calls. At a terminal neither description can move again. Thus any two valid implementations on the same wires agree at every checkpoint, even if their group sizes, orders and unfinished returns differ.",
        limit=681,
    )
    cap(
        660,
        "Model assumptions    Deliveries are finite and lossless. Levers keep their settings. A full barrel empties and resets automatically. The schedule can change the order of enabled contacts only.",
        limit=685,
    )
    lean(
        "OneBarrelNetwork",
        "project  /  agreement",
        "The two descriptions agree on the whole store at each checkpoint.",
    )


def direct():
    heading(11, "First proof   /   Direct compilation", "How a read becomes a write")
    para(
        118,
        "A deterministic binary Turing machine has a row of bits and a head in one of finitely many states. On reading a bit it either halts or writes a bit, moves one square and enters another state. Give each square the same circuit.",
        limit=164,
    )
    panel(181, 367)
    tag(62, 202, "A    /    REMEMBER THE CALLER")
    text(61, 231, "Caller 2", "Bold", 10.7, red)
    arrow((104, 228), (141, 228), c=red)
    token(157, 228, "2", red, 11)
    arrow((172, 228), (242, 228), c=red)
    center(205, 218, "Set flag", "Bold", 9.5, red)
    token(259, 228, "S", navy, 12)
    arrow((274, 228), (438, 228), (438, 270), (401, 270), c=red)
    center(360, 217, "Read 1, leave 0", "Bold", 10.1, red)
    for i, x in enumerate((383, 293, 203)):
        token(x, 270, str(i), teal if i == 2 else gray, 12)
        center(x, 295, "Hit" if i == 2 else "Miss", "Bold", 9.5)
        if i < 2:
            arrow((x - 15, 270), (x - 74, 270), c=red)
    arrow((188, 270), (151, 270), c=red)
    right(142, 273, "Return (2, 1)", "Bold", 10.1, red)
    line(62, 307, 490, 307)
    tag(62, 327, "B    /    CHOOSE THE WRITE")
    text(62, 350, "Want 0?  Continue.", "Bold", 11.5, teal)
    text(244, 350, "Want 1?  Visit again to restore it.", "Bold", 11.5, teal)
    cap(
        387,
        "Fig. 11    The two ideas in one call. A shared inlet forgets the caller, so the caller leaves a flag. Reading changes the bit, so writing its complement is already done.",
        limit=421,
    )
    title(445, "Theorem 1    Each binary machine has a direct circuit")
    y = para(
        470,
        "Each state has two numbered callers. The first sets its flag before all paths merge at S. The exit chooses a scan lane for the old bit. Test flags in order until the one set flag is found and cleared. The return wire now identifies both the caller and the symbol.",
    )
    y = para(
        y + 4,
        "Each flag has two copies, one per scan lane, made from ten shared switches in all. A miss restores a clear flag. A hit clears both copies. If the desired bit equals the old bit, the second caller makes a correcting visit. A halt always makes this correction.",
    )
    para(
        y + 4,
        "This gives a positive, finite path for each instruction. Strip off the first such path repeatedly. A terminal can only be the prescribed halt. Its label recovers the absolute head and state, and the data switches give the tape.",
        limit=683,
    )
    cap(
        661,
        "For n states, two flags per state and one data room give 20n + 1 rooms per square. Each correction returns on the opposite lane, so the wire can recover the original instruction.",
        limit=682,
    )
    lean(
        "OneBarrelBatch", "Group.direct", "Appendix A follows a complete query through a ten-room flag."
    )


def fixed():
    heading(12, "Second proof   /   A stored program", "One line for every program")
    para(
        118,
        "The direct circuit builds the program into the wires. Can we leave every connection in place and change the program simply by setting switches? The second construction does exactly that.",
        limit=160,
    )
    panel(177, 340)
    tag(61, 199, "THE FIXED INTERPRETER")
    for i, ch in enumerate(WINDOW):
        x = 86 + 42 * i
        c = teal if i < 5 else red
        box(x - 18, 244, 36, 37, white, 2, stroke=c)
        center(x, 267, ch, "Mono", 15, c)
        center(x, 301, str(i - 5), "Mono", 9.5, gray)
    for x, t, c in [(169, "Program book", teal), (381, "Input", red)]:
        center(x, 229, t, "Bold", 10.8, c)
    arrow((296, 203), (296, 238), c=red)
    center(276, 325, "Head at 0     /     Same inlet for every program", "Mono", 9.4)
    cap(
        360,
        "Fig. 12    The actual inscription for the first writer on page 13. The program ends at −1 and the data start at zero. Each four-symbol square has 1,666 rooms. Blank squares repeat in both directions.",
        limit=397,
    )
    title(427, "Theorem 2    A fixed extensible line is universal")
    y = para(
        453,
        "Assume the component laws and finite, lossless delivery along fixed tracks. Choose a suitable helper count once. For every deterministic binary machine and every finitely supported input there is a finite inscription on this one line. Under every allowed schedule it halts exactly when the machine halts.",
    )
    y = para(
        y + 4,
        "The companion proof first encodes the two sides of the tape by two binary integers. A tag system deletes two letters and appends a word chosen by the first. It simulates each source move. Minsky’s seven-state, four-symbol machine reads the tag rules from the book. Its 28 cases are verified on the same repeated circuit.",
    )
    para(
        y + 4,
        "Lemma 6 transports each call. At halt the decoder recovers the source state, scanned symbol and tape relative to the head. In the other direction every halt reflects a source halt. A divergent source supplies arbitrarily long runs.",
        limit=681,
    )
    cap(
        658,
        "Every finite prefix fits a sufficiently wide strip. All wider strips reproduce it. Running off either edge is a distinct outcome, and neither overflow can be mistaken for a halt.",
        limit=684,
    )
    lean(
        "OneBarrelBatch",
        "Group.universal",
        "Appendix B follows a tag program through the seven-state machine.",
    )


def evidence():
    heading(13, "Worked examples", "Read the tape after the halt")
    para(
        118,
        "Begin with an all-zero tape. Write a one at the origin, move right, write a chosen bit and return to halt over the one. Which of the two writers takes longer?",
        limit=161,
    )
    panel(173, 310)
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
    cap(
        328,
        "Fig. 13    Direct compilation. The dark orange border marks the head. Changing zero to one saves a visit. The 55-call difference comes entirely from that omitted correction.",
        limit=361,
    )
    title(388, "A second experiment keeps the wiring fixed")
    para(
        412,
        "Here the inscription is a small hand-written tag program. Identity copies its input bit, and negation reverses it. All four runs use the same 393-square strip, launch point and decoder. The last column counts unfinished helper contacts.",
        limit=464,
    )
    table(
        490,
        [56, 150, 213, 284, 406],
        [("Program", "Input", "Output", "Room calls", "Pending"), *TRIALS],
        ht=21,
    )
    para(
        626,
        f"At the halt of the second run, {TRIALS[1][-1]} contacts remain. All of them return helpers. None can change the answer. The replay compares the full tape, position and control state, then checks the accounting identity on page 5.",
        limit=681,
    )
    footer(
        "one-barrel/results.txt",
        "results.txt",
        "Discrete replays with one helper per room. Pending work varies with the schedule.",
    )


def stock():
    heading(14, "The commercial question", "What would settle the VTech case?")
    para(
        118,
        "The green lever motivated the problem. The other parts are candidates. A magnetic pickup is useful only if both kinds of marble can continue on separate, repeatable routes. A tipping barrel must also know when to wait.",
        limit=166,
    )
    panel(181, 336)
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
    cap(
        354,
        "Fig. 14    Proposed tests with standard joints. Dashed paths are hypotheses. In configuration 6 of set 5716 a track under the cable suggests a possible catcher for the ordinary marble.",
        limit=394,
    )
    for y, label, t in [
        (
            420,
            "1   Can the barrel make both meetings?",
            "Use a stock metal-core control and ordinary helpers. Pause after each arrival. Try the control in every position in the stream, twice in succession. Record any early tip, incomplete discharge or failure to reset. A control that tips B alone can get out before D turns.",
        ),
        (
            517,
            "2   Can a mixed burst be separated?",
            "From the same feed, trace each material through the zipline assembly. Test a full discharge in both orders. A lost helper, missed pickup, manual reset or rejoined output defeats this use of the part.",
        ),
        (
            599,
            "3   Can a room be used again?",
            "Verify alternation with both materials. Close all lifts, merges and returns. Try ST, TS and TT from identical tilts. Require the original control at the correct exit, no human reset and all helpers retained. Then demonstrate a repeatable connection to neighbouring rooms.",
        ),
    ]:
        text(L, y, label, "Title", 12.6)
        para(y + 20, t, s=10.6, lead=14.8, limit=y + 70)
    footer(
        "one-barrel/README.md#decisive-stock-tests",
        "Stock test protocol",
        "No physical assembly or successful bench trial is claimed.",
    )


def flag():
    """A worked query computed from the ten triples in the actual Lean flag."""
    sys.path.insert(0, str(ROOT.parent / "universality"))
    import flag_audit

    initial, wires, _, ask = flag_audit.parse(ROOT.parent / "universality" / "Flag.lean")
    route, target, restored = flag_audit.trace(wires, ask[1], initial[1])
    assert (target, restored) == (3336, initial[0])
    assert route == [2, 5, 6, 1, 7, 4]
    heading(15, "Appendix A   /   The direct circuit", "Follow a flag for six calls")
    para(
        118,
        "How does the marked caller find its way out of the scan on page 11? Follow a query on lane 1 of a set flag. Rooms 0 and 1 hold its two copies. Rooms 2 through 9 are temporary memory, initially all ones.",
        limit=160,
    )
    panel(180, 319)
    tag(63, 204, "INLET PORTS IN ORDER     /     QUERY ON LANE 1")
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
    text(458, 254, "Hit 1", "Bold", 10.5, red)
    assert bits == restored
    cap(
        337,
        "Fig. 15    These are the ports in Flag.lean. At room i, port 2i is S and port 2i + 1 is T. Every visit changes a bit. The last S takes the left outlet, wired here to the lane-1 hit signal.",
        limit=374,
    )
    table(400, [53, 111, 177, 242, 333, 424], rows, ht=22, sz=10.6)
    title(580, "How to read the trace")
    para(
        605,
        "The first visit clears room 1. The fourth clears room 0. The two intervening visits turn off rooms 2 and 3, which the last two visits restore in reverse order. The other six rooms were never touched. The flag is clear, all temporary bits are ready, and the lane still carries the symbol the caller read.",
        limit=680,
    )
    lean(
        "Flag",
        "flagGraph  /  ask_ok",
        "The diagram is generated from the same outlet triples checked by Lean.",
    )


def tags():
    """Use the same three-rule book as the independent fixed-line replay."""
    heading(16, "Appendix B   /   The fixed interpreter", "Follow a program for two deletions")
    para(
        118,
        "Here is Minsky’s small tag example. Look at the first letter of a word, remove its first two letters, then append the word prescribed by that first letter. If the first letter is the halt symbol, stop before deleting anything.",
        limit=163,
    )
    panel(182, 391)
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
            text(312, y + 4, "First letter 3. Halt.", "Bold", 10.6, red)
    cap(
        409,
        "Fig. 16    We write 1, 2 and 3 for the three letters. Each green arrow follows the letter that survives a deletion. The copied program and input are reproduced in the verification log.",
        limit=447,
    )
    title(472, "What moves on the board?")
    y = para(
        497,
        "The tag word is written in runs of the symbol y with A as separator. In the book used here, letter 2 has code yy. The input 2 2 2 therefore occupies eight squares. This small replay begins in Minsky’s state 2 on the encoded data, partway through the general simulation.",
    )
    para(
        y + 3,
        "The first deletion takes 390 table moves. The second ends at move 932. Reaching the actual halt takes 1,929 moves and 2,073,948 room calls. These are three levels of the same computation. The two deletions describe the program. The table and the rooms explain how it runs.",
        limit=676,
    )
    footer(
        "universality/verification.log",
        "verification.log",
        "The tag example is a finite replay. Theorem 2 covers arbitrary programs.",
    )


def sources():
    heading(17, "Notes and sources", "Where to check the argument")
    para(
        118,
        "Both compiler proofs use the local theorem on page 4 through the projection on page 10. As in Pitt’s treatment of Turing Tumble [2], universality refers to an extensible idealization. The stock question remains separate.",
        limit=167,
    )
    tag(L, 185, "PROOF MAP     /     SELECT A DECLARATION TO OPEN THE SOURCE")
    rows = [
        ("OneBarrel", "meetings  ·  reuse_cost", "First exit, causal order and cost"),
        ("Load", "three_loads  ·  release", "Trigger and arbitrary arrival streams"),
        ("SelectorFlow", "exact_orders  ·  linear_work", "Termination and sharp bounds on work"),
        ("Balance", "excess  ·  no_shared", "Conservation obstruction"),
        ("OneBarrelNetwork", "agreement  ·  direct_divergence", "All checkpoints and nonhalting runs"),
        (
            "OneBarrelCapacity",
            "capacity  ·  terminal",
            "Every finite prefix fits a sufficiently wide strip",
        ),
        ("OneBarrelBatch", "Group.direct  ·  Group.universal", "Two end-to-end simulation theorems"),
    ]
    for i, (module, ref, claim) in enumerate(rows):
        y = 211 + 22 * i
        text(L + 1, y, ref, "Mono", 9.5, teal, link="universality/" + module + ".lean")
        text(254, y, claim, "Sans", 10.1, ink)
        line(L, y + 6, R, y + 6, rule, 0.45)
    title(392, "Verification")
    para(
        416,
        "The Lean audit checks 268 declarations. The local theorem uses no axioms. Python independently enumerates 560 histories, then explores 336,414 states with one to twelve helpers. An early release one helper short permits a wrong exit at every size.",
        s=10.7,
        lead=15.3,
        limit=469,
    )
    text(L, 493, "Rebuild instructions", "Bold", 10.4, teal, link="one-barrel/README.md#reproduce")
    text(168, 493, "Kernel audit", "Bold", 10.4, teal, link="universality/verification.log")
    text(254, 493, "Replay code", "Bold", 10.4, teal, link="one-barrel/replay.py")
    text(
        346,
        493,
        "Companion universality paper",
        "Bold",
        10.4,
        teal,
        link="universality/UMC-Universality.pdf",
    )
    title(532, "Background and hardware evidence")
    references = [
        (
            "M. L. Minsky. Computation: Finite and Infinite Machines. §14.8.1, Table 14.8-1 (1967).",
            "https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf#page=27",
        ),
        (
            "L. Pitt. Turing Tumble is Turing-Complete. Theoretical Computer Science 948 (2023).",
            "https://arxiv.org/abs/2110.09343",
        ),
        (
            "H. Ani, E. D. Demaine, D. Hendrickson and J. Lynch. Trains, Games, and Complexity (2023).",
            "https://erikdemaine.org/papers/GadgetsIO_TCS/",
        ),
        (
            "B. Bond and L. Levine. Abelian Networks I. Foundations and Examples (2016).",
            "https://arxiv.org/abs/1309.3445",
        ),
        (
            "VTech. Tip & Swirl, set 5296, p. 4. Barrel M-18 in assembly step 1-3.",
            "https://www.vtechtoys.com/assets/images/default/brands/marblerush/529600_web_manual_build-1_level-1.pdf#page=4",
        ),
        (
            "VTech. Dino Adventures Magnetic Set. FAQ on metallic and ordinary marbles.",
            "https://www.vtech-jouets.com/marblerush/dino-adventure-magnetic-set",
        ),
        (
            "VTech. Set 5716, configuration 6, pp. 13 and 15. Track T-14 and zipline M-56.",
            "https://www.marblerush.com/assets/images/mr/FRfre/items/1fb90a49-eed4-41a9-a29e-b2e127b01fd8/5yhyCIftHVBvLWC8I1IGeqLFxSmTIThxbrng3cBB.pdf#page=13",
        ),
    ]
    for i, (label, url) in enumerate(references):
        y = 556 + i * 20
        tag(L, y, f"{i + 1:02d}")
        text(70, y, label, "Sans", 10.1, teal, link=url)
    footer(
        "universality/Deps.lean",
        "Deps.lean",
        "The two compiler proofs have independently audited dependencies.",
    )


if __name__ == "__main__":
    for write_page in (
        cover,
        bit,
        room,
        causal,
        cost,
        loads,
        selector,
        order,
        bound,
        projection,
        direct,
        fixed,
        evidence,
        stock,
        flag,
        tags,
        sources,
    ):
        write_page()
    save()
