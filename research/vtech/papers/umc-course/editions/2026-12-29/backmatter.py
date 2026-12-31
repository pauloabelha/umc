"""Dimensions, sources and further reading."""
from flow import *
from opening import chain
from foundations import MINSKY,U


def parts(b):
    b.chapter('parts','Parts and geometry')
    b.p('The circuit diagram represents the wheel, tracks and ramp of the one-bit loop by a single wire from the join to the funnel.')
    b.block((91,chain))
    b.p('For one marble at a time, the wire preserves the sequence of turns if the same marble always reaches the funnel in finite time and the trip leaves no state affecting a later turn. Predicting the arrival speed requires a more detailed model.')
    b.ix('Component','Wire')
    b.p('A <b>leaf</b> is a part described by a local rule. A composite Component consists of parts and wires. Each wire connects one outlet to one inlet. Two routes can join at a Merge. One update of the connected parts is a round.')
    b.block(table(['Local rule','What to record'],[
          ['Arrivals','For each inlet, list the marbles arriving this round.'],
          ['State','Record poses, held marbles and unfinished trips.'],
          ['Transition','Use the arrivals and state to find emissions and next state.'],
          ['Readiness','Say when another request can enter.']],[1,3.8],rh=29))
    b.ix('Readiness')
    b.p('Each inlet accepts a specified sequence of ordinary marbles B and metal-cored marbles C. An empty list records no arrival. Readiness depends on the request. For example, a barrel holding B is ready for C even though its outlet is empty.')
    b.ix('Track dimensions','Wheel','Mounting cubes')
    b.h('How high must the wheel lift?')
    b.p('The grid measures the free span between mounting cubes along the track, across it and vertically. A 1 × 1 × 1 support raises a mounting point one level. Wall thickness, joints and approach speed require separate checks.')
    b.block(table(['Track','Reserved span','Drop in levels'],[['T-06','1 × 1 × 1','0'],['T-07','2 × 1 × 1','0'],
        ['T-08','1 × 1 × 2','1'],['T-15','3 × 1 × 3','2']],[1,1.5,1],rh=25,mono=[1]))
    b.p('The one-bit loop drops two levels from the funnel lip to a rocker outlet and one more at the T-08. Its custom wheel restores all three levels. The join is level. A standard short wheel lifts one level. At a cube pitch of 60 mm, the proposed M-08 occupies 4 × 3 × 3 cubes.')
    b.p('The two-bit loop in Chapter 2 uses 13 short wheels. Two taller lifts could balance the same drop. Either design must allow for turns, clearances and transfers. Some fixed surfaces in the simulation intersect, which prevents assembly with solid parts.')
    b.h('Two transfers that need measurement')
    b.ix('M-18','Barrel M-18')
    b.p('The M-18 model uses gravity and a counterweight to turn its tray. The receiver is a descending T-08. Measure the tipping load, dwell of a lone marble and the return of the tray before relying on a second release.')
    b.ix('M-56')
    b.p('Two clips hold the M-56 strip. The proposed lower T-17 path catches B and a straight B-01 receiver catches C. The supports and clips do not participate in collisions in this experiment. The manuals identify the visible paths and mounting. The field strength, clearances and landing heights still need measurement.')
    b.sources([('Component model',SOURCE+'library/README.md'),('Transition code',GIT+'src/assembly.js'),
          ('Loop dimensions',SOURCE+'compact/protocol.md'),('571600, PDF p. 3','https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=3'),
          ('571603, PDF p. 7','https://www.vtech.co.uk/assets/data/products/%7B6A28158E-9641-49D0-BC3F-A8B8A3FB8E87%7D/manuals/571603-Magnetic-Dino-full-manual-2025-UPDATE-FINAL.pdf#page=7')])


def sources(b):
    b.chapter('sources','Sources')
    b.h('Earlier constructions')
    links=[
        ('Neil Bickford','https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/',
         '<i>Images from “Marble Runs and Turing Machines”</i> (2014). The drawings separate the route of a marble from the parts that retain a record of its journey.'),
        ('Lenny Pitt','https://arxiv.org/abs/2110.09343',
         '<i>Turing Tumble is Turing-Complete</i> (preprint 2021, published 2023). Coupled parts share state in this construction. Chapter 7 describes how a second marble can change a shared bit.'),
        ('Benjamin Bond and Lionel Levine','https://arxiv.org/pdf/1309.3445#page=15',
         '<i>Abelian Networks I. Foundations and Examples</i>, Lemmas 4.4 and 4.7. The comparison of two completed runs in Chapter 7 is the single-input-per-part case of this theory.'),
        ('Alexander Holroyd, Lionel Levine and Peter Winkler','https://arxiv.org/pdf/1511.00422#page=10',
         '<i>Abelian Logic Gates</i>, Proposition 2.6, gives the general composition result for halting networks of Abelian processors.'),
        ('Dohrau and colleagues','https://arxiv.org/pdf/1605.03546#page=4',
         '<i>ARRIVAL</i>, Lemma 2, bounds traversals by repeatedly halving along a path. Chapter 5 applies that counting argument to successive sales.'),
        ('Ani and colleagues','https://erikdemaine.org/papers/GadgetsIO_TCS/',
         '<i>Trains, Games, and Complexity</i> (2023). Their switch and toggle line give the two behaviours of our RF-bit. A toggle switch and toggle line give those of the Shared Bit, allowing for the names of the two exits.'),
        ('Marvin Minsky',MINSKY,
         '<i>Computation: Finite and Infinite Machines</i> (1967). Section 14.1, pp. 255–257, treats two registers. Section 14.8.1, p. 279, gives the separate seven-state, four-symbol tape machine.'),
        ('John Cocke and Marvin Minsky','https://research.ibm.com/publications/universality-of-tag-systems-with-p-2',
         '<i>Universality of Tag Systems with P = 2</i> (1964). The fixed interpreter uses a deletion-two construction.'),
        ('VTech','https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges',
         'The <i>Tip &amp; Swirl</i> challenge illustrates the accumulation of marbles and tipping. The precise mixed-pair rule and the time to re-arm require separate tests.')]
    for label,url,description in links:
        b.p(f'<link href="{escape(url,quote=True)}" color="{teal}"><b>{escape(label)}</b></link>   '+description)
    b.p('The '+b.ref('universal','direct proof')+' uses the local marker and instruction lemmas, then Direct.terminal_exact and Direct.divergence. For the fixed interpreter, the final statements are Seven.universal and Seven.finite_universal. In the two-bit drawing the A-then-B repair follows guardW in Boards.lean.')
    b.sources([('FUN',ROOT+'book/FUN.pdf'),('Expanded construction',ROOT+'book/FUN-Student.pdf'),
        ('Verified stack',ROOT+'book/Stack.pdf'),('Original trace generator',GIT+'research/vtech/papers/umc-course/editions/2026-12-28/programs.mjs'),
        ('Tag article record','https://explore.openaire.eu/search/publication?pid=10.1145%2F321203.321206')])
    b.h('Proofs, drawings and reproducible runs')
    b.bibliography()
