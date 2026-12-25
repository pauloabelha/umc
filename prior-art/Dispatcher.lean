import QuietSegment
import Marbly8Fetch

namespace MarbleCore.Dispatcher
open PriorArt Certificate Common HierarchicalReceipt RippleMeter FullImportCheck
open MarbleCore.Marbly8Checked MarbleCore.Marbly8Fetch MarbleCore.ROMPath MarbleCore.QuietSegment
open OneBarrelReceiptAdapter

/-- Both terminal conditions are observable and distinct. Capacity/fault
is an exit code 1; HALT is exit0. No fault is treated as success. -/
def cpuBoundary (d : Compact) (s : Config) : Bool :=
  checkpoint d s || decide (s.pos=.exit 1)

theorem prefix_no_fault {c : Circuit} {s f t : Config} {j n : Nat}
    (full : run (Certificate.advance c) n s=some f)
    (preRun : run (Certificate.advance c) j s=some t) (lt : j<n) :
    t.pos ≠ .exit 1 := by
  intro h
  obtain ⟨u,next⟩ := run_prefix full (by omega : j+1≤n)
  rw [run_append,preRun] at next
  rcases t with ⟨p,st⟩
  simp at h
  subst p
  simp [run,Certificate.advance] at next

/-- A genuine body proof composes with the generic validated ROM fetch.
All intermediate architecture checkpoints, including fault, excluded.
No receipt is accepted as a premise. This is the L4 -> L2 step theorem
schema: request has known physical body semantics and underlying meter. -/
theorem dispatch {d : Compact} {l : Layout} {q : FetchProof} (h : fetchCheck d l q=true)
    {state : List Nat} (len : state.length=(decode d).sites.length) (rd : readyPath state q.readers)
    {n : Nat} {r : Result}
    (body : Segment d ⟨rawPosition q.target,state⟩ n r)
    (endp : cpuBoundary d r.finish=true) :
    let start : Config := ⟨rawPosition (Int.ofNat d.entries[q.pc]!),state⟩
    FirstExit (Certificate.advance (decode d)) (fun z => cpuBoundary d z=true)
      start r.finish (32+n) ∧
    meter (decode d) (32+n) start=some ⟨r.finish,16+r.ss,16+r.ls⟩ := by
  have fetch := fetch_uniform h len rd
  have met := meter_append _ _ _ _ _ _ fetch.1 body.metered
  have full := MarbleCore.RegisterALUWord.meter_runs met
  refine ⟨⟨by omega,full,endp,?_⟩,met⟩
  intro j jp jl
  by_cases before : j<32
  · obtain ⟨t,pre,quiet⟩ := fetch.2 j jp before
    have nq := prefix_no_fault full pre jl
    exact ⟨t,pre,by simp [cpuBoundary,quiet,nq]⟩
  · obtain ⟨t,pre,quiet⟩ := body.internal (j-32) (by omega)
    have first := MarbleCore.RegisterALUWord.meter_runs fetch.1
    have complete : run (Certificate.advance (decode d)) j
        ⟨rawPosition (Int.ofNat d.entries[q.pc]!),state⟩=some t := by
      rw [show j=32+(j-32) by omega,run_append,first]
      exact pre
    have nq := prefix_no_fault full complete jl
    exact ⟨t,complete,by simp [cpuBoundary,quiet,nq]⟩

theorem decode_path_body {d : Compact} {target : Certificate.Position} {rs : List Reader}
    (h : pathCheck d target false rs=true) {s : List Nat}
    (len : s.length=(decode d).sites.length) (rd : readyPath s rs) :
    Segment d ⟨pathStart target rs,s⟩ (8*rs.length) ⟨⟨target,s⟩,4*rs.length,4*rs.length⟩ := by
  refine ⟨path_meter h len rd,?_⟩
  intro j lt
  obtain ⟨r,met,q⟩ := path_prefix h len rd j lt (Or.inr rfl)
  exact ⟨r.finish,MarbleCore.RegisterALUWord.meter_runs met,q⟩

/-- L2 -> L1 native lifting of any proved actual CPU instruction meter
without an accepted trace premise. Literal receipt is derived from
successful route theorem, and arbitrary matching native residues and
schedules refine it. Exact charge is 2 per S +12 per L; expression via
total visits +10 per L follows literal contact theorem. -/
theorem dispatch_native {d : Compact} (valid : check d=true) {s : Config} {n : Nat} {r : Result}
    (met : meter (decode d) n s=some r) {x : Native}
    (same : FullMatches (decode d) s x) (schedule : Nat → Schedule) :
    ∃ es y counts, es.length=n ∧ replay (decode d) es s=some r.finish ∧
      RegisterCell.senseCount es=r.ss ∧ RegisterCell.lineCount es=r.ls ∧
      Metered (decode d) es schedule x y counts ∧ FullMatches (decode d) r.finish y ∧
      MarbleRelay.OneBarrel.run MarbleRelay.OneBarrel.pair (wire (decode d)) schedule es.length x=some y ∧
      ((List.range (decode d).sites.length).map counts).sum +
        ((List.range (decode d).sites.length).map (fun i => debt (y.stages i 0))).sum =
      2*n+10*r.ls+((List.range (decode d).sites.length).map (fun i => debt (x.stages i 0))).sum := by
  obtain ⟨es,cap⟩ := MarbleCore.RegisterALUWord.capture_complete (MarbleCore.RegisterALUWord.meter_runs met)
  obtain ⟨rr,len⟩ := RegisterCell.capture_replays cap
  have mr := MarbleCore.RegisterALUWord.meter_replay rr
  rw [len] at mr
  have eq := Option.some.inj (met.symm.trans mr)
  cases r
  simp only [Result.mk.injEq,true_and] at eq
  have costEq := MarbleCore.RegisterALUWord.contacts_sum es
  rw [len,←eq.2] at costEq
  obtain ⟨b,flat⟩ := import_certificate valid
  have sh : Shared (decode d) := by rw [←flat]; exact flatten_shared b
  obtain ⟨y,counts,hist,m⟩ := replay_metered sh rr same.1 schedule
  have total := sum_balance hist (List.range (decode d).sites.length)
  rw [actual_budget rr,costEq] at total
  exact ⟨es,y,counts,len,rr,eq.1.symm,eq.2.symm,hist,⟨m,(replay_length rr).trans same.2⟩,metered_run hist,total⟩

#print axioms dispatch
#print axioms dispatch_native
end MarbleCore.Dispatcher
