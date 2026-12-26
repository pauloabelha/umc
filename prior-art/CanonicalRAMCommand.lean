import CommandStatic
import Marbly8CanonicalCommand

namespace MarbleCore.CanonicalRAMCommand
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody CallerBody WordReady
open MarbleCore.Marbly8Canonical CommandBody
open SerialRAMGenerator

/-- A complete RAM command after its actual caller marker is entered;
the final position is the real caller continuation, even if FAULT.
The complete canonical retained state is the claimed command effect. -/
theorem load_command {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true) (wl : BWriteCall.linkCheck d groups=true)
    (ll : LoadBitBody.linkCheck d l q groups=true) (sep : separateCheck l groups=true)
    (cmd : CommandStatic.check d l q groups=true) (pc : RAMQuiet.pcAreaCheck d=true)
    (hc : commandMarkerCheck l groups=true)
    (rd : ramCellsCheck l=true) (digits : digitsCheck l=true) (markers : markerChecks l groups=true)
    (own : aluOwnCheck l=true) (base : 2912≤l.ramBase)
    (rom : Array Word) (s : State) (ha : s.addr<16)
    (j : Nat) (hj : j<(CommandStatic.group groups 0).callers.size) :
    let m:=CommandStatic.group groups 0
    let g : Config := ⟨CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j),(canonical l rom s).toList⟩
    ∃ half, QuietSegment.Segment d g (half+half)
      ⟨⟨oneOut m (j+2),(canonical l rom {s with b:=s.mem[s.addr]!}).toList⟩,half,half⟩ := by
  let m:=CommandStatic.group groups 0
  let g : Config := ⟨CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j),(canonical l rom s).toList⟩
  let bits:=ramBits rom s
  let u : Operand:=fun i => bit s.a i==1
  let b : Operand:=fun i => bit s.b i==1
  obtain ⟨check,safe,en,ret,ramSep⟩ := CommandStatic.sound cmd 0 (by decide)
  change l.ramBase+7808≤oneBase m at ramSep
  have sepW : ∀ i, i<8 → ∀ v : Bool, let w:=BWriteCall.group groups i v
      disj (oneBase m) (4*m.callers.size) (oneBase w) (4*w.callers.size) :=
    fun i hi v => (CommandStatic.separate_sound cmd 0 i (by decide) hi v 0 (by decide)).1
  let Q : Config → Config → Prop := fun x y =>
    Digits u (LoadWordBody.source bits s.addr) y ∧ WriteMarkers groups y ∧
      (∀ k, LoadWordBody.outside groups k → y.state[k]?=x.state[k]?)
  have body : ∀ x, x.pos=oneOut m 1 → armed m j x → frame m g x →
      ∃ half y, meter (decode d) (half+half) x=some ⟨y,half,half⟩ ∧
        y.pos=actualPos l q (.exit 0) ∧ armed m j y ∧ Q x y ∧
          RegionEmbedding.Visits (decode d) x (half+half) SafeSite := by
    intro x xp xa xf
    have readyX := frame_ram_ready ramSep xf (canonical_ramReady rd rom s g.pos)
    have digitX := frame_digits base ramSep xf (canonical_digits digits rom s g.pos)
    have markerX := frame_write_markers sepW xf (canonical_writeMarkers markers rom s g.pos)
    have startX : x.pos=actualPos l q (loadEntry shape) := xp.trans en
    obtain ⟨half,y,met,pos,dig,mk,_,fr,vis⟩ :=
      LoadWordBody.load_word all wl ll sep ha (canonical_addressReady rom s) u b x startX readyX digitX markerX
    have outer : (y.state.drop (oneBase m)).take (4*m.callers.size)=
        (x.state.drop (oneBase m)).take (4*m.callers.size) := by
      apply List.ext_getElem?
      intro k
      by_cases h : k<4*m.callers.size
      · have outside : LoadWordBody.outside groups (oneBase m+k) := by
          constructor
          · intro i hi
            right
            have db := show BWriteCall.digitBase i+364≤2912 by unfold BWriteCall.digitBase; omega
            omega
          · intro i hi v
            have dis := sepW i hi v
            unfold disj at dis
            omega
        simpa [h,List.getElem?_drop] using fr (oneBase m+k) outside
      · simp [List.getElem?_take,h]
    exact ⟨half,y,met,pos,outer.trans xa,⟨dig,mk,fr⟩,vis⟩
  have idle0 := canonical_command_idle hc 0 (by decide) rom s g.pos
  obtain ⟨half,x,y,z,met,pos,idleZ,post,armFrame,retFrame,idleEq,vis⟩ :=
    wrap_body check safe j hj g Q rfl idle0 (actualPos l q (.exit 0)) body ret
  obtain ⟨dig,mk,fr⟩:=post
  have digitZ := frame_digits base ramSep retFrame dig
  have markerZ := frame_write_markers sepW retFrame mk
  have frameZ := restored_frame armFrame fr retFrame idleEq
  have canonicalZ := canonical_load_post digits markers own rom s s.addr ha z digitZ markerZ frameZ
  have cfg : z=⟨oneOut m (j+2),(canonical l rom {s with b:=s.mem[s.addr]!}).toList⟩ := by
    rcases z with ⟨zp,zs⟩
    simp only at pos canonicalZ
    rw [pos,canonicalZ]
  exact ⟨half,cfg ▸ RAMQuiet.segment_of_visits pc met vis⟩

#print axioms load_command
end MarbleCore.CanonicalRAMCommand

namespace MarbleCore.CanonicalRAMCommand
open PriorArt Certificate FullImportCheck RippleMeter
open MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection RAMRegions RAMDecoderBody CallerBody WordReady
open MarbleCore.Marbly8Canonical CommandBody SerialRAMGenerator

theorem set_start (level : Nat) (v : Bool) :
    CommandStatic.start (2+2*level+v.toNat)=setAddressBitEntry shape level v.toNat := by
  have vb : v.toNat<2 := by cases v <;> decide
  have eq : 2+2*level+v.toNat-2=2*level+v.toNat := by omega
  have div : (2*level+v.toNat)/2=level := by omega
  have mod : (2*level+v.toNat)%2=v.toNat := by omega
  simp [CommandStatic.start,show 2+2*level+v.toNat≠1 by omega,eq,div,mod]

/-- Actual complete outer SET command including physical caller marker.
The command writes one logical address digit by updating all replicas,
then restores the marker and resumes the real caller. -/
theorem set_command {d : Compact} {l : Layout} {q : Projection} {groups : Array Group}
    (all : allRegions d l q groups=true)
    (cmd : CommandStatic.check d l q groups=true) (pc : RAMQuiet.pcAreaCheck d=true)
    (hc : commandMarkerCheck l groups=true)
    (rd : ramCellsCheck l=true) (own : addressOwnCheck l=true) (len : l.addressBitSites.size=360)
    (rom : Array Word) (s : State) (level : Nat) (hl : level<4) (v : Bool)
    (j : Nat) (hj : j<(CommandStatic.group groups (2+2*level+v.toNat)).callers.size) :
    let m:=CommandStatic.group groups (2+2*level+v.toNat)
    let g : Config := ⟨CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j),(canonical l rom s).toList⟩
    ∃ half, QuietSegment.Segment d g (half+half)
      ⟨⟨oneOut m (j+2),(canonical l rom {s with addr:=setAddress shape s.addr level v}).toList⟩,half,half⟩ := by
  let o:=2+2*level+v.toNat
  let m:=CommandStatic.group groups o
  let g : Config := ⟨CheckedRegion.shifted (oneBase m) (oneOut m) (CallMarker.callerEntry j),(canonical l rom s).toList⟩
  let next:= {s with addr:=setAddress shape s.addr level v}
  have vb : v.toNat<2 := by cases v <;> decide
  have ho : o<10 := by unfold o; omega
  obtain ⟨check,safe,en,ret,ramSep⟩ := CommandStatic.sound cmd o ho
  have en' : oneOut m 1=actualPos l q (setAddressBitEntry shape level v.toNat) := en.trans (congrArg (actualPos l q) (set_start level v))
  let P := canonicalExcept m l rom s
  let Q := canonicalExcept m l rom next
  have body : ∀ x, x.pos=oneOut m 1 → armed m j x → P x →
      ∃ half y, meter (decode d) (half+half) x=some ⟨y,half,half⟩ ∧
        y.pos=actualPos l q (.exit o) ∧ armed m j y ∧ Q y ∧ RegionEmbedding.Visits (decode d) x (half+half) SafeSite := by
    intro x xp xa pre
    have readyX := frame_ram_ready ramSep pre (canonical_ramReady rd rom s g.pos)
    obtain ⟨y,met,pos,rdy,addr,fr,vis⟩ := AddressBody.set_address_cpu all v hl
      (canonical_addressReady rom s) readyX (xp.trans en')
    have outer : armed m j y := armed_after_RAM cmd o j ho x y xa (fun k hk => fr k (by omega))
    exact ⟨_,y,met,pos,outer,canonical_address_except rd own len rom s next.addr x y _ pre rdy addr fr,vis⟩
  have idle0 := canonical_command_idle hc o ho rom s g.pos
  have pre0 : P g := fun _ _ => rfl
  obtain ⟨half,y,met,pos,idleY,post,vis⟩ :=
    wrap_spec_visits check safe j hj g P Q rfl idle0 pre0 (actualPos l q (.exit o))
      (fun _ _ fr pre => canonicalExcept_frame fr pre)
      (fun _ _ fr pre => canonicalExcept_frame fr pre)
      body ret
  have canonicalY := canonicalExcept_close post idleY (canonical_command_idle hc o ho rom next y.pos)
  have cfg : y=⟨oneOut m (j+2),(canonical l rom next).toList⟩ := by
    rcases y with ⟨yp,ys⟩
    simp only at pos canonicalY
    rw [pos,canonicalY]
  exact ⟨half,cfg ▸ RAMQuiet.segment_of_visits pc met vis⟩

#print axioms set_command
end MarbleCore.CanonicalRAMCommand
