import Discrepancy
import Routing

/-! The specification of a request table and the observations of its
    implementation have different state spaces. An observation can include
    an unfinished return path and arbitrary hidden state. -/
namespace MarbleDiscrepancy.Machine
open SingleSpout

variable {Q A B V : Type} [DecidableEq V] [DecidableEq B] (T : Machine Q A B)

/-- Supply a fixed initial stock and one marble at each request's port. -/
def supply (seed : V → Nat) (port : A → V) (w : List A) (v : V) :=
  seed v + (w.map port).count v

structure Observation (T : Machine Q A B) (s : Q) (seed : V → Nat) (port : A → V)
    (sites : List V) (H : Nat) (w : List A) where
  room : Room V B
  onSites : room.sites = sites
  trial : Trial V
  balance : Balanced room (supply seed port w) trial
  reads : ∀ b, arrived room trial (.inr b) = T.output s b w
  stock : total room.sites trial.held ≤ H

variable {s : Q} {seed : V → Nat} {port : A → V} {sites : List V} {H : Nat}

/-- A failed potential test forces linearly many changes of destination on
    every pair of matching observations, regardless of internal timing. -/
theorem routing_witness (finQ : Enumerated Q) (conn : T.Connected) (fail : ¬ T.Potential)
    (root : Q) :
    ∃ (u v : List A) (b : B), T.finish root u = root ∧ T.finish root v = root ∧ u.Perm v ∧
      ∀ n, (copies u n).Perm (copies v n) ∧
      T.output root b (copies v n) + n ≤ T.output root b (copies u n) ∧
      ∀ (p : Observation T root seed port sites H (copies u n))
        (q : Observation T root seed port sites H (copies v n)),
        n ≤ H + routingChanges p.room q.room p.trial q.trial := by
  obtain ⟨u,v,b,hu,hv,hp,reps⟩ := T.witness finQ conn fail root
  refine ⟨u,v,b,hu,hv,hp,?_⟩
  intro n
  obtain ⟨perm,gap⟩ := reps n
  refine ⟨perm,gap,?_⟩
  intro p q
  have eq : supply seed port (copies u n) = supply seed port (copies v n) := by
    funext t
    exact congrArg (seed t + ·) (List.perm_iff_count.mp (perm.map port) t)
  have bal := p.balance
  rw [eq] at bal
  exact routing_required (p.onSites.trans q.onSites.symm) bal q.balance b
    (by rw [p.reads, q.reads]; omega) q.stock

theorem fixed_requires_potential (finQ : Enumerated Q) (conn : T.Connected)
    (r : Room V B) (reports : ∀ w, ∃ t, Balanced r (supply seed port w) t ∧
      (∀ b, arrived r t (.inr b) = T.output s b w) ∧ total r.sites t.held ≤ H) :
    T.Potential := by
  apply T.potential_of_loops finQ conn (s := s)
  apply T.loops_of_bounded
  refine ⟨H, ?_⟩
  intro u v perm b
  obtain ⟨a,ha,ca,_⟩ := reports u
  obtain ⟨d,hd,cd,held⟩ := reports v
  have eq : supply seed port u = supply seed port v := by
    funext x
    exact congrArg (seed x + ·) (List.perm_iff_count.mp (perm.map port) x)
  rw [eq] at ha
  have h := Nat.le_trans (excess ha hd b) held
  rw [ca,cd] at h
  omega

/-- Sense is false, through is true. Observe the zero exit only. -/
def switch : Machine Bool Bool Unit where
  step q _ := !q
  emit q a _ := if q || a then 0 else 1

theorem switch_fails : ¬ switch.Potential := by
  intro pot
  have lo := switch.bounded_of_potential ⟨[false,true], by intro q; cases q <;> simp⟩
    ⟨[()], fun _ => by simp⟩ pot false
  have h := switch.loops_of_bounded lo [false,true] [true,false] rfl rfl (.swap true false []) ()
  exact absurd h (by decide)

/-- The last request becomes the next state. Count each true request
    when the following request arrives. -/
def delay : Machine Bool Bool Unit where
  step _ a := a
  emit q _ _ := if q then 1 else 0

theorem delay_bounded : delay.Bounded false ∧
    delay.output false () [true,false] ≠ delay.output false () [false,true] := by
  refine ⟨?_, by decide⟩
  apply delay.bounded_of_potential ⟨[false,true], by intro q; cases q <;> simp⟩
    ⟨[()], fun _ => by simp⟩
  refine ⟨fun a _ => if a then 1 else 0, fun q _ => if q then -1 else 0, ?_⟩
  intro q a b
  cases q <;> cases a <;> simp [delay] <;> grind

#print axioms routing_witness
#print axioms fixed_requires_potential
#print axioms switch_fails
#print axioms delay_bounded
end MarbleDiscrepancy.Machine
