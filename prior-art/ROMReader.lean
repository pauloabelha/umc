import RegisterALUWordNative

/-! Literal four-site immutable-ROM reader from Builder.reader(0).
Generic framing preserves arbitrary earlier/later sites and retained
bits, even where those sites contain feedback to this reader. -/
namespace MarbleCore.ROMReader
open PriorArt Certificate HierarchicalReceipt Common ScopedHierarchy RippleSeries RippleMeter

def localReader : Circuit :=
  ⟨[⟨sl,[.inlet 0 1,.inlet 2 1,.inlet 1 0]⟩,
     ⟨sl,[.inlet 3 1,.inlet 3 1,.inlet 0 0]⟩,
     ⟨sl,[.exit 1,.inlet 2 1,.inlet 3 0]⟩,
     ⟨sl,[.exit 0,.inlet 0 1,.inlet 2 0]⟩],2⟩
def localState (b : Bool) := [b.toNat,b.toNat,1,1]
def localEntry : Position := .inlet 1 1

theorem local_meter (b : Bool) :
    meter localReader 8 ⟨localEntry,localState b⟩ =
      some ⟨⟨.exit b.toNat,localState b⟩,4,4⟩ := by cases b <;> decide

def appendRaw (hi : Circuit) (post : List Site) (exits : Nat) : Circuit :=
  ⟨hi.sites ++ post,exits⟩

theorem append_raw_step (hi : Circuit) (post : List Site) (exits : Nat) (s : List Nat)
    (q t : Config) (len : q.state.length=hi.sites.length)
    (h : advance hi q=some t) :
    advance (appendRaw hi post exits) (liftHigh s q)=some (liftHigh s t) := by
  rcases q with ⟨p,st⟩
  cases p with
  | exit e => simp [Certificate.advance] at h
  | inlet i p =>
    cases hs : hi.sites[i]? with
    | none => simp [Certificate.advance,hs,bind,Option.bind] at h
    | some site =>
      have bound : i < hi.sites.length := (List.getElem?_eq_some_iff.mp hs).choose
      have sr : (appendRaw hi post exits).sites[i]?=some site := by
        change (hi.sites++post)[i]?=some site
        rw [List.getElem?_append_left bound,hs]
      have tr : (st++s)[i]?=st[i]? := List.getElem?_append_left (by change st.length=hi.sites.length at len; omega)
      cases hb : st[i]? with
      | none => simp [Certificate.advance,hs,hb,bind,Option.bind] at h
      | some old =>
        cases hr : site.component.rows.find? (fun r => r.inlet==p && r.old==old) with
        | none => simp [Certificate.advance,hs,hb,hr,bind,Option.bind] at h
        | some row =>
          cases hw : site.wires[row.outlet]? with
          | none => simp [Certificate.advance,hs,hb,hr,hw,bind,Option.bind] at h
          | some dest =>
            have h' : t=⟨dest,st.set i row.new⟩ := by
              simpa [Certificate.advance,hs,hb,hr,hw,bind,Option.bind,pure] using h.symm
            subst t
            simp only [liftHigh,Certificate.advance,sr,tr,hb,bind,Option.bind,hr,hw,pure]
            rw [List.set_append_left i row.new (by change st.length=hi.sites.length at len; omega)]

theorem append_raw_meter (hi : Circuit) (post : List Site) (exits : Nat) (s : List Nat)
    (n : Nat) (q : Config) (r : Result) (len : q.state.length=hi.sites.length)
    (h : meter hi n q=some r) :
    meter (appendRaw hi post exits) n (liftHigh s q)=some (liftResult (liftHigh s) r) := by
  induction n generalizing q r with
  | zero =>
    have eq : r=⟨q,0,0⟩ := by simpa [meter] using h.symm
    subst r
    rfl
  | succ n ih =>
    rcases q with ⟨p,st⟩
    cases p with
    | exit e => simp [meter] at h
    | inlet i p =>
      cases k : advance hi ⟨.inlet i p,st⟩ with
      | none => simp [meter,k,bind,Option.bind] at h
      | some u =>
        cases t : meter hi n u with
        | none => simp [meter,k,t,bind,Option.bind] at h
        | some r' =>
          have er : r=⟨r'.finish,r'.ss+(if p=0 then 1 else 0),r'.ls+(if p=1 then 1 else 0)⟩ := by
            simpa [meter,k,t,bind,Option.bind,pure] using h.symm
          subst r
          have ks := append_raw_step hi post exits s _ _ len k
          have tail := ih u r' ((advance_length k).trans len) t
          have ep : (liftHigh s ⟨.inlet i p,st⟩).pos = .inlet i p := rfl
          simp [meter,ep,ks,tail,bind,Option.bind,pure,liftResult]

def ROMFrame (pre post : List Site) (out : Nat → Position) (exits : Nat) : Circuit :=
  ⟨pre ++ localReader.sites.map (shifted pre.length out) ++ post,exits⟩
def entryAt (base : Nat) : Position := .inlet (base+1) 1

theorem framed_read (pre post : List Site) (out : Nat → Position) (exits : Nat)
    (left right : List Nat) (len : left.length=pre.length) (b : Bool) :
    meter (ROMFrame pre post out exits) 8
      ⟨entryAt pre.length,left++localState b++right⟩ =
      some ⟨⟨out b.toNat,left++localState b++right⟩,4,4⟩ := by
  let hi : Circuit := ⟨pre,exits⟩
  have low := low_meter hi localReader out left len 8 _ _ (local_meter b)
  have frameLen : (liftLow hi out left ⟨localEntry,localState b⟩).state.length=(attach hi localReader out).sites.length := by
    simp [hi,liftLow,attach,localState,len,localReader]
  have z := append_raw_meter (attach hi localReader out) post exits right 8 _ _ frameLen low
  simpa [ROMFrame,appendRaw,attach,hi,entryAt,liftHigh,liftLow,liftResult,shiftPos,localEntry] using z

def localPrefix (b : Bool) (k : Fin 8) : Result :=
  (meter localReader k.val ⟨localEntry,localState b⟩).getD ⟨⟨.exit 0,[]⟩,0,0⟩

theorem localPrefix_checked : ∀ (b : Bool) (k : Fin 8),
    meter localReader k.val ⟨localEntry,localState b⟩ = some (localPrefix b k) ∧
    ∃ (i : Fin 4) (p : Fin 2), (localPrefix b k).finish.pos=.inlet i.val p.val ∧
      (k.val>0 → 2*i.val+p.val≠3) := by decide +kernel

theorem framed_prefix (pre post : List Site) (out : Nat → Position) (exits : Nat)
    (left right : List Nat) (len : left.length=pre.length) (b : Bool) (k : Fin 8) :
    ∃ r, meter (ROMFrame pre post out exits) k.val
        ⟨entryAt pre.length,left++localState b++right⟩=some r ∧
      ∃ (i : Fin 4) (p : Fin 2), r.finish.pos=.inlet (pre.length+i.val) p.val ∧
        (k.val>0 → 2*i.val+p.val≠3) := by
  let hi : Circuit := ⟨pre,exits⟩
  have localProof := (localPrefix_checked b k).1
  have low := low_meter hi localReader out left len k.val _ _ localProof
  have frameLen : (liftLow hi out left ⟨localEntry,localState b⟩).state.length=(attach hi localReader out).sites.length := by
    simp [hi,liftLow,attach,localState,len,localReader]
  have z := append_raw_meter (attach hi localReader out) post exits right k.val _ _ frameLen low
  obtain ⟨i,p,hp,neq⟩ := (localPrefix_checked b k).2
  refine ⟨liftResult (liftHigh right) (liftResult (liftLow hi out left) (localPrefix b k)),?_,i,p,?_,neq⟩
  · simpa [ROMFrame,appendRaw,attach,hi,entryAt,liftHigh,liftLow,liftResult,shiftPos,localEntry] using z
  · simp [liftResult,liftHigh,liftLow,hp,shiftPos,hi]

/-- Actual finite graph and actual retained state contain a ready reader
at this address, with these literal two continuation wires. -/
def ReaderAt (c : Circuit) (state : List Nat) (base : Nat) (b : Bool) (out : Nat → Position) : Prop :=
  ∃ pre post left right, pre.length=base ∧ left.length=base ∧
    c=ROMFrame pre post out c.exitCount ∧ state=left++localState b++right

theorem reader_meter {c : Circuit} {state : List Nat} {base : Nat} {b : Bool} {out : Nat → Position}
    (h : ReaderAt c state base b out) :
    meter c 8 ⟨entryAt base,state⟩=some ⟨⟨out b.toNat,state⟩,4,4⟩ := by
  obtain ⟨pre,post,left,right,hp,hl,hc,hs⟩ := h
  have he := framed_read pre post out c.exitCount left right (by omega) b
  rw [hp,←hc,←hs] at he
  exact he

theorem reader_prefix {c : Circuit} {state : List Nat} {base : Nat} {b : Bool} {out : Nat → Position}
    (h : ReaderAt c state base b out) (k : Fin 8) :
    ∃ r, meter c k.val ⟨entryAt base,state⟩=some r ∧
      ∃ (i : Fin 4) (p : Fin 2), r.finish.pos=.inlet (base+i.val) p.val ∧
        (k.val>0 → 2*i.val+p.val≠3) := by
  obtain ⟨pre,post,left,right,hp,hl,hc,hs⟩ := h
  have z := framed_prefix pre post out c.exitCount left right (by omega) b k
  rwa [hp,←hc,←hs] at z

/-- Abstract structural decoder witness only after every individual
reader has been derived from the same literal graph and same state.
No runtime table indexing occurs in the path. -/
inductive Decode (c : Circuit) (state : List Nat) : Nat → Position → Position → Prop
  | done (p) : Decode c state 0 p p
  | next (base b out target k) : ReaderAt c state base b out →
      Decode c state k (out b.toNat) target →
      Decode c state (k+1) (entryAt base) target

theorem decode_meter {c : Circuit} {state : List Nat} {n : Nat} {p target : Position}
    (h : Decode c state n p target) :
    meter c (8*n) ⟨p,state⟩=some ⟨⟨target,state⟩,4*n,4*n⟩ := by
  induction h with
  | done p => rfl
  | next base b out target k rd rest ih =>
    have a := reader_meter rd
    have result := meter_append _ _ _ _ _ _ a ih
    have size : 8+8*k=8*(k+1) := by omega
    have half : 4+4*k=4*(k+1) := by omega
    simpa only [size,half] using result

theorem decode_halt {c : Circuit} {state : List Nat} {p : Position}
    (h : Decode c state 4 p (.exit 0)) :
    FirstExit (advance c) (fun s => ready s=true) ⟨p,state⟩ ⟨.exit 0,state⟩ 32 :=
  run_first (by decide) (MarbleCore.RegisterALUWord.meter_runs (decode_meter h)) rfl

#print axioms reader_prefix
#print axioms framed_read
#print axioms reader_meter
#print axioms decode_meter
#print axioms decode_halt
end MarbleCore.ROMReader
