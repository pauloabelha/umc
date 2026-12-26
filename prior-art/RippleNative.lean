import RippleTyped
import OneBarrelReceiptAdapter

namespace PriorArt.RippleNative
open Common Certificate HierarchicalReceipt OneBarrelReceiptAdapter TypedElaboration
open RippleWord RippleTyped RippleMeter
open PriorArt.RippleBit

/-- A successful event's inlet is the current actual S/L port. -/
theorem event_port {c : Circuit} (shared : Shared c) {i p : Nat} {s : List Nat}
    {e : Event} {t : Config}
    (h : eventStep c ⟨.inlet i p,s⟩ = some (e,t)) :
    e.inlet = p ∧ p < 2 := by
  simp only [eventStep] at h
  cases hs : c.sites[i]? with
  | none => simp [hs] at h
  | some site =>
    cases hb : s[i]? with
    | none => simp [hs,hb] at h
    | some old =>
      cases hr : site.component.rows.find? (fun q => q.inlet == p && q.old == old) with
      | none => simp [hs,hb,hr] at h
      | some r =>
        cases hw : site.wires[r.outlet]? with
        | none => simp [hs,hb,hr,hw] at h
        | some z =>
          simp [hs,hb,hr,hw] at h
          obtain ⟨rfl,rfl⟩ := h
          have hs' := shared i site hs
          rw [hs'] at hr
          have hit := List.find?_some hr
          have mem := List.mem_of_find?_eq_some hr
          simp [ScopedHierarchy.sl] at mem
          rcases mem with rfl | rfl | rfl | rfl <;>
            simp at hit <;> obtain ⟨hp,ho⟩ := hit <;> subst p <;> simp

/-- Obtain the very same primitive event history that is counted by the
    mathematical meter; replay recomputes every event against fixed wires.
    This is not a history supplied by the arithmetic specification. -/
theorem meter_events {c : Circuit} (shared : Shared c) {n : Nat} {q : Config} {r : Result}
    (h : meter c n q = some r) :
    ∃ es, replay c es q = some r.finish ∧ es.length = n ∧
      (es.map (fun e => MarbleRelay.OneBarrel.cost (e.inlet == 1))).sum = 2*r.ss+12*r.ls := by
  induction n generalizing q r with
  | zero =>
    have eq : r = ⟨q,0,0⟩ := by simpa [meter] using h.symm
    subst r
    exact ⟨[],rfl,rfl,rfl⟩
  | succ n ih =>
    rcases q with ⟨p,st⟩
    cases p with
    | exit e => simp [meter] at h
    | inlet i p =>
      cases k : advance c ⟨.inlet i p,st⟩ with
      | none => simp [meter,k,bind,Option.bind] at h
      | some u =>
        cases t : meter c n u with
        | none => simp [meter,k,t,bind,Option.bind] at h
        | some r' =>
          have er : r = ⟨r'.finish,r'.ss+(if p = 0 then 1 else 0),r'.ls+(if p = 1 then 1 else 0)⟩ := by
            simpa [meter,k,t,bind,Option.bind,pure] using h.symm
          subst r
          obtain ⟨es,replayed,len,budget⟩ := ih t
          have actual := eventStep_project c ⟨.inlet i p,st⟩
          rw [k] at actual
          cases he : eventStep c ⟨.inlet i p,st⟩ with
          | none => simp [he] at actual
          | some pair =>
            obtain ⟨e,v⟩ := pair
            simp [he] at actual
            subst v
            have label := event_port shared he
            refine ⟨e::es,?_,by simp [len],?_⟩
            · simp [replay,checkEvent,he,replayed]
            · simp only [List.map_cons,List.sum_cons,budget,label.1]
              have hp : p = 0 ∨ p = 1 := by omega
              rcases hp with rfl|rfl <;> simp [MarbleRelay.OneBarrel.cost] <;> omega

def start (n : Nat) (a b : Operand) (p : Fin 2) : Config :=
  ⟨encodeEntry (enter (typedBlock n) p), load (n+1) a b⟩

def finish (n : Nat) (a b : Operand) (p : Fin 2) : Config :=
  ⟨.exit (finalCarry (n+1) a b (p.val == 1)).toNat,
   load (n+1) a (sumOperand (n+1) a b (p.val == 1))⟩

/-- The exact arithmetic blueprint and its actual metered primitive
    history refine to native room execution for EVERY native schedule
    and every matching initial residual state. No helper is re-prepared.
    All real rooms are counted, including unfinished inactive returns.

    The contact identity is completed room work, not mechanical time,
    transport/lift cycles, or stock toy energy evidence. -/
theorem native_word (n : Nat) (a b : Operand) (p : Fin 2) (x : Native)
    (same : FullMatches (flatten (typedBlock n)) (start n a b p) x)
    (d : Nat → Schedule) :
    let c := flatten (typedBlock n)
    let steps := wordCost (n+1) a b (p.val == 1)
    ∃ es y count, replay c es (start n a b p) = some (finish n a b p) ∧
      es.length = steps ∧
      Metered c es d x y count ∧ FullMatches c (finish n a b p) y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire c) d steps x = some y ∧
      ((List.range c.sites.length).map count).sum +
        ((List.range c.sites.length).map (fun i => debt (y.stages i 0))).sum =
        7*steps + ((List.range c.sites.length).map (fun i => debt (x.stages i 0))).sum := by
  dsimp only
  let c := flatten (typedBlock n)
  let step := wordCost (n+1) a b (p.val == 1)
  let hcount := wordHalf (n+1) a b (p.val == 1)
  have actual : meter c step (start n a b p) = some ⟨finish n a b p,hcount,hcount⟩ := by
    unfold c step hcount start finish
    rw [typed_block_exact,typed_entry_exact]
    exact word_meter _ _ _ _
  have sh := flatten_shared (typedBlock n)
  obtain ⟨es,replayed,len,potential⟩ := meter_events sh actual
  change (es.map (fun e => MarbleRelay.OneBarrel.cost (e.inlet == 1))).sum = 2*hcount+12*hcount at potential
  rw [room_cost] at potential
  obtain ⟨y,count,history,matched⟩ := replay_metered sh replayed same.1 d
  have all := sum_balance history (List.range c.sites.length)
  rw [actual_budget replayed,potential] at all
  have full : FullMatches c (finish n a b p) y := ⟨matched,(replay_length replayed).trans same.2⟩
  have executed := metered_run history
  rw [len] at executed
  exact ⟨es,y,count,replayed,len,history,full,executed,all⟩

theorem encoded_bits (a b : Bool) : (encode a b).all (fun bit => bit < 2) = true := by
  cases a <;> cases b <;> decide

theorem loaded_bits (n : Nat) (a b : Operand) : (load n a b).all (fun bit => bit < 2) = true := by
  induction n generalizing a b with
  | zero => rfl
  | succ n ih => simp [load,List.all_append,ih,encoded_bits]

/-- Explicit first initialization from the actual encoded operand store.
    The general native_word theorem does not use prepare on reuse. -/
theorem initial_matches (n : Nat) (a b : Operand) (p : Fin 2) :
    FullMatches (flatten (typedBlock n)) (start n a b p) (prepare (start n a b p)) := by
  apply initialCheck_sound
  simp [initialCheck,start,typed_block_exact,loaded_bits]

#print axioms initial_matches
#print axioms event_port
#print axioms meter_events
#print axioms native_word
end PriorArt.RippleNative
