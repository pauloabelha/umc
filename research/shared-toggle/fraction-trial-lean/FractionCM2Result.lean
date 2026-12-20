import FractionLayout

namespace UMC.FractionLayout
open UMC
open UMC.FractionProgram (iter iter_append)

theorem noFault (P : List F) (ticks x a b : Nat) :
    iter (FractionPriority.step P) ticks (.ready 0 x 0) ≠ .fault a b := by
  induction ticks using Nat.strongRecOn generalizing x with
  | ind ticks ih =>
    intro h
    have hpos : 0 < ticks := by
      cases ticks with
      | zero => simp [iter] at h
      | succ k => omega
    obtain ⟨n, hn, hfirst, hc⟩ := FractionPriority.cycle P x
    have hle : n ≤ ticks := by
      by_cases hbad : ticks < n
      · exact False.elim (hfirst ticks hpos hbad (by simp [h,FractionPriority.isPublic]))
      · omega
    rw [show ticks = n+(ticks-n) by omega,iter_append,hc] at h
    cases hr : FractionPriority.refStep P (.ready x) with
    | ready z =>
      rw [hr] at h
      exact ih (ticks-n) (by omega) z h
    | halt z =>
      rw [hr] at h
      have hh : FractionPriority.step P (.halt z 0) = .halt z 0 := rfl
      change iter (FractionPriority.step P) (ticks-n) (.halt z 0) = .fault a b at h
      rw [FractionProgram.stays _ _ hh] at h
      cases h

theorem liveRun (P : List F) (t x : Nat) :
    live P (key (iter (FractionPriority.step P) t (.ready 0 x 0))).1 := by
  have aux (n : Nat) (s : FractionPriority.State) (hs : live P (key s).1) :
      live P (key (iter (FractionPriority.step P) n s)).1 := by
    induction n generalizing s with
    | zero => exact hs
    | succ n ih =>
      rw [iter]
      apply ih
      rw [←symbolicStep]
      exact closed P (checkAll P) _ hs
  exact aux t _ (initialLive P x)

theorem graphHaltLabel (P : List F) (l : Label) (w : CM2Lower.Word) (h : live P l) :
    CM2Lower.sourceHalted (graph P) (encoded P (l,w)) ↔ l = .halt ∨ l = .fault := by
  rcases h with hm | rfl | rfl
  · have hlt : address P l < (labels P).length :=
      (List.getElem?_eq_some_iff.mp (fetchLabel P l hm)).choose
    obtain ⟨nh,nf⟩ := labelInstruction P l hm
    simp [CM2Lower.sourceHalted,encoded,graph,nh,nf, Nat.not_le.mpr hlt]
  · simp [CM2Lower.sourceHalted,encoded,graph,address]
  · simp [CM2Lower.sourceHalted,encoded,graph,address]

def machine (P : List F) := CM2Lower.lower (graph P)
def start (P : List F) (x : Nat) : CM2Lower.State :=
  CM2Lower.encode (encoded P (key (.ready 0 x 0)))

theorem reflectLiteral (P : List F) (fuel x : Nat)
    (h : CM2Lower.targetHalted (machine P)
      (CM2Lower.iter (CM2Lower.tgtStep (machine P)) fuel (start P x))) :
    ∃ m y, iter (FractionPriority.refStep P) m (.ready x) = .halt y ∧
      CM2Lower.iter (CM2Lower.tgtStep (machine P)) fuel (start P x) =
        ⟨(machine P).length, ⟨y,0⟩⟩ := by
  obtain ⟨k,hhalt,heq⟩ := CM2Lower.haltReflect (graph P) fuel
    (encoded P (key (.ready 0 x 0))) h
  have hk := finite P (checkAll P) k (.ready 0 x 0) (initialLive P x)
  rw [hk] at hhalt heq
  have hh := (graphHaltLabel P _ _ (liveRun P k x)).mp hhalt
  cases hs : iter (FractionPriority.step P) k (.ready 0 x 0) with
  | ready i a b => simp [hs,key] at hh
  | active i c => cases c <;> simp [hs,key] at hh
  | fault a b => exact (noFault P k x a b hs).elim
  | halt y b =>
    obtain ⟨m,hb,hm⟩ := FractionPriority.haltReflect P k x y b hs
    exact ⟨m,y,hm,by
      change CM2Lower.iter (CM2Lower.tgtStep (CM2Lower.lower (graph P))) fuel
        (CM2Lower.encode (encoded P (key (.ready 0 x 0)))) = _
      rw [heq,hs,hb]
      simp [CM2Lower.encode, CM2Lower.codeLength, machine, encoded, key, address, graph]⟩

theorem resultIff (P : List F) (x : Nat) (w : CM2Lower.Word) :
    (∃ n, let t := CM2Lower.iter (CM2Lower.tgtStep (machine P)) n (start P x)
          CM2Lower.targetHalted (machine P) t ∧ t.word = w) ↔
    (∃ m y, iter (FractionPriority.refStep P) m (.ready x) = .halt y ∧ w = ⟨y,0⟩) := by
  constructor
  · rintro ⟨n,hn,hw⟩
    obtain ⟨m,y,hm,he⟩ := reflectLiteral P n x hn
    rw [he] at hw
    exact ⟨m,y,hm,hw.symm⟩
  · rintro ⟨m,y,hm,rfl⟩
    obtain ⟨k,hk⟩ := (FractionPriority.haltIff P x y).mpr ⟨m,hm⟩
    obtain ⟨n,hn⟩ := targetFinite P (checkAll P) k (.ready 0 x 0) (initialLive P x)
    change CM2Lower.iter (CM2Lower.tgtStep (machine P)) n (start P x) = _ at hn
    rw [hk] at hn
    have he : CM2Lower.encode (encoded P (key (.halt y 0))) =
        ⟨(machine P).length, ⟨y,0⟩⟩ := by
      simp [CM2Lower.encode, CM2Lower.codeLength, machine, encoded, key, address, graph]
    rw [he] at hn
    exact ⟨n, by simp [hn,CM2Lower.targetHalted], by simp [hn]⟩

#print axioms noFault
#print axioms resultIff
end UMC.FractionLayout
