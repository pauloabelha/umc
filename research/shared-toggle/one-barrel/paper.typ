// Universal Computation in a Marble Run. Run python3 note.py to produce the diagrams and typeset the article.
#let ink = rgb("#152b39")
#let teal = rgb("#006b65")
#let ember = rgb("#a03919")
#let gray = rgb("#405864")
#let mist = rgb("#bed0d3")
#let root = "https://github.com/pauloabelha/umc/blob/main/research/shared-toggle/"
#let sans = "Lato"
#set document(title: "Universal Computation in a Marble Run", author: "Universal Marble Computer project",
  description: "Two meetings at a barrel and the problem of shared memory. A conditional construction for VTech Marble Rush.")
#set page(width: 568pt, height: 786pt, margin: (x: 60pt, top: 58pt, bottom: 58pt),
  header: context if counter(page).get().first() > 1 [
    #set text(font: sans,size: 9.2pt, fill: gray)
    #smallcaps[Universal Computation in a Marble Run]#h(1fr)#emph[Universal Marble Computer]
    #v(-3pt)
    #line(length: 100%,stroke: 0.45pt + mist)
  ], footer: context [
    #set text(font: sans,size: 9pt,fill: gray)
    #link(root + "one-barrel/README.md")[UMC  #h(4pt) · #h(4pt) December 2026]
    #h(1fr)#text(ink,10.5pt,weight: "bold", counter(page).display())
  ])
#set text(font: "Libertinus Serif",size: 11.7pt,fill: ink,lang: "en",region: "GB")
#set par(justify: true,leading: 0.59em,spacing: 0.80em)
#set heading(numbering: "1.1")
#show heading.where(level:1): it => block(above: 17pt,below: 8pt,sticky: true)[
  #set text(size: 18pt,weight: "bold")
  #if it.numbering != none [#text(teal,counter(heading).display())#h(9pt)]#it.body
]
#show heading.where(level:2): it => block(above: 13pt,below: 6pt,sticky: true)[
  #set text(size: 13.2pt,weight:"bold")
  #it.body
  #v(1pt)
]
#show link: set text(fill: teal)
#let plate(file,description,width: 100%) = figure(
  image(file + ".pdf",width: width,alt: description), kind:image,supplement:[Figure],
  caption: description)
#show figure: set block(above: 12pt,below: 12pt,breakable:false)
#set figure(gap: 6pt)
#show figure.caption: it => align(left, block(width: 100%)[
  #set text(font:sans,fill:gray,size:9.9pt)
  #set par(leading: .43em,justify:false)
  #text(weight: "bold",fill:teal)[Figure #it.counter.display().] #it.body
])
#let pic(file,caption,w:100%) = plate(file, caption, width:w)
#let claim(label,body) = block(above: 11pt, below: 10pt, breakable:false, stroke:(left:1.6pt + teal),inset:(left:11pt, y:1.2pt))[
  #text(weight:"bold",fill:teal)[#label.] #body
]
#let qed = box(inset:(left:3pt), text(teal)[$square.stroked.small$])
#let paper(title,author,date) = {
  text(fill:teal,tracking:.095em,size:9pt,font:sans,weight:"bold",upper(author))
  h(1fr)
  text(fill:gray,size:9.5pt,font:sans,date)
  v(8pt)
  line(length:100%,stroke:.6pt + teal)
  v(2pt)
  text(size:24.3pt,weight:"bold",title)
  v(1pt)
  text(size:15.4pt,fill:teal)[Two meetings at a barrel and the problem of shared memory]
  v(8pt)
}
#paper([Universal computation in a marble run], "Universal Marble Computer", [Fourth edition #h(4pt) · #h(4pt) December 2026])
#block(inset:(x:14pt),above:4pt,below:7pt)[
  #set text(size:10.8pt)
  #set par(leading:.54em)
  *Abstract.* We construct a universal computer in a discrete model of a marble run inspired by VTech Marble Rush. Its wiring and starting point are fixed. A finite pattern of lever settings specifies a Turing machine and its input. The principal difficulty is sharing a bit of memory when each lever has a single entrance. We prove that parts with fixed sequences of destinations and bounded stocks of marbles cannot even count in both directions while reliably reporting overflow. We overcome the obstruction by using two kinds of marble and arranging for them to meet twice at the same tipping barrel. We prove the construction correct in Lean and describe the physical assumptions that remain to be tested.
]
= Introduction
What would it mean for a marble run to be a universal computer? We might ask whether, given any Turing machine, we could lay out tracks and switches to simulate it. But an ordinary computer can run a program written years after the processor left the factory. Suppose, then, that every track has already been laid. Could we still choose which machine to run?

A Turing machine gives us a precise way of describing an algorithm. Our goal is to run any such algorithm by changing only the contents of memory. Imagine a long row of identical sections. We may set finitely many levers and extend either end with blank sections. We always release the same marble at the same point. From there it follows the tracks unaided, occasionally setting a local helper marble in motion.

#pic("programs","Three programs on one circuit with the same blank input. The arrow marks the starting point. Lengths are in symbols, drawn schematically. The outputs show the bit under the head and its right neighbour.",w:97%)

The first program in Figure 1 writes a one, moves right, writes a zero and returns to halt over the one. The second changes only the bit written on the right. Both finish in the same state, looking at the same symbol in the same place. To tell their answers apart we have to recover the contents of a square the simulated head has already left. The third program keeps moving to the right, so in this case the marble must never reach the halt exit.

The levers on either side of the arrow are identical. What gives the settings on the left the power to direct what happens to those on the right? To answer that question we shall have to account for every decision in the computation in terms of the paths open to a marble.


#pagebreak(weak:true)
== What universality requires
Let $R(C,M)$ mean that circuit $C$ simulates machine $M$ on every finite input. The two versions of our question differ in the order of their quantifiers.
$ forall M space exists C space R(C,M) quad "and" quad exists C space forall M space R(C,M). $
The first allows us to build the program into the tracks. In the second we require, in addition, a uniform algorithm for loading the interpreter with a description of $M$ and its input. We must be able to do this without knowing how the computation will turn out.

A deterministic binary Turing machine has finitely many states. Its tape is a row of squares extending in both directions, each holding a zero or a one. A head visits one square at a time. The current internal state and the bit under the head jointly determine an instruction. Unless the machine halts, it writes a bit, moves one square left or right and enters a specified state.

#claim([Main theorem (fixed interpreter)])[Under the component laws of §4, there is a fixed, extensible line of identical cells with a fixed start and a uniform decoder. For every deterministic binary Turing machine and every initial configuration with finitely many nonzero squares, we can effectively set finitely many levers so that for every admissible order of arrivals the control marble reaches the halt exit if and only if the machine halts. On halting we recover its final state and its entire tape relative to the head.]

As in Pitt’s construction for Turing Tumble [4], the apparatus is extensible in the same sense as the tape it simulates. Every finite part of a computation takes place on a sufficiently long finite strip, and extending that strip with blank cells preserves the computation so far. On a shorter strip, running out of track is an observable event distinct from halting. There is no claim that a finite toy has unbounded storage.

== Where is the state of the machine?
The marble’s position along the row tells us where the head is. Its position _within_ a cell can tell us more. If the cell has a different incoming track for each machine state, we can choose the next state simply by connecting a track to the appropriate entrance of the neighbouring cell. The marble need carry no record of its journey.

The difficulty appears when two of those tracks must consult the same bit. A lever like the green one in Marble Rush has only one entrance. Once the tracks have merged, a marble arriving along either track turns the same lever and takes the same exit. If one instruction was meant to send the head left and the other right, where did the distinction between the instructions go?

#pic("merge","A state can be encoded by a track. When both tracks lead to one inlet, the exit tells us the bit read but no longer identifies the state.",w:84%)

This is the central problem of the paper. Before building a Turing machine we shall isolate it in a three-bit counter. The obstruction we find there will lead to a switch that works in both constructions.

#pagebreak(weak:true)
== A test case for shared memory
A single lever can tell us whether an odd or an even number of marbles has passed. Each marble tips it to the opposite side and leaves on that side. Feeding every other marble to a second lever and every other one of those to a third gives a three-bit binary counter. If we start at zero, the eighth marble brings the count back to zero and leaves through a separate _overflow_ exit.

Suppose we add a second starting track so that the same counter can count down. We want subtraction from zero to give seven, just as addition to seven gives zero. Where should the new track join the old one?

#pic("counter","Starting at five, both operations change the rightmost digit from one to zero. At that point subtraction is complete, whereas addition must still change the middle digit.",w:90%)

Both operations must turn the lever for the least significant bit, yet the next step depends on which operation we chose. Building a separate row to count backwards would leave us with two counters that disagreed as soon as we used either of them. Could a more ingenious arrangement of extra levers keep the two rows in agreement?

#pic("wraps","Both trials start and end at zero. In the upper trial the count goes via one. In the lower it goes via seven, so the addition produces an overflow.",w:91%)

Put a cup under the overflow exit. Repeat the upper experiment a hundred times, empty the cup and repeat the lower experiment a hundred times. Each experiment uses a hundred marbles at each inlet and leaves the digits in the same positions. Yet the first should leave the cup empty and the second should fill it with a hundred marbles. Can an arrangement of levers turn a difference in _order_ into so large a difference in _number_?

The restriction to one entrance matters here. In the train sets of Chalcraft and Greene [1], crossing a point from the other direction can set it, which lets the track remember how a train entered a subroutine. Our lever has only the alternation rule familiar from the switching graphs of #smallcaps[Arrival] [2]. We shall give the lever every advantage we can without changing that rule.

= A bound on the effect of reordering
Consider a device built from finitely many parts and fixed tracks. We can include a length of track as a part with one outlet, so every marble in transit belongs somewhere. At each part $v$ imagine writing an infinite list
$ d_v (1), d_v (2), d_v (3), dots $
of destinations, one for each successive departure. For a lever the list alternates between two destinations. For a barrel with one spout it is constant, even if the barrel sometimes keeps a marble waiting for a long time and occasionally releases several at once.

We allow _any_ such lists fixed at the start of a trial. We impose no restriction on how a part decides when to release a marble or which marble to release first. We ask only that it conserve marbles and send its $j$th departure to $d_v (j)$. In particular a clever rule for delaying a release is allowed every advantage it could confer.

#claim([Lemma 1 (excess at an exit)])[Start two trials with the same inventory and the same destination lists. Supply the same number of marbles to each inlet in both trials, in any order. At any chosen exit, the first trial can have delivered at most $H$ more marbles than the second, where $H$ is the number still inside the device in the second trial.]

#pic("prefix","The first four destinations agree. Of seven departures in the first trial, only the last three can contribute additional arrivals elsewhere.",w:85%)

_Proof._ For each part count its departures in the two trials. Take the difference, first minus second, and replace a negative difference by zero. Let $D$ be the sum of these positive differences. Define $I$ in the same way for arrivals along internal tracks, and let $X$ be the positive difference at our chosen exit.

At any part the shorter list of departures agrees with the beginning of the longer one. After cancelling the common portion, each remaining departure of the first trial can contribute at most one extra arrival. Where tracks meet, an excess along one track may be cancelled by a deficit along another. Consequently $X+I<=D$.

For the reverse estimate, a part that sent out extra marbles must have received extra marbles or drawn on stock that the second trial still holds. Initial stock and external supplies cancel at each part. Summing the conservation equations gives $D<=I+H$. Together the estimates read
$ X + I <= D <= I + H, quad "hence" quad X <= H. $
Every internal trip, however often it goes round a loop, has been accounted for on both sides. #qed

#pagebreak(weak:true)
#claim([Theorem 1 (the counter obstruction)])[No finite device of this kind with bounded retained stock can count both ways on $0,dots,K$ for $K>=1$ and correctly report positive overflow for every sequence of requests.]

_Proof._ Starting at zero, repeat subtraction followed by addition $r$ times. Each pair visits $K$ and produces one positive overflow. In the reverse order each pair visits one and produces none. Both trials use $r$ copies of each request. Choosing $r$ greater than the bound on retained stock contradicts Lemma 1. #qed

This conclusion needs very little of the counter. We never examined the digits, required a particular representation of a number, or even looked at the other exits. We did require a separate, reliable report of overflow. The proof says nothing about what an observer might deduce by inspecting the inside of a sealed device.

= The information in a pair of marbles
To find out what we must add, take the smallest instance of the counter problem. There are only two numbers, zero and one. In this arithmetic adding one and subtracting one have exactly the same effect on the stored number. _Both turn the bit over._ The sole distinction we need to preserve is that the addition must report whether it overflowed. We can let every subtraction return along a single track.

Call the addition entrance $S$ for _sense_ and the subtraction entrance $T$ for _through_. If the old bit is $b$, the required behaviour is
$ S(b) = (1-b, "exit " b), quad T(b) = (1-b, "through exit"). $
The first coordinate is the new bit. We shall use this small specification repeatedly. It defines a _shared switch_, and we call the assembly implementing one switch a _room_.

This is the toggle switch coupled to a toggle line studied by Ani, Demaine, Hendrickson and Lynch [3]. Their simulation results explain the expressive power of this interface. Here we have arrived at the same interface by asking what would suffice to solve the smallest counter problem. Our task is to construct its two entrances from parts with one inlet each.

#pic("lever","We label a lever by its next exit, zero for left and one for right. Its resting tilt thus points away from the side named by its bit.",w:71%)

The lever already implements $S$. To implement $T$ we must turn that very lever while keeping the travelling marble on a track of its own. Suppose, for a moment, that we could send a second marble through the lever in its place. Call the lever $D$ and compare the two orders $S T$ and $T S$ starting from zero.

#pic("identity","Beginning at zero, D sends one marble left and one right in either order of requests. If you cover the colours and stripes, the two outcomes become indistinguishable.",w:91%)

In the left experiment the travelling marble, striped in the figure, visits the lever first. In the right experiment the plain marble visits first. If the two marbles were interchangeable, a detector at either outlet would register exactly one arrival in each experiment. A detector that responds only to the striped marble would register it on the left in one experiment and on the right in the other.

This observation tells us both where the information is and how to use it. The order of the requests has determined _which marble took which arm_. If the marbles differ in material, we can put a passive sorter on each arm. Whichever way the striped marble goes, it will continue to the corresponding exit. Both sorters send the plain marble home. The old counting argument fails at the sorter, whose next destination depends on what arrives there.

== How long should the travelling marble wait?
We will call the striped marble the _control_ and the plain one the _helper_. There is one control in the whole computer and, for now, one helper in each room. A sense call sends the control straight through the data lever $D$. On a through call we have to release the helper to turn $D$ and let the control proceed along a fixed track.

Here is a tempting way to do it. Leave the helper in a barrel that tips under the weight of two marbles. When the control joins it, the barrel empties. A sorter sends the helper to $D$ and lets the control go on its way. We could give the control a long, winding track to allow the helper time to do its work.

The shortest program that exposes the difficulty is $T S$, with the two calls made to the same room. If the control gets back to $D$ before the helper, it reads the old value. Making its track longer might improve the odds, but a proof would now require a bound on how long the helper could take. There is an alternative. We already have a device capable of waiting for two marbles, and it has just become vacant.

= Two meetings at the same barrel
After the first release, route the control back to the barrel and the helper back by way of $D$. Even if we stop the helper for an hour on the way to $D$, the control cannot leave the barrel a second time until the helper has turned the lever.

If we repeat these routes, the marbles will go on meeting forever. Each needs a way to distinguish its first departure from its second. An ordinary alternating lever on each route does exactly that.

#pic("room","The shared switch, or room. All four dark circles labelled B lead to the one barrel drawn at the upper left. The small labels 1st and 2nd specify successive turns of C and H. The drawing gives connections, with lifts, supports and crossings left implicit.",w:92%)

== Model and initial conditions
A track has a fixed destination. Tracks may merge, and a lift may restore height. Every transit finishes in finite time without loss. At a lever, arrivals are processed one at a time and the new tilt persists. At a sorter each marble follows the exit for its material, even when two arrive in quick succession. The barrel holds either marble alone, releases both when full, empties completely and resets without intervention. We impose no relative speed on the two marbles.

Initially $B$ contains the helper. The next turn at $C$ returns the control to $B$, and the next turn at $H$ sends the helper to $D$. The next arm of $D$ is the stored bit. We count one turn of a lever, one passage through a sorter or one discharge of the barrel as a _contact_. An admissible schedule may change the order of available contacts, with each enabled transit eventually delivered.

#claim([Theorem 2 (local realisation)])[Starting from either bit, the room implements $S$ and $T$ for every admissible schedule. On $T$ the helper turns $D$ exactly once, strictly between the two releases of $B$. A new call may begin as soon as the control leaves the room.]

Why specify when the helper turns $D$? A check of the final bit alone would accept three turns as readily as one. It would also miss a turn that came too late for the next caller. We shall therefore follow the marbles up to the instant at which the control first reaches its exit.

#pic("meetings","The same barrel appears twice in this view of a through call. The two paths need not be traversed at the same rate. Each is a necessary route to the second release.",w:88%)

_Proof._ On $S$ the control turns $D$ and reaches its exit through the corresponding arm sorter. On $T$ the first release sends the two marbles through sorter $X$ to their private levers. The control returns by way of $C$. The helper reaches $D$ by way of $H$, and both arm sorters return it to $B$. There is exactly one visit to $D$ on either route available to the helper. By the second meeting, $C$ and $H$ have each turned once.

After the second release, $C$ sends the control out and $H$ returns the helper to $B$ without touching $D$. The control may leave before that return is complete. To see why the room is nevertheless ready, pause the construction at the instant of exit. The helper can be waiting at $X$, at $H$ or in $B$. In all three cases its remaining route avoids $D$. A new $S$ can therefore read immediately. A new $T$ must wait at $B$ until the helper arrives, at which point $H$ too has regained its original setting.

These three positions and the two possible data values describe all six states needed at the boundary between calls. The same argument applies from each, so induction covers any sequence of requests. #qed

== Accounting for an unfinished return
A through call involves two releases. On each release we count one contact at $B$, two at $X$ and one each at $C$ and $H$. Adding the visit to $D$ and its arm sorter gives twelve. Yet a direct count can give ten for one call and fourteen for the next.

#pic("cost","Two consecutive through calls from an enumerated run. B marks a release. The striped and plain circles record contacts by the control and helper respectively.")

Let $d$ count the contacts left on the return path, namely two at $X$, one at $H$ and zero at $B$. If $n$ contacts occur during a call, counting the work it inherits and the work it leaves unfinished gives
$ n + d_"end" = c + d_"start", quad c(S)=2, quad c(T)=12. $
The first two contacts of the second row complete the first call’s return. Over a sequence of calls the intermediate terms cancel.

== Replacing an entire network
At each exit of the control, retain its position and all the data bits. Forget where the helpers are on their way home. Call this operation $pi$. Let $F$ advance the ideal switch network by one call and $F_sigma$ advance the assembly of rooms to the next control exit under schedule $sigma$. Then
$ pi(F_sigma (x)) = F(pi(x)). $
Indeed, any helper moving in an inactive room can only finish its return. In the active room Theorem 2 gives the new bit and the exact outlet, which determines the next wire. Induction therefore preserves the whole memory and the control’s position at every call, even if a circuit revisits the same room immediately. We can now design circuits with the much simpler shared switch.

= Solving the counter problem
It is worth going back to the apparently useless suggestion of building two counters. Suppose we provide two copies $P$ and $M$ of each digit. With the through entrance we can now turn one copy on our way to reading the other. If the copies agree when we arrive, the copy we read still holds the old digit. By the time we depart, both copies have turned, so they agree again.

#pic("copies","One digit, initially one in both rooms. Addition visits M first and finishes at P. Subtraction visits P first and finishes at M. The coloured branch is the one taken. The two drawings use the same pair of rooms.",w:96%)

The choice of which copy to read last preserves the operation. A sense exit of $P$ always belongs to addition and a sense exit of $M$ always belongs to subtraction. We can connect outlet 1 of $P$ to the plus entrance of the next digit and outlet 0 of $M$ to its minus entrance. The remaining two outlets finish the operation. Beyond the last digit the two continuing tracks report overflow and underflow.

#claim([Theorem 3 (counting in both directions)])[For every $k>=1$, a circuit of $2k$ rooms adds or subtracts one modulo $2^k$ and reports both kinds of wrap. The result, exit and number of room calls are independent of the schedule. Each request uses at most $2k$ calls.]

_Proof._ At a visited digit the two calls invert both copies. Addition continues exactly when the old digit was one, subtraction exactly when it was zero. Write $x=2u+b$ for the initial value. For addition, if $b=0$ the answer is $2u+1$. If $b=1$, the low digit becomes zero and the remaining circuit adds one to $u$. For subtraction the corresponding alternatives are $2u$ when $b=1$, and $2(u-1)+1$ when $b=0$, with the high part interpreted modulo its capacity.

#pagebreak(weak:true)
Induct on the number of remaining digits, treating propagation past the last as a wrap. For final value $y$ and wrap indicator $w in {0,1}$, the two conclusions are
$ x+1=y+w 2^k quad "(add)", quad y+1=x+w 2^k quad "(subtract)". $
The path visits a nonempty initial segment of the digits, exactly twice per digit, and leaves the rest untouched. The projection just proved transfers this calculation to every schedule. #qed

For the three-digit example, $101$ becomes $100$ in both rows of Figure 3 after the first pair of calls. Addition leaves that pair at $P$ and continues. Subtraction leaves at $M$ and finishes. The two identical intermediate numbers conceal different locations of the control. That is where our original construction needed one more bit of information.

= From a pair of digits to a Turing machine
The counter makes particularly good use of its two copies. If our machine had a hundred states, we might try to keep a hundred copies of every tape square and give each state a private lever to read. We would then have to visit all the other copies before continuing, and a through track used by two of these visits would once again have to remember which visit it was serving.

There is a simpler use for the extra memory. At the entrance to a square, the machine state is still available in the choice of track. We need to preserve it only for the duration of a single read. Give each incoming track a small temporary memory, which we shall call its _flag_. Exactly one flag will be set when the control reaches the shared data lever. After the read, the state can be recovered by finding this flag.

== The return address
Number the incoming paths from zero and call them _callers_. A caller sets its own flag before entering $S$ of the data room. The two exits of that room lead through the flags in increasing order, along separate tracks called lanes zero and one. The lane carries the bit just read. On each lane a clear flag sends the control to the next flag, and a set flag sends it out of the row. The exit used therefore specifies _both_ a caller and a symbol.

#pic("caller","Caller 2 reaches the data room after setting flag 2. Reading a zero leads past two clear flags to a hit at flag 2. Exit (2, 0) can now be wired to the instruction for that case.",w:96%)

Each flag uses the same duplication trick as the counter, with one copy of its mark per lane. Setting the flag turns both copies from zero to one using through calls. A query reads the copy for its own lane. If it finds zero, it must undo that turn before continuing. If it finds one, the read has already cleared one copy, so it need only clear the other. Both outcomes leave a clear flag. Eight auxiliary rooms provide the separate paths needed for these operations. Appendix A gives the complete ten-room graph and a trace.

#pagebreak(weak:true)
It follows by induction along the row that caller $i$ always encounters exactly $i$ misses and one hit. Setting the flag costs 18 room calls, the data read costs one, a miss costs ten and a hit costs six. The total is
$ 18 + 1 + 10i + 6 = 25 + 10i. $
All flags are again clear when the operation ends. We have recovered the instruction, at the apparent price of disturbing the very bit we wanted to read.

== What remains to be written?
Suppose we have just read zero. If the instruction asks us to write one, the tape is already correct. If it asks us to write zero, we can recover the original bit by visiting the data lever again. The only remaining question is how to keep the second visit from being mistaken for the start of another instruction.

For every state $q$, numbered from zero, reserve callers $2q$ and $2q+1$. The first makes the read and the second, when needed, makes the correction. If the first return was on lane $b$, the second must be on lane $1-b$. Thus even after a correction, the return wire identifies the original state and the original bit. We can calculate its destination once, when laying the tracks. A halt also makes a correction, since stopping a Turing machine leaves the tape intact.

#claim([Theorem 4 (direct simulation)])[For a binary machine with $n$ states there is a repeated circuit of $20n+1$ rooms per square that simulates it. The circuit halts exactly when the machine does. Its terminal identifies the absolute head position and state, and the data rooms give the final tape.]

_Proof._ Use ten rooms for each of the $2n$ flags and one for the data. Wire each completed instruction to the first caller for the new state in the adjacent square specified by the move. For a halt, wire it to the terminal labelled with the current square and state. The calculation above gives a nonempty finite path to the prescribed destination, with all temporary bits restored. No other square changes along that path.

Concatenating these paths proves forward simulation. Conversely, any path to a terminal must contain the entire first instruction path, since every earlier contact has a prescribed successor. Removing the first path shortens the putative halting run. Induction on its length proves that every terminal comes from a genuine halt. The same positive lengths give arbitrarily long runs for a nonhalting machine. #qed

#pic("writers","The first two programs of Figure 1, now compiled into different tracks. The outline follows the head. The second program saves one correcting visit by caller 3, worth 55 room calls.",w:95%)

In both rows state zero writes one and moves right into state one. On zero, state one writes the chosen bit and moves left, staying in state one. On one it halts. The lower row costs $25+45+100$ calls, including the halt test. In the upper row the second cost rises to $100$. On a blank square, writing a one is cheaper than leaving the square alone.

#pagebreak(weak:true)
= One fixed circuit for all programs
Which wire would we move to turn the first program into the second? We would reroute the exit for state one reading zero so that it bypasses the correction. Our original question forbids even that change. We therefore use the same construction once more, this time for a machine that reads the instructions of another machine from its tape.

We use Minsky’s seven-state, four-symbol interpreter [6]. Its programs are written in a remarkably spare language. A _tag system_ has a word and a list of rules, one for each letter. The first letter determines a word to append. Delete the first two letters, append the chosen word, and repeat. A designated first letter requests a halt. Only words on which the required pair is available occur during our simulation.

#pic("tags","A program from Minsky [6]. Both steps use the rule for 2. The arrows follow the letter that survives each deletion. The 3 appended in the first step reaches the front in the second.",w:76%)

== How can deleting two letters read a bit?
In the Cocke–Minsky simulation [5], the tape to the left and right of the head is represented by two integers $l$ and $r$. The nearest bit on each side is the least significant. We carry the state and scanned symbol separately. After writing $w$ and moving right we must make the update
$ (l, r) arrow.r (2l+w, floor(r/2)), quad "new symbol" = r mod 2. $
The left update is easy to imagine in a language that appends words. Represent a number by that many copies of a letter, double each copy and append one extra copy if required. The interesting part is the right update. How can a device that always deletes two letters tell whether a number is odd?

At the relevant stage of the construction, the word begins with one header $S$ and $r$ copies of $s$, followed by a pair $D_1 D_0$. Grouping consecutive deletions in parentheses gives
$ mat(delim: #none, r=2, (S s) (s D_1), bold(D_0) dots; r=3, (S s) (s s), bold(D_1) D_0 dots). $
For $r=2j+e$, exactly $j$ copies of $s$ begin deleted pairs. The next rule is chosen by $D_e$. Thus the number of applications of the rule for $s$ supplies the quotient, and the identity of the next letter supplies the remainder.

#pagebreak(weak:true)
== From the tag program to the track
We use three results from the companion paper [8, §§3–12]. The Lean proofs use the same encodings and wiring as the construction here. Each result tells us where to look for the end of one step in a longer sequence of smaller steps.

*The simulation of one instruction.* At the start of each instruction the word consists of two blocks representing the integers, with the machine state and scanned bit carried by the letters. The alignment calculation above selects the next scanned bit throughout the new blocks. A left move exchanges the roles of the two sides. Each instruction takes a positive finite sequence of deletions and produces the representation of the next configuration. A halting instruction instead prepares a stop pair followed by a protected copy of the answer.

*The simulation of a deletion.* Minsky’s machine uses symbols $0,1,A,y$. At its instruction boundary a letter $a$ has code $A y^(c(a))$. The number $c(a)$ is one plus the total length of the preceding rules’ outputs, counting the stop entry as three places. This choice lets the head locate the correct rule by counting back through the program. The machine copies the production to the end of the word and returns to the next instruction boundary. The stop rule instead performs a final sweep and leaves a decodable answer.

#pic("window","Ten consecutive cells of the actual initial inscription for the first program in Figure 1. Its program ends at −1. The same four-symbol circuit is repeated on both sides of zero.",w:91%)

*The simulation of the interpreter.* Each four-symbol cell has 1,666 rooms. The entrance identifies one of seven states. For each of the 28 state-symbol pairs we follow the fixed wires from the appropriate entrance to its first external exit. Each path takes between one and 1,500 room calls. We check the exit and the entire resulting configuration of the cell against the prescribed move. In particular, a cell left storing $A$ is in exactly the condition of a freshly prepared $A$ cell. This is the invariant that lets a finite case analysis apply to a run of unbounded length.

== Proof of the main theorem
Given a binary machine and a finite description of its initial tape, compile the rules and write the encoded program at negative addresses. Write the encoded data from address zero onwards. Only finitely many cells differ from the uniform blank configuration. The control enters cell zero at port 13 in every case. No time bound or eventual limit on the head’s travel is part of the inscription.

By the three simulation results, every source step produces a positive finite sequence of room calls. The projection in §4 gives the same sequence of control positions and data bits under every schedule. If the source halts, the stop procedure reaches the halt exit. If it does not, every finite prefix can be extended by at least one more call. No halt is possible inside a simulated step, since every proper prefix has a successor. This proves halting equivalence before the output is examined.

#pagebreak(weak:true)
For the output, a reader starts at zero and skips blanks to find the answer block. The stop procedure has protected each payload letter by duplicating it. After removing this duplication, the reader obtains a header, a run for the left integer, a separator and a run for the right integer. The header code is $12+4q+2b$ for state $q$ and scanned bit $b$. The reader therefore needs neither the program nor its length. Expanding the integers in binary recovers the tape relative to the final head. An absolute translation is lost in this encoding.

Finally, fix any finite prefix of the interpreter run. The initial inscription and every cell visited during the prefix lie in a finite interval. Every wider strip reproduces the prefix by the same local invariant. The strip may be chosen before the schedule. If the marble attempts to leave a shorter strip on either side, it reaches that side’s boundary exit, which is distinct from the halt exit. This proves the main theorem. #qed

== Returning to the three programs
The three encoded programs in Figure 1 occupy 13,351, 13,605 and 12,440 cells respectively. Even the blank input occupies 60 symbols, because it describes an initial state, a scanned zero and two empty sides of the tape. The first two computations fit on one common finite interval, and the third keeps extending its reach. The lengths come from evaluating the encoder. Lean establishes the two halts and the infinite run by the simulation theorem.

We can now explain the asymmetry in Figure 1. The interpreter searches the region on the left for a rule, copies the word it finds to the right and returns to the next letter awaiting deletion. The two regions are made of identical cells. Their different roles come from this repeated journey across the boundary.

How much work goes into the two deletions of Figure 14? We can follow the entire computation if we start directly with the short tag program. On a simulated strip of 73 cells the interpreter takes 1,929 moves to halt, including the final sweep. The control passes through a room 2,073,948 times.

For a further check we chose two hand-written tag programs. One copies a bit and the other negates it. The four trials start in interpreter state 2 on a common strip of 393 cells containing 654,738 rooms.

#pic("trials","Four finite replays at the same starting port. Pending work counts individual helper contacts left at the first halt, under one schedule that defers returns in idle rooms.",w:93%)

In the second trial the answer is already available while 215,843 contacts remain. We know why the reader can safely ignore them. Every such contact is on a helper’s return path, and none of those paths passes through a data lever. The replays compare the full final tape, position and state with the interpreter.

#pagebreak(weak:true)
= What changes if two marbles are too light?
The proof has so far made an assumption about the barrel that a manufacturer has little reason to satisfy. A barrel sold for a marble run might tip under the weight of four marbles rather than two. Before discarding it we should ask which feature of the two-marble experiment we actually used. At the second meeting we needed to know that the particular marble sent to turn the data lever had returned.

Suppose each room contains $m>=1$ identical helpers and one control arrives from outside. We can still certify that return by having the barrel wait for _all_ the marbles. We shall arrange for just one helper to reach $H$ on each release, sending the other $m-1$ back to $B$. The selected helper need not be the same individual on both releases. The position of $H$ determines what the selected marble does.

== A test using three loads
Write a load as $(p,h)$, with $p$ controls and $h$ helpers. We require a release exactly at $(1,m)$, followed by complete discharge and automatic reset. Suppose first that triggering depends only on the counts, and that adding a marble cannot prevent a release. In that case it suffices to check three loads.

#pic("loads","For three helpers these are the two largest incomplete loads and the full load. Every incomplete load is contained in one of the first two.",w:86%)

Indeed, a proper load either lacks the control or lacks at least one helper. If $(0,m)$ and $(1,m-1)$ both wait, monotonicity forces every proper load to wait. A release at $(1,m)$ therefore occurs precisely at the last arrival, whatever the order.

For example, let each helper weigh one unit, the control two units and the threshold five. The loads in the figure weigh three, four and five. In general, let the helper weigh $w$, the control $W$ and the threshold be $K$. If weights add and $0<w<=W<K$, choose
$ m = ceil((K-W)/w). $
Removing even the lightest marble now prevents release. The number of helpers can thus be fixed before we know the program. The three-load test is sufficient only under the stated hypotheses. Hysteresis, for example, would require us to check the history of the load.

== Choosing one helper without a clock
The remaining problem resembles our original counter. On each release we must let $m-1$ helpers go by before allowing one through. The next release must find the apparatus in exactly the same state.

Write $m-1$ in binary, most significant digit first. Install an alternating lever for each digit, initially sending left. A right turn leads to the next lever, or to $H$ at the end. A left turn at a one leads to $B$, while a left turn at a zero returns the marble to the start of the chain. For $m=1$ the chain is empty.

#pic("selector","With three helpers, the binary digits are 1 and 0. Visits to the first lever lead in turn to the barrel, back to the start, to the barrel and finally to H. The four visits involve only three marbles.",w:88%)

#claim([Lemma 2 (selection)])[For every order of contacts the chain delivers one helper to $H$. At that instant all the other helpers are committed to $B$ and every selector lever is restored.]

_Proof._ First allow one trip at a time. An empty chain sends the first helper directly to $H$. Suppose a chain returns $r$ helpers to $B$ before passing one through with its levers restored. Append a lever for digit $d$. The helper that would have got through now turns the new lever left. This returns one additional helper to $B$ if $d=1$, and recycles it otherwise. The old chain repeats its cycle. Its next success turns the added lever right and reaches $H$. We have obtained $2r+d$ returns to $B$, exactly the recurrence for appending a binary digit.

Now suppose several helpers are waiting at different levers. Turns at two such levers commute, since each uses a helper already there and affects only its own lever. Helpers at the same lever are interchangeable. Any enabled turn must occur in a completed run, since the waiting helper cannot disappear. Commute the first such turn to the front of our serial completion. Whichever enabled turn we choose, we are left with a completion one step shorter. Induction on its length proves termination with the same result for every order, as in the theory of abelian networks [7].

A left turn cannot be last, since it would leave its lever unrestored. A right turn cannot be last either, since it leaves a helper at the next port. The last contact is therefore the delivery to $H$. #qed

Each added lever doubles the number of trips. For $k$ levers there are $2^k-1$ left turns and equally many right turns, plus one final delivery. The exact total is $2^(k+1)-1$ selector contacts. When using the accounting of §4, we contract a selection to one delivery. The next full load still requires every return, so Theorem 2 and both simulations continue to hold.

#pagebreak(weak:true)
= What would establish the result for Marble Rush?
A proof about a discrete model can be wrong about a toy in a particularly instructive way. A barrel may tip, a magnetic pickup may lift a metal ball and a green lever may alternate perfectly, yet the combination can fail on the second call. The argument above lets us specify tests that could reveal such a failure.

#pic("stock","Two candidate parts from the manufacturer’s documents [9–11]. The dashed paths are hypotheses. A track below the cable in configuration 6 of set 5716 suggests a possible landing place for the ordinary marble.",w:93%)

*Release.* The proposed control is a metal-core marble and the helpers are ordinary marbles. The first question for barrel M-18 is whether the control can tip it alone. If so, the control might leave before the helper changes the bit. With a candidate group size, the next test is to pause after every arrival, varying the control’s position in the stream and observing two successive loads. Early tipping, incomplete discharge or failure to reset would invalidate the proposed use. In the expanded discrete model a release one helper short permits a wrong exit at every size tested, from one to twelve helpers.

*Separation.* The magnetic zipline M-56 is useful here only if two kinds of marble entering from a common feed reliably reach separate, usable tracks. The important test is a mixed burst from the barrel. An isolated magnetic pickup cannot establish what happens to the marble immediately behind it. The material distinction must also survive the journey to either arm of the data lever.

*Reuse.* Both kinds of marble must turn the same lever reliably. Starting with the same initial tilt, compare $S T$ with $T S$, then try consecutive through calls with no intervention. The original control must leave at the prescribed exit and all helpers must stay in the room. Even a successful room would still need legal joints, lifts, crossings and a layout that can be repeated next to itself.

A room with one helper uses three levers, three material sorters and one barrel, in addition to the tracks. For $m$ helpers add one lever per binary digit of $m-1$, with none for zero. A strip of $N$ rooms uses $1+N m$ marbles. These figures give some measure of the distance between a proof of computational power and a practical computer.

We began by asking how one arrangement of tracks could execute different programs. Consider the two kinds of order on which the answer depends. Interchanging two instructions of the program must sometimes change the result, as in the counter. Interchanging two independent arrivals inside a room must never change it. The sorters let the circuit preserve the first distinction. The second meeting at the barrel lets it ignore the second. Whether unmodified Marble Rush parts can do both remains open.

#pagebreak(weak:true)
#heading(numbering:none)[Appendix A. Wiring a return flag]
The flag used in §6 stores its mark in rooms 0 and 1. Their bits agree at every completed operation. Rooms 2 through 9 are auxiliary bits, initially one. The two copies of the mark let the choice of entrance preserve the lane of a query. The auxiliaries let the same mark be changed for three distinct reasons, namely setting it, undoing a miss and clearing it after a hit on the other lane.

Room $i$ has sense port $2i$ and through port $2i+1$. Each column below gives the three destinations of one room. Internal entries are port numbers. The five external exits are send ($E$), miss on lane $j$ ($M_j$) and hit on lane $j$ ($H_j$).

#align(center)[
  #set text(size:10.7pt)
  #table(columns:11,stroke:none,align:center,inset:(y:4pt,x:6.1pt),
    table.hline(stroke:.5pt+mist),
    [*Room*],[0],[1],[2],[3],[4],[5],[6],[7],[8],[9],
    table.hline(stroke:.5pt+ink),
    [$S_0$],[9],[17],[$H_1$],[11],[$M_0$],[3],[$H_0$],[19],[$M_1$],[$E$],
    [$S_1$],[13],[5],[5],[1],[9],[1],[13],[3],[17],[3],
    [$T$],[7],[15],[6],[4],[10],[8],[14],[12],[18],[16],
    table.hline(stroke:.5pt+mist))
]

Setting a clear flag starts at port 1. A query on lane $j$ starts at port $2j$. Each visit chooses the row for its entrance and old bit, changes that bit and follows the indicated wire. For example, when caller 2 reads a zero in §6, the last flag it visits is set. The complete query is as follows.

#pic("flag","The six ports of a hit on lane zero, followed by the individual calls. Port 3335 is the external exit labelled H₀ in the table. The trace is generated from the wiring in Flag.lean.",w:94%)

Room 0 is cleared on the first call and room 1 on the fourth. The two intervening turns change rooms 6 and 7, which are restored in reverse order. The other six rooms are untouched. To check the whole flag it suffices to follow four more paths. A query on lane one has the same six-call cost on a hit. A miss on either lane takes ten calls and leaves the flag clear. Setting it takes eighteen and reaches $E$ with both marks set. Each of these five traversals restores all auxiliary bits.

#pagebreak(weak:true)
#heading(numbering:none)[Appendix B. Verification and sources]
#let src(file, name) = link(root+file+".lean",text(font:"DejaVu Sans Mono",size:8.5pt,name))
#let u(file,name) = src("universality/"+file,name)
#let ob(file,name) = src("one-barrel/"+file,name)
The #link(root+"universality/verification.log")[main audit] reports dependencies for 268 declarations in Lean 4.24.0. The local theorem uses no axioms. Both simulation theorems report only `propext` and `Quot.sound`. The new #link(root+"one-barrel/results.txt")[counter supplement] checks five further declarations separately. All five report the same two standard axioms. The links below point to the corresponding files.

#block[
  #set text(font:sans,size:10.1pt)
  #table(columns:(43%,57%),stroke:none,inset:(y:3.25pt,x:4pt),fill:(x,y)=>if calc.even(y) {rgb("#edf4f4")},
    [Conservation and obstruction],[#u("Balance","excess") · #ob("Counter","no_counter")],
    [First exit and immediate reuse],[#u("OneBarrel","meetings · reuse_cost")],
    [Substitution and capacity],[#u("OneBarrelNetwork","project") · #u("OneBarrelCapacity","capacity · terminal")],
    [Counter wiring and arithmetic],[#ob("Counter","digit · ripple · count")],
    [The flag and its return path],[#u("Flag","ask_ok") · #u("Dispatch","call_exact")],
    [The direct construction],[#u("Design","instruction_exact") · #u("OneBarrelBatch","Group.direct")],
    [Tag encoding and interpretation],[#u("CockeMachine","macro_step") · #u("Interpret","interpret")],
    [Universal line and decoded output],[#u("Full","Seven.universal") · #u("OneBarrelBatch","Group.universal")],
    [Three programs on a common input],[#u("Examples","two_programs · no_halt")],
    [Larger loads and selection],[#u("Load","three_loads") · #u("SelectorFlow","exact_orders · selection_last")])
]
#link(root+"one-barrel/README.md#reproduce")[Reproduction instructions] include independent enumeration of 560 single-helper histories and a search of 336,414 states with one to twelve helpers. The larger finite replays use precomputed local paths, retaining any unfinished return at each room. These are discrete checks. No physical assembly or successful bench test is claimed.

== References
#let refline(n,body) = block(above:4.1pt,below:4.1pt)[
  #set text(size:10.25pt)
  #set par(leading:0.41em,justify:false)
  #grid(columns:(21pt,1fr),[#text(teal)[#n.]],body)
]
#refline(1)[A. Chalcraft and M. Greene. #link("https://monochrom.at/turingtrainterminal/Chalcraft.pdf")[Train Sets]. _Eureka_ 53, 5–12 (1994).]
#refline(2)[J. Dohrau, B. Gärtner, M. Kohler, J. Matoušek and E. Welzl. #link("https://arxiv.org/abs/1605.03546")[ARRIVAL: A zero-player graph game in NP ∩ coNP]. _A Journey Through Discrete Mathematics_, 367–374 (2017).]
#refline(3)[H. Ani, E. D. Demaine, D. Hendrickson and J. Lynch. #link("https://erikdemaine.org/papers/GadgetsIO_TCS/")[Trains, Games, and Complexity: 0/1/2-Player Motion Planning through Input/Output Gadgets]. _Theoretical Computer Science_ 969, 113945 (2023).]
#refline(4)[L. Pitt. #link("https://arxiv.org/abs/2110.09343")[Turing Tumble is Turing-Complete]. _Theoretical Computer Science_ 948, 113734 (2023).]
#refline(5)[J. Cocke and M. Minsky. #link("https://research.ibm.com/publications/universality-of-tag-systems-with-p-2")[Universality of Tag Systems with P = 2]. _Journal of the ACM_ 11, 15–20 (1964).]
#refline(6)[M. L. Minsky. #link("https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf#page=27")[_Computation: Finite and Infinite Machines_]. Prentice-Hall (1967), §14.8.1, Table 14.8-1.]
#refline(7)[B. Bond and L. Levine. #link("https://arxiv.org/abs/1309.3445")[Abelian Networks I. Foundations and Examples]. _SIAM Journal on Discrete Mathematics_ 30, 856–874 (2016).]
#refline(8)[Universal Marble Computer project. #link(root+"universality/UMC-Universality.pdf")[_One Marble, Two Proofs_]. Companion paper and #link(root+"universality/README.md")[Lean development] (2026).]
#refline(9)[VTech. #link("https://www.vtechtoys.com/assets/images/default/brands/marblerush/529600_web_manual_build-1_level-1.pdf#page=4")[Tip & Swirl], set 5296, p. 4, barrel M-18.]
#refline(10)[VTech. #link("https://www.vtech-jouets.com/marblerush/dino-adventure-magnetic-set")[Dino Adventures Magnetic Set]. FAQ on metallic and ordinary marbles.]
#refline(11)[VTech. #link("https://www.marblerush.com/assets/images/mr/FRfre/items/1fb90a49-eed4-41a9-a29e-b2e127b01fd8/5yhyCIftHVBvLWC8I1IGeqLFxSmTIThxbrng3cBB.pdf#page=13")[Set 5716, configuration 6], pp. 13 and 15, track T-14 and zipline M-56.]
