import {buildBoard} from './board.mjs';
import {trial} from './trial.mjs';

export async function cases() {
  const jobs = [];
  const add = (stage, opts) => jobs.push({stage, opts});
  const words = [0, 1, 2, 3];
  // Keep disqualified placements and failures, even when C found a terminal.
  const original = (stage, opts) => add(stage, {last: 0.105, ...opts});
  original('control', {word: 0});
  for (const throat of [0.016, 0.018, 0.02])
    for (const loop of [0.8, 0.83, 0.86]) original('grid', {word: 0, throat, loop});
  for (const throat of [0.015, 0.017]) original('neck', {word: 0, throat});
  const displaced = (word) => ({
    word,
    count: 2,
    delay: word % 2 ? -0.25 : 0.25,
    offset: word % 2 ? -0.025 : 0.025,
  });
  for (const word of words) {
    original('taper', {word, count: word + 2, throat: 0.016});
    original('displaced', {...displaced(word), throat: 0.016});
  }
  original('taper', {word: 3, count: 5, throat: 0.018});
  for (const bore of [0.013, 0.014, 0.015]) original('bore', {word: 2, count: 4, throat: {bore}});
  for (const rail of [0.024, 0.026, 0.028, 0.03]) {
    for (const word of rail === 0.028 ? words : rail === 0.03 ? [2] : [0, 2])
      original('rail', {word, count: word + 2, throat: {rail}});
  }
  for (const intake of [0.5, 0.55, 0.6]) original('tray', {word: 0, count: 2, barrel: {intake}});
  for (const last of [0.075, 0.09, 0.12, 0.15, 0.165]) add('bend', {word: 0, last, count: 2});
  for (const last of [0.125, 0.13, 0.14]) add('refine', {word: 0, last});
  for (const word of words) add('series', {word, count: word + 2});
  for (const word of words) add('validation', displaced(word));
  add('endurance', {word: 0, count: 4});
  for (const [offset, delay] of [
    [-0.025, 0],
    [0, -0.25],
    [0, -0.125],
    [0, 0.25],
  ])
    add('factor', {word: 1, count: 2, offset, delay});
  // Remove the actual colliders and drives, retaining the original sensors.
  // Each run starts at the public inlet, including the long repair paths.
  const board = await buildBoard(0);
  try {
    for (const route of board.links) {
      const word = route.to === 'join0.left' ? 1 : route.to === 'join0.right' ? 2 : 0;
      for (const part of route.exp.parts) {
        const cut = part.id;
        if (!route.exp.bodies.some((b) => b.owner === cut)) throw Error('No body for ' + cut);
        if (route.from) add('cut', {word, cut});
        else for (const from of [1, 2]) add('cut', {word: from, cut});
      }
    }
  } finally {
    board.dispose();
  }
  return jobs;
}
if (process.argv[1]?.endsWith('/connected/campaign.mjs')) {
  const [stage, filter] = process.argv.slice(2);
  for (const {stage: key, opts} of await cases()) {
    if ((stage && stage !== key) || (filter && filter !== opts.cut + opts.word)) continue;
    console.log(JSON.stringify({stage: key, ...(await trial(opts))}));
  }
}
