import HeightMorphisms
namespace UMC.L0.HeightBudget.ThreeBit

def e3 (u v : Fin 17) (c : Int) : Edge (Fin 17) := ⟨u,v,c⟩

-- Source model node order: 0=b0, 1=b1, 2=b2, 3=s0, 4=s1, 5=s2, 6=s3, 7=dm0-m03, 8=dm0-t10, 9=dm1-m03, 10=dm1-t10, 11=im0-m03, 12=im0-t10, 13=im1-m03, 14=im1-t10, 15=im2-m03, 16=im2-t10
def graph : List (Edge (Fin 17)) :=
  [e3 0 1 4, e3 1 2 4, e3 3 4 4, e3 4 5 4, e3 5 6 4, e3 0 7 4, e3 1 7 4, e3 8 9 8, e3 2 9 4, e3 10 3 8, e3 3 11 4, e3 4 11 4, e3 5 13 4, e3 6 13 4, e3 12 15 8, e3 14 15 8, e3 16 0 6, e3 7 8 0, e3 9 10 0, e3 11 12 0, e3 13 14 0, e3 15 16 0]
def critical : List (Edge (Fin 17)) :=
  [e3 0 1 4, e3 1 7 4, e3 7 8 0, e3 8 9 8, e3 9 10 0, e3 10 3 8, e3 3 4 4, e3 4 5 4, e3 5 6 4, e3 6 13 4, e3 13 14 0, e3 14 15 8, e3 15 16 0, e3 16 0 6]
def outside : List (Edge (Fin 17)) :=
  [e3 1 2 4, e3 0 7 4, e3 2 9 4, e3 3 11 4, e3 4 11 4, e3 5 13 4, e3 12 15 8, e3 11 12 0]

def compact : Fin 17 → Int := fun i => match i.val with
  | 0 => 0
  | 1 => 0
  | 2 => 4
  | 3 => 0
  | 4 => 0
  | 5 => 0
  | 6 => 0
  | 7 => 4
  | 8 => 4
  | 9 => 8
  | 10 => 8
  | 11 => 4
  | 12 => 4
  | 13 => 4
  | 14 => 4
  | 15 => 12
  | 16 => 12
  | _ => 0

def gain (a : Edge (Fin 17)) : Int := tightGain compact a

theorem compact_bounds : ∀ v : Fin 17, 0 ≤ compact v ∧ compact v ≤ 12 := by decide

theorem compact_nonnegative : ∀ a ∈ graph, 0 ≤ gain a := by
  intro a ha
  simp only [graph, List.mem_cons, List.not_mem_nil, or_false] at ha
  rcases ha with h0|h1|h2|h3|h4|h5|h6|h7|h8|h9|h10|h11|h12|h13|h14|h15|h16|h17|h18|h19|h20|h21 <;> subst a <;> decide

theorem compact_tight (a : Edge (Fin 17)) : slack compact gain a = 0 := by
  exact tightGain_slack compact a

theorem compact_budget : total gain graph = 54 := by decide

theorem critical_walk : Walk (0 : Fin 17) 0 critical := by
  exact .cons (e3 0 1 4) (.cons (e3 1 7 4) (.cons (e3 7 8 0) (.cons (e3 8 9 8) (.cons (e3 9 10 0) (.cons (e3 10 3 8) (.cons (e3 3 4 4) (.cons (e3 4 5 4) (.cons (e3 5 6 4) (.cons (e3 6 13 4) (.cons (e3 13 14 0) (.cons (e3 14 15 8) (.cons (e3 15 16 0) (.cons (e3 16 0 6) (.nil 0))))))))))))))

theorem total_split (g : Edge (Fin 17) → Int) :
    total g graph = total g critical + total g outside := by
  simp [total, graph, critical, outside]
  omega

theorem critical_lower (d : Fin 17 → Int) (g : Edge (Fin 17) → Int)
    (h : ∀ a ∈ graph, Meets d g a) : 54 ≤ total g critical := by
  have sub : ∀ a ∈ critical, a ∈ graph := by
    intro a ha
    simp only [critical, List.mem_cons, List.not_mem_nil, or_false] at ha
    rcases ha with h0|h1|h2|h3|h4|h5|h6|h7|h8|h9|h10|h11|h12|h13 <;> subst a <;> simp [graph]
  have hb := cycle_budget d g critical_walk (fun a ha => h a (sub a ha))
  have hc : total Edge.cost critical = 54 := by decide
  omega

theorem outside_nonnegative (g : Edge (Fin 17) → Int)
    (hn : ∀ a ∈ graph, 0 ≤ g a) : 0 ≤ total g outside := by
  have h1 := hn (e3 1 2 4) (by simp [graph])
  have h5 := hn (e3 0 7 4) (by simp [graph])
  have h8 := hn (e3 2 9 4) (by simp [graph])
  have h10 := hn (e3 3 11 4) (by simp [graph])
  have h11 := hn (e3 4 11 4) (by simp [graph])
  have h12 := hn (e3 5 13 4) (by simp [graph])
  have h14 := hn (e3 12 15 8) (by simp [graph])
  have h19 := hn (e3 11 12 0) (by simp [graph])
  simp [total, outside]
  omega

theorem installed_minimal (d : Fin 17 → Int) (g : Edge (Fin 17) → Int)
    (h : ∀ a ∈ graph, Meets d g a)
    (hn : ∀ a ∈ graph, 0 ≤ g a) : 54 ≤ total g graph := by
  have h1 := critical_lower d g h
  have h2 := outside_nonnegative g hn
  have h3 := total_split g
  omega

theorem minimum_budget_span (d : Fin 17 → Int) (g : Edge (Fin 17) → Int)
    (h : ∀ a ∈ graph, Meets d g a) (hn : ∀ a ∈ graph, 0 ≤ g a)
    (budget : total g graph ≤ 54) :
    12 ≤ d 15 - d 3 := by
  have h1 := critical_lower d g h
  have h2 := total_split g
  have n1 := hn (e3 1 2 4) (by simp [graph])
  have n5 := hn (e3 0 7 4) (by simp [graph])
  have n8 := hn (e3 2 9 4) (by simp [graph])
  have n10 := hn (e3 3 11 4) (by simp [graph])
  have n11 := hn (e3 4 11 4) (by simp [graph])
  have n12 := hn (e3 5 13 4) (by simp [graph])
  have n14 := hn (e3 12 15 8) (by simp [graph])
  have n19 := hn (e3 11 12 0) (by simp [graph])
  have h3 : total g outside = g (e3 1 2 4) + g (e3 0 7 4) + g (e3 2 9 4) + g (e3 3 11 4) + g (e3 4 11 4) + g (e3 5 13 4) + g (e3 12 15 8) + g (e3 11 12 0) := by
    simp [total, outside]
    omega
  rw [h3] at h2
  have c10 := h (e3 3 11 4) (by simp [graph])
  change d 3 + 4 ≤ d 11 + g (e3 3 11 4) at c10
  have c19 := h (e3 11 12 0) (by simp [graph])
  change d 11 + 0 ≤ d 12 + g (e3 11 12 0) at c19
  have c14 := h (e3 12 15 8) (by simp [graph])
  change d 12 + 8 ≤ d 15 + g (e3 12 15 8) at c14
  omega

#print axioms compact_bounds
#print axioms compact_nonnegative
#print axioms compact_tight
#print axioms compact_budget
#print axioms installed_minimal
#print axioms minimum_budget_span
end UMC.L0.HeightBudget.ThreeBit
