import Paths

/-!
# Copy a production using the five scanning modes

The as-yet unconsumed fragment lies to the left of the cut. The part on
the right is held in two forms: blanks become y's in both, while original
1's alternate between 1 on the outward trip and A on the return trip.
One such A must be encountered in order to change from q3 to q4.
-/

open FixedNeighbor.SignedReplay
namespace Seven
open Mode

/-- The data sweep is reversible apart from the new rightmost letter.
    Both forms of the sweep return in q3. -/
private theorem sweeps (l : W) {r : W} (hr : Data r) :
    Path l s5 r l s3 (r ++ [1]) ∧ Path l s6 r l s3 (r ++ [3]) := by
  induction r generalizing l with
  | nil => exact ⟨.s5_0 _, .s6_0 _⟩
  | cons x r ih =>
    have tail : Data r := fun a ha => hr a (List.mem_cons_of_mem _ ha)
    rcases hr x (List.mem_cons_self ..) with rfl | rfl
    · obtain ⟨p,q⟩ := ih (l ++ [1]) tail
      exact ⟨(Path.s5_1 l r).trans (p.trans (.s3_1 _ _)),
             (Path.s6_1 l r).trans (q.trans (.s3_1 _ _))⟩
    · obtain ⟨p,q⟩ := ih (l ++ [2]) tail
      exact ⟨(Path.s5_3 l r).trans (p.trans (.s3_2 _ _)),
             (Path.s6_3 l r).trans (q.trans (.s3_2 _ _))⟩

/-- Cross the data to append A, then restore the data on the way back. -/
theorem sweep (l : W) {r : W} (hr : Data r) : Path l s6 r l s3 (r ++ [3]) :=
  (sweeps l hr).2

/-- Original 1's are exposed, while blanks stay marked. -/
private def gray (x : Sym) : Sym := if x = 2 then 2 else 1

private theorem gray_step {x : Sym} (hx : x = 0 ∨ x = 2) (l r : W) :
    Path (l ++ [paint x]) s4 r l s4 (gray x :: r) ∧
    Path l s5 (gray x :: r) (l ++ [paint x]) s5 r ∧
    Path l s6 (gray x :: r) (l ++ [paint x]) s6 r ∧
    Path l s7 (gray x :: r) (l ++ [x]) s7 r := by
  rcases hx with rfl | rfl
  · exact ⟨.s4_1 _ _, .s5_1 _ _, .s6_1 _ _, .s7_1 _ _⟩
  · exact ⟨.s4_3 _ _, .s5_2 _ _, .s6_2 _ _, .s7_2 _ _⟩

/-- The first A encountered while moving left enters q4. All symbols
    further to the left are then restored up to the next raw digit. -/
private theorem restore_end (l r : W) {d : W} (hd : Binary d) :
    Path (l ++ d.map paint ++ [3]) s3 r l s4 (d.map gray ++ 2 :: r) := by
  induction d generalizing l with
  | nil => simpa using Path.s3_3 l r
  | cons x d ih =>
    have hx := hd x (List.mem_cons_self ..)
    have tail : Binary d := fun a ha => hd a (List.mem_cons_of_mem _ ha)
    have p := (ih (l ++ [paint x]) tail).trans (gray_step hx l _).1
    simpa only [List.map_cons, List.append_assoc, List.cons_append, List.nil_append] using p

private theorem snoc_induction {P : W → Prop} (nil : P [])
    (snoc : ∀ d a, P d → P (d ++ [a])) (d : W) : P d := by
  suffices h : ∀ u : W, P u.reverse from by simpa using h d.reverse
  intro u
  induction u with
  | nil => exact nil
  | cons a u ih => simpa using snoc u.reverse a ih

/-- A marked delimiter guarantees a turn, even with trailing blanks. -/
private theorem restore (l r : W) {d : W} (hd : Binary d) (h2 : 2 ∈ d) :
    Path (l ++ d.map paint) s3 r l s4 (d.map gray ++ r) := by
  induction d using snoc_induction generalizing r with
  | nil => simp at h2
  | snoc d a ih =>
    have tail : Binary d := fun x hx => hd x (List.mem_append_left _ hx)
    rcases hd a (List.mem_append_right _ (List.mem_cons_self ..)) with rfl | rfl
    · have remain : 2 ∈ d := by simpa using h2
      have p := (Path.s3_1 (l ++ d.map paint) r).trans (ih (1 :: r) tail remain)
      simpa only [List.map_append, List.map_cons, List.map_nil, List.append_assoc,
        List.cons_append, List.nil_append, show paint 0 = 1 from rfl,
        show gray 0 = 1 from rfl] using p
    · simpa only [List.map_append, List.map_cons, List.map_nil, List.append_assoc,
        List.cons_append, List.nil_append, show paint 2 = 3 from rfl,
        show gray 2 = 2 from rfl] using restore_end l r tail

/-- Across the already encoded suffix, both outbound modes turn each
    exposed 1 into A. After that, the data sweep appends its letter. -/
private theorem outbound (l : W) {d r : W} (hd : Binary d) (hr : Data r) :
    Path l s5 (d.map gray ++ r) (l ++ d.map paint) s3 (r ++ [1]) ∧
    Path l s6 (d.map gray ++ r) (l ++ d.map paint) s3 (r ++ [3]) := by
  induction d generalizing l with
  | nil => simpa using sweeps l hr
  | cons x d ih =>
    have hx := hd x (List.mem_cons_self ..)
    have tail : Binary d := fun a ha => hd a (List.mem_cons_of_mem _ ha)
    obtain ⟨p,q⟩ := ih (l ++ [paint x]) tail
    obtain ⟨_,f,g,_⟩ := gray_step hx l (d.map gray ++ r)
    simpa only [List.map_cons, List.append_assoc, List.cons_append, List.nil_append] using
      And.intro (f.trans p) (g.trans q)

/-- In q7 every marked blank is cleared while each original 1 survives. -/
private theorem cleanup (l r : W) {d : W} {x : Sym} (hx : x = 0 ∨ x = 2)
    (hd : Binary d) :
    Path l s7 (gray x :: (d.map gray ++ r)) (l ++ [x] ++ d) s7 r := by
  induction d generalizing x l with
  | nil => simpa using (gray_step hx l r).2.2.2
  | cons a d ih =>
    have ha := hd a (List.mem_cons_self ..)
    have tail : Binary d := fun b hb => hd b (List.mem_cons_of_mem _ hb)
    have p := (gray_step hx l (gray a :: (d.map gray ++ r))).2.2.2
    simpa only [List.map_cons, List.append_assoc, List.cons_append, List.nil_append] using
      p.trans (ih (l ++ [x]) ha tail)

/-- At q4 the remaining source is a reversed binary fragment. Its first
    output symbol is read at the right end. Consuming one symbol extends
    the marked suffix d on the left and the copied data r on the right. -/
private theorem materialize (l : W) {u d r : W} (hu : Data u)
    (hd : Binary d) (h2 : 2 ∈ d) (hr : Data r) :
    Path (l ++ [2,2] ++ frag u) s4 (d.map gray ++ r)
      (l ++ [2,2] ++ frag u ++ d) s7 (r ++ u) := by
  induction u generalizing d r with
  | nil =>
    have stop := Path.s4_2 (l ++ [2]) (d.map gray ++ r)
    have turn := Path.turn_2 l (2 :: (d.map gray ++ r))
    have finish := cleanup (l ++ [2]) r (x := 2) (.inr rfl) hd
    simpa only [frag, List.append_nil, List.append_assoc, List.cons_append, List.nil_append] using
      stop.trans (turn.trans finish)
  | cons a u ih =>
    have tail : Data u := fun x hx => hu x (List.mem_cons_of_mem _ hx)
    let left := l ++ [2,2] ++ frag u
    have hd0 : Binary (0 :: d) := by
      intro x hx
      rcases List.mem_cons.mp hx with rfl | hm
      · exact .inl rfl
      · exact hd _ hm
    rcases hu a (List.mem_cons_self ..) with rfl | rfl
    · have hr1 : Data (r ++ [1]) := by
        intro x hx
        rcases List.mem_append.mp hx with h | h
        · exact hr x h
        · exact .inl (List.mem_singleton.mp h)
      have start := Path.s4_0 left (d.map gray ++ r)
      have p := (outbound (left ++ [1]) hd hr).1
      have h20 := List.mem_cons_of_mem (0 : Sym) h2
      have back := restore left (r ++ [1]) hd0 h20
      have rest := ih tail hd0 h20 hr1
      have reaches : Path (left ++ [1] ++ d.map paint) s3 (r ++ [1])
          left s4 ((0 :: d).map gray ++ (r ++ [1])) := by
        simpa only [List.map_cons, List.append_assoc, List.cons_append, List.nil_append,
          show paint 0 = 1 from rfl] using back
      have path := start.trans (p.trans (reaches.trans rest))
      simpa only [left, frag, show (1 : Sym) ≠ 3 from by decide, if_false, List.append_assoc,
        List.cons_append, List.nil_append] using path
    · have hr3 : Data (r ++ [3]) := by
        intro x hx
        rcases List.mem_append.mp hx with h | h
        · exact hr x h
        · exact .inr (List.mem_singleton.mp h)
      have hd2 : Binary (2 :: d) := by
        intro x hx
        rcases List.mem_cons.mp hx with rfl | hm
        · exact .inr rfl
        · exact hd _ hm
      have hd02 : Binary (0 :: 2 :: d) := by
        intro x hx
        rcases List.mem_cons.mp hx with rfl | hm
        · exact .inl rfl
        · exact hd2 _ hm
      have start := Path.s4_2 (left ++ [0]) (d.map gray ++ r)
      have go := Path.turn_0 left (2 :: (d.map gray ++ r))
      have p := (outbound (left ++ [1]) hd2 hr).2
      have h202 : (2 : Sym) ∈ 0 :: 2 :: d := List.mem_cons_of_mem _ (List.mem_cons_self ..)
      have back := restore left (r ++ [3]) hd02 h202
      have rest := ih tail hd02 h202 hr3
      have reaches : Path (left ++ [1] ++ (2 :: d).map paint) s3 (r ++ [3])
          left s4 ((0 :: 2 :: d).map gray ++ (r ++ [3])) := by
        simpa only [List.map_cons, List.append_assoc, List.cons_append, List.nil_append,
          show paint 0 = 1 from rfl] using back
      have path := start.trans (go.trans (p.trans (reaches.trans rest)))
      simpa only [left, frag, if_true, List.append_assoc,
        List.cons_append, List.nil_append] using path

/-- A complete copy pass. Starting behind the incoming separator, q6
    first appends A. The reversed fragment then appends u in forward order.
    The final q7 checkpoint has the original binary suffix and blank gap. -/
theorem copy (l : W) {rest u r : W} (bin : Binary rest) (hu : Data u)
    (hr : Data r) (g : Nat) :
    Path (l ++ [2,2] ++ frag u ++ ([2,2] ++ rest).map paint ++ ys g) s6 r
      (l ++ [2,2] ++ frag u ++ [2,2] ++ rest ++ zs g) s7 (r ++ 3 :: u) := by
  let d : W := [2,2] ++ rest ++ zs g
  have hd : Binary d := by
    intro x hx
    rcases List.mem_append.mp hx with hx | hx
    · rcases List.mem_append.mp hx with h | h
      · exact .inr (by simpa using h)
      · exact bin x h
    · exact .inl (List.eq_of_mem_replicate hx)
  have h2 : (2 : Sym) ∈ d := List.mem_append_left _ (List.mem_append_left _ (List.mem_cons_self ..))
  have hr3 : Data (r ++ [3]) := by
    intro x hx
    rcases List.mem_append.mp hx with h | h
    · exact hr x h
    · exact .inr (List.mem_singleton.mp h)
  let left := l ++ [2,2] ++ frag u
  have out := sweep (left ++ d.map paint) hr
  have back := restore left (r ++ [3]) hd h2
  have finish := materialize l hu hd h2 hr3
  have path := out.trans (back.trans finish)
  simpa only [left, d, List.map_cons, List.map_append, List.map_replicate, show paint 0 = 1 from rfl,
    ys, zs, List.append_assoc, List.cons_append, List.nil_append] using path

#print axioms sweep
#print axioms copy
end Seven
