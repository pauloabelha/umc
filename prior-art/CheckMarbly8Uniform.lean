import Marbly8Uniform
open Lean PriorArt.FullImportCheck MarbleCore.Marbly8Checked MarbleCore.Marbly8RAMProjection
open MarbleCore.Marbly8Uniform MarbleCore.RAMControlPath

def readJson (path : String) (α : Type) [FromJson α] : IO α := do
  match Json.parse (← IO.FS.readFile path) >>= fromJson? (α:=α) with
  | .error e => throw (IO.userError e)
  | .ok d => return d

def requireCheck (name : String) (ok : Bool) : IO Unit := do
  unless ok do throw (IO.userError ("Rejected " ++ name))
  IO.println ("Accepted " ++ name)
  (← IO.getStdout).flush

/-- Seven named factors of uniform_factors. `all` checks the full
conjunction once; selecting a factor alone is NOT uniform acceptance.
A parallel driver may check all seven on the same SHA256-pinned bytes. -/
def main (args : List String) : IO UInt32 := do
  match args with
  | [p,q,r,part] =>
    let d ← readJson p Compact
    let l ← readJson q Layout
    let a ← readJson r UniformArtifact
    let ctl := a.fourteen.arithmeticControl.control
    let known := ["all","control","arith","decd","move","bits","ram-ready","ram-path"]
    unless known.contains part do throw (IO.userError "unknown factor")
    if part=="all" || part=="control" then requireCheck "control" (controlCheck d l ctl)
    if part=="all" || part=="arith" then requireCheck "arithmetic" (arithTableCheck d l a.fourteen.arithmeticControl)
    if part=="all" || part=="decd" then requireCheck "decrement" (decdTableCheck d l a.fourteen.arithmeticControl)
    if part=="all" || part=="move" then requireCheck "move and immediate" (moveCheck d l ctl a.fourteen.move)
    if part=="all" || part=="bits" then requireCheck "canonical Boolean bits" (planBitSafe l)
    if part=="all" || part=="ram-ready" then requireCheck "RAM static ready" (staticReadyCheck d l (normalize a.ram.projection) a.ram.groups)
    if part=="all" || part=="ram-path" then requireCheck "all 512 static RAM paths" (pathTableCheck d l a.ram.groups ctl a.ram.paths)
    if part=="all" then IO.println "Uniform artifact accepted: every factor on the same graph, layout and metadata"
    return 0
  | _ => IO.eprintln "usage: CheckMarbly8Uniform <graph> <layout> <artifact> <factor|all>"; return 2
