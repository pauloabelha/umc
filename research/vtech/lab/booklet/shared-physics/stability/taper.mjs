// Independent guide and upstream rail variation. All offsets are in cells.
// Tests on both sides and in both material orders include some combinations
// outside the room protocol. Keep these as stress tests.
import {guidedFeed} from './feed.mjs';
import {createSharedPhysics} from '../index.mjs';
import {barrelFeed} from '../../m18/feed.mjs';

function* crossSections(stage) {
  const [axes, radii, lengths] = {
    taper: [[-0.004], [0.013, 0.015, 0.017], [0.008, 0.011, 0.014]],
    offset: [[-0.012, -0.02, -0.028], [0.013], [0.008, 0.011, 0.014]],
    extend: [
      [-0.008, -0.012, -0.016],
      [0.013, 0.014, 0.015],
      [0.014, 0.016, 0.018],
    ],
    validate: [[-0.01, -0.008, -0.012], [0.013], [0.014]],
  }[stage];
  for (const x of axes) {
    if (stage === 'taper' || stage === 'offset') yield {x, throat: 0, taper: 0};
    for (const throat of radii)
      for (const taper of lengths) {
        // The offset stage already covers this shared cross-section.
        if (stage === 'extend' && x === -0.012 && throat === 0.013 && taper === 0.014) continue;
        yield {x, throat, taper};
      }
  }
}
function* launches(stage, x) {
  if (stage !== 'validate' || x === -0.01)
    for (const order of ['BC', 'CB'])
      for (const offset of [-0.125, 0, 0.125]) yield {order, distance: 0.14, offset};
  if (stage === 'validate')
    for (const order of ['BC', 'CB', 'BCCBCBBC'])
      for (const distance of [0.14, 0.115])
        for (const offset of [-0.0625, 0.0625]) yield {order, distance, offset};
}
export async function railTrials(stage, shard) {
  for (const section of crossSections(stage))
    for (const [i, side] of ['left', 'right'].entries()) {
      if (shard !== undefined && i !== shard) continue;
      const opposite = side === 'left' ? 'right' : 'left';
      for (const launch of launches(stage, section.x)) {
        const {order, distance, offset} = launch;
        const feed = (section.taper ? guidedFeed : barrelFeed)({
          ...section,
          y: 0.072,
          leftExtension: 0.04,
          bottom: 0.058,
          distance,
        });
        const rig = await createSharedPhysics({feed});
        try {
          for (const [k, m] of [...order].entries()) {
            rig.drop(m, k % 2 ? opposite : side, k % 2 ? -offset : offset);
            while (rig.status === 'running') rig.step();
            if (rig.status === 'fail') break;
          }
          console.log(
            JSON.stringify({
              stage,
              ...section,
              side,
              ...launch,
              pass: rig.status === 'pass',
              history: rig.history,
            }),
          );
        } finally {
          rig.dispose();
        }
      }
    }
}
