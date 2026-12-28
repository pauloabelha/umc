const folder = 'research/vtech/lab/booklet/';
const transport = {
  FerryElevator: [
    'src/components/ferry.js',
    'Raise a marble on the rotating wheel. The simulator uses a 60 mm rise.',
  ],
  StraightTrack: ['src/components/straight-track.js', 'Pass along the straight rail.'],
  Ramp: ['src/components/ramp.js', 'Descend to the lower port.'],
  Curve90: ['src/components/curve-track.js', 'Turn the marble through a quarter circle.'],
  'Beveled seam': [folder + 'loop/assembly.mjs', 'Carry the marble onto the next lift.'],
  'M-08 funnel': [folder + 'm08/assembly.mjs', 'Guide an arrival to the common neck.'],
};

export function describeTransport({component}, fallback) {
  const [source, transition] = transport[component?.name] ?? [fallback, 'Follow the guide.'];
  return {source, transition};
}
