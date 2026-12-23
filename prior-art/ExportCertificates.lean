import CertificateExamples
open Lean PriorArt.Certificate.Examples

def main : IO Unit := do
  IO.FS.createDirAll "certificates"
  for (name,d) in [("umc",umc),("bickford",bickford),("pitt",pitt),("ani",ani),("cut",cut)] do
    IO.FS.writeFile ("certificates/" ++ name ++ ".json") ((toJson d).pretty ++ "\n")
