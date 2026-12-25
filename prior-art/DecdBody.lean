import RippleMeter
import CPUCheckpointSegment
import RegisterALUWord

namespace MarbleCore.DecdBody
open PriorArt Certificate Common RippleSeries RippleMeter CPUCheckpointSegment

/-- Bit zero comes first. The borrow follows consecutive zero digits. -/
def decrement : List Bool → List Bool
  | [] => []
  | false :: xs => true :: decrement xs
  | true :: xs => false :: xs

def value : List Bool → Nat
  | [] => 0
  | b::xs => b.toNat + 2*value xs

theorem value_lt (xs : List Bool) : value xs < 2^xs.length := by
  induction xs with
  | nil => decide
  | cons b xs ih =>
    cases b <;> simp [value,Nat.pow_succ] at * <;> omega

theorem decrement_length (xs : List Bool) : (decrement xs).length=xs.length := by
  induction xs with
  | nil => rfl
  | cons b xs ih => cases b <;> simp [decrement,ih]

theorem decrement_value (xs : List Bool) :
    value (decrement xs) = (value xs + 2^xs.length - 1) % 2^xs.length := by
  induction xs with
  | nil => decide
  | cons b xs ih =>
    have h := value_lt xs
    have hp : 0<2^xs.length := Nat.two_pow_pos _
    cases b with
    | true =>
      simp [value,decrement,Nat.pow_succ]
      rw [show 1 + 2*value xs + 2^xs.length*2 - 1 = 2*value xs + 2^xs.length*2 by omega]
      rw [Nat.add_mod_right]
      exact (Nat.mod_eq_of_lt (by omega)).symm
    | false =>
      simp [value,decrement,Nat.pow_succ] at *
      rw [ih]
      by_cases z : value xs=0
      · rw [z]
        have hm : 2^xs.length-1 < 2^xs.length := by omega
        rw [show 0+2^xs.length-1=2^xs.length-1 by omega, Nat.mod_eq_of_lt hm]
        rw [show 2*0+2^xs.length*2-1=2^xs.length*2-1 by omega]
        rw [Nat.mod_eq_of_lt (by omega)]
        omega
      · have q : value xs+2^xs.length-1=(value xs-1)+2^xs.length := by omega
        rw [q,Nat.add_mod_right,Nat.mod_eq_of_lt (by omega : value xs-1<2^xs.length)]
        rw [show 2*value xs+2^xs.length*2-1=(2*value xs-1)+2^xs.length*2 by omega]
        rw [Nat.add_mod_right,Nat.mod_eq_of_lt (by omega : 2*value xs-1<2^xs.length*2)]
        omega

structure Digit where
  read : Position
  write : Bool → Position
  readHalf : Nat
  writeHalf : Bool → Nat

def entry (finish : Position) : List Digit → Position
  | [] => finish
  | d::_ => d.read

def cost : List Digit → List Bool → Nat
  | [],_ => 0
  | _,[] => 0
  | d::ds,b::bs => d.readHalf+d.writeHalf (!b) + (if b then 0 else cost ds bs)

structure Local (c : Circuit) (checkpoint : Config → Prop)
    (ready : List Bool → List Nat → Prop) (finish : Position)
    (preBits : List Bool) (d : Digit) (ds : List Digit) : Prop where
  read :
    ∀ b bs s, ready (preBits++b::bs) s →
      meter c (2*d.readHalf) ⟨d.read,s⟩ =
        some ⟨⟨d.write (!b),s⟩,d.readHalf,d.readHalf⟩ ∧
      Segment (Certificate.advance c) checkpoint ⟨d.read,s⟩ ⟨d.write (!b),s⟩ (2*d.readHalf)
  write :
    ∀ b bs s, ready (preBits++b::bs) s →
      ∃ t, ready (preBits++(!b)::bs) t ∧
        meter c (2*d.writeHalf (!b)) ⟨d.write (!b),s⟩ =
          some ⟨⟨(if b then finish else entry finish ds),t⟩,d.writeHalf (!b),d.writeHalf (!b)⟩ ∧
        Segment (Certificate.advance c) checkpoint ⟨d.write (!b),s⟩
          ⟨(if b then finish else entry finish ds),t⟩ (2*d.writeHalf (!b))
  writeInternal : ∀ b s, ¬ checkpoint ⟨d.write b,s⟩
  readInternal : ∀ s, ¬ checkpoint ⟨d.read,s⟩

inductive Body (c : Circuit) (checkpoint : Config → Prop)
    (ready : List Bool → List Nat → Prop) (finish : Position) :
    List Bool → List Digit → Prop
  | nil (preBits) : Body c checkpoint ready finish preBits []
  | cons {preBits d ds}
      (head : Local c checkpoint ready finish preBits d ds)
      (tail : Body c checkpoint ready finish (preBits++[true]) ds) :
      Body c checkpoint ready finish preBits (d::ds)

theorem ripple_meter {c : Circuit} {checkpoint : Config → Prop}
    {ready : List Bool → List Nat → Prop} {finish : Position}
    {preBits ds} (body : Body c checkpoint ready finish preBits ds)
    {bs s} (len : bs.length=ds.length) (rd : ready (preBits++bs) s) :
    ∃ t, ready (preBits++decrement bs) t ∧
      meter c (2*cost ds bs) ⟨entry finish ds,s⟩ =
        some ⟨⟨finish,t⟩,cost ds bs,cost ds bs⟩ ∧
      Segment (Certificate.advance c) checkpoint
        ⟨entry finish ds,s⟩ ⟨finish,t⟩ (2*cost ds bs) := by
  induction body generalizing bs s with
  | nil pre =>
    cases bs with
    | nil => exact ⟨s,rd,rfl,⟨rfl,by simp [cost]⟩⟩
    | cons b bs => simp at len
  | @cons pre d ds head tail ih =>
    cases bs with
    | nil => simp at len
    | cons b bs =>
      obtain ⟨readM,readS⟩ := head.read b bs s rd
      obtain ⟨t,rt,writeM,writeS⟩ := head.write b bs s rd
      have m := meter_append _ _ _ _ _ _ readM writeM
      have seg := CPUCheckpointSegment.append readS writeS (head.writeInternal (!b) s)
      cases b with
      | true =>
        refine ⟨t,rt,?_,?_⟩
        · simpa [entry,cost,Nat.mul_add] using m
        · simpa [entry,cost,Nat.mul_add] using seg
      | false =>
        have ll : bs.length=ds.length := by simpa using len
        have rt' : ready ((pre++[true])++bs) t := by simpa [List.append_assoc] using rt
        obtain ⟨u,ru,tailM,tailS⟩ := ih ll rt'
        have fullM := meter_append _ _ _ _ _ _ m tailM
        have ruf : ready (pre++decrement (false::bs)) u := by simpa [decrement,List.append_assoc] using ru
        cases ds with
        | nil =>
          cases bs with
          | nil =>
            refine ⟨t,by simpa [decrement] using rt,?_,?_⟩
            · simpa [entry,cost,Nat.mul_add] using m
            · simpa [entry,cost,Nat.mul_add] using seg
          | cons b bs => simp at ll
        | cons next rest =>
          cases tail with
          | cons nextHead nextTail =>
            have fullS := CPUCheckpointSegment.append seg tailS (nextHead.readInternal t)
            refine ⟨u,ruf,?_,?_⟩
            · simpa [entry,cost,Nat.mul_add,Nat.add_assoc] using fullM
            · simpa [entry,cost,Nat.mul_add,Nat.add_assoc] using fullS

#print axioms decrement_value
#print axioms ripple_meter
end MarbleCore.DecdBody
