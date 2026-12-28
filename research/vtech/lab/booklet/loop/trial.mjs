import {createLoop} from './index.mjs';
export async function trial(p, n = 2) {
  const run = await createLoop(p);
  let state = run.snapshot();
  try {
    while (state.status === 'running' && state.laps < n && state.current.time < (p.counter ? 48 : 30) * n + 1)
      state = run.step(p.mode === 'semantic' ? 1 : 16);
    const {component, time, position} = state.current;
    return {
      p,
      n,
      pass: state.laps === n && state.status === 'running',
      laps: state.laps,
      reason: state.reason,
      component,
      time,
      position,
      events: run.events,
    };
  } finally {
    run.dispose();
  }
}
