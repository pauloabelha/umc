// Socket names are shared by the semantic diagram, the expanded kit and the PDF.
// The control C visits D from S. Only B can reach D from the first meeting.
export const relayEdges = [
  ['S.out', 'D.in'],
  ['L.out', 'B1.in'],
  ['B1.out', 'X1.in'],
  ['X1.control', 'B2.in'],
  ['X1.helper', 'D.in'],
  ['D.left', 'S0.in'],
  ['D.right', 'S1.in'],
  ['S0.control', '0.in'],
  ['S1.control', '1.in'],
  ['S0.helper', 'B2.in'],
  ['S1.helper', 'B2.in'],
  ['B2.out', 'X2.in'],
  ['X2.control', 'Lexit.in'],
  ['X2.helper', 'B1.in'],
].map(Object.freeze);
Object.freeze(relayEdges);

// Reuse the same local contracts as the one-barrel room. The labels after
// each release refer to *places*, never to a bit of hidden phase state.
export const relayParts = [
  ...['B1', 'B2'].map((id) => ({id, role: 'barrel', inputs: ['in'], outputs: ['out']})),
  ...['X1', 'X2', 'S0', 'S1'].map((id) => ({
    id,
    role: 'sorter',
    inputs: ['in'],
    outputs: ['control', 'helper'],
  })),
  {id: 'D', role: 'data lever', inputs: ['in'], outputs: ['left', 'right']},
];
