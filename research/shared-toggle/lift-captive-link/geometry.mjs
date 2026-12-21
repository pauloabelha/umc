export const rad = x => x * Math.PI / 180;
export const hinge = {x:0, y:.032, z:-.012};
export const axialOffset = .055;
export const crankRadius = .007;
export const linkLength = .018;
export const inputZ = hinge.z + .0064;
export const phase = rad(-40);
export const nominal = rad(80);
export const minOpen = rad(75);
export const dockStroke = .010;
export function crank(q) {
  const a = q + phase;
  return {x:axialOffset, y:hinge.y - crankRadius*Math.sin(a),
    z:hinge.z + crankRadius*Math.cos(a)};
}
export function input(q) {
  const p = crank(q);
  return {x:p.x, y:p.y + Math.sqrt(linkLength**2-(inputZ-p.z)**2), z:inputZ};
}
// |dy/dq| >= r cos(40°) - max(|dz| r sin(40°))/sqrt(L²-max(dz²)).
const maxDz = Math.max(Math.abs(inputZ-hinge.z-crankRadius),
  Math.abs(inputZ-hinge.z-crankRadius*Math.cos(phase)));
const minVerticalLink = Math.sqrt(linkLength**2-maxDz**2);
export const geometry = {
  totalTravel:input(0).y-input(nominal).y,
  holdMargin:input(minOpen).y-input(nominal).y,
  minimumTransmission:crankRadius*Math.cos(phase) -
    maxDz*crankRadius*Math.abs(Math.sin(phase))/minVerticalLink,
  minimumVerticalLink:minVerticalLink,
  xEnvelope:[axialOffset-.002,axialOffset+.002],
  crossingSideGap: axialOffset-.002-.023,
};
