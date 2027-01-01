/**
 * Geometry-independent, partial transport contracts.
 * Head h = kinetic energy/(mass*g), in metres. A component supplies a
 * contract for an observed/admitted transition (inlet, state, marble, outlet).
 * An arbitrary mechanical model need not admit the additive specialization.
 */
export function transport(apply) {
 if(typeof apply!=='function') throw TypeError('Expected a transfer function');
 return Object.freeze({apply});
}
const validHead=h=>Number.isFinite(h)&&h>=0;
/** Closed-form deterministic map h -> h + gain on [min,max].
 * An empty interval represents an impossible route, not universal success.
 */
export function additive({gain=0,min=0,max=Infinity}={}) {
 if(!Number.isFinite(gain)||!Number.isFinite(min)||!(Number.isFinite(max)||max===Infinity))
  throw Error('Invalid transport bounds');
 const lower=Math.max(min,0,-gain);
 const upper=max;
 return Object.freeze({
  kind:'additive',gain,min:lower,max:upper,
  apply(h){return validHead(h)&&h>=lower&&h<=upper?h+gain:null}
 });
}
export function then(a,b) {
 if(a.kind==='additive'&&b.kind==='additive')
  return additive({gain:a.gain+b.gain,min:Math.max(a.min,b.min-a.gain),max:Math.min(a.max,b.max-a.gain)});
 return transport(h=>{const x=a.apply(h);return x===null?null:b.apply(x)});
}
export const serial=contracts=>contracts.reduce(then,additive());
/** Straight monotone ideal track. Positive slope descends.
 * lossCoefficient is a calibrated effective dissipation coefficient,
 * not necessarily sliding Coulomb friction (rolling static friction
 * alone does not imply energy loss). No impact/curvature assumption.
 */
export function track({length,angle,lossCoefficient=0,minExit=0,maxExit=Infinity}) {
 if(!Number.isFinite(length)||length<0||!Number.isFinite(angle)||Math.abs(angle)>Math.PI/2||
    !Number.isFinite(lossCoefficient)||lossCoefficient<0)
  throw Error('Invalid track parameters');
 const gain=length*(Math.sin(angle)-lossCoefficient*Math.cos(angle));
 return additive({gain,min:minExit-gain,max:maxExit-gain});
}
/** Component adapter: the mechanical contract provider owns each local
 * state/port/type distinction. The graph optimizer only consumes contracts.
 * The trace must be an actual semantic path, not a guessed branch.
 */
export function composeTrace(trace,resolveContract) {
 return serial(trace.map(transition=>{
  const contract=resolveContract(transition);
  if(!contract||typeof contract.apply!=='function') throw Error('Missing transport contract');
  return contract;
 }));
}

/** Exact range propagation for an additive contract. The smallest margin
 * to either admission boundary is the robust margin for the whole range.
 * Positive margin is useful only if the underlying contract is sound.
 */
export function headEnvelope(contract,{lo,hi}){
 if(contract.kind!=='additive'||!validHead(lo)||!validHead(hi)||hi<lo)
  throw Error('Expected a bounded nonnegative input interval and additive contract');
 const below=lo-contract.min,above=contract.max-hi;
 return {admissible:below>=0&&above>=0,margin:Math.min(below,above),
  output:{lo:lo+contract.gain,hi:hi+contract.gain}};
}
