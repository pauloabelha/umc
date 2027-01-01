// The discharge of the 5423 M-09 sits three unit levels above the intake
// (steps 2-2, 2-7 and 2-10). This design hypothesis uses the original eight-pocket
// wheel with a larger ring and parallel end planes. No measured wheel fit.
import {wheelRise} from './drops.mjs';
import {ferry} from '../../../../../src/components/ferry.js';

export function cubeWheel({
  pitch = 0.06,
  ratio = 2.25,
  tilt = 0.18,
  friction = 0.18,
  trim = false,
  clearance,
} = {}) {
  if (
    ![pitch, ratio, tilt, friction].every(Number.isFinite) ||
    pitch < 0.04 ||
    pitch > 0.06 ||
    ratio < 2 ||
    ratio > 2.5 ||
    tilt < 0.1 ||
    tilt > 0.27 ||
    friction < 0.05 ||
    friction > 0.4
  )
    throw Error('Outside the wheel design range');
  return ferry({
    transportSource: 'research/vtech/lab/booklet/compact/wheel.mjs',
    clearance,
    geometry: {
      cubePitch: pitch,
      rise: wheelRise * pitch,
      reach: 5 * pitch,
      ringRadius: ratio * pitch,
      tilt: -tilt,
      friction,
      trim,
      intake: 1.5 * pitch,
    },
  });
}
