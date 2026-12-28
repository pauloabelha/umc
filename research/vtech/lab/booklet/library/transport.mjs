const folder = 'research/vtech/lab/booklet/';
const compact = folder + 'compact/';
const transport = {
  StraightTrack: ['src/components/straight-track.js', 'Pass along the straight rail.'],
  Ramp: ['src/components/ramp.js', 'Descend to the lower port.'],
  Curve90: ['src/components/curve-track.js', 'Turn the marble through a quarter circle.'],
  'Beveled seam': [folder + 'loop/assembly.mjs', 'Carry the marble onto the next lift.'],
  'M-08 funnel': [folder + 'm08/assembly.mjs', 'Guide an arrival to the common neck.'],
  'Y collector': [
    compact + 'assembly.mjs',
    'Either inlet leads to the same level outlet. The marble keeps its identity and material. The guide retains no record of the inlet.',
  ],
  'Support cube': [compact + 'mounts.mjs', 'Hold the next level. No marbles enter or leave.'],
  'Mounting seat': [compact + 'mounts.mjs', 'Seat the part on its support. No marbles enter or leave.'],
};

export function describeTransport({component}, fallback) {
  const {dimensions, dropLeaf} = component?.evidence ?? {};
  if (component?.name === 'Beveled seam' && dimensions?.offset !== undefined)
    return {
      source: folder + 'compact-room/trim.mjs',
      transition: 'Pass the marble from the 60 mm return to the 35 mm collector.',
      limits: component.evidence.scope,
    };
  if (dropLeaf)
    return {
      source: compact + 'drops.mjs',
      transition: dropLeaf + ' carries the same marble downhill to the outlet.',
    };
  if (component?.name === 'FerryElevator')
    return {
      source: dimensions.cubePitch ? compact + 'wheel.mjs' : 'src/components/ferry.js',
      transition: `Raise the same marble ${-1000 * dimensions.drop} mm from intake to outlet.`,
      state: 'No logical memory. The eight-pocket rotor turns continuously, even between arrivals.',
    };
  if (component?.name === 'M-08 funnel' && dimensions?.cubePitch)
    return {
      source: compact + 'assembly.mjs',
      transition: 'A drop from above or a return from the right descends through the neck to the Bit.',
      geometry: 'M-08 inlet bowl with a proposed retaining lip and one side opening.',
      limits:
        'The two-level fall includes the rocker and its receivers. Check the rim, neck and incoming speed.',
    };
  const [source, transition] = transport[component?.name] ?? [fallback, 'Follow the guide.'];
  return {source, transition};
}
