"""Build the illustrated third edition. Run python3 note.py from this folder."""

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


def paragraphs(y, *body, limit=677, gap=6, **style):
    """Keep each passage together between the illustrations."""
    for i, paragraph in enumerate(body):
        y = para(y + (gap if i else 0), paragraph, limit=limit, **style)
    return y


def cover():
    heading(1, "", "Two Meetings", cover=True)
    box(0, 0, W, 427, navy)
    text(L, 39, "UNIVERSAL MARBLE COMPUTER", "Mono", 9.4, aqua)
    right(R, 39, "DECEMBER 2026", "Mono", 9.4, aqua)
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
    center(
        M,
        405,
        "The two drawings of the barrel show successive releases of the same pair.",
        "Sans",
        10.6,
        paper,
    )
    tag(L, 459, "A CONDITIONAL CONSTRUCTION FOR VTECH MARBLE RUSH")
    paragraphs(
        487,
        "When a marble runs through a network of tracks and switches, its path can represent the execution of a program. A switch can store one bit of memory. How can several instructions share that bit if the switch has only one entrance?",
        "We show how to record the incoming path before the tracks merge. The construction requires two ways of changing the same lever. The travelling marble can turn it directly, or it can release a helper to turn it. In the latter case, a second meeting at a tipping barrel ensures that the lever has turned before the travelling marble leaves.",
        "Under explicit assumptions about the parts, we prove in Lean that a fixed, extensible network of these switches can simulate any binary Turing machine. Whether unmodified Marble Rush parts satisfy the assumptions remains open.",
        s=11.45,
        lead=16.65,
        gap=8,
        limit=678,
    )
    footer("one-barrel/README.md", "Reader’s guide", "Third edition   /   Lean 4.24.0")


def introduction():
    heading(2, "Introduction", "What a single entrance loses")
    paragraphs(
        119,
        "Imagine a machine whose memory is a long strip of squares, each holding a zero or a one. We call this strip the tape. A reading head visits one square at a time, and the machine’s current state determines how it responds to the bit it finds there.",
        "Suppose the head reads a zero. In state A the machine should write a one and move right. In state B it should leave the zero in place and move left. How could we arrange for a marble to carry out both instructions?",
        "Each square needs a copy of the same circuit. The marble’s location tells us which square the head is visiting, and its incoming track can identify the state. But if we store the bit in a lever with a single entrance, the tracks must merge before the marble reaches it.",
        limit=287,
    )
    panel(296, 435)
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
    cap(
        454,
        "Both paths lead to the same outlet when the bit is zero. A fixed track from that outlet cannot send the head right for A and left for B.",
        limit=487,
    )
    title(515, "Preserving the state through the merge")
    paragraphs(
        540,
        "Before the merge we still know which track the marble is on. This gives us an opportunity to record the state by placing a small piece of memory, called a flag, on each incoming track. Once the marble has set its own flag, it can recover the state after the merge by finding the flag that was set.",
        "This proposal asks the flag to do two different things. Setting it should let the marble continue to the shared bit, whereas testing it must direct the marble down one of two paths. We begin by building a switch with both capabilities.",
        limit=679,
    )
    footer(
        "universality/Dispatch.lean",
        "Dispatch.lean",
        "Page 11 returns to this example with the complete circuit.",
    )


def bit():
    heading(3, "The switch", "Two ways to use a lever")
    para(
        118,
        "The green lever in Marble Rush has one entrance and two outlets. If the previous marble left on the right, the next tips the lever to the left and leaves on that side. Each visit reverses the tilt, which persists until the following visit.",
        limit=162,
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
        center(x, 322, "Stored bit  " + b, "Mono", 10, teal)
        if i < 2:
            arrow((x + 64, 244), (x + 86, 244), c=gray, th=1.2)
    cap(
        359,
        "Fig. 1    The stored bit tells us which outlet the next marble will take. We use zero for left and one for right, so a lever currently tilted to the right stores a zero.",
        limit=391,
    )
    title(411, "Reading a bit and changing it")
    para(
        436,
        "Every visit reverses the bit. To test a flag, we need a sense call (S), with two exits that distinguish its previous values. To set the flag, we need a through call (T), with a single fixed exit. We call an assembly with both entrances a room.",
        limit=478,
    )
    table(
        503,
        [56, 151, 244, 368],
        [
            ("Bit before", "Call", "Marble exits at", "Bit after"),
            ("0", "S", "Left", "1"),
            ("1", "S", "Right", "0"),
            ("0", "T", "Through", "1"),
            ("1", "T", "Through", "0"),
        ],
        ht=18,
        sz=10.4,
    )
    title(607, "Why both entrances must act on the same bit")
    para(
        632,
        "From zero, a sense call followed by a through call (ST) gives a left exit on S. Reversing the order (TS) gives a right exit, since T has already changed the bit. Both sequences restore zero. We will use this difference on page 15.",
        limit=683,
    )
    lean(
        "OneBarrel", "direction", "S and T are entrances to a room. Each lever still has a single inlet."
    )


def room():
    heading(4, "The construction", "How the room works")
    para(
        117,
        "We use one travelling marble, which we call the control, and give each room a helper marble of its own. Either marble can turn the data lever D. Because the two are made of different materials, a sorter can send them along different tracks.",
        limit=169,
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
        "Fig. 2    Each dark circle labelled B leads back to the same barrel. C and H are alternating levers that keep track of which release each marble is on. The labels give their first and second turns. The diagram shows the connections, omitting lifts and supports.",
        limit=556,
    )
    title(578, "The two routes through the room")
    paragraphs(
        602,
        "On a sense call the control goes directly to D. The sorters L and R send it out on the side it has taken, so the exit reports the old bit.",
        "On a through call the helper must turn D while the control waits. The control joins the helper in barrel B, which tips when both are present. Sorter X sends the control to lever C and the helper to lever H. Their paths lead back to the same barrel.",
        gap=4,
        limit=682,
    )
    lean(
        "OneBarrel",
        "moveC  /  moveH  /  tick",
        "The room uses one barrel, three material sorters and three levers.",
    )


def causal():
    heading(5, "The local theorem", "Why the barrel is used twice")
    para(
        118,
        "If the control reached the exit too soon, the next call could read an unchanged bit. A second meeting at the barrel prevents this, however short the control’s return path may be.",
        limit=153,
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
        "Fig. 3    The upper path shows the control’s route between the two releases, and the lower path shows the helper’s. The order along each path is fixed, but either marble may arrive back at the barrel first.",
        limit=413,
    )
    title(438, "Lemma 1    The helper turns D once between releases")
    paragraphs(
        463,
        "On their first visits, C sends the control back to B and H sends the helper through D. Whichever arm the helper takes, the sorter on that arm returns it to B. Thus every route by which the helper can rejoin the control passes through D exactly once.",
        "Since B cannot tip with either marble alone, its second release certifies that D has turned. By then C and H have both changed position, so C now sends the control out of the room and H returns the helper directly to B.",
        limit=574,
    )
    line(L, 590, R, 590)
    tag(L, 611, "WHAT THE PROOF CHECKS")
    para(
        634,
        "A bit that changes three times has the same final value as a bit that changes once. To distinguish the two cases, the Lean proof records every release and every turn of D, including which marble turned it and which arm it took.",
        limit=680,
    )
    lean("OneBarrel", "meetings", "The record is derived from the motion of the marbles in the model.")


def short_and_long():
    # Select actual extremal paths, then use the resulting state for the next call.
    first = min(replay.histories(["BB000"]), key=len)
    second = max(replay.histories(["B" + first[-1][1:]]), key=len)
    for path in (first, second):
        replay.audit_path("T", path[0][1:], path)
    assert [len(p) - 1 for p in (first, second)] == [10, 14] and second[-1][1:] == "B000"
    return first, second


def cost():
    heading(6, "Immediate reuse", "When is the room ready again?")
    para(
        118,
        "We call the instant when the control leaves the room a checkpoint. The call is over, but the helper may still be on its way home. Can another call safely begin before the helper gets there?",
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
        "Fig. 4    The number d counts the operations left on the return route. At X the helper still has to pass through the sorter and turn lever H. At H only the turn remains.",
        limit=322,
    )
    title(349, "Lemma 2    All three positions permit immediate reuse")
    paragraphs(
        373,
        "Since the helper’s remaining path avoids D, a new S can go straight to D. A new T enters B and waits there for the helper. These three possible positions, together with the two values of the data bit, give six checkpoints.",
        "A contact is a lever turn, a sorting operation or a barrel release. Both calls require a turn at D and a sort on its arm. Each release adds five contacts, one at B, two at X and one each at C and H. If n contacts occur before the control exits, then",
        gap=4,
        limit=490,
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
        "Fig. 5    Two consecutive T calls can take ten and fourteen contacts. The second begins with the two helper contacts left unfinished by the first. Each B denotes a release.",
        limit=630,
    )
    para(
        651,
        "Adding the equations for successive calls cancels the work passed from one call to the next. Starting at rest and counting through the final return, we obtain two contacts per S and twelve per T.",
        limit=684,
    )
    lean("OneBarrel", "reuse_cost", "The second row attains the upper bound of fourteen contacts.")


def loads():
    heading(7, "The release law", "When a pair is too light")
    para(
        118,
        "If a pair of marbles is too light to tip the barrel, we can try using m helpers in each room. For the argument on page 5 to hold, the barrel must now wait for the entire group and exactly one helper must reach H on each release.",
        limit=170,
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
        "Fig. 6    Each pair of numbers counts controls and helpers, in that order. For three helpers the two loads on the left are the largest incomplete loads. The full load on the right must tip the barrel.",
        limit=409,
    )
    title(435, "Lemma 3    Three loads suffice for a monotone trigger")
    paragraphs(
        460,
        "Suppose the trigger depends only on the two counts and is monotone, meaning that adding a marble can never prevent a release. The full group must tip B, while the two groups obtained by removing one marble of either kind must both wait.",
        "These conditions suffice because any incomplete load either lacks the control or is short of at least one helper. It therefore fits inside one of the two loads known to wait. By monotonicity it must wait as well.",
        limit=572,
    )
    tag(L, 585, "CHOOSING THE NUMBER OF HELPERS")
    para(
        607,
        "Suppose the control weighs two units, each helper weighs one and five units tip the barrel. The loads in Fig. 6 weigh three, four and five units. More generally, if the control is at least as heavy as a helper but cannot tip B alone, we add just enough helpers to tip it. Removing even the lightest marble then prevents release.",
        limit=681,
    )
    lean(
        "Load",
        "three_loads  /  additive_exact",
        "The criterion assumes a monotone trigger based on counts alone.",
    )


def selector():
    heading(8, "The selector", "How to select a single helper")
    para(
        118,
        "If two helpers reached H together, the second would undo the first turn. We therefore insert a chain of levers between X and H. Its job is to send m − 1 helpers back to the barrel and to let the remaining helper reach H.",
        limit=168,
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
        "Fig. 7    We write m − 1 in binary and install one lever per digit, starting with the most significant. Each lever initially sends left. Its left outlet leads to B for a 1 and back to the start for a 0. Its right outlet leads to the next lever, or to H at the end.",
        limit=417,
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
    title(559, "Lemma 4    The binary digits count the returns to B")
    paragraphs(
        582,
        "A trip begins at the first lever and ends at B, at H or back at the start. An empty chain sends one helper straight to H. Suppose our chain returns r helpers to B before sending one to H with every lever restored. Now append a lever for digit d.",
        "That helper now turns the added lever left, giving one more return to B if d is 1 and none if d is 0. The original chain repeats its cycle, and the next arrival turns the added lever right to H. In binary, the total 2r + d is exactly r with digit d appended.",
        gap=4,
        limit=683,
    )
    lean(
        "Selector",
        "cycle  /  count  /  select_one",
        "Three helpers make four visits because one goes round again.",
    )


def order():
    heading(9, "Overlapping arrivals", "Why the order does not matter")
    para(
        118,
        "So far we have allowed each trip to finish before the next begins. Several helpers may in fact be waiting at different levers at the same time. We need to know whether choosing one of these turns first could change the result.",
        limit=164,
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
        "Both levers have a helper waiting. Since each turn uses its own helper and changes only its own lever, reversing the order leaves the same settings and the same counts at every port.",
        x=275,
        w=214,
        s=10.5,
        lead=15.4,
        limit=326,
    )
    cap(
        362,
        "Fig. 8    Each point represents the lever settings and the number of helpers at each port. Both orders lead from u to z. Two helpers at the same lever are interchangeable.",
        limit=393,
    )
    title(424, "Lemma 5    Every order terminates in the same state")
    paragraphs(
        448,
        "Consider a lever with a helper waiting. Any completed sequence of turns must use this lever eventually. In the sequence from Lemma 4, its first turn can be exchanged with each earlier turn by the argument in Fig. 8. We thus have a completion one step shorter after any possible first turn. Induction proves that every order finishes in the same state.",
        "The last contact must deliver the chosen helper. A final left turn would leave its lever unrestored, while a final right turn would leave a helper waiting at the next port. Neither is possible in the completed state.",
        gap=5,
        limit=582,
    )
    tag(L, 590, "COUNTING CONTACTS")
    para(
        611,
        "Each new lever doubles the number of trips. All but the last end with a left turn, and restoring the levers requires one right for every left. Including the final delivery to H, a selector with k levers therefore uses",
        limit=660,
    )
    center(M, 670, "2(2ᵏ − 1) + 1 = 2ᵏ⁺¹ − 1     •     seven contacts in Fig. 7", "Symbols", 11.8, teal)
    lean(
        "SelectorFlow",
        "exact_orders  /  selection_last",
        "Selector work grows at most linearly with the group size.",
    )


def projection():
    heading(10, "Composition", "From one room to a network")
    para(
        118,
        "To describe a whole network we would like to use just the switch table on page 3. We therefore keep track of the control’s position and the value of every data lever, leaving out the positions of the returning helpers. We call this operation projection.",
        limit=161,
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
        "Fig. 9    During a sense call at the second room, a helper happens to finish its return. The lower row shows what the switch table predicts from the four initial bits. Projecting the upper row gives the same result.",
        limit=425,
    )
    title(441, "Lemma 6    Each call has the effect of one ideal step")
    paragraphs(
        465,
        "In the room that receives the control, Lemmas 1 and 2 give both the exit and the new bit. Helpers still moving in other rooms can only finish their return trips, so every other data bit retains its value.",
        "With several helpers, Lemmas 4 and 5 place all but one on their way to B by the time the chosen helper reaches H. The next release requires them all. The twelve contacts on page 6 count the entire selection as one delivery, however many individual turns it takes.",
        "Since the exit determines the next track, the two descriptions agree on where the control goes next. Induction gives agreement after any number of calls, in every permitted order, up to and including a halt.",
        limit=634,
    )
    cap(
        652,
        "We assume that the tracks deliver every marble in finite time, levers retain their settings, sorters separate the two materials and the barrel empties completely and resets automatically on each full load.",
        limit=681,
    )
    lean(
        "OneBarrelNetwork",
        "project  /  agreement",
        "Projection preserves the whole store at each checkpoint.",
    )


def direct():
    heading(11, "Direct construction", "Recovering the instruction")
    para(
        118,
        "Return to the two states on page 2. We call each incoming path a caller and number the callers from zero. States A and B use callers 0 and 2, respectively. We reserve the intervening odd numbers for a second visit, whose purpose we will see on page 12.",
        limit=165,
    )
    panel(181, 367)
    tag(62, 202, "IDEA A    /    REMEMBER THE CALLER")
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
    line(62, 307, 490, 307)
    tag(62, 327, "IDEA B    /    CHOOSE THE WRITE")
    text(62, 350, "Writing 1 takes one visit.", "Bold", 11.5, teal)
    text(244, 350, "Writing 0 takes a second visit.", "Bold", 11.5, teal)
    cap(
        387,
        "Fig. 10    On entering in state B, the control sets flag 2 and reads a zero. The zero outlet leads past flags 0 and 1 to the mark at flag 2. That exit identifies the instruction for state B on zero.",
        limit=422,
    )
    title(445, "How the flags preserve both pieces of information")
    paragraphs(
        469,
        "The control sets only the flag on its incoming path. After the merge, the two outlets of the shared data lever lead along separate tracks through the row of flags. We call these tracks lanes 0 and 1. The choice of lane records the value just read.",
        "A flag has two copies of its mark, one for each lane. Through calls set both copies on the way in. On the way out, a sense call tests the copy on the chosen lane. A miss restores the clear bit and continues on the same lane. On a hit, the test itself clears the mark, and the circuit clears the other copy too.",
        "On lane 0, a hit at flag 0 can now lead right, while a hit at flag 2 can lead left after restoring the zero. In either case the flags are ready for reuse.",
        limit=678,
    )
    cap(
        647,
        "Setting the flag costs 18 room calls, reading the data costs one, each miss costs ten and the hit costs six. Caller i therefore uses 25 + 10i calls. In Fig. 10 the total is 45.",
        limit=681,
    )
    lean("Dispatch", "circuit", "Appendix A traces the internal wiring of a flag.")


def writers():
    heading(12, "Direct construction", "How a read becomes a write")
    para(
        118,
        "Starting on a tape of zeros, A writes a one and moves right into state B. A single read performs this write. In B the machine should keep the zero and move left, so the circuit needs a second visit. On finding the one again in B, the machine halts.",
        limit=162,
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
        "Fig. 11    The lower program writes a one in state B. It needs no correction by caller 3, saving 25 + 10 × 3 = 55 room calls. The outline marks the head.",
        limit=369,
    )
    title(390, "Theorem 1    Every binary machine has a direct circuit")
    paragraphs(
        414,
        "In a deterministic binary Turing machine, the current state and scanned bit determine the instruction. Unless the machine halts, it writes a bit, moves left or right by one square and enters the specified state. Number the n states from zero. At each square, caller 2q reads for state q. If the instruction changes the bit, the write is complete and the return wire leads to the first caller for the next state at the neighbouring square.",
        "To keep the original bit, we first send the control through caller 2q + 1 at the same square. This restores the bit. Since the second lane reports the opposite of the first, its wire can still identify the instruction. A halt also restores the bit before sending the control to an exit labelled with the current position and state.",
        "Each flag needs two copies of its mark and eight temporary bits, giving ten rooms per flag and 20n + 1 per square with the data room. Every instruction takes a positive, finite number of calls and restores the flags. By induction the circuit follows the machine step by step, reaching a terminal exactly on a halt and leaving the tape in the data levers.",
        limit=679,
    )
    lean("OneBarrelBatch", "Group.direct", "The program determines the connections between callers.")


def fixed():
    heading(13, "Stored programs", "One circuit for every program")
    para(
        118,
        "Changing the program in Fig. 11 required changing a connection. To choose a program simply by setting levers, we use a fixed machine called an interpreter. Part of its tape contains a description of the rules it should follow on the remaining data.",
        limit=165,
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
        "Fig. 12    The ten squares around the starting point for the first program in Fig. 11. Negative addresses hold the book of rules. The encoded input begins at square 0, where the control always enters at port 13.",
        limit=402,
    )
    title(420, "Theorem 2    A fixed extensible line is universal")
    paragraphs(
        445,
        "For any positive helper count satisfying the release law, one fixed line of rooms suffices for every deterministic binary machine and finite input. A finite inscription on the otherwise blank line determines both. Under every permitted schedule the control halts exactly when the simulated machine halts.",
        "To obtain the book, we use the Cocke–Minsky construction. It encodes the tape on either side of the head as two integers and translates each instruction into operations on a word. Such a program is called a tag system. Each step deletes the first two letters and appends a word chosen by the first letter.",
        "Minsky’s interpreter [1] reads these rules. In each square of 1,666 rooms, the inlet identifies one of seven states and the lever settings encode one of four symbols. The companion proof checks the written symbol and the next inlet or halt exit in all 28 cases. Lemma 6 transfers these runs to the rooms. At halt we recover the state, scanned bit and tape relative to the head. If the machine never halts, the circuit runs indefinitely.",
        limit=680,
    )
    lean(
        "OneBarrelBatch", "Group.universal", "Appendix B follows a tag program through the interpreter."
    )


def evidence():
    heading(14, "Worked examples", "How much track does a run need?")
    paragraphs(
        118,
        "A finite part of a run visits only finitely many squares. A strip containing the initial inscription and those squares therefore suffices, and every wider strip reproduces the same computation. By Lemma 6 the choice of width is independent of the order in which the marbles reach each part.",
        "For example, we ran two small tag programs on a simulated strip of 393 squares. Identity copies its input bit, while negation reverses it. All four trials used the same 654,738 rooms, launch point and decoder, with one helper per room.",
        limit=273,
    )
    table(
        296,
        [56, 150, 213, 284, 406],
        [("Program", "Input", "Output", "Room calls", "Pending"), *TRIALS],
        ht=21,
    )
    cap(
        428,
        "The last column counts the contacts still needed to bring every helper home when the control halts. The replay uses one schedule that postpones work in idle rooms.",
        limit=461,
    )
    title(494, "What remains to be done at a halt?")
    paragraphs(
        519,
        f"In the second trial the decoder reports a one while {TRIALS[1][-1]} contacts are still pending. Lemma 2 explains why we can already read the answer. All the remaining contacts belong to return trips, so none can alter the tape. The replay checks the entire tape, head position and control state against the interpreter.",
        "With N rooms and m helpers per room, a strip contains 1 + Nm marbles. If the computation needs a square beyond either end, the control reaches an overflow exit on that side. We can always make a strip wide enough for a specified finite run, but no single finite width suffices for every program and input.",
        limit=680,
    )
    footer(
        "one-barrel/results.txt",
        "results.txt",
        "The final store is independent of the schedule. Pending work can vary.",
    )


def bound():
    heading(15, "Choosing the parts", "Can waiting replace sorting?")
    para(
        118,
        "Could a network of ordinary levers and barrels do the work of a material sorter? A lever always alternates, while a barrel with one spout sends every marble the same way. In both cases, knowing how many marbles have left the part tells us where the next one will go.",
        limit=174,
    )
    title(200, "Proposition    Such a room cannot implement S and T")
    para(
        225,
        "Suppose a finite room conserves marbles and retains at most h between calls. Compare two trials from the same initial conditions with equal counts at each inlet. At each part, count only the excess of the first trial over the second, taking zero if the second count is larger.",
        limit=277,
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
        "Fig. 13    The first four departures from this lever agree in both trials. Only the three remaining departures can contribute to an excess of arrivals farther along the tracks.",
        limit=487,
    )
    para(
        500,
        "Let D be the total excess of departures, I the total excess of internal arrivals and X the excess at the left exit. Each extra departure contributes at most one arrival. Conversely, any extra departures beyond the extra arrivals must come from marbles that the second trial leaves behind. Thus",
        limit=566,
    )
    center(M, 590, "X + I  ≤  D  ≤  h + I", "Symbols", 16, teal)
    para(
        616,
        "Cancelling I gives X ≤ h. Yet starting from zero, ST gives one left exit and TS gives none, and both restore zero. Repeating each pair h + 1 times contradicts the bound. A sorter avoids the argument because the material of the arriving marble can change its destination.",
        limit=681,
    )
    lean("Balance", "excess  /  no_shared", "The interface allows only the prescribed control exits.")


def stock():
    heading(16, "The VTech question", "What would the parts have to do?")
    para(
        118,
        "The VTech design would use a metal-core control and ordinary helpers. The barrel M-18 could bring them together, and the magnetic zipline M-56 might separate them again [5–7]. Each part would have to work repeatedly in a closed circuit.",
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
        "Fig. 14    The dashed routes are conjectural. In configuration 6 of set 5716 a track below the cable suggests a way to catch the ordinary marble while the zipline carries the metal-core marble.",
        limit=392,
    )
    for y, label, t in [
        (
            420,
            "1   Can the barrel make both meetings?",
            "An early release could let the control leave before the helper turns D. For the chosen group size, the barrel must hold every partial load, empty completely when full and reset. Testing two consecutive loads with the control in every arrival position would expose failures of this rule.",
        ),
        (
            517,
            "2   Does the zipline provide two usable exits?",
            "Both materials must reach separate tracks from a common feed, even during a mixed discharge. A successful pickup of an isolated marble tells us little about whether the next marble will be caught or whether the device is ready to be used again.",
        ),
        (
            599,
            "3   Can the room be used again?",
            "The lever must alternate with either material. With lifts and returns connected, ST and TS test the shared bit, while TT tests immediate reuse. Each sequence must return the same control and retain every helper without intervention. Adjacent rooms must also connect using standard joints.",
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
    heading(17, "Appendix A   /   Direct construction", "A flag query in six calls")
    para(
        118,
        "In Fig. 10 the control reaches flag 2 on lane 0, having passed two clear flags. Here we look inside flag 2. It consists of ten rooms of its own, numbered 0 to 9. The first two contain copies of the mark, and the other eight hold temporary bits initially set to one.",
        limit=162,
    )
    panel(180, 319)
    tag(63, 204, "INLET PORTS IN ORDER     /     QUERY ON LANE 0")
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
    cap(
        337,
        "Fig. 15    At room i the sense entrance has port number 2i and the through entrance has number 2i + 1. Reading the next port in each row of the table gives the starting point of the following row.",
        limit=381,
    )
    table(400, [53, 111, 177, 242, 333, 424], rows, ht=22, sz=10.6)
    title(573, "Why the query clears both copies")
    para(
        599,
        "The first call clears the mark for lane 0. To clear the other copy without losing the lane, the circuit uses rooms 6 and 7 to route the control through room 1 and back. The return trip restores the two temporary bits in reverse order, leaving the other six untouched. The last sense call takes the left outlet of room 6, which leads to port 3335, the signal for a hit on lane 0.",
        limit=681,
    )
    lean(
        "Flag",
        "flagGraph  /  ask_ok",
        "The diagram follows the three exits per room specified in Lean.",
    )


def tags():
    heading(18, "Appendix B   /   Stored programs", "How the interpreter runs a tag rule")
    para(
        118,
        "In this example from Minsky [1], a word is made up of the three letters 1, 2 and 3. The first letter determines what to append after deleting the first two letters. When a 3 reaches the front, the program halts before making another deletion.",
        limit=166,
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
            text(312, y + 4, "Rule 3 ends the run", "Bold", 10.6, red)
    cap(
        409,
        "Fig. 16    The green arrows follow the letter that survives each deletion. Both steps apply the rule for 2. The 3 appended in the first step reaches the front in the second, which explains why the program stops there.",
        limit=452,
    )
    title(475, "How much work does a deletion require?")
    paragraphs(
        501,
        "The interpreter represents each letter by a run of the symbol y, separating consecutive runs with A. Here the code for 2 is yy, so the initial word occupies eight squares as yyAyyAyy. We begin the replay in state 2 of Minsky’s machine, with the head on the encoded data.",
        "The first deletion takes 390 moves of the seven-state machine, and the second finishes at move 932. Although the first letter is now 3, the interpreter still has to recognise the halt rule. It reaches the halt after 1,929 moves in all. Following the wires that implement these moves gives a total of 2,073,948 room calls.",
        limit=679,
    )
    footer(
        "universality/verification.log",
        "verification.log",
        "The tag example is a finite replay. Theorem 2 covers arbitrary programs.",
    )


def sources():
    heading(19, "Notes and sources", "Where to check the argument")
    para(
        118,
        "Both constructions use the local result on page 5 through the projection on page 10. As in Pitt’s analysis of Turing Tumble [2], the universality claim concerns an extensible model. The proposed tests on page 16 address the physical assumptions.",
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
        "The Lean audit checks 268 declarations, including the axiom-free local theorem. An independent enumeration covers 560 histories. A further search explores 336,414 states with one to twelve helpers and finds a wrong exit at every size if the barrel can tip one helper short.",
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
        introduction,
        bit,
        room,
        causal,
        cost,
        loads,
        selector,
        order,
        projection,
        direct,
        writers,
        fixed,
        evidence,
        bound,
        stock,
        flag,
        tags,
        sources,
    ):
        write_page()
    save()
