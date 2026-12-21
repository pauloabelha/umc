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
#set par(justify: true,leading: 0.64em,spacing: 0.98em)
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
#paper([Universal computation in a marble run], "Universal Marble Computer", [Fifth edition #h(4pt) · #h(4pt) December 2026])
#let strip(label,content) = block(width: 100%, inset:(x:12pt,y:8pt), above:10pt,below:10pt,fill:rgb("#edf4f4"),breakable:false)[
  #set text(font:sans, size:10.3pt)
  #set par(leading:.55em, justify:false)
  #text(weight:"bold",fill:teal)[#label]
  #v(3pt)
  #content
]
#let routes() = strip([What does the pair remember when X finishes?])[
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

Imagine a marble run that stretches the length of a room, with a red arrow marking the spot where you drop in the marble. Yesterday you clipped the last section into place. Today a friend arrives with a program she wrote this morning.

She is welcome to set the little green levers. She may extend the row with as many blank sections as she needs. Once she drops the marble, though, she has to take her hands away.

What would persuade you that the machine in front of you was a universal computer?

#pic("programs","Three programs for the same track. Each starts at the arrow with the same blank input. The lengths count symbols in the encoding, drawn schematically. The two boxes show the final bit under the simulated head and its neighbour on the right.",w:99%)

Let her try three programs. The first starts on a blank tape. It writes a one, moves one square to the right, writes a zero and returns to the first square to halt. The second differs only in what it writes on the right. The third writes ones as it moves to the right forever.

Suppose you arrange for a bell to ring when the computation finishes. It must ring for the first two programs and remain silent for the third, however much track we supply. Now put a window over the square where the read–write head comes to rest. Could you tell which of the first two programs ran if the window also showed you the machine’s final state?

Both programs halt in the same state, looking at the same bit in the same place. The answers differ only on a square the head has already left. Read the two squares together and you get $10$ in one case and $11$ in the other.

Look back at the arrow. The tracks to its left and right are identical. Somehow the lever settings on the left have to act as instructions for what to do with the settings on the right. The green lever that gives us this memory has just one entrance. Any tracks that lead to it must first merge.

How could a marble run with fixed tracks execute a program written after it was built? And why should that single entrance make even a counter that goes both up and down seem impossible?

#pagebreak(weak:true)
= Universality in a physical system
The program can arrive after the machine is built because the machine has memory. The difficulty in a physical system is to explain how a setting of that memory can control what happens next. If a drawing shows two tracks leaving a junction and says “take the one the program specifies”, the hardest part of the computer is still missing from the drawing.

*Our result in plain language.* In a discrete model inspired by VTech Marble Rush, one repeating design can run any program for a binary Turing machine. We set the levers, release the same control marble at the same place and let the apparatus run. Whenever the program finishes, we can read back the answer, including every square it has left behind. The proof is formalised in Lean. Whether unmodified parts satisfy the component laws is open.

A binary Turing machine has finitely many states and a tape of zeros and ones extending in both directions. Its head scans one square. The state and scanned bit determine whether to halt or to write a bit, move one square and enter a new state.

Let $R(C,M)$ mean that circuit $C$ simulates machine $M$ on every finite input. Two claims that sound much alike have quite different consequences for the builder.
$ forall M thin exists C quad R(C,M) quad "and" quad exists C thin forall M quad R(C,M). $
In the first, the instructions may determine how we connect the tracks. In the second, the tracks belong to an interpreter. We also require one effective procedure for loading any machine and input, without knowing the outcome in advance.

#claim([Main theorem (fixed interpreter)])[Under the component laws of §4, there is a fixed, extensible line of identical cells with a fixed start and a uniform decoder. For every deterministic binary Turing machine and every initial configuration with finitely many nonzero squares, we can effectively set finitely many levers so that for every admissible order of arrivals the control marble reaches the halt exit if and only if the machine halts. On halting we recover its final state and its entire tape relative to the head.]

As in Pitt’s construction for Turing Tumble [4], we can realise any finite part of a computation on a sufficiently long finite strip. Running out of track has its own exit. A longer strip may let the same program continue. No fixed finite toy has unlimited memory.

#pic("merge","Two tracks encode different machine states. After the junction, the marble takes the same exit in either case. How will the circuit know which instruction to finish?",w:81%)

In Chalcraft and Greene’s train sets [1], a train can set a point by crossing it from the other direction. Our lever behaves like a vertex in the switching graphs of #smallcaps[Arrival] [2]. It simply alternates. Before we try to preserve a whole machine state at a junction, can we preserve just the choice between addition and subtraction?

#pagebreak(weak:true)
= From one lever to a three-bit counter
We can see exactly where the choice gets lost by building a counter that only adds. Drop a marble into the pit of a green lever. If the previous marble went left, this one tips the lever to the right and leaves on the right. The next goes left. Label the lever by the side the _next_ marble will take, zero for left and one for right.

Starting at zero, the lever records the parity of the number of arrivals. It also tells the departing marble the bit’s old value. We shall call this operation _sense_, or $S$. There is a useful inconvenience about sensing a bit this way. By the time we know what it was, it has changed.

== Counting up
Connect exit 1 to a second lever, and its exit 1 to a third. Every exit 0 finishes the operation. A marble reaches the second lever on every second drop and the third on every fourth. Read the three bits in reverse order, with the first lever on the right.

Follow the fourth drop. The count is three, written $011$. The marble turns the rightmost one into a zero and carries on. The same thing happens at the next lever. At the third it turns a zero into a one and finishes. The successive settings are
$ 011 arrow.r 010 arrow.r 000 arrow.r 100. $
There is no extra piece of apparatus to calculate the carry. The marble that turned the first digit _is_ the carry for as long as it keeps finding ones.

The eighth drop finds three ones and turns them all to zero. Give the last carry a cup of its own. A marble in this cup reports _positive overflow_.

== Where should the subtraction track join?
To subtract one, reverse the rule for continuing. A zero becomes one and passes a borrow to the next digit. A one becomes zero and finishes the job. Either way the first lever must turn.

#pic("counter","At five, the first turn gives 100 in both cases. Addition must now continue to six. Subtraction has already reached four.",w:87%)

At the junction in Figure 2, call the two incoming tracks plus and minus. Once they merge, the same marble leaves by the same outlet. Giving each operation its own row of digits merely postpones the difficulty. Who will keep the two rows in agreement?

#pagebreak(weak:true)
== An experiment with an overflow cup
Perhaps another dozen levers could do the bookkeeping. Before looking for such a circuit, let us decide how to recognise one when we see it. We can do this without looking at a single digit.

Start the counter at zero. Imagine that we send one marble for each request, waiting for the preceding operation to finish. Subtraction from zero should wrap to seven. We keep the cup under the positive overflow exit, so a wrap in the other direction puts nothing in the cup.

#pic("wraps","The digits finish where they started. Only the lower experiment contains an addition at seven, so only that experiment puts a marble in the cup.",w:96%)

Repeat the upper experiment a hundred times. Empty the cup and repeat the lower one a hundred times. Each trial has used a hundred marbles at each entrance, and the digits agree at the end. Yet the first trial should leave the cup empty and the second should put a hundred marbles in it.

A clever circuit might have a place to hold a few marbles back. We can always repeat the experiment more often. Can a finite arrangement of levers convert a difference in the _order_ of the requests into an arbitrarily large difference in the _number_ of marbles at one exit?

= Why extra wiring cannot save the counter
It cannot, provided each part has a fixed sequence of destinations and the device can retain only a bounded stock of marbles. To see the reason, put an observer at a single lever and ask her to write down the destinations of successive departures. She can write the list before the experiment begins.

#pic("prefix","The first four departures cancel in pairs. The three extra departures in the first trial can account for at most three extra arrivals downstream.",w:86%)

Even a barrel that holds back a whole batch has a predictable list if it has only one spout. It can change the times at which departures occur. It cannot change where departure number five goes. The interesting question is whether feedback can magnify a small excess by sending the same marble through many levers.

#pagebreak(weak:true)
== Counting a trip round a loop
Consider any finite collection of parts joined by fixed tracks. Treat a stretch of track as a part with one outlet, so that even a marble in transit belongs to the inventory. For each part $v$ fix a list
$ d_v (1), d_v (2), d_v (3), dots $
giving the destination of its first departure, its second and so on. A part may choose when to let a marble go, which marble to release first and how many to release together. We require only conservation of marbles and agreement with the list. The list may even be infinite and nonperiodic.

#claim([Lemma 1 (excess at an exit)])[Start two trials with the same inventory and the same destination lists. Supply the same number of marbles to each inlet in both trials, in any order. At any chosen exit, the first trial can have delivered at most $H$ more marbles than the second, where $H$ is the number still inside the device in the second trial.]

_Proof._ Imagine colouring the first trial’s excess trips red. Every extra trip round a loop creates an extra departure, but it also creates an extra arrival inside the device. To put a marble in the cup we must eventually pay for a departure that has no corresponding internal arrival.

For each part take its number of departures in the first trial minus its number in the second, replacing negative differences by zero. Let $D$ be the sum of these positive parts. Define $I$ in the same way for arrivals from internal tracks. Write $X$ for the positive part of the difference at the chosen exit.

At each part the two lists of actual departures agree up to the end of the shorter list. Cancel these common prefixes as in Figure 5. Each remaining departure in the first trial accounts for at most one extra arrival. Where tracks meet, an excess on one can cancel a deficit on another. Hence $X+I<=D$.

For the other inequality, the initial inventories and external supplies cancel at each part. A part that sent out more marbles in the first trial must have received more internally or drawn on stock still held there in the second. Summing gives
$ X+I <= D <= I+H, quad "so" quad X<=H. $
Every internal trip has now been charged on both sides, however many times it went round the loop. #qed

#claim([Theorem 1 (the counter obstruction)])[No finite device of this kind with bounded retained stock can count both ways on $0,dots,K$ for $K>=1$ and correctly report positive overflow for every sequence of requests.]

_Proof._ Start at zero. Repeat minus then plus $r$ times. Each pair visits $K$ and puts one marble in the cup. Reversing each pair visits one and puts none in the cup. Take $r$ larger than the bound on retained stock and apply Lemma 1. #qed

The proof never asked how the device represented a number. It did depend on counting _all_ marbles alike. If one leaves on each side of a lever, what might we learn by asking _which_ marble went left?

#pagebreak(weak:true)
= Two meetings at the same barrel
The identity of the marble on the left can reveal which request came first. To see how, shrink our counter to a single bit. Modulo two, adding one and subtracting one do exactly the same arithmetic. Both turn the bit over. Only addition has to tell us whether it crossed the upper limit.

Use our sense entrance $S$ for addition. Subtraction needs a second entrance $T$, for _through_, whose exit is independent of the old value. Writing the new bit first and the exit second gives
$ S(b) = (1-b, "exit " b), quad T(b) = (1-b, "through exit"). $
This is the toggle switch coupled to a toggle line studied by Ani, Demaine, Hendrickson and Lynch [3]. We call it a _shared switch_ and call the apparatus implementing one switch a _room_.

#pic("lever","The data lever D already implements S. The bit names the next exit. A lever resting to the right therefore stores zero.",w:70%)

Suppose the travelling marble, which we shall call the _control_, can send a local _helper_ through $D$ on its behalf. On $S$ the control goes through $D$ itself. On $T$ the helper goes instead, leaving the control free to take a separate path.

#pic("identity","Start at zero and read each panel from top to bottom. D sends one marble to each side. Cover the colours and stripes and the distinction between the two experiments disappears.",w:90%)

In $S T$ the striped control takes the left arm. In $T S$ it takes the right. A cup on either arm still collects one marble per experiment, just as Lemma 1 predicts. Give the marbles different materials, however, and a passive sorter on each arm can send the control to that arm’s exit and the helper home. At the sorter the next destination depends on which marble arrives. That is precisely where our proof about fixed lists ceases to apply.

#pagebreak(weak:true)
== How long should the control wait?
Place the helper in a barrel that tips when it contains two marbles. On a through call, send the control into the barrel. Both marbles tumble out. A sorter sends the helper to the data lever and the control down a long winding track. The hope is that by the time the control reaches the exit the helper will have turned the lever.

Try $T S$ on the same room, starting from zero. If the helper stalls for long enough, the control leaves, comes straight back on $S$ and reads zero. It should have read one. For any length of track we choose, the proof would need an upper bound on the helper’s delay.

We can make the control wait for something we can actually observe. The helper must come back from $D$. And the one piece of apparatus capable of waiting for a second marble has just emptied.

Send both marbles back to the _same barrel_, the helper by way of $D$. Whichever arrives first has to wait. Now the second release certifies that the turn has taken place.

#pic("room","The complete room. All four dark circles labelled B return to the one barrel at the upper left. X, L and R sort by material. C and H alternate between the routes marked first and second. Lifts, supports and crossings are implicit.",w:91%)

There remains the small matter of getting out. If we repeat the routes, the marbles will keep meeting forever. Each needs to distinguish its first departure from its second. This is exactly the parity problem of §2. Put a green lever on each path out of sorter $X$. On the second departure $C$ sends the control out, while $H$ sends the helper straight back to $B$.

#pagebreak(weak:true)
== When is the room ready again?
We specify the component laws so that no timing assumption is hidden in the drawing. Tracks have fixed destinations, may merge and may include lifts. Each transit finishes in finite time without loss. A lever processes arrivals one at a time and retains its new tilt. A sorter routes each marble by material even in a burst. The barrel holds either marble alone, discharges both when full, empties completely and resets automatically.

Initially the helper waits in $B$. The first turn of $C$ leads back to $B$ and the first turn of $H$ leads to $D$. The next exit of $D$ is the stored bit. A _contact_ is a lever turn, a passage through a sorter or a barrel discharge. An admissible schedule resolves the order of available contacts and eventually delivers every enabled transit.

#claim([Theorem 2 (local realisation)])[Starting from either bit, the room implements $S$ and $T$ for every admissible schedule. On $T$ the helper turns $D$ exactly once, strictly between the two releases of $B$. A new call may begin as soon as the control leaves the room.]

#pic("meetings","Two discharges of the same barrel. Between them, the helper must cross D. The lengths of the horizontal lines carry no timing information.",w:90%)

_Proof._ On $S$ the control turns $D$ and passes through the sorter on the selected arm. On $T$ the first discharge sends both marbles through $X$. The control turns $C$ and returns to $B$. The helper turns $H$, then $D$, and returns through the sorter on whichever arm it took. The second discharge requires both returns. Thus the helper turns $D$ exactly once between discharges. Checking only the final bit would also have admitted three turns.

After the second discharge $C$ lets the control out. Freeze the room at that instant. The helper may still be at $X$, may have reached $H$, or may already be back at $B$. In every case its remaining route avoids $D$. A new $S$ can read immediately. A new $T$ arrives at $B$, where it must wait for the helper if necessary. By the time both are present, $H$ has also regained its initial setting.

The three return positions and the two data values give six possible states between calls. The argument works from every one of them, so induction covers immediate reuse for any sequence of calls. #qed

#pagebreak(weak:true)
== The work left on the way home
Count a through call from a parked helper to a parked helper. Each release costs five contacts, one at $B$, two at $X$ and one each at $C$ and $H$. Add the turn of $D$ and the passage through an arm sorter. The total is twelve. Yet the first two through calls in an actual trace can take ten and fourteen.

#pic("cost","Two consecutive calls on the same room. B denotes a discharge. Each striped or plain circle is a contact by the control or helper. The first two contacts in the lower row finish the upper row’s work.")

Assign a potential $d$ to the helper, equal to the number of contacts it still owes. At $X$ it owes two, at $H$ one and at $B$ none. If we count $n$ contacts between the start of a call and the control’s exit, we have to include any work inherited from the last call and allow for whatever remains. Thus
$ n+d_"end" = c+d_"start", quad c(S)=2, quad c(T)=12. $
In Figure 10, the first call leaves two contacts unpaid, so $10+2=12+0$. The next pays both, giving $14+0=12+2$. Since $d$ ranges from zero to two, no call needs more than fourteen contacts in this model.

The intermediate potentials cancel on immediate reuse. If the helper finishes a return while the control is elsewhere, we charge those contacts to the corresponding decrease in potential. This distinction will matter when we stop the interpreter with more than two hundred thousand contacts still to come.

== What the next caller can observe
The same argument lets us remove the helpers from every subsequent circuit diagram. Observe the system just as the control exits a room. Keep its next port and every data bit. Forget the stages of the helpers’ return trips. Write $pi$ for this projection.

Let $F$ advance an ideal network of shared switches by one call. Let $F_sigma$ run the corresponding physical model to the next control exit under an admissible schedule $sigma$. On the states just described,
$ pi(F_sigma (x)) = F(pi(x)). $
A helper in any other room can only finish its return. In the active room Theorem 2 gives the same new bit and the same outlet as $F$. The fixed wire at that outlet determines the next port. Induction therefore preserves the whole memory and the control’s position at every call, even if it returns immediately to the room it has just left.

We can now treat $S$ and $T$ as building blocks. Recall the two counters that fell out of agreement as soon as we used one of them. Can we turn both copies of a digit and still know whether we came to add or subtract?

#pagebreak(weak:true)
= A counter, then a Turing machine
Give each digit two rooms, $P$ and $M$, and let them agree when a request begins. For addition, turn $M$ through its $T$ entrance, then sense $P$. For subtraction, turn $P$ through its $T$ entrance, then sense $M$.

The second room still contains the old digit when we reach it. As we leave, the two copies agree again. We can tell which operation brought us here by looking at _which room we are leaving_.

#pic("copies","The same two rooms, initially both one. The last sense call is at P for addition and at M for subtraction. The dark branch is the one taken.",w:97%)

Wire exit 1 of $P$ to the plus entrance of the next digit, and exit 0 of $M$ to its minus entrance. The other two exits finish the operation. At the last digit the two continuing wires report positive overflow and underflow.

#claim([Theorem 3 (counting in both directions)])[For every $k>=1$, a circuit of $2k$ rooms adds or subtracts one modulo $2^k$ and reports both kinds of wrap. The result, exit and number of room calls are independent of the schedule. Each request uses at most $2k$ calls.]

_Proof._ Write the old value as $x=2u+b$. Each visit to a digit inverts both copies. For addition, if $b=0$ the result is $2u+1$. If $b=1$ the digit becomes zero and the remaining digits add one to $u$. For subtraction, if $b=1$ the result is $2u$. If $b=0$ the digit becomes one and the remaining digits subtract one from $u$.

Induct on the number of digits, counting propagation past the last one as a wrap. For the new value $y$ and wrap indicator $w in {0,1}$ the resulting equations are
$ x+1=y+w 2^k quad "(add)", quad y+1=x+w 2^k quad "(subtract)". $
The old digits determine a nonempty initial segment visited twice per digit. All other digits remain untouched. The projection in §4 gives this same path under every schedule. #qed

Return to five in Figure 3. After the first pair of calls, both operations have left $100$ in memory. In one case the control is leaving $P$, with a carry to propagate. In the other it is leaving $M$, with the answer already complete. The operation survives in the choice of the last room, even when the two copies of every digit agree.

#pagebreak(weak:true)
== Where to put a return address
For a Turing machine, the question at the junction is harder. A hundred different states might all need to consult the very same square. We could keep a hundred copies of its bit. To make a change, though, we would have to visit the other ninety-nine copies and still find our way back to the right instruction.

Before trying that solution, consider how briefly we need a return address. Just before the tracks merge, the approach track still tells us which instruction is asking. Just after the read, we shall know the symbol. If we can keep the question alive for the duration of that one read, we can put the two pieces together.

Number the approach tracks from zero and call them _callers_. Give each a little memory called a _flag_. Caller $i$ sets flag $i$ before entering the one data room through $S$. The two sense exits feed two lanes running past the flags in order. The lane records the bit that was read.

#pic("caller","Caller 2 marks flag 2. The data bit was zero, so the control returns along lane zero, passes flags 0 and 1 and finds the mark at 2. The resulting wire names both the caller and the bit.",w:98%)

A clear flag gives a _miss_ and sends the control along the same lane to the next flag. A set flag gives a _hit_, clears itself and sends the control out of the row. Since only the caller’s own flag was set, the first hit must be at $i$. There is now a distinct wire for each answer $(i,b)$, even though every question passed through the same inlet.

== Why a flag needs more than a bit
As in the counter, keep two copies of the mark, one for each lane. To set a clear flag, turn both copies through $T$. On a query, sense the copy for the incoming lane. If it was zero, the read has accidentally set it. Undo the turn on that same copy and continue. If it was one, the read has already cleared it. Clear the _other_ copy and take the hit exit.

Consider what happens at the through entrance of copy zero. Three quite different routes must all use it.

#reasons()

All three uses turn the same lever. The turn tells us nothing about where the control should go next. With only a single exit from $T$, have we just recreated the original problem?

#pagebreak(weak:true)
== Three ways back from one path
The counter pair lets us give a path a second return address. Call the path $X$ and take a fresh pair of rooms, initially both one. Label the two operations on the pair $U$ and $V$. Each consists of a through call followed by a sense call, as in Figure 11. The subscript on $U$ or $V$ records the old bit reported by that operation.

Connect the end of $X$ to $U$, connect $U_1$ to $V$, and connect $V_1$ to the start of $X$. Leave the two zero exits free. Now try entering at $X$ and then, in a separate trial, at $V$.

#routes()

On the first route the pair is still one when $X$ finishes. On the second it is already zero. That one bit of history decides which exit to take. Both routes use $X$ exactly once, operate on the pair twice and leave it at one. This is the edge duplication construction of Ani et al. [3].

== What the eight auxiliary rooms do
Apply this construction to the through path of one mark copy. Reserve one of the resulting paths for clearing after a hit. Split the other again to separate setting from undoing a miss. Each split costs two auxiliary rooms. With two splits on each of two copies, the flag uses two mark rooms and eight auxiliary rooms. The auxiliaries store only a temporary choice of return path. They are back at one when the caller sees the result. Appendix A follows a hit through the actual wiring.

Each split also adds four calls, two for each operation on the pair. A through path therefore takes five calls on the short branch and nine on either long branch. Setting costs $9+9=18$, a miss $1+9=10$, and a hit $1+5=6$. Caller $i$ sets one flag, senses the data once, misses $i$ times and hits once, for a total of
$ 18+1+10i+6=25+10i. $

For example, the marble in Figure 12 pays for two misses. The $45$ calls buy us a very specific answer. We know that caller 2 read a zero. We also know that the square now holds a one.

== How a read does half the writing
If that instruction wanted to write one, our work is done. If it wanted to leave the square alone, we must visit it again. The second visit is itself a read and will return an answer. How can the return track tell a correction from the start of a new instruction?

#pagebreak(weak:true)
== Compiling the instruction table
For each state $q$, numbered from zero, reserve caller $2q$ for the first read and caller $2q+1$ for a correction. If the first read took lane $b$, a correction must take lane $1-b$. The correction’s return wire therefore still tells us both $q$ and the original $b$. We can decide where to connect that wire when we lay the tracks. A halt requires the correction too, since halting must leave the scanned square unchanged.

#claim([Theorem 4 (direct simulation)])[For a binary machine with $n$ states there is a repeated circuit of $20n+1$ rooms per square that simulates it. The circuit halts exactly when the machine does. Its terminal identifies the absolute head position and state, and the data rooms give the final tape.]

_Proof._ Install one data room and ten rooms for each of the $2n$ flags. Whenever a write is complete, connect its return wire to the first caller for the new state in the appropriate neighbouring square. For a halt, connect the corrected return to the terminal for the current square and state.

Starting with all flags clear, one instruction follows a nonempty finite path. It leaves the required bit on the scanned square, every other square untouched and all temporary bits restored. Its last wire records the prescribed move or halt. Concatenation gives a simulation of every finite source run.

Conversely, a path to a terminal must contain its entire first instruction path. Every proper prefix still has a prescribed successor. Removing that path shortens the run. Induction on the remaining length shows that the terminal can only represent a genuine halt. The positive path lengths give arbitrarily long prefixes when the source runs forever. #qed

#pic("writers","The two writers from Figure 1, here compiled into different tracks. The outline follows the head. Writing one in the second square saves a correction by caller 3.",w:96%)

Each writer uses two states and 41 rooms per square. In state zero it writes one and moves right into state one. There it reads zero, writes the chosen bit and moves left, still in state one. Now it sees one and halts.

The lower row costs $25+45+100=170$ calls, including the final halt test. The upper row also has to restore the zero on the right. Caller 3 costs $25+30=55$ calls, bringing the total to 225. On a blank square it is cheaper to write a one than to leave the square alone.

To change the first writer into the second, we need only reroute the wire for state one reading zero so that it skips the correction. Our friend at the starting arrow agreed to leave all the tracks in place. How can she make the choice by setting levers?

#pagebreak(weak:true)
= One fixed circuit for all programs
She can write the instructions on the tape, provided we choose a machine whose job is to read them. We shall build just one instruction table into the tracks, that of Minsky’s seven-state, four-symbol interpreter [6]. What varies from program to program is a list of rules for a little language called a _tag system_.

A tag program operates on a word. Its first letter selects a rule. Delete the first two letters, append the word prescribed by the rule and repeat. A designated first letter requests a halt. The words in the simulation always have the required pair when a deletion is called for.

#pic("tags","A tag program from Minsky [6]. Starting at 222, apply the rule for 2 twice. Of the two letters appended at the first step, the 3 survives the next deletion and now requests a halt.",w:79%)

== How can deleting two letters read a bit?
Read the tape on either side of the head as two binary integers $l$ and $r$, the nearest square on each side worth one. Keep the state and scanned bit separately. Writing $w$ and moving right makes the old head square the nearest square on the left. The nearest square on the right comes under the head. Hence
$ (l,r) arrow.r (2l+w, floor(r/2)), quad "new bit" = r mod 2. $

Cocke and Minsky [5] represent each integer by a block of that many copies of a letter. Doubling is easy to picture. Append two copies for each old copy and use the header to add one more if $w=1$. Division is more interesting. Where can we find the remainder if every deletion has size two?

At the crucial stage the word starts with a header $S$, then $r$ copies of $s$, then a pair $D_1 D_0$. Here the letters are tag symbols. Parentheses show the pairs that disappear.
$ mat(delim: #none, r=2, (S s) (s D_1), bold(D_0) dots; r=3, (S s) (s s), bold(D_1) D_0 dots). $
Write $r=2j+e$, where $e in {0,1}$. Exactly $j$ copies of $s$ begin a deleted pair, so their rules supply the quotient. The next letter to select a rule is $D_e$, which supplies the remainder. Even at $r=0$ the first pair is $(S D_1)$, exposing $D_0$.

#pagebreak(weak:true)
== From a word to a row of levers
The alignment persists beyond that first letter. Behind $D_1 D_0$ come pairs $d_1 d_0$, one per unit of the new left integer. Each pair presents the same subscript $e$ for the next deletion. In the complete construction a padding letter compensates for the shift at the end of the pass. The new blocks carry the next state and the bit $e$ throughout. A left move exchanges the roles of the two sides and rotates the blocks back into order.

The alignment calculation is the part of the compilation that reads a bit. We use two simulation results proved in the companion paper [8, §§8–12]. Each binary instruction takes a positive finite sequence of tag deletions. A halt prepares a stop pair followed by a protected copy of the answer. In turn, Minsky’s machine performs each deletion in a positive finite sequence of table moves and carries out a final sweep on the stop instruction.

How does it find the rule to apply? Its tape alphabet is $0,y,1,A$. At an instruction boundary a tag letter $a$ has code $A y^(c(a))$, where $c(a)$ is one plus the total length of the outputs of earlier rules, counting the stop entry as three places. The length of the run of $y$’s thus doubles as an address. The interpreter counts back into the rule book on the left, copies the selected production to the end of the word on the right and returns to the next instruction boundary.

#pic("window","Ten cells from the first program of Figure 1. Its last program symbol is at −1. All three programs start at cell 0 in state q₇, at port 13, reading A.",w:95%)

== Why two bits need different numbers of readers
The direct construction used $20n+1$ rooms per binary square. Substituting seven for $n$ would give a cell with seven states and only _two_ possible symbols. Minsky’s table has four. We encode $0,y,1,A$ by $00,01,10,11$, respectively.

A cell first reads the high bit $h$. At this point the incoming state $q$ is one of seven possibilities. To read the low bit we must remember both $q$ and $h$. That gives fourteen ways to ask the second question. The answers identify the 28 entries of the table.

Think of the track as spelling out the question as it goes. At first the track says $q$. After the first read it says $(q,h)$. After the second it says $(q,h,b)$, where $b$ is the low bit. We can wire this last track directly to the required writes and the destination in the neighbouring cell.

The return flags of §5 would give us one way of keeping those distinctions. The fixed circuit uses another. It takes up the idea we set aside at the start of §5, keeping a copy for every reader. We now know how to give a shared path several ways back.

#pagebreak(weak:true)
== Accounting for all 1,666 rooms
To serve $r$ readers, make $r$ groups of rooms storing the same bit. Reader $i$ uses $T$ paths to turn all groups except $i$, then uses $S$ on group $i$. Each group now holds the complement of the original bit. The exit identifies the reader and its answer. A separate return path for that answer turns _every_ group back. A write that changes the bit needs just one pass turning every group.

A single group therefore needs $r-1$ through paths for the other readers, $2r$ for restoring the two possible answers of each reader, and $k$ for writes with different continuations. Distinct paths are necessary in this design because the wire at the far end must know where to go next.

In §5 each mark copy began as a single room. This circuit starts each group with a pair as in Figure 11. It keeps one operation for sensing and joins the two answers of the other to make a through path. Each extra through path costs an auxiliary pair by the same duplication trick as before. With $p=(r-1)+2r+k$ paths the group costs $2+2(p-1)=2p$ rooms.

When both bits change, write the high bit first. Its return must remember the destination and whether the low bit still needs changing. The table gives three cases, $L_3$ and $R_2$ with a low write pending, and $R_6$ with none. Here $R_2$ means enter state 2 in the right neighbour. Low writes finish the job and have seven destinations, $L_1,L_3,L_4,R_2,R_5,R_6,R_7$.

#banks()

== The two paths that agree after 1,070 calls
Follow the actual start in Figure 15, $q_7$ reading $A=11$. For comparison, start a second trial in $q_2$ on that same symbol. Each spends 264 calls reading and restoring the high bit, 652 reading and restoring the low bit, then 154 turning the high bit. After 1,070 calls all 1,666 bits in each trial are in the ready configuration for $y=01$.

The $q_2$ trial has already left for $R_6$. In the $q_7$ trial the control is still inside, at port 689. It spends 364 more calls changing the low bit, then leaves for $R_2$ with the cell storing zero.

#paths()

Look back at Figure 3. Starting from five, addition and subtraction both reached four. The location of the marble told us whether the operation was over.

#pagebreak(weak:true)
== Proof of the main theorem
*The local invariant.* Fourteen rooms carry the high bit and 28 the low bit. The other 1,624 are auxiliaries, all initially one. A cell is _ready_ for a symbol when every one of these bits has its prescribed value. Only four of the bank’s $2^1666$ possible settings are ready.

Starting from each ready bank at each of the seven inlets, follow the fixed wires to the first external exit. The Lean check compares that exit and the _entire_ resulting bank with the table entry. Each of the 28 paths uses between one and 1,500 room calls. The check is on the literal graph, so the proof does not have to trust the program that generated its wires. Whenever we revisit a cell, we find exactly the configuration of a fresh cell carrying the last symbol written there.

Why check all the auxiliaries? In a separate replay we skipped just the last turn of auxiliary 1658 on the path for $q_2$ reading $y$ [8, §4]. The head, state and visible tape agreed with the intact machine for six moves. On the seventh, the damaged cell entered a cycle of 52 calls and never returned. A helper on its way home can be forgotten. A bit on a future path cannot.

*Loading and running.* Given the source machine and a finite description of the initial tape, compile the tag rules and put the book at negative addresses. The encoded data begin at zero. Only finitely many cells differ from the uniform ready blank background. Release the control at port 13 of cell zero. No bound on the run enters the encoding.

A tag deletion takes a positive finite number of table moves, and every table move takes a positive finite number of calls. Composing the two simulations with the local invariant therefore assigns each source step a nonempty finite path. The projection of §4 preserves that sequence under every admissible schedule. A source halt leads through the stop procedure to the halt exit. Conversely, every proper prefix of each simulated step has a prescribed successor. A nonhalting source therefore gives paths of every finite length. In a deterministic projected circuit, a halt after $k$ calls rules out even a path of length $k+1$. The reader plays no part in deciding when to stop.

*Reading the result.* Starting at zero, skip blanks and read up to the first blank after seeing a $y$. The answer starts with $y A A$. Strip off the first $y A$, then count the lengths of the $y$ runs delimited by successive $A$’s. Check that the counts occur in equal adjacent pairs. Keep one of each pair. The result is a header $12+4q+2b$, then $l$ copies of 6, a separator 8 and $r$ copies of 10.

Thus a single reader recovers the final state $q$, scanned bit $b$ and both sides of the tape in binary, without consulting the book. Unlike the direct circuit, this encoding identifies tapes that differ only by a common translation of tape and head.

*Finite track.* Fix any finite prefix of $n$ interpreter moves. Choose a strip containing the inscription and the whole path of the interpreter head. Every extension and every admissible schedule reproduce the prefix in $n$ to $1500n$ room calls. A halt test takes one additional table transaction. On a shorter strip containing the inscription, an attempted departure reaches a distinct left or right boundary exit. This completes the proof. #qed

#pagebreak(weak:true)
== What the window could not show
The three program inscriptions at the arrow occupy 13,351, 13,605 and 12,440 symbols. All three share exactly the same 60-symbol input, $A y^20 A y^4 A y^28 A y^4$. The first two halt on a common sufficiently long strip. The third keeps moving right on the simulated tape forever. We evaluated the encoder to obtain the lengths. The outcomes follow from the simulation proof.

For the two writers the reader finds the following run lengths before and after collapsing pairs.
$ (18,18,8,8) arrow.r (18,8), quad (18,18,8,8,10,10) arrow.r (18,8,10). $
Both headers say $18=12+4 dot 1+2 dot 1$, state one over a one. Neither has a 6, so the entire left side is blank. The extra 10 after the separator makes the right integer one instead of zero. There is the square we could not see through the window.

== What would one second per call mean?
To count actual calls we ran five simulations with much shorter, hand-written tag programs. We start at the first $y$ in state $q_2$, port 45, the point reached just after the opening $q_7$ move on $A$. In Figure 14 the two deletions finish after 390 and 932 table moves respectively. Including the final sweep, the 73-cell replay takes 1,929 moves and 2,073,948 calls. Move counts omit the halt test and call counts include it.

The other four trials use two tag programs. One copies a bit and one negates it. For example, on input zero the negation program turns $H B$ into $C C Z Z P$ and then $Z Z P C C$. Here $Z$ requests a halt, $P$ is padding and $C C$ encodes one. The two programs use the same output convention.

#pic("trials","Four more replays, all starting at cell 204 on the same 393-cell strip of 654,738 rooms. Pending work counts helper contacts still owed at the first halt under a schedule that defers idle returns.",w:96%)

At one second per call, copying a zero would keep a living-room machine busy for about 450 days. Copying a one would take 785 days, more than two years. These are conversions of call counts, with no measured speed implied. Even the shortest of the four runs exceeds 38.8 million calls. The longest exceeds 67.8 million.

In the second row the answer is available with 215,843 contacts still to come. All are on the harmless return paths of §4. Each replay agrees with the reference interpreter on the whole final tape, position and state. But we have assumed throughout that two marbles can tip a barrel. What if they cannot?

#pagebreak(weak:true)
= A heavier load and a test for the toy
If two marbles are too light, we can put more helpers in the barrel. What we needed from the second meeting was evidence that the helper sent through $D$ had returned. A barrel that waits for _every_ helper gives us that evidence, even when all the helpers look alike.

Put $m>=1$ ordinary helpers in each room. On each release we want one helper to go to $H$ and the other $m-1$ to return to $B$. On the first release $H$ sends its visitor through $D$. The next full load certifies that this particular trip has finished. On the second release $H$ sends its visitor straight home. The two visitors to $H$ may be different marbles. The lever remembers which trip is due.

== Three loads suffice under two assumptions
Write a load as $(p,h)$, counting controls and helpers respectively. We require every proper subload to wait and the full load $(1,m)$ to discharge completely and reset. Suppose the decision to tip depends only on the counts and is monotone, meaning that adding a marble cannot prevent a release.

#pic("loads","For three helpers, the two largest incomplete loads must wait. The complete group must tip. With helper weight one and control weight two, their weights are three, four and five.",w:90%)

Any incomplete load either lacks the control or lacks at least one helper. It is therefore contained in $(0,m)$ or $(1,m-1)$. If both wait, monotonicity makes every smaller load wait. A positive test at $(1,m)$ then puts the release exactly at the last arrival in every ordering.

For additive positive weights let each helper weigh $w$, the control $W$ and the tipping threshold be $K$. If $0<w<=W<K$, choose
$ m=ceil((K-W)/w). $
Then $W+(m-1)w<K<=W+m w$. Even removing the lightest marble prevents a release. We can choose the group size before we know which program will run.

The three tests establish neither of their own assumptions. A hinge with hysteresis might respond differently to the same load after the previous discharge. Even a correct decision to tip leaves complete emptying and automatic reset to be checked.

#pagebreak(weak:true)
== Choosing one helper without a clock
It remains to pick one helper from a moving group. The first counter we built almost does the job. A chain of $k$ levers, initially sending left, generates a final carry after $2^k$ trips. Can we arrange to make exactly that many trips with $m$ marbles?

Write $m-1$ in binary, most significant digit first, and give each digit a lever. Every right turn goes to the next lever, or to $H$ at the end. At a digit one, a left turn returns the helper to $B$. At a digit zero, a left turn recycles it to the beginning of the chain. For $m=1$ use an empty chain.

#pic("selector","Three helpers require the digits 10. Their four visits to the first lever lead to B, back to the start, to B and finally to H. One helper supplies the extra trip.",w:92%)

#claim([Lemma 2 (selection)])[For every order of contacts the chain delivers one helper to $H$. At that instant all the other helpers are committed to $B$ and every selector lever is restored.]

_Proof._ First run one trip at a time. The empty chain returns no helpers to $B$ before sending one to $H$. Suppose a chain returns $r$ before passing one and restoring its levers. Append a lever for digit $d$. The first success of the old chain turns the new lever left. This adds one return to $B$ if $d=1$ and recycles that helper otherwise. The old chain repeats its cycle. Its second success turns the new lever right and gets through. We have made $2r+d$ returns, exactly the effect of appending a binary digit.

Now let the trips overlap. Two enabled turns at different levers commute. Each uses a helper already there and changes only its own lever. Helpers waiting at the same lever are interchangeable. Take any enabled turn. It must occur in a completed run, since the waiting helper cannot disappear. In the serial completion, slide the first such turn past the earlier independent turns to the front. Whichever turn we choose first, a completion one step shorter remains. Induction proves termination with the same outcome for every order. This is the commutation argument behind abelian networks [7].

The last contact cannot be a left turn, which would leave its lever unrestored. A right turn would leave a helper waiting at another port. Thus delivery to $H$ is last. #qed

#pagebreak(weak:true)
== Why the selector can ignore arrival order
The selector puts the limitation in §3 to work. There we wanted to tell two orders of arrival apart. Here the helpers can arrive in any order precisely because we want the same number of marbles at each exit every time.

With $k$ selector levers, each added digit doubles the number of trips. All but the last end in a left turn. Restoration supplies equally many right turns. Including the final delivery, there are $2(2^k-1)+1=2^(k+1)-1$ selector contacts.

The network proof counts a completed selection as one delivery and checks the loads at each discharge. Thus the bound of fourteen contacts from §4 applies to the contracted model. For three helpers there are seven selector contacts for each delivery we counted as one. The bound is independent of elapsed time. The next full load still waits for all helpers, so the projection, both simulations and the fixed interpreter survive the change.

== What would establish the result for Marble Rush?
In the proposed realisation the control is a metal-core marble and the helpers are ordinary marbles. Each room needs one barrel, three material sorters and three levers, plus one selector lever per binary digit of $m-1$ and none for zero. A strip of $N$ rooms needs $1+N m$ marbles. We have yet to establish a repeatable layout using unmodified parts.

#pic("stock","Two parts in the manufacturer’s documents [9–11]. The dashed paths are hypotheses. Configuration 6 of set 5716 shows a track below the cable, suggesting a possible landing place for an ordinary marble.",w:96%)

*Barrel M-18.* Can the control tip it alone? If so, the control could depart before the helper turns $D$. Otherwise try candidate loads, moving the control through every position in the arrival order and pausing after each arrival. Repeat without touching the barrel. Watch for an early tip, a trapped marble or a change of threshold on the second fill. In the expanded discrete model, allowing release one helper short admits a wrong through exit for every group size tested, from one to twelve.

#pagebreak(weak:true)
== Testing separation and reuse
*Zipline M-56.* If a magnet picks up a metal marble, where does an ordinary marble rolling immediately behind it go? Feed both materials from the same track and record both destinations. Then use mixed bursts from the barrel. A missed pickup, a common landing track or a carriage that has to be reset by hand would each defeat the proposed use. We need two reliable, usable exits from each sorter, including those on the arms of the data lever.

*Lever and return.* Both materials must operate the same single-entrance lever. Start at zero and try $S T$, then restore the initial conditions and try $T S$. In both experiments the lever should end where it began. The same control must take the left sense exit in the first experiment and the right one in the second. Follow with two through calls, then repeat the test with an immediate read.

#bench()

The last row tests immediate reuse. Two through calls should cancel in the memory, even if the second follows the first as quickly as the track permits. The sense call must find zero. Its own turn then leaves one.

A record of those trials must account for every marble, including one still on its way home when the next call begins. Even a successful room would need working lifts, legal joints and crossings, and a layout that can be repeated beside itself. These are proposed tests. No successful physical assembly is claimed.

== Back at the arrow
Why did the lever settings to the left of the arrow count as a program? The cells on both sides can store any of the same four symbols. On each simulated deletion the interpreter uses the length of a run on the right to find an instruction on the left, then carries out that instruction on the right. The wiring fixes this procedure. Our friend supplies the instructions it finds.

There are two kinds of order in this computer. In the counter, interchanging two requests can add a marble to the overflow cup. In the room, interchanging the arrivals of the control and the returning helper must have no effect whatever. The sorters preserve the order of the requests by distinguishing the marble on each arm. The second meeting makes the order of the two returns immaterial.

The open question begins in a single room. Starting with the same tilt each time, can we reverse the requests, watch the control take the opposite sense exit, and do it again without touching a single piece?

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

Group the port numbers as $0 quad (13,14) quad 3 quad (15,12)$. Port 0 senses and clears mark zero. The first parenthesis turns the pair in rooms 6 and 7 from one to zero. Port 3 clears mark one. The second parenthesis restores the pair in reverse order. This is the second route of §5, $V_1, X, U_0$, with port 3 playing the part of $X$. The other six auxiliaries never move.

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
    [Programs at the arrow],[#u("Examples","two_programs · no_halt")],
    [Load condition],[#u("Load","three_loads")],
    [Order of selection],[#u("SelectorFlow","exact_orders · selection_last")],
    [Both simulations],[#u("OneBarrelBatch","Group.direct · Group.universal")])
]
#link(root+"one-barrel/README.md#reproduce")[Reproduction instructions in one-barrel/README.md] cover 560 single-helper histories and 336,414 states with one to twelve helpers. The line replays retain each unfinished return. See #link(root+"universality/verification.log")[universality/verification.log] and #link(root+"one-barrel/results.txt")[one-barrel/results.txt]. These are discrete checks.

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
