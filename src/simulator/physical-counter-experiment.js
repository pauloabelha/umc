import {closedCounterFixture} from '../machine/closed-counter/fixture.js';
import {counterCheckpoints} from '../machine/closed-counter/checkpoints.js';
import {CELL_SIZE} from '../lattice.js';

export function makePhysicalCounterExperiment(entry) {
  const fixture=closedCounterFixture(0);
  return {...fixture,entry,observe:counterCheckpoints(fixture),registerBits:['bit-0','bit-1'],
    counterCheckpointPanel:true,physicalCellSize:CELL_SIZE,cameraOffset:[-.25,.72,.83],end:fixture.marble.position,
    expectedDuration:25,targetLabel:'Later increments · simulated',
    pathLabel:'Two gates → collector → four powered ferries → passive return → same reader'};
}
