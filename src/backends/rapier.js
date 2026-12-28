import R from '@dimforge/rapier3d-compat';

// A lesson may be superseded while its async world is being built. A
// second concurrent WASM initialization can invalidate the first world's
// live handles. Share initialization only. Worlds and clocks stay private.
let loading;
export function initRapier() {
  return (loading ??= R.init());
}
