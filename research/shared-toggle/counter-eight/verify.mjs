// The verifier sees measurements only. Predict a word from the starting
// state and pass number, independently of the two observed rocker signs.
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {isDeepStrictEqual} from 'node:util';

const archive = new URL('../counter-first-return-taper/receipt.json.gz', import.meta.url);
const reference = JSON.parse(gunzipSync(readFileSync(archive)));
const tiers = ['crest1', 'inlet2', 'crest2', 'inlet3', 'crest3', 'inlet4', 'crest4'];
const turns = ['south', 'east', 'eastern-end', 'north'];
const lane = old => ['low', 'high-left', 'low', 'high-right'][old];

// Crossings inherited from the shorter experiment must occur at the same
// tick with the same offsets and velocities, including angular samples.
function samePrefix(row) {
  const {initial, hz, control, events, holds} = row;
  const saved = reference.find(x => x.initial === initial && x.hz === hz && x.control === control);
  const trace = [
    {...saved.crossings[lane(initial)], state:saved.laneState}, saved.terminal,
    saved.crest, saved.secondIn, saved.secondCrest, saved.thirdIn,
    saved.thirdCrest, saved.fourthIn, saved.fourthCrest, ...Object.values(saved.waypoints),
    saved.again, saved.laneAgain, saved.exitAgain,
  ].filter(Boolean);
  return saved.pass && saved.prefixPass && trace.every((record, i) =>
    Object.entries(record).every(([k,v]) => isDeepStrictEqual(events[i]?.[k], v))) &&
    (control === 'intact' ? holds[1]?.state === saved.nextHold :
      isDeepStrictEqual(row.last.position, saved.last));
}

// Independent margins for the three types of directed aperture. Offset is
// relative to the port datum. A strictly positive margin is required.
function margin({name,offset:[x,y,z]}) {
  if (name === 'reader') return Math.min(.015 - Math.abs(x), y - .004, .025 - y);
  if (turns.includes(name)) {
    const lateral = name.startsWith('east') ? z : x;
    return Math.min(.030 - Math.abs(lateral), y - .004, .035 - y);
  }
  return Math.min(.018 - Math.abs(z), y - .004, .035 - y);
}

export function verify(row) {
  const {initial,hz,control,events,changes,holds,reason,last} = row;
  const errors = [], nearEdges = [];
  const check = (condition, message) => { if (!condition) errors.push(message); };
  const cut = control === 'return-cut';
  const prefix = samePrefix(row);
  check(prefix, 'Taper prefix differs');
  check(last.id === 'counter-ball', 'Wrong marble');
  check(changes.every(([tick,state], i) =>
    tick > (changes[i-1]?.[0] ?? 0) && tick <= Math.round(last.time*hz) &&
    state !== (changes[i-1]?.[1] ?? initial) && Number.isInteger(state) && state >= 0 && state <= 3),
    'Invalid rocker history');
  for (const {tick,state} of [...events,...holds]) {
    const retained = changes.findLast(([t]) => t <= tick)?.[1] ?? initial;
    check(retained === state, `Rocker history differs at ${tick}`);
  }
  let index = 0;
  function take(name, word) {
    const e = events[index++];
    if (!e || e.name !== name) {
      errors.push(`Expected ${name} at event ${index}, got ${e?.name ?? 'end'}`);
      return null;
    }
    const distance = margin(e);
    check(distance > 0, `Aperture missed at ${e.tick}`);
    if (distance <= .0005) nearEdges.push({tick:e.tick, name, clearanceMm:1000*distance});
    const earlier = events[index-2];
    check(!earlier || earlier.tick < e.tick, `Event order at ${e.tick}`);
    check(Math.round(e.timeBracket[1]*hz) === e.tick &&
      Math.round(e.timeBracket[0]*hz) === e.tick - 1, `Time bracket at ${e.tick}`);
    check(e.state === word, `Retained state at ${e.tick}`);
    if (name === 'reader') check(e.velocity[2] > 0, 'Reverse reader entry');
    else if (!turns.includes(name)) check(e.velocity[0] < 0, `Reverse crossing at ${e.tick}`);
    return e;
  }
  const completions = cut ? 1 : 8;
  for (let i=0; i<completions; i++) {
    const old = (initial + i) % 4, word = (old + 1) % 4;
    const output = take(lane(old), word);
    const end = take('collector', word);
    if (!output || !end) break;
    const holdTick = end.tick + hz/4;
    check(holds[i]?.tick === holdTick && holds[i].state === word, `Hold ${i+1}`);
    let until = holdTick;
    if (i+1 < completions || cut) {
      for (const tier of tiers) if (!take(tier, word)) break;
      if (cut) {
        for (const name of turns) {
          if (events[index]?.name !== name) break;
          take(name, word);
        }
        until = Math.round(last.time*hz);
      } else {
        for (const name of turns) if (!take(name, word)) break;
        const reader = take('reader', word);
        if (!reader) break;
        until = reader.tick;
      }
    }
    check(until >= holdTick && !changes.some(([t]) => t > output.tick && t <= until),
      `State changed after output ${i+1}`);
  }
  check(index === events.length, 'Unexpected additional or missing port');
  check(holds.length === completions, 'Unexpected number of holds');
  check(cut ? reason === 'fall' && last.position[1] < -.65 :
    reason === 'eighth-hold' && Math.round(last.time*hz) === holds[7]?.tick, 'Stop condition');
  const exits = events.filter(e => e.name === 'collector');
  const readers = events.filter(e => e.name === 'reader');
  return {initial, hz, control, pass:errors.length===0, prefix, errors,
    words:exits.map(e=>e.state), exitTicks:exits.map(e=>e.tick),
    readerTicks:readers.map(e=>e.tick), readerXmm:readers.map(e=>e.offset[0]*1000),
    nearEdges, reason, finalTime:last.time};
}
