import {add, yawVector} from '../geometry/transforms.js';

// Nominal centred guide frame, +x forward and +z lateral. Each measured
// offset/spin pair has its own speed series. No extrapolation, no bridging
// failures, and no interpolation across phases of a motor.
export function sampledTransfer(rows, {driven = false, level = false} = {}) {
  const epsilon = 1e-6;
  const close = (a, b) => Math.abs(a - b) <= epsilon * Math.max(1, Math.abs(b));
  const matches = (a, b) => a.every((v, i) => close(v, b[i]));
  const series = new Map();
  for (const [speed, offset, rolling, time, position, velocity, spin] of rows) {
    const key = offset + '/' + rolling;
    if (!series.has(key)) series.set(key, {offset, rolling, trials: []});
    series.get(key).trials.push({speed, time, position, velocity, spin});
  }
  for (const {trials} of series.values()) trials.sort((a, b) => a.speed - b.speed);

  function predict(trials, speed) {
    const exact = trials.find(t => close(speed, t.speed));
    if (exact) return {...exact, source: 'sample'};
    if (driven) return;
    const i = trials.findIndex(t => t.speed > speed);
    if (i <= 0) return;
    const a = trials[i - 1], b = trials[i];
    if (![a.time, b.time].every(Number.isFinite)) return;
    const fraction = (speed - a.speed) / (b.speed - a.speed);
    const vector = k => a[k].map((v, j) => v + fraction * (b[k][j] - v));
    // For level paths interpolate transit time in reciprocal speed.
    const weight = level ? fraction * b.speed / speed : fraction;
    return {source: 'interpolation', time: a.time + weight * (b.time - a.time),
      position: vector('position'), velocity: vector('velocity'), spin: vector('spin')};
  }

  return ({fixture, inputs, outputs}, {position = [0, 0, 0], yaw = 0} = {}) => {
    const local = point => yawVector(point.map((v, i) => v - position[i]), -yaw);
    const start = add(fixture.point, [0, .011 + (fixture.clearance ?? .002), 0]);
    return {
      initialState: () => null,
      transition(state, {port, time, marble}) {
        if (port !== inputs[0] || (driven && (time !== 0 || state !== null))) return [];
        if ((marble.mass !== undefined && marble.mass !== .005) ||
            (marble.radius !== undefined && marble.radius !== .011)) return [];
        const [speed, y, z] = yawVector(marble.velocity, -yaw);
        if (!close(y, 0) || !close(z, 0)) return [];
        const point = local(marble.position), spin = yawVector(marble.spin, -yaw);
        for (const {offset, rolling, trials} of series.values()) {
          if (!matches(point, add(start, [0, 0, offset])) ||
              !matches(spin, [0, 0, rolling ? -speed / .011 : 0])) continue;
          const result = predict(trials, speed);
          if (!result) return [];
          if (typeof result.time === 'string') return [{status: 'failed', reason: result.time, source: result.source}];
          const readyAt = time + result.time;
          const out = {...marble, position: add(position, yawVector(result.position, yaw)),
            velocity: yawVector(result.velocity, yaw), spin: yawVector(result.spin, yaw)};
          return [{state: driven ? 'released' : null, readyAt,
            outputs: [{port: outputs[0], time: readyAt, marble: out, source: result.source}]}];
        }
        return [];
      },
    };
  };
}
