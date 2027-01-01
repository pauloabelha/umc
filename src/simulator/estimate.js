// This readout describes a single release, without advancing a live world.
// A model with branches or several emissions needs its own full result view.
export function releaseEstimate({boundary, circuit, marble, input}) {
  if (!boundary?.describe().capabilities.transfer || !input || !marble) return null;
  if (circuit.scale !== 1) return {status: 'inadmissible'};
  const model = boundary.timed();
  const arrival = {time: 0, port: input, marble: {material: 'B', spin: [0, 0, 0], ...marble}};
  const outcomes = model.run(model.initialState(), [arrival]);
  if (outcomes.length !== 1) return null;
  const [result] = outcomes;
  if (result.status === 'failed') return result.failure;
  if (result.status !== 'ready') return {status: result.status};
  if (result.outputs.length !== 1) return null;
  const [{time, port, marble: out, source}] = result.outputs;
  return {status: 'ready', time, port, speed: Math.hypot(...out.velocity), source};
}
