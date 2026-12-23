import Certificate

/-!
# Import concrete certificate data as a Lean term.

The parser is a producer of an ordinary data term, not a trusted proof
producer. Every theorem about that data is checked by the kernel. Rebuild
this file from scratch after changing a JSON file because the ordinary
Lake dependency graph may not otherwise detect external data changes.
-/
namespace PriorArt.Certificate
open Lean Elab Term

elab "certificate_file% " path:str : term => do
  let raw ← IO.FS.readFile path.getString
  let data ← match Json.parse raw >>= fromJson? (α := Document) with
    | .ok d => pure d
    | .error e => throwError "certificate JSON: {e}"
  pure (toExpr data)

end PriorArt.Certificate
