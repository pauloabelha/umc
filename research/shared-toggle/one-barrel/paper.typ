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
    #smallcaps[Universal Computation in a Marble Run]#h(1fr)#emph[
      #let labels = ("", "Introduction", "The counter", "A conservation bound", "The shared switch", "Direct simulation", "The fixed interpreter", "Physical assumptions")
      #let sections = query(heading.where(level:1)).filter(h => h.location().page() <= here().page())
      #let section = sections.filter(h => h.numbering != none).len()
      #let appendix = sections.len() - section
      #if appendix > 0 [Appendix #numbering("A",appendix)] else [§#section #h(2pt) #labels.at(section)]
    ]
    #v(-3pt)
    #line(length: 100%,stroke: 0.45pt + mist)
  ], footer: context [
    #set text(font: sans,size: 9pt,fill: gray)
    #link(root + "one-barrel/README.md")[UMC  #h(4pt) · #h(4pt) December 2026]
    #h(1fr)#text(ink,10.5pt,weight: "bold", counter(page).display())
  ])
#set text(font: "Libertinus Serif",size: 11.7pt,fill: ink,lang: "en",region: "GB")
#set par(justify: true,leading: 0.64em,spacing: 0.98em)
#set heading(numbering: "1.1")
#show heading.where(level:1): it => block(above: 17pt,below: 8pt,sticky: true)[
  #set text(size: 18pt,weight: "bold")
  #if it.numbering != none [#text(teal,counter(heading).display())#h(9pt)]#it.body
]
#show heading.where(level:2): it => block(above: 13pt,below: 6pt,sticky: true)[
  #set text(size: 13.2pt,weight:"bold")
  #if it.numbering != none [#text(teal,counter(heading).display())#h(8pt)]#it.body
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
#paper([Universal computation in a marble run], "Universal Marble Computer", [Sixth edition #h(4pt) · #h(4pt) December 2026])
#let synopsis(body) = block(inset:(x:14pt),above:3pt,below:10pt)[
  #set text(size:10.65pt)
  #set par(leading:0.56em)
  *Abstract.* #body
]
#let strip(label,content) = block(width: 100%, inset:(x:12pt,y:8pt), above:10pt,below:10pt,fill:rgb("#edf4f4"),breakable:false)[
  #set text(font:sans, size:10.3pt)
  #set par(leading:.55em, justify:false)
  #text(weight:"bold",fill:teal)[#label]
  #v(3pt)
  #content
]
#let routes() = strip([Two routes through X with distinct returns])[
  #grid(columns:(24%,43%,33%),row-gutter:7pt,align:left+horizon,
    [Enter at X],[$X arrow.r U_1 arrow.r V_0$],[Leave by #text(teal)[$V_0$]],
    [Enter at V],[$V_1 arrow.r X arrow.r U_0$],[Leave by #text(ember)[$U_0$]])
]
#let banks() = strip([The cost of keeping the return tracks distinct])[
  #grid(columns:(23%,17%,32%,28%),row-gutter:6pt,align:left+horizon,
    [Bit], [Readers], [Paths per group], [Rooms],
    [High], [7], [$6+14+3=23$], [$2 dot 7 dot 23=322$],
    [Low], [14], [$13+28+7=48$], [$2 dot 14 dot 48=1 thin 344$])
  #v(3pt)
  #line(length:100%,stroke:.4pt+mist)
  #align(right)[#text(weight:"bold",fill:teal)[322 + 1,344 = 1,666 rooms per cell]]
]
#let reasons() = strip([Three reasons to turn copy zero through T])[
  #grid(columns:(31%,69%), row-gutter:6pt,
    [Set the flag], [Continue to the other copy, then enter the data room.],
    [Undo a miss on lane 0], [Continue to the next flag on lane 0.],
    [Clear after a hit on lane 1], [Return the caller’s answer on lane 1.])
]
#let paths() = strip([Two reads of A on the same wiring])[
  #grid(columns:(23%,27%,25%,25%),row-gutter:5pt,
    [Start],[At call 1,070],[Still to do],[Exit],
    [$q_2$ at port 45], [#text(teal)[01, ready for y]],[None],[$R_6$ at 1,070],
    [$q_7$ at port 13], [#text(teal)[01, ready for y]],[Turn low bit],[$R_2$ at 1,434])
]
#let bench() = strip([Predictions for a single room, starting at zero in each row])[
  #grid(columns:(23%,49%,28%),row-gutter:5pt,
    [Requests],[Control exits, in order],[Final data bit],
    [$S T$],[Left · through],[0],
    [$T S$],[Through · right],[0],
    [$T T$],[Through · through],[0],
    [$T T S$],[Through · through · left],[1])
]

#let levels() = strip([Four descriptions of the same computation])[
  #grid(columns:(26%,50%,24%), row-gutter:6pt,
    [*Level*],[*How the program is represented*],[*One step*],
    [Binary machine],[An instruction for each state and bit],[An instruction],
    [Tag system],[A rule for each letter],[A pair deletion],
    [Minsky’s machine],[A book of rules on a four-symbol tape],[A table move],
    [Marble run],[Initial lever settings in identical cells],[A room call])
]

#synopsis[We construct a universal computer in a discrete model of a marble run inspired by VTech Marble Rush. A fixed arrangement of tracks interprets a program and its input, both encoded in the initial positions of levers. The central problem is to let several instructions use the same bit of memory when its lever has only one entrance. We prove a limitation on circuits of alternating levers and give a construction that overcomes it using two kinds of marble and a tipping barrel. We verify in Lean both the direct simulation of a given binary Turing machine and the construction of the fixed interpreter. The physical behaviour required of the commercial parts remains to be established.]

= Introduction
A universal computer can be built before anyone has decided what to compute with it. The reason is that a description of a machine can itself serve as input to another machine. If the second machine knows how to interpret such descriptions, its designer can fix the mechanism once and leave the choice of computation to the programmer.

In a mechanical computer the distinction between mechanism and program is particularly tangible. The builder decides which parts to use and how to connect them. The programmer chooses the initial settings of the movable parts. What requires explanation is how those positions come to govern the subsequent motion of the machine. A drawing that labels a junction “take the branch specified by the program” leaves precisely that part of the computation unexplained.

This paper studies the question in a model of a marble run. The track consists of a row of identical cells, each containing a finite assembly of parts that can be used repeatedly. A travelling marble moves from cell to cell. Its position tells us which cell is active, and the settings of the levers in the cells constitute the memory. More memory is available by extending either end of the row with blank cells of the same design.

The appeal of this model is that the simplest part already seems to do everything one could ask of a bit. A green lever has two stable positions. Each passing marble changes the position, and the side on which it leaves tells us the previous position. Yet the lever has only one entrance. If two instructions consult the same lever, their approach tracks must merge. Unless the marble leaves some trace of its approach before the junction, its exit will tell us the bit it read while giving us no way to identify the instruction that asked for it.

We shall see that this difficulty arises even in a counter with just two operations. Understanding why it arises, and exactly what would suffice to remove it, leads to the construction of a programmable machine.

#pagebreak(weak:true)
== The meaning of universality
We take a deterministic binary Turing machine as our standard of computation. Its tape extends in both directions and holds one bit per square. At each step the machine consults its current state and the bit under its head. The corresponding instruction either halts or specifies a bit to write, a move of one square to the left or right, and a new state. A finite input specifies the initial state, the head position and the contents of a finite interval outside which the tape is blank.

Let $R(C,M)$ mean that a circuit $C$ simulates a machine $M$ on every such input. There are two natural claims one can make about a collection of mechanical parts.
$ forall M thin exists C quad R(C,M) quad "and" quad exists C thin forall M quad R(C,M). $
The first allows a new circuit for each instruction table. The second requires a single circuit that can interpret all the tables. We require in addition a uniform algorithm for loading that circuit and a single procedure for reading its answer. Neither procedure may depend on knowing in advance how long the computation will take.

#claim([Main theorem (fixed interpreter)])[Under the component laws of §4, there is a fixed, extensible line of identical cells with a fixed start and a uniform decoder. For every deterministic binary Turing machine and every initial configuration with finitely many nonzero squares, we can effectively set finitely many levers so that for every admissible order of arrivals the control marble reaches the halt exit if and only if the machine halts. On halting we recover its final state and its entire tape relative to the head.]

The qualification about the final head matters. A complete answer identifies the bit at the head and the bits at every distance on either side. Even two computations that halt in the same state over the same bit can therefore give different answers.

#pic("programs","Three programs for the same track. Each starts at the arrow with the same blank input. The lengths count symbols in the encoding, drawn schematically. The two boxes show the final bit under the simulated head and its neighbour on the right.",w:99%)

The first program in Figure 1 starts on a blank tape, writes a one, moves right, writes a zero and returns to halt over the one. The second changes only what it writes on the right. To tell their answers apart we must recover a square the head has already left. The third program writes ones while moving right indefinitely. It tests the other half of the theorem, since the interpreter must never report a halt for it.

#pagebreak(weak:true)
== The problem of shared memory
To understand what the apparatus has to do, consider a single transition of the simulated machine. Suppose that each tape square has a cell of its own and that each state has an approach track into that cell. A marble entering on track $q$ represents the head in state $q$. If the stored bit is $b$, the circuit has to select the instruction for the pair $(q,b)$. Once it has done so, the next state can be conveyed simply by connecting the outgoing track to the appropriate entrance of the neighbouring cell.

The difficulty is in forming that pair. Suppose states A and B both read zero, but one must move left and the other right. If the two approach tracks meet at the lever, the marble reaches the same place with the same lever setting in either case. Any deterministic continuation from that point will make the same decision twice.

#pic("merge","Two states share a single memory bit. The outlet identifies the old bit, but the junction has discarded the distinction between states A and B.",w:81%)

Mechanical models differ in the ways they allow a moving object to leave information behind. In the train sets of Chalcraft and Greene [1], a train can set a point by crossing it from the other direction. Our lever has only the alternation rule familiar from the switching graphs of #smallcaps[Arrival] [2]. As in Pitt’s construction for Turing Tumble [4], we allow the supply of memory to grow with the computation. The problem here concerns access to a single bit even when ample space is available.

== Structure of the proof
Sections 2 and 3 isolate this problem by replacing the machine state with a choice between addition and subtraction. A conservation argument shows why extra tracks and levers alone cannot give the required counter a reliable overflow exit. Section 4 uses the limitation to identify a sufficient additional operation. A second marble can change a shared bit on behalf of the travelling marble, provided the two can meet again before the change is used.

The resulting switch supports two constructions. Section 5 shows how to build an arbitrary binary instruction table into the wiring. Section 6 uses the same switch to build one particular interpreter and supplies the encoding and decoding needed for the main theorem. The first construction explains how to implement an instruction. The second makes the instructions themselves programmable.

Section 7 returns to the mechanical assumptions. It shows how a barrel that needs a heavier load can serve the same purpose and states what remains to be tested with unmodified Marble Rush parts.

#pagebreak(weak:true)
= A counter as a test of shared memory
A counter has the useful property that we already know how to build half of it. In a binary counter that only adds one, each digit has a single job. When it receives a carry, it changes its value and passes the carry on if its old value was one. The green lever performs exactly this operation.

To see the correspondence, label a lever by the side on which the _next_ marble will leave, zero for left and one for right. If the last marble went left, the lever rests on the left. The next marble tips it to the right and leaves on the right. Thus a lever holding $b$ sends the marble to exit $b$ and comes to rest holding $1-b$. We call this operation _sense_, abbreviated $S$. Starting at zero, a single lever records the parity of the number of arrivals.

In a three-bit counter the least significant lever receives every marble. Its exit 1 feeds the next lever, whose exit 1 in turn feeds the third. An exit 0 at any stage finishes the addition. For example, the fourth marble encounters the number three, written $011$ with the least significant digit on the right. Its passage produces the successive settings
$ 011 arrow.r 010 arrow.r 000 arrow.r 100. $
The same marble that turns a one into a zero carries the addition to the next digit. On the eighth addition all three digits change to zero and the marble leaves through exit 1 of the last lever. A cup under this exit gives a permanent record of _positive overflow_.

== Two operations on the same digits
Subtraction requires the same changes to the digits but the opposite rule for continuing. A zero becomes one and passes a borrow to the next digit, whereas a one becomes zero and ends the operation. The distinction matters as early as the first turn.

#pic("counter","At five, the first turn gives 100 in both cases. Addition must now continue to six. Subtraction has already reached four.",w:87%)

In the example both requests must change the rightmost bit of five. The marble leaves the first lever on the right in either case, with the counter now showing four. From this point a subtraction is complete, while an addition must continue. The two incoming tracks play exactly the role of states A and B in Figure 2. To choose the next track the device must have preserved some record of the request.

This observation explains why simply adding another inlet to the counter fails. It leaves open the possibility that a more elaborate arrangement of levers could preserve the missing information. To test that possibility we need a consequence of correct counting that is independent of how the digits are stored.

#pagebreak(weak:true)
= A bound on the effect of reordering
The overflow cup gives us such a test. We require the counter to represent the numbers from zero to seven, with subtraction from zero wrapping to seven and addition to seven wrapping to zero. Only the latter event puts a marble in the cup. We send one marble per request, allowing each operation to finish before starting the next.

Starting at zero, perform one addition and one subtraction. Now consider the same requests in the opposite order. Both trials return the counter to zero, so they can be repeated indefinitely. The difference between them lies entirely in the route back to zero.

#pic("wraps","The digits finish where they started. Only the lower experiment contains an addition at seven, so only that experiment puts a marble in the cup.",w:96%)

After a hundred repetitions, each trial has used a hundred marbles at each inlet. Yet one cup must be empty and the other must contain a hundred marbles. A device that can hold a few marbles back might conceivably create a small discrepancy between the counts. What it would have to explain here is a discrepancy that grows without bound, with no difference at all in the number supplied to either inlet.

== Parts with predetermined destinations
An alternating lever has a restrictive property that becomes apparent when we consider all its departures together. Once we know its initial setting, we can write down the destination of the first marble to leave, the second, and so on, before any marble has arrived. The same is true of a tipping barrel with one spout. The barrel may change the times of departures and even the order of the marbles, but the destination of each departure is fixed.

#pic("prefix","The first four departures cancel in pairs. The three extra departures in the first trial can account for at most three extra arrivals downstream.",w:86%)

For any part with this property, the shorter of two departure lists agrees with the beginning of the longer one. After we cancel this common prefix, every extra departure can account for at most one extra arrival downstream. A loop can make a marble depart many times, but each trip round the loop also accounts for an arrival _inside_ the device. The following bound expresses what is left when we account for both.

#pagebreak(weak:true)
Let the device consist of finitely many parts joined by fixed tracks. We can treat a stretch of track as a part with one outlet, so that a marble in transit is always included in the inventory. Each part $v$ conserves marbles and has a fixed list
$ d_v (1), d_v (2), d_v (3), dots $
of successive destinations. A part may choose when to release a marble, which marble to release first and how many to release together. The list need not be periodic.

#claim([Lemma 1 (excess at an exit)])[Start two trials with the same inventory and the same destination lists. Supply the same number of marbles to each inlet in both trials, in any order. At any chosen exit, the first trial can have delivered at most $H$ more marbles than the second, where $H$ is the number still inside the device in the second trial.]

_Proof._ At each part subtract the number of departures in the second trial from the number in the first. Keep only the positive part of this difference and sum over all parts to obtain $D$. Define $I$ in the same way for arrivals from internal tracks, and let $X$ be the positive part of the difference at the chosen exit.

We first count the extra departures by their destinations. Cancelling the common prefixes as in Figure 5 leaves $D$ departures of the first trial. Each can contribute at most one extra arrival, either at a part or at an exit. Where tracks meet, a surplus on one track may cancel a deficit on another. Consequently $X+I<=D$.

Now count the same departures by their origins. At each part the initial stock and external supply agree in the two trials. Any excess of departures in the first trial must therefore have come from extra internal arrivals or from stock that the second trial still holds. Summing over the parts gives $D<=I+H$. Combining the two estimates eliminates the internal traffic,
$ X+I <= D <= I+H, quad "so" quad X<=H. $
The bound is independent of the number of journeys made inside the device. #qed

#claim([Theorem 1 (the counter obstruction)])[No finite device of this kind with bounded retained stock can count both ways on $0,dots,K$ for $K>=1$ and correctly report positive overflow for every sequence of requests.]

_Proof._ Starting at zero, repeat subtraction followed by addition $r$ times. Each pair visits $K$ and produces one positive overflow. Reversing each pair takes the count through one and produces none. Both trials have the same supply at each inlet. Choosing $r$ larger than the bound on retained stock contradicts Lemma 1. #qed

The scope of the theorem is quite specific. We used the overflow exit to observe the effect of reordering, so the argument leaves open what a different representation of the answer might allow. For our purposes, the most useful feature of the proof is the cancellation in Figure 5. If a part can choose a destination according to the _kind_ of marble arriving, even the first departures of two trials may go to different places.

#pagebreak(weak:true)
= Two meetings at the same barrel
Consider the smallest counter covered by Theorem 1. Modulo two, adding one and subtracting one have the same effect on the stored value. The difference is in the information required at the exit. Addition must report whether the old bit was one, in which case it overflowed. For subtraction the test in §3 requires no report at all.

Thus our first goal is a single bit with two entrances. A marble entering at $S$ senses the old bit as in §2. A marble entering at $T$ takes a fixed _through_ exit. Both visits invert the same bit. Writing the new bit first and the destination second, we require
$ S(b) = (1-b, "exit " b), quad T(b) = (1-b, "through exit"). $
This is the toggle switch coupled to a toggle line studied by Ani, Demaine, Hendrickson and Lynch [3]. We call the combined operation a _shared switch_ and the assembly implementing it a _room_. For the counter test, we can put the overflow cup under sense exit one. In the computer we connect each exit to the next operation so that the same marble can continue.

#pic("lever","The data lever D already implements S. The bit names the next exit. A lever resting to the right therefore stores zero.",w:70%)

We can preserve the single entrance of the data lever $D$ by assigning the two visits to different marbles. The marble travelling through the computer, the _control_, passes through $D$ on a sense call. On a through call it sends a second marble, the _helper_, through $D$ in its place. The helper belongs permanently to this room.

#pic("identity","Start at zero and read each panel from top to bottom. D sends one marble to each side. Cover the colours and stripes and the distinction between the two experiments disappears.",w:90%)

In either order one marble takes each arm, but the order determines which marble it is. Give the marbles different materials and put a passive sorter on each arm. Each sorter sends the control to the corresponding sense exit and the helper home. The hypothesis of Lemma 1 fails at the sorter, where the first destination depends on what arrives.

#pagebreak(weak:true)
== Synchronising the two visits
The distinction between the marbles settles where each should go. We still have to ensure that the helper has changed the bit by the time the control can use it again. This is a problem of synchronisation, because the two marbles now follow different tracks.

Suppose the helper waits in a barrel that tips under the weight of two marbles. The arrival of the control releases both. A sorter then sends the helper to $D$ and the control along a winding track to the through exit. A long enough track may let the helper finish first in a particular trial, but the design now depends on the relative speeds of two marbles.

Consider two successive calls $T S$ to this room, initially storing zero. If the control reaches the exit and returns on $S$ before the helper gets to $D$, it reads zero where it should read one. For any fixed delay track the same error remains possible unless we impose a bound on the helper’s travel time.

The helper’s return provides a better test of completion. Since its only way home passes through $D$, its presence back at the barrel is evidence that the turn has occurred. The very barrel that released the pair is now empty. If we route the control back there too, the barrel can test for this evidence simply by waiting for both marbles to arrive.

#pic("room","The complete room. All four dark circles labelled B return to the one barrel at the upper left. X, L and R sort by material. C and H alternate between the routes marked first and second. Lifts, supports and crossings are implicit.",w:91%)

The two discharges have different purposes. The first starts the operation and the second allows the control to leave. To distinguish them we use the parity circuit of §2 on each path out of sorter $X$. Lever $C$ sends the control back to the barrel on its first visit and to the through exit on its second. Lever $H$ sends the helper by way of $D$ on its first visit and directly home on its second.

#pagebreak(weak:true)
== Component laws and immediate reuse
The proof uses the following discrete model. Tracks have fixed destinations, may merge and may include lifts. Every transit finishes in finite time without loss. A lever processes arrivals one at a time and retains its new tilt. A sorter routes each marble according to its material even when two arrive in rapid succession. The barrel holds either marble alone, releases both when full, empties completely and resets automatically.

A _contact_ is one turn of a lever, one passage through a sorter or one discharge of the barrel. An admissible schedule resolves the order of available contacts and eventually delivers every enabled transit. Initially the helper waits in $B$, the next turns of $C$ and $H$ lead to $B$ and $D$ respectively, and the next arm of $D$ is the stored bit. A call ends when the control first reaches an exit of the room.

#claim([Theorem 2 (local realisation)])[Starting from either bit, the room implements $S$ and $T$ for every admissible schedule. On $T$ the helper turns $D$ exactly once, strictly between the two releases of $B$. A new call may begin as soon as the control leaves the room.]

#pic("meetings","Two discharges of the same barrel. Between them, the helper must cross D. The lengths of the horizontal lines carry no timing information.",w:90%)

_Proof._ On $S$ the control turns $D$ and follows the selected arm through its sorter. On $T$ the first discharge sends both marbles through $X$. The control turns $C$ and returns to $B$. The helper turns $H$, then $D$, and returns through the sorter on the selected arm. Since the second discharge requires both returns, the helper has turned $D$ exactly once between the two discharges.

The issue for reuse is that after the second discharge $C$ may let the control out before the helper is home. At that instant the helper may still be at $X$, may have reached $H$, or may already be at $B$. From each of these positions its remaining route avoids $D$, so a new $S$ can read immediately. A new $T$ leads to $B$, where the control must wait for the helper if necessary. By the time both marbles are present, $H$ has regained its initial setting.

These three return positions and the two possible data values describe six states between calls. We have shown that a call from any of the six gives the required exit and ends in one of the six again. Induction proves the assertion for any succession of calls. #qed

#pagebreak(weak:true)
== From a room to a network
An unfinished return affects the amount of work done during the next call, even though it cannot affect the answer. It is worth keeping these two observations separate, since we shall use one to interpret the measurements and the other to justify the rest of the proof.

With the helper initially and finally at rest in $B$, a through call costs twelve contacts. Each discharge accounts for five, one at $B$, two at $X$ and one each at $C$ and $H$. The visit to $D$ and the passage through its arm sorter account for the other two. If we stop counting as soon as the control leaves, however, the same circuit can give the following trace.

#pic("cost","Two consecutive calls on the same room. B denotes a discharge. Each striped or plain circle is a contact by the control or helper. The first two contacts in the lower row finish the upper row’s work.")

Assign the helper a potential $d$ equal to the number of contacts left on its way home. This is two at $X$, one at $H$ and zero at $B$. A call must perform any work it inherits as well as its own, except for what remains at the next exit. Its actual count $n$ therefore satisfies
$ n+d_"end" = c+d_"start", quad c(S)=2, quad c(T)=12. $
In Figure 10 the first call leaves two contacts for the second, giving $10+2=12+0$ and $14+0=12+2$. The intermediate terms cancel under immediate reuse. Returns completed while the control is elsewhere cost exactly the corresponding drop in potential. In particular, a call in this room takes at most fourteen contacts.

For the logical effect of a call we can forget the return positions altogether. Let $pi$ retain the next port of the control and the value at every data lever. Let $F$ advance a network of ideal shared switches by one call, and let $F_sigma$ advance the assembly of rooms to the next control exit under schedule $sigma$. At each call boundary we have
$ pi(F_sigma (x)) = F(pi(x)). $
Indeed, a helper in an inactive room can only finish its return. In the active room Theorem 2 fixes both the new bit and the exit, and the wire attached to that exit determines the next port. Iterating this identity preserves the entire sequence of ports and memory contents, including in a circuit with feedback.

We can consequently design the rest of the computer using just $S$ and $T$. Every circuit we give in these terms specifies an assembly of rooms, with no timing choices left to its designer.

#pagebreak(weak:true)
= Shared memory and direct simulation
Our aim in this section is to implement the transition of a binary Turing machine. The essential operation is a read that returns both the identity of the caller and the old value of the bit. The counter of §2 requires this operation with just two callers, addition and subtraction. Its solution will also give us a way to return to any finite number of callers.

== A digit with two callers
Suppose we give addition its own room $P$ and subtraction its own room $M$. Each operation can then sense its own copy of the digit and use its own exit tracks. The difficulty is to keep the two copies equal. Whenever one is about to be read, we use the through entrance of the other to bring about the change that the read will make.

#pic("copies","The same two rooms, initially both one. The last sense call is at P for addition and at M for subtraction. The dark branch is the one taken.",w:97%)

In detail, addition enters $T$ at $M$ and then $S$ at $P$. Subtraction enters $T$ at $P$ and then $S$ at $M$. If the copies agree on entry, the second room still holds the old digit when it is sensed. Both copies have then changed and agree once more. The last room visited identifies the operation and the outlet identifies the digit.

To propagate the result, connect exit 1 of $P$ to the plus entrance of the next digit and exit 0 of $M$ to its minus entrance. The other two exits finish the operation. Beyond the last digit the two continuing tracks report overflow and underflow.

#claim([Theorem 3 (counting in both directions)])[For every $k>=1$, a circuit of $2k$ rooms adds or subtracts one modulo $2^k$ and reports both kinds of wrap. The result, exit and number of room calls are independent of the schedule. Each request uses at most $2k$ calls.]

_Proof._ Write the initial value as $x=2u+b$. For addition, if $b=0$ the result is $2u+1$. If $b=1$ the low bit becomes zero and the remaining digits add one to $u$. For subtraction the result is $2u$ if $b=1$. If $b=0$ the low bit becomes one and the remaining digits subtract one from $u$.

Induction on the number of digits, counting propagation past the last digit as a wrap, gives the following equations for the new value $y$ and wrap indicator $w in {0,1}$.
$ x+1=y+w 2^k quad "(add)", quad y+1=x+w 2^k quad "(subtract)". $
The old digits determine a nonempty initial segment visited twice per digit. All other digits remain untouched. The projection of §4 gives this path under every schedule. #qed

#pagebreak(weak:true)
In the example of Figure 3, both operations leave $100$ in memory after visiting the first digit. The difference is that addition leaves this digit at $P$, with a carry to propagate, whereas subtraction leaves it at $M$, with the answer already complete. The control’s location can distinguish two computations even at an instant when the entire contents of their memories agree.

== Returning to the instruction that requested a read
A tape square in a Turing machine can be read in any of the machine’s states. We could extend the counter design by making a copy for every state, provided we could arrange a private path through the other copies for each reader. In §6 we shall do just that. For the direct simulation there is a simpler way to separate the two quantities involved in a read.

The tape bit must persist between visits to the square. The identity of a caller, on the other hand, need survive only from the moment the approach tracks merge until the answer can be routed back. We therefore keep a single data room for the bit and provide each approach track with a temporary mark, called a _return flag_.

Number the callers from zero. Initially every flag is clear. Caller $i$ sets flag $i$ before sensing the data room. The two sense exits lead along separate tracks, called lanes zero and one, past the flags in increasing order. The lane carries the old bit $b$. Passing a clear flag gives a _miss_ and continues in the same lane. Reaching a set flag gives a _hit_, clears it and takes the exit for that flag and lane.

#pic("caller","Caller 2 marks flag 2. The data bit was zero, so the control returns along lane zero, passes flags 0 and 1 and finds the mark at 2. The resulting wire names both the caller and the bit.",w:98%)

Because precisely one flag is set, the control encounters exactly $i$ misses followed by one hit. It reaches a wire that identifies the pair $(i,b)$ and leaves every flag clear. In particular, even a call that immediately follows another starts from the same flag configuration.

To implement a flag, keep two copies of its mark, one for each lane. Setting a clear flag turns both copies through $T$. A query senses its own copy. On a miss the query has inadvertently turned a zero into a one, so it must turn that copy back. On a hit it has already cleared one copy and must clear the other. These operations place three distinct demands on the same through path.

#reasons()

#pagebreak(weak:true)
== Providing several returns from a single path
The through entrance has only one exit. Arranging a choice of three continuations after passing through it may therefore seem to require another return flag of the very kind we are trying to construct. The two-room digit lets us break this apparent circularity.

Let $X$ be a path that already performs the desired operation and has one return. We shall provide two ways of using $X$, each with a separate return. Take a fresh copy of the pair in Figure 11, initially storing one. Call its two operations $U$ and $V$. Each reports the old bit and inverts both copies. A subscript denotes the reported value.

Connect the end of $X$ to $U$, the outlet $U_1$ to $V$, and the outlet $V_1$ to the beginning of $X$. This leaves the two zero outlets available as returns. The first caller enters $X$ directly. The second first passes through $V$, thereby marking its approach before it joins $X$.

#routes()

When $X$ finishes, the pair is still one in the first case and already zero in the second. Thus $U$ can distinguish the two callers. The first path restores the pair by visiting $V$ after $U$, and the second restores it on $U$ itself. Both perform $X$ once. This is the edge duplication construction of Ani et al. [3].

Applied once to a mark copy’s through path, this construction gives two routes. We reserve one for clearing the copy after a hit and split the other again to separate setting from undoing a miss. Each of the two mark copies uses two auxiliary pairs. The resulting flag contains ten rooms, two for the mark and eight for the temporary choices of return path. Appendix A gives the wiring and traces a query.

Each split adds four calls, since it uses the auxiliary pair twice. The paths therefore cost five calls on the short branch and nine on the two longer branches. A set takes $9+9=18$, a miss $1+9=10$ and a hit $1+5=6$. Adding the call to the data room gives the total cost for caller $i$,
$ 18+1+10i+6=25+10i. $
The price of recovering the pair $(i,b)$ includes a change to the tape. The data room now holds $1-b$. Whether we must make a second visit depends on the instruction that has just been identified.

#pagebreak(weak:true)
== Reading, writing and moving the head
If the instruction asks for $1-b$, the read has already performed the write. To leave $b$ in place we must read a second time. This second visit must itself have a distinct return address, so for each state $q$ we reserve caller $2q$ for the original read and caller $2q+1$ for the correction. A correction returns on lane $1-b$, from which we can still recover $b$. Even a halt requires the correction, since the machine must leave the scanned square intact.

#claim([Theorem 4 (direct simulation)])[For a binary machine with $n$ states there is a repeated circuit of $20n+1$ rooms per square that simulates it. The circuit halts exactly when the machine does. Its terminal identifies the absolute head position and state, and the data rooms give the final tape.]

_Proof._ Each square needs one data room and ten rooms for each of the $2n$ callers. When the required write is complete, connect the return wire to the first caller for the new state in the appropriate neighbouring square. For a halt, connect the corrected return to the terminal for the current square and state.

Starting with the flags clear, one instruction follows a nonempty finite path, changing only the scanned square as prescribed and restoring all temporary bits. Its last wire specifies the correct move or halt. Concatenating these paths simulates every finite source run.

Conversely, a path to a terminal must include the entire first instruction path, since every proper prefix has a prescribed successor. Removing the first path shortens the run. Induction on the remaining length shows that a terminal can arise only from a source halt. The positive path lengths give arbitrarily long prefixes when the source runs forever. #qed

#pic("writers","The two writers from Figure 1, here compiled into different tracks. The outline follows the head. Writing one in the second square saves a correction by caller 3.",w:96%)

The two writers of Figure 1 have two states and use 41 rooms per square. State zero writes one and moves right into state one. On a zero, state one writes the chosen bit and moves left, remaining in state one. It now reads a one and halts. The lower row costs $25+45+100=170$ calls, including the halt test. The upper row also needs caller 3 to restore the zero on the right. That costs 55 more calls, bringing the total to 225.

Here the difference between programs is a connection. The wire for state one reading zero either passes through the correction or bypasses it. This is precisely the freedom allowed by the first order of quantifiers in §1. To fix every connection permanently, we must arrange for the choice to be represented on the tape.

#pagebreak(weak:true)
= One fixed circuit for all programs
Theorem 4 allows the source machine to determine the wiring. To remove that dependence, we choose a single machine that interprets descriptions of other machines and build its instruction table into the track. Thereafter, changing the program amounts to changing part of the initial tape.

The connection between an arbitrary binary machine and our fixed circuit is a simple model of computation called a _tag system_. Cocke and Minsky [5] showed how to translate a binary machine into a tag system. Minsky [6] gave a seven-state machine that interprets tag systems. The translation will show where the states of the original machine go. The remaining work is to implement the seven-state machine, which uses four tape symbols, with rooms that each store one bit.

#levels()

A single source instruction takes a sequence of deletions, each deletion a sequence of interpreter moves, and each move a sequence of room calls. At each level the simulation must leave the machine ready to continue.

== Programs that operate on words
A tag system consists of a finite alphabet and a rule for each letter. The current word contains all the information needed to continue. Its first letter selects a word to append. The system deletes the first two letters, appends the selected word and repeats. A designated first letter requests a halt. The words encountered in our simulation have the required pair whenever a deletion is called for.

#pic("tags","A tag program from Minsky [6]. Starting at 222, apply the rule for 2 twice. Of the two letters appended at the first step, the 3 survives the next deletion and now requests a halt.",w:73%)

In Figure 14 the rule for 2 appends $23$, taking $222$ to $223$ and then to $323$. Of the two letters appended on the first step, only the second survives the next deletion. We shall use this dependence on position to read a bit from a Turing tape.

#pagebreak(weak:true)
== Encoding a binary tape and its machine state
A binary tape with finitely many ones can be specified relative to the head by two natural numbers $l$ and $r$, together with the bit under the head. Read the squares on each side as a binary expansion in which the nearest square has weight one. If the head writes $w$ and moves right, the square just written becomes the nearest square on the left. The old left digits move one place farther away and the nearest square on the right becomes the scanned square. Consequently
$ (l,r) arrow.r (2l+w, floor(r/2)), quad "new bit" = r mod 2. $

For example, if $r=5$, the nearest three squares on the right hold one, zero and one, in that order. Moving right brings the head over a one and leaves the digits zero and one on its right. The new right integer is two.

The tag system must carry out the same arithmetic by deleting pairs of letters. To see how, write the configuration at the beginning of an instruction as
$ A p (a p)^l quad B p (b p)^r. $
Here $A$ and $B$ begin the two blocks. Each $a$ contributes one unit to the left count and each $b$ one unit to the right. The padding letter $p$ places each of these letters at the head of a pair when we first read the word. A blank tape gives the four letters $A p B p$.

There is a distinct version of $A,a,B,b$ for each combination of source state and scanned bit. We have suppressed this common index in the formula. It tells us which rules will process the blocks, so we can give the source machine as many states as we please by enlarging the tag alphabet. The interpreter still needs only seven states.

To double the left integer, each $a$ produces two new units and the header $A$ contributes one more if $w=1$. On the right, $B$ produces $S$ and each $b$ produces one $s$, now without padding. A pass over the new left block replaces its header by $D_1 D_0$ and each unit by $d_1 d_0$. The word now starts with $S$, then $r$ copies of $s$, then $D_1 D_0$. Parentheses below group the two letters removed at each step.
$ mat(delim: #none, r=2, (S s) (s D_1), bold(D_0) dots; r=3, (S s) (s s), bold(D_1) D_0 dots). $
Writing $r=2j+e$ with $e in {0,1}$, we see that exactly $j$ copies of $s$ head a deleted pair. The number of applications of their rule supplies the quotient. Meanwhile, the next letter to head a pair is $D_e$, so its identity supplies the remainder. Even at $r=0$, the deletion of $(S D_1)$ exposes $D_0$.

The alignment that exposed $D_e$ also selects $d_e$ from each following pair. Meanwhile $S$ and the $j$ selected copies of $s$ have appended $T_1 T_0 (t_1 t_0)^j$. The same alignment selects $T_e$ and $t_e$ there. In the even case the rule for $D_0$ adds a spare padding letter to absorb the shift at the end. The two blocks now carry the new state and bit $e$. For a left move we exchange the roles of the two sides and rotate the blocks back into order.

The full simulation proof [8, §9] shows that each binary instruction takes a positive finite sequence of deletions and restores the form of the word just described. A halt instead prepares a stop pair followed by a protected copy of the answer.

#pagebreak(weak:true)
== Encoding the rules on a four-symbol tape
The alphabet of the tag system can grow with the source program. Minsky’s interpreter must nevertheless use the same four symbols $0,y,1,A$ for every program. It does this by giving each tag letter a numerical code. The choice of code also tells the interpreter where to find the rule for that letter.

At the boundary between tag steps a letter $a$ has code $A y^(c(a))$, where $c(a)$ is one plus the total length of the outputs of the preceding rules, counting the stop entry as three places. In Figure 14 the first two rules append one and two letters respectively, so the codes for the three letters have lengths of one, two and four $y$’s. The word $222$ is represented by three runs of two $y$’s. A rule producing a 3 must arrange to append a run of four. The $A$ marking the beginning of a run belongs to the interpreter alphabet. Even a tag letter named $A$ in §6.2 needs a full run to encode it.

The interpreter can now use the length of the first run as an address. It counts back into the book of rules to the left of the data, copies the selected production to the end of the word on the right and returns to the next instruction boundary. The companion proof [8, §§8–12] verifies the finite sequence of moves for each deletion and the final sweep that preserves the answer when a stop is reached.

To locate the start precisely, we number the entrances of room $i$ in each cell $2i$ for sense and $2i+1$ for through. Port 13 in Figure 15 therefore leads to the through entrance of room 6.

#pic("window","Ten cells from the first program of Figure 1. Its last program symbol is at −1. All three programs start at cell 0 in state q₇, at port 13, reading A.",w:95%)

== Implementing one interpreter cell
The rest of the construction has a fixed task. In every cell we must realise the same table with seven states and four symbols. Substituting seven for $n$ in Theorem 4 would still give us a cell with a binary alphabet. Instead, we use the paired rooms of §5 to build a cell for the four codes $00,01,10,11$, representing $0,y,1,A$ respectively.

The first read determines the high bit $h$. There are seven possible incoming states $q$, so this bit needs seven readers. To consult the low bit we must remember both $q$ and $h$, giving fourteen readers. After the second read, the track identifies the state and both bits, which together specify one of the 28 table entries.

In §5 a flag preserved the return address while all readers consulted the same copy. Here we use the alternative suggested there. Each reader has its own copy and a private path for keeping the other copies in agreement. We next count the rooms needed to provide those paths.

#pagebreak(weak:true)
For a bit with $r$ readers, make $r$ groups of rooms storing the same bit. Reader $i$ uses through paths to turn every group except $i$, then senses its own group. The last group still holds the old value when it is read. All groups now hold its complement. To finish a read without changing the data, the wire for each possible answer turns every group back. A write that changes the bit needs only one pass through the groups.

Each group consequently needs $r-1$ through paths for the other readers, $2r$ for restoring the two possible answers of each reader, and $k$ for writes with distinct continuations. The total is $p=(r-1)+2r+k$. The actual wiring starts each group with one counter pair. It keeps the sense exits of one operation and joins the two answers of the other to give a first through path. As in §5.3, each additional path costs one auxiliary pair, giving $2+2(p-1)=2p$ rooms per group.

The number $k$ comes from the instruction table. When both bits change, the high bit is written first. Its return path must record the destination and whether a low write is still due. There are three possibilities, $L_3$ and $R_2$ with a low write pending, and $R_6$ with none. Here $R_2$ means arrival in state 2 in the right neighbour. The low write is always last and has seven possible destinations, $L_1,L_3,L_4,R_2,R_5,R_6,R_7$.

#banks()

Of these 1,666 rooms, fourteen carry copies of the high bit and 28 carry copies of the low bit. The remaining 1,624 are auxiliaries. We call a cell _ready_ for a symbol when every copy has the corresponding value and every auxiliary is one.

The first move of the programs in Figure 1 illustrates why a write needs its own return path. In the initial state $q_7$ the interpreter must replace $A=11$ by $0=00$ and leave by $R_2$. On the same $A$ in state $q_2$ it must write $y=01$ and leave by $R_6$. The two instructions agree up to and including the high write. Each path spends 264 calls reading and restoring the high bit, 652 reading and restoring the low bit and 154 turning the high bit. At call 1,070 the two cells agree in all 1,666 positions.

#paths()

As in the transition from five to four in Figure 3, the contents of memory alone do not tell us whether the operation is complete. The $q_2$ path has already left. The $q_7$ path is at port 689, from which another 364 calls change the low bit and complete the move.

#pagebreak(weak:true)
== Proof of the main theorem
We now have descriptions of the same computation at the four levels distinguished at the start of this section. To compose them, we need a guarantee that the last step at each level leaves a configuration from which the next simulation can begin.

*The cell invariant.* Starting with each of the four ready configurations at each of the seven inlets, follow the fixed wires to the first external exit. The Lean proof checks the exit and the _entire_ resulting bank against the corresponding instruction. Every path takes between one and 1,500 room calls. The check uses the literal graph, so its correctness does not depend on the program that generated the wires.

Every completed visit therefore leaves a cell indistinguishable from a fresh cell loaded with the symbol just written. This is why 28 finite checks suffice for arbitrarily many revisits. It is also why the proof can disregard a helper on its way home but must account for every auxiliary bit. In a separate replay [8, §4], omitting one turn of auxiliary 1658 left the head, state and visible tape correct for six moves. On the seventh the damaged cell entered a cycle of 52 calls.

*Execution and halting.* Given a binary machine and a finite description of its initial tape, compile the tag rules and put their book at negative addresses. The data begin at zero. Only finitely many cells differ from the ready blank background. The control enters at port 13 of cell zero in every case.

Each source step takes a positive finite sequence of tag deletions. Each deletion takes a positive finite sequence of table moves, and the cell invariant gives a positive finite path of room calls for each move. The projection of §4 preserves this path under every admissible schedule. A source halt thus leads through the stop procedure to the halt exit. A nonhalting source gives paths of every finite length. Since the projected circuit is deterministic, a halt after $k$ calls would preclude a path of length $k+1$. This proves the converse independently of the output reader.

*Reading the result.* We double each answer letter $x$ and give it the rule $x arrow.r x x$. Deleting such a pair appends the same pair at the other end. This protects the answer during the final sweep. The compiled alphabet always begins with the stop entry, padding, the letters $L,M,R$ and the state headers in order of $(q,b)$. The stop entry occupies three places and each remaining entry in this prefix two. By the address rule of §6.3 the codes therefore begin at 1 for stop, 4 for padding, 6 for $L$, 8 for $M$, 10 for $R$ and 12 for the first header.

Starting at zero, the reader skips blanks and reads up to the first blank after seeing a $y$. The answer begins with $y A A$. After removing the first $y A$, the reader counts the lengths of the $y$ runs between successive $A$’s and checks that they occur in equal adjacent pairs. Keeping one of each pair gives the header $12+4q+2b$, then $l$ copies of 6, a separator 8 and $r$ copies of 10. This recovers the final state, scanned bit and both sides of the tape without consulting the program. The absolute position of the source head is lost, as allowed by the theorem.

*Finite track.* For a prefix of $n$ interpreter moves choose a strip containing the inscription and the path of the interpreter head. Every extension and every admissible schedule reproduce that prefix in $n$ to $1500n$ calls. A halt test takes one additional table transaction. On a shorter strip containing the inscription an attempted departure reaches a distinct left or right boundary exit. This proves the main theorem. #qed

#pagebreak(weak:true)
== The three programs and the cost of interpretation
The three programs in Figure 1 all begin in state zero on a blank tape. The tag word is therefore $A p B p$ in each case. For these programs the encoder assigns lengths 20 and 28 to the two headers. Padding always has length 4. Including the four delimiters, this gives the same 60-symbol input in all three cases,
$ A y^20 A y^4 A y^28 A y^4. $
To its left the three books occupy 13,351, 13,605 and 12,440 symbols respectively. We obtained these lengths by evaluating the encoder. The simulation proof establishes that the first two computations halt on a common sufficiently long strip and that the third continues indefinitely on the extensible line.

For the two writers the run lengths before and after collapsing pairs are
$ (18,18,8,8) arrow.r (18,8), quad (18,18,8,8,10,10) arrow.r (18,8,10). $
In both cases the header is $18=12+4 dot 1+2 dot 1$, giving state one over a one. Neither answer contains a 6, so the left side is blank. The extra 10 after the separator makes the right integer one instead of zero. The reader has recovered exactly the square on which the programs differ.

To measure the cost of interpretation we ran five shorter simulations with hand-written tag rules. They begin on the first $y$ in state $q_2$ at port 45, the point reached just after the opening move on $A$. On a 73-cell strip the two deletions in Figure 14 finish after 390 and 932 table moves. The complete run takes 1,929 moves and 2,073,948 calls, including the final sweep. Move counts omit the halt test and call counts include it.

The four remaining trials share a larger strip. Two tag programs, identity and negation, each run on zero and one. For instance, on input zero the negation program takes $H B$ to $C C Z Z P$ and then to $Z Z P C C$. Here $Z$ requests a halt, $P$ is padding and $C C$ encodes one.

#pic("trials","Four more replays, all starting at cell 204 on the same 393-cell strip of 654,738 rooms. Pending work counts helper contacts still owed at the first halt under a schedule that defers idle returns.",w:96%)

The four trials range from just over 38.8 million to just over 67.8 million calls. At a hypothetical second per call, copying zero would take about 450 days and copying one about 785. These conversions give a sense of scale without assuming any measured speed.

Every replay agrees with the reference interpreter on the final tape, position and state. In the second row the answer is available with 215,843 contacts still pending. These are precisely the unfinished returns that the projection in §4 allows us to ignore.

#pagebreak(weak:true)
= The barrel and the physical assumptions
The proof of universality depends on a particular use of weight. When a room is called through $T$, the second discharge of the barrel certifies that the data lever has turned. With a single helper, the combined weight of two marbles must suffice to tip the barrel. A barrel that holds both marbles indefinitely would stall the computation on its first through call.

We can retain the same certificate with a heavier load. Give each room $m>=1$ ordinary helpers and arrange for the barrel to wait for the control and _all_ the helpers. At each discharge we shall send one helper to $H$ and the rest straight back to $B$. On the first discharge $H$ sends its visitor through $D$. Since the next discharge requires every helper, it must wait for that particular trip to finish. On the second discharge $H$ sends its visitor home. The two visitors can be different marbles.

The change introduces two obligations. The barrel must recognise a complete load, and the circuit must select one helper from a group whose members can arrive in any order.

== Recognising a complete load
Write $(p,h)$ for a load of $p$ controls and $h$ helpers. Suppose that the decision to tip depends only on these counts and is monotone, in the sense that adding a marble cannot prevent a release. Under these assumptions three loads suffice to determine whether the barrel tips exactly on the last arrival.

#pic("loads","For three helpers, the two largest incomplete loads must wait. The complete group must tip. With helper weight one and control weight two, their weights are three, four and five.",w:90%)

Every incomplete load lacks either the control or at least one helper. It is therefore contained in $(0,m)$ or $(1,m-1)$. If both loads wait, monotonicity makes every smaller load wait. It remains to check that $(1,m)$ tips.

For example, suppose weights add and the barrel tips at weight $K$. If a helper weighs $w$ and the control weighs $W$, with $0<w<=W<K$, take
$ m=ceil((K-W)/w). $
Then $W+(m-1)w<K<=W+m w$. Even removing the lightest marble prevents release. This calculation gives a candidate group size for a given barrel. Complete discharge and automatic reset are separate requirements.

#pagebreak(weak:true)
== Selecting one helper from a group
The ripple counter of §2 gives us a convenient way to select the helper. A chain of $k$ levers, each initially sending left, produces its first final carry on trip $2^k$. At that point all the levers have returned to their original settings. When $m$ falls short of $2^k$, we can make up the difference by sending some of the helpers round again.

Write $m-1$ in binary, most significant digit first, and install one lever per digit. A right turn advances to the next lever, with the last right turn leading to the delivery port for $H$. A left turn at a digit one sends the helper to $B$. A left turn at a digit zero returns it to the beginning of the chain. For $m=1$ the chain is empty and the only helper goes straight to the delivery port.

#pic("selector","Three helpers require the digits 10. Their four visits to the first lever lead to B, back to the start, to B and finally to H. One helper supplies the extra trip.",w:92%)

#claim([Lemma 2 (selection)])[For every order of contacts the chain delivers one helper to $H$. At that instant all the other helpers are committed to $B$ and every selector lever is restored.]

_Proof._ First allow one trip at a time. The empty chain returns no helpers to $B$ before delivering one. Suppose a chain returns $r$ before passing one and restoring its levers. Append a lever for digit $d$. The first success of the old chain turns the new lever left, adding one return to $B$ if $d=1$ and recycling the helper otherwise. The old chain repeats its cycle. Its second success turns the new lever right and passes through. The new chain has returned $2r+d$ helpers, precisely the effect of appending a binary digit. The complete chain thus returns $m-1$ before passing the remaining helper.

For overlapping trips, record the number of helpers waiting at each port. Two enabled contacts at distinct ports commute, since each uses a helper already present and the levers are distinct. At a single port the helpers are interchangeable. This gives a short argument familiar from abelian networks [7].

Choose any enabled contact. In the serial completion there must be a first contact at that port, since the waiting helper cannot disappear. Move this contact to the front by interchanging it with each earlier contact. We have obtained a completion with the same end and one fewer step still to take. Induction on the remaining length proves that every order terminates in the same state.

Finally a left turn would leave its lever unrestored, and a right turn would leave a helper at the next port. Only delivery to $H$ can be last. #qed

#pagebreak(weak:true)
== The cost of selection
In §3 the fixed sequence of exits at each lever prevented the counter from reporting overflow. Here we want exactly one helper at a particular exit, regardless of arrival order. We can even predict the amount of work. Each digit doubles the number of trips, giving $2^k$ trips in all. Each trip except the last ends in a left turn. Since every lever returns to its initial position, there are equally many right turns. Counting delivery to $H$ as one final contact gives
$ 2(2^k-1)+1=2^(k+1)-1. $

The proof of §4 can treat a completed selection as a single delivery because Lemma 2 guarantees that no selector work remains when the selected helper arrives. In this accounting a room still takes at most fourteen contacts per call. In an expanded count with three helpers, for instance, each selection contributes seven contacts in place of one. Neither count specifies a duration.

With these conventions the proof of immediate reuse applies to the larger group. The other helpers are already committed to the barrel, and no through call can start its first discharge while any of them is missing. The projection of §4 therefore gives the same counter and both simulations for every admissible order of arrivals.

== Testing the component laws
For a proposed realisation with unmodified Marble Rush parts, the control would be a metal-core marble and the helpers ordinary marbles. A room would require one barrel, three material sorters, three levers and one additional lever for each binary digit of $m-1$, with none for zero. A strip of $N$ rooms would use $1+N m$ marbles. The drawings in the manuals suggest candidates for two of these functions.

#pic("stock","Two parts in the manufacturer’s documents [9–11]. The dashed paths are hypotheses. Configuration 6 of set 5716 shows a track below the cable, suggesting a possible landing place for an ordinary marble.",w:96%)

*Barrel M-18.* The first trial is to introduce the control alone. If it tips the barrel, the second meeting can end before the helper has reached the data lever. The expanded model admits a wrong through exit when release is allowed one helper short, for every group size tested from one to twelve.

The three-load argument assumes that history and arrival order have no influence on the decision to tip. To test that assumption, vary the control’s position in the arrival order, pause between arrivals and repeat complete fills without touching the barrel. Record the load at each release, any trapped marbles and any shift in threshold on a subsequent fill. Hysteresis could invalidate the argument even if an isolated three-load test succeeds.

#pagebreak(weak:true)
*Zipline M-56.* A material sorter must provide two usable outgoing tracks. Test the metal-core and ordinary marbles separately from the same entrance, then send them in mixed bursts from the barrel. The important observation is where the ordinary marble goes while the carriage is carrying the control. A common landing, a missed pickup or a carriage that requires a manual reset would defeat this use. The same separation is needed on both arms of the data lever.

*The assembled room.* Once both materials can turn the same single-entrance lever, the two orders of a sense and a through call give a test of the entire circuit. Begin each row below with the data bit at zero. In the first two rows the data lever returns to its original position. The observation that distinguishes the rows is the arm on which the control emerges during the sense call.

#bench()

The last two rows test immediate reuse. The second through call should undo the first even if the control returns as quickly as the track permits. A following sense call must therefore find zero and leave one. A record of the trial should account for every marble, including any helper still returning when the control starts its next call.

These tests concern a single room. An actual strip would also require reliable lifts, legal connections and crossings, and a layout that can be repeated beside itself. The manuals do not establish these properties, and the proposed assembly has yet to be demonstrated.

== Conclusion
A Turing instruction is selected by two pieces of information that initially reside in different places. The state is present in the choice of approach track and the symbol in the position of a lever. The difficulty with a single entrance is that the junction can discard the state just before the lever supplies the symbol. Our construction preserves the missing information long enough for the two to be used together. In the direct simulator a flag records which instruction requested the read. In the interpreter each reader has a private route through copies of the same bit.

This distinction also explains why order matters in two different ways. Exchanging two requests can change which arm carries the answer, as it must if the counter is to report overflow. Exchanging the arrivals of the control and the returning helper within a request must leave that answer unchanged. The two meetings at the barrel separate these requirements by making completion of the write a condition for the control’s departure.

Once a cell can make this choice reliably, it can use a symbol on the tape to find a rule elsewhere on that same tape. The tracks fix how the rule is found and applied. Which rule they find depends on the initial settings of the levers, and those settings can be chosen after the tracks have been built.

#pagebreak(weak:true)
#heading(numbering:none)[Appendix A. Wiring a return flag]
Rooms 0 and 1 store the two copies of the mark from §5. Each copy has two pairs of auxiliaries. Rooms 2 and 3 split the through path of copy zero, and rooms 4 and 5 split its longer branch again. Rooms 6 and 7, then 8 and 9, do the same for copy one. All eight start at one.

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

Setting a clear flag starts at port 1. A query on lane $j$ starts at port $2j$. Each visit chooses the row for its entrance and old bit, changes that bit and follows the indicated wire. For example, caller 2 in Figure 12 reads a zero and finds flag 2 set. Follow that hit through the table.

#pic("flag","The six ports of a hit on lane zero, followed by the individual calls. Port 3335 is the external exit labelled H₀ in the table. The trace is generated from the wiring in Flag.lean.",w:94%)

Group the port numbers as $0 quad (13,14) quad 3 quad (15,12)$. Port 0 senses and clears mark zero. The first parenthesis turns the pair in rooms 6 and 7 from one to zero. Port 3 clears mark one. The second parenthesis restores the pair in reverse order. This is the second route of §5.3, $V_1, X, U_0$, with port 3 playing the part of $X$. The other six auxiliaries never move.

The four remaining checks have the same form. A hit on lane one also takes six calls. A miss on either lane takes ten and leaves the mark clear. Setting it takes eighteen and reaches $E$ with both copies set. All five traversals restore the auxiliary bits.

#pagebreak(weak:true)
#heading(numbering:none)[Appendix B. Verification and sources]
#let src(file,name) = link(root+file+".lean",text(font:"DejaVu Sans Mono",size:8.45pt,file.split("/").last()+".lean  "+name))
#let u(file,name) = src("universality/"+file,name)
#let ob(file,name) = src("one-barrel/"+file,name)
The #link(root+"universality/verification.log")[main audit] reports dependencies for 268 declarations in Lean 4.24.0. The local theorem `meetings` uses no axioms. Both simulation theorems report only `propext` and `Quot.sound`. The #link(root+"one-barrel/results.txt")[counter supplement] checks five further declarations separately, with the same two standard axioms.

*Repository* #link("https://github.com/pauloabelha/umc")[pauloabelha/umc] #h(5pt) · #h(5pt) `research/shared-toggle/` \
The files below are in `universality/` except for `one-barrel/Counter.lean`.

#block[
  #set text(font:sans,size:9.9pt)
  #table(columns:(36%,64%),stroke:none,inset:(y:2.55pt,x:4pt),fill:(x,y)=>if calc.even(y) {rgb("#edf4f4")},
    [Conservation],[#u("Balance","excess")],
    [Counter and obstruction],[#ob("Counter","no_counter · digit · ripple · count")],
    [First exit and reuse],[#u("OneBarrel","meetings · reuse_cost")],
    [Projection],[#u("OneBarrelNetwork","project")],
    [Finite strips],[#u("OneBarrelCapacity","capacity · terminal")],
    [Return flag],[#u("Flag","ask_ok")],
    [Caller and lane],[#u("Dispatch","call_exact")],
    [Direct simulation],[#u("Design","instruction_exact")],
    [One source instruction],[#u("CockeMachine","macro_step")],
    [Tag interpretation],[#u("Interpret","interpret")],
    [Fixed circuit],[#u("Full","Seven.universal")],
    [Output decoder],[#u("UniversalRead","readUniversal_ok")],
    [The three programs],[#u("Examples","two_programs · no_halt")],
    [Load condition],[#u("Load","three_loads")],
    [Order of selection],[#u("SelectorFlow","exact_orders · selection_last")],
    [Both simulations],[#u("OneBarrelBatch","Group.direct · Group.universal")])
]
#link(root+"one-barrel/README.md#reproduce")[Reproduction instructions in one-barrel/README.md] cover 560 single-helper histories and 336,414 states with one to twelve helpers. The line replays retain each unfinished return. See #link(root+"universality/verification.log")[universality/verification.log] and #link(root+"one-barrel/results.txt")[one-barrel/results.txt]. These are discrete checks.

#heading(level:2,numbering:none)[References]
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
