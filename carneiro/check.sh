#!/usr/bin/env bash
# Independently build the Mathlib adapter. No Mathlib import enters the core UMC build.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PIN=f897ebcf72cd16f89ab4577d0c826cd14afaafc7
MATHLIB_DIR="${MATHLIB_DIR:-$ROOT/carneiro/.lake/mathlib}"
export MATHLIB_CACHE_DIR="${MATHLIB_CACHE_DIR:-$ROOT/carneiro/.lake/cache}"
mkdir -p "$(dirname "$MATHLIB_DIR")" "$MATHLIB_CACHE_DIR"
if [[ ! -d "$MATHLIB_DIR/.git" ]]; then
  git clone --depth 1 --branch v4.24.0 https://github.com/leanprover-community/mathlib4.git "$MATHLIB_DIR"
fi
MATHLIB_DIR="$(cd "$MATHLIB_DIR" && pwd)"
[[ "$(git -C "$MATHLIB_DIR" rev-parse HEAD)" == "$PIN" ]] || {
  echo "Unexpected Mathlib revision; expected $PIN" >&2
  exit 1
}
git -C "$MATHLIB_DIR" diff --quiet
git -C "$MATHLIB_DIR" diff --cached --quiet
lean --version | tee /dev/stderr | grep -q 'version 4.24.0'
echo "Mathlib pinned revision: $PIN"
# Obtain only needed Mathlib artifacts from its official cache, not all Mathlib.
if [[ "${CARNEIRO_SKIP_CACHE:-0}" != 1 ]]; then
  (cd "$MATHLIB_DIR" && lake exe cache get Mathlib/Computability/TMToPartrec.lean     Mathlib/Data/Fintype/EquivFin.lean Mathlib/Computability/PostTuringMachine.lean)
fi
# Select each existing self-contained UMC proof target; no root default build.
(cd "$ROOT/prior-art" && lake build OneBarrelDirect OneBarrelFixed)
MATHLIB_PATH="$(cd "$MATHLIB_DIR" && lake env printenv LEAN_PATH)"
build="$(mktemp -d)"
trap 'rm -rf "$build"' EXIT
mkdir -p "$build/Carneiro"
export LEAN_PATH="$build:$MATHLIB_PATH:$ROOT/prior-art/.lake/build/lib/lean"
cd "$ROOT/carneiro"
for module in BinaryTM0 Barrel FiniteSupport TM2 Partrec Fixed Witnesses; do
  echo "Checking Carneiro/$module.lean"
  sha256sum "Carneiro/$module.lean"
  lean -DwarningAsError=true -o "$build/Carneiro/$module.olean" "Carneiro/$module.lean"
done
lean -DwarningAsError=true Carneiro/Audit.lean
