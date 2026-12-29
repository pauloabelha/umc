"""Dimensions, sources and further reading."""
from flow import *
from opening import chain
from foundations import MINSKY,U


def parts(b):
    b.chapter('parts','Parts and geometry')
    b.p('Imagine covering the wheel and the return tracks with a box. Draw one line across the track just after the two arms join and another where the marble re-enters the funnel. Can we forget what is inside the box?')
    b.block((91,chain))
    b.p('For one traveller at a time we may replace this stretch by an arrow if every admitted marble eventually reaches the promised inlet, unchanged, and the trip leaves no information that can affect a later turn. We have hidden the duration. An arrow is of no use to us if we want to know whether the marble will overshoot the bowl.')
    b.ix('Component','Wire')
    b.p('A part we treat as indivisible is called a leaf. It supplies a local rule. A composite Component consists of smaller parts and wires connecting them. Each wire takes one outlet to one inlet. A join that accepts two routes needs a Merge. A round is one update of the connected parts in the discrete model.')
    b.block(table(['Local rule','What to record'],[
          ['Arrivals','For each inlet, list the marbles arriving this round.'],
          ['State','Record poses, held marbles and unfinished trips.'],
          ['Transition','Use the arrivals and state to find emissions and next state.'],
          ['Readiness','Say when another request can enter.']],[1,3.8],rh=29))
    b.ix('Readiness')
    b.p('Every inlet can receive an ordinary B or a metal-core C in the device vocabulary. A particular use can restrict the permitted order and combinations. An empty list records no arrival. A barrel holding B can be ready for C while its outlet is empty. Readiness must therefore be specified for the request in question.')
    b.ix('Track dimensions','Wheel','Mounting cubes')
    b.h('How high must the wheel lift?')
    b.p('Use one cube as a unit. Read the three dimensions as width along the rail, depth and height. Count the free span between mounting cubes. Add a coloured 1 × 1 × 1 support under a mounting point to raise it one level. The reservations below come from assembly grids. They leave wall thickness, joints and approach speed to check.')
    b.block(table(['Track','Reserved span','Drop in levels'],[['T-06','1 × 1 × 1','0'],['T-07','2 × 1 × 1','0'],
        ['T-08','1 × 1 × 2','1'],['T-15','3 × 1 × 3','2']],[1,1.5,1],rh=25,mono=[1]))
    b.p('In the one-bit model the fall from the funnel lip to a rocker outlet is two levels. The T-08 on the return costs another level. A wheel that lifts two levels leaves the marble one level below the hole. The model uses a custom three-level wheel and a level join. The original short wheel gains one level. The assumed cube pitch is 60 mm. The proposed M-08 envelope is 4 × 3 × 3 cubes.')
    b.p('The two-bit loop shown in Chapter 2 has 13 short wheels. A plan with two taller lifts balances the heights, but turns, clearances and the handoff between parts still have to fit. Some surfaces in the present counter model intersect. Rigid bodies fixed in a simulator can overlap in ways that solid pieces on the table cannot.')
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
         '<i>Turing Tumble is Turing-Complete</i> (preprint 2021, published 2023). A different set of mechanical parts supports a simulation. Compare what counts as storage in each machine.'),
        ('Ani and colleagues','https://erikdemaine.org/papers/GadgetsIO_TCS/',
         '<i>Trains, Games, and Complexity</i> (2023). Their framework makes the permitted local transitions part of the problem.'),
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
