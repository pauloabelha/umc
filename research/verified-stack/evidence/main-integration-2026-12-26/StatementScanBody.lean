import Lean

/-! Syntactic checks on elaborated theorem types, not a non-vacuity
decision procedure. Definitions may hide vacuity; witnesses and human
review are still required. Flagged statements are triage candidates.
No theorem proof is inspected or changed. -/
namespace UMC.StatementScan
open Lean Elab Command

private def isLiteral (e : Expr) (n : Name) : Bool :=
  e.consumeMData.isConstOf n

private def isOrTrue (e : Expr) : Bool :=
  let t := e.consumeMData
  t.getAppFn.isConstOf `Or &&
    t.getAppArgs.any (fun a => isLiteral a `True)

private def isReflexive (e : Expr) : Bool :=
  let t := e.consumeMData
  let a := t.getAppArgs
  t.getAppFn.isConstOf `Eq && a.size == 3 && a[1]! == a[2]!

private def peel (e : Expr) (flags : List String := []) : Expr × List String :=
  match e with
  | .mdata _ b => peel b flags
  | .forallE _ t b _ =>
    let flags := if isLiteral t `False then "literal_false_premise" :: flags else flags
    peel b flags
  | t => (t, flags)

private def classify (e : Expr) : List String :=
  let (t, p) := peel e
  let p := if isLiteral t `True then "literal_true_conclusion" :: p else p
  let p := if isOrTrue t then "literal_or_true_conclusion" :: p else p
  if isReflexive t then "syntactically_reflexive_equality" :: p else p

def scan (modules : List Name) : CommandElabM Unit := do
  let env ← getEnv
  let mut count := 0
  let mut flagged := 0
  for m in modules do
    unless (env.getModuleIdx? m).isSome do throwError "Missing module {m}"
  for (n, info) in env.constants do
    if let some idx := env.getModuleIdxFor? n then
      if modules.contains env.header.moduleNames[idx]! then
        match info with
        | .thmInfo t =>
          count := count+1
          let flags := classify t.type
          unless flags.isEmpty do
            flagged := flagged+1
            logInfo s!"STATEMENT TRIAGE: {env.header.moduleNames[idx]!} {n} {flags}"
        | _ => pure ()
  logInfo s!"STATEMENT SCAN: {modules.length} modules, {count} theorems, {flagged} flagged"
end UMC.StatementScan
