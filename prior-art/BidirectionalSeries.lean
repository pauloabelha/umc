import RippleMeter

namespace PriorArt.BidirectionalSeries
open Common Certificate RippleSeries RippleMeter

/-- Rewire only the open boundary exits; internal identities unchanged. -/
def remap (c : Circuit) (out : Nat → Position) : Circuit :=
  attach ⟨[],c.exitCount⟩ c out

def liftRemap (c : Circuit) (out : Nat → Position) (q : Config) : Config :=
  liftLow ⟨[],c.exitCount⟩ out [] q

@[simp] theorem remap_size (c : Circuit) (out : Nat → Position) :
    (remap c out).sites.length = c.sites.length := by simp [remap, attach]

@[simp] theorem remap_state (c : Circuit) (out : Nat → Position) (q : Config) :
    (liftRemap c out q).state = q.state := rfl

theorem remap_meter (c : Circuit) (out : Nat → Position)
    (n : Nat) (q : Config) (r : Result) (h : meter c n q = some r) :
    meter (remap c out) n (liftRemap c out q) =
      some (liftResult (liftRemap c out) r) :=
  low_meter ⟨[],c.exitCount⟩ c out [] rfl n q r h

/-- Simultaneously connect the old prefix's outgoing right-going ports
    and the appended digit's outgoing left-going ports. Both maps are
    statically fixed. No run-time choice is added. -/
def attachBoth (hi lo : Circuit) (right left : Nat → Position) : Circuit :=
  attach (remap hi right) lo left

def liftBothHigh (hi : Circuit) (right : Nat → Position) (s : List Nat)
    (q : Config) : Config := liftHigh s (liftRemap hi right q)

theorem both_high_meter (hi lo : Circuit) (right left : Nat → Position)
    (s : List Nat) (n : Nat) (q : Config) (r : Result)
    (len : q.state.length = hi.sites.length)
    (h : meter hi n q = some r) :
    meter (attachBoth hi lo right left) n (liftBothHigh hi right s q) =
      some (liftResult (liftBothHigh hi right s) r) := by
  have l : (liftRemap hi right q).state.length = (remap hi right).sites.length := by simpa
  have h' := high_meter (remap hi right) lo left s n _ _ l (remap_meter hi right n q r h)
  exact h'

theorem both_low_meter (hi lo : Circuit) (right left : Nat → Position)
    (s : List Nat) (n : Nat) (q : Config) (r : Result)
    (len : s.length = hi.sites.length)
    (h : meter lo n q = some r) :
    meter (attachBoth hi lo right left) n (liftLow (remap hi right) left s q) =
      some (liftResult (liftLow (remap hi right) left s) r) := by
  exact low_meter (remap hi right) lo left s (by simpa) n q r h

#print axioms remap_meter
#print axioms both_high_meter
#print axioms both_low_meter
end PriorArt.BidirectionalSeries
