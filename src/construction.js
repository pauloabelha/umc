// Discrete construction is an interpretation of a component tree. Coordinates
// are [x, height, z]. Neither the logic nor this module knows any toy brands.
import {adjacentCell, placeCell, placeFace, requireFaceMating} from './lattice-layout.js';
import {interpret} from './wiring.js';
const triple = (p) => Array.isArray(p) && p.length === 3 && p.every(Number.isSafeInteger);
const inside = (p, size) => triple(p) && p.every((v, i) => v >= 0 && v < size[i]);
const xyz = (p) => p.join(',');
function extent(size) {
  if (!triple(size) || size.some((v) => v <= 0)) throw Error('Positive whole cube dimensions required');
}
function* box(size) {
  for (let x = 0; x < size[0]; x++)
    for (let y = 0; y < size[1]; y++) for (let z = 0; z < size[2]; z++) yield [x, y, z];
}

// Compile supports into a manifest before construction. A missing support
// must fail validation even if the stack was originally generated here.
export function pillars(kit, part, origin, turns = 0, select = () => kit.cubes[0]) {
  const {size, feet} = part;
  extent(size);
  if (!triple(origin) || origin[1] < 0 || !Number.isSafeInteger(turns))
    throw Error('Invalid cell placement');
  if (!origin[1]) return [];
  if (!feet?.length) throw Error('Missing mounting points for ' + part.id);
  const cubes = [];
  for (const foot of feet) {
    if (!inside(foot, size) || foot[1] !== 0) throw Error('Invalid foot');
    if (part.cells && !part.cells.some((p) => xyz(p) === xyz(foot)))
      throw Error('Foot in empty cell ' + part.id);
    const [x, y, z] = placeCell(foot, origin, turns);
    for (let k = 0; k < y; k++) {
      const cell = [x, k, z],
        kind = select(k, foot);
      if (!kit.cubes.includes(kind)) throw Error('Invalid support cube');
      cubes.push({id: part.id + '@' + xyz(cell), kind, cell});
    }
  }
  return cubes;
}

// Bounds include the support stack and unoccupied clearance. They do
// not imply any new material. Unknown child bounds propagate upwards.
function bounds(boxes) {
  if (!boxes.length || boxes.some((b) => !b)) return null;
  const origin = [0, 1, 2].map((i) => Math.min(...boxes.map((b) => b.origin[i])));
  const size = origin.map((x, i) => Math.max(...boxes.map((b) => b.origin[i] + b.size[i])) - x);
  return {origin, size};
}

export function construction(root, kit, placements, cubes = []) {
  const used = new Map(),
    available = new Set(),
    ids = new Set(),
    placed = new Set(),
    open = [],
    reserved = new Set();
  const claim = (cell, id) => {
    const key = xyz(cell);
    if (used.has(key)) throw Error('Overlap ' + id + ' and ' + used.get(key) + ' at ' + key);
    used.set(key, id);
  };
  function unique(id) {
    if (!id || ids.has(id)) throw Error('Missing or duplicate placement ID ' + id);
    ids.add(id);
  }
  for (const {id, kind, cell} of cubes) {
    unique(id);
    if (!triple(cell) || cell[1] < 0 || !kit.cubes.includes(kind))
      throw Error('Invalid support cube ' + id);
    claim(cell, id);
    available.add(xyz(cell));
  }
  const tree = interpret(root, {
    leaf(node, path) {
      // Repeated subassemblies may reuse a local child name. A qualified
      // instance key takes precedence over the compact globally unique ID.
      const key = path.map(encodeURIComponent).join('/');
      const owner = Object.hasOwn(placements, key) ? key : node.id;
      const ports = {};
      if (!Object.hasOwn(placements, owner)) {
        open.push(key + ' placement missing');
        return {id: node.id, ports, bounds: null};
      }
      unique(owner);
      placed.add(owner);
      const part = kit.profile(node);
      const {origin, turns = 0} = placements[owner];
      if (!triple(origin) || origin[1] < 0 || !Number.isSafeInteger(turns))
        throw Error('Invalid placement ' + node.id);
      if (!part?.size) {
        if (origin[1]) throw Error('Missing mounting dimensions for ' + node.id);
        open.push(node.id + ' dimensions unknown');
        return {id: node.id, ports, bounds: null};
      }
      extent(part.size);
      const place = (p) => placeCell(p, origin, turns);
      const first = place([0, 0, 0]),
        last = place(part.size.map((x) => x - 1));
      const low = [Math.min(first[0], last[0]), 0, Math.min(first[2], last[2])];
      const size = low.map((x, i) => Math.max(first[i], last[i]) - x + 1);
      if (origin[1] > 0) {
        for (const {cell} of pillars(kit, {...part, id: node.id}, origin, turns)) {
          if (!available.delete(xyz(cell))) throw Error('Unsupported ' + node.id + ' at ' + xyz(cell));
        }
      }
      // A reserved envelope is conservative for interference checks. It is
      // never rendered or reported as filled material.
      if (!part.cells) open.push(node.id + ' occupancy mask missing');
      else if (!part.cells.length) throw Error('Empty occupancy ' + node.id);
      for (const p of part.cells ?? box(part.size)) {
        if (!inside(p, part.size)) throw Error('Cell out of bounds ' + node.id);
        const cell = place(p);
        claim(cell, owner);
        if (!part.cells) reserved.add(xyz(cell));
      }
      for (const port of [...node.inputs, ...node.outputs]) {
        const local = part.ports?.[port];
        if (!local) {
          open.push(node.id + '.' + port + ' socket unknown');
          continue;
        }
        if (node.inputs.includes(port) && part.inletFace && part.inletFace !== local.face)
          throw Error('Wrong inlet face ' + node.id + '.' + port);
        if (
          !inside(local.cell, part.size) ||
          !['east', 'west', 'north', 'south', 'up', 'down'].includes(local.face)
        )
          throw Error('Invalid socket cell ' + node.id + '.' + port);
        const localKey = xyz(local.cell);
        if (part.cells && !part.cells.some((p) => xyz(p) === localKey))
          throw Error('Socket in empty cell ' + node.id + '.' + port);
        ports[port] = {cell: place(local.cell), face: placeFace(local.face, turns)};
      }
      return {id: node.id, ports, bounds: {origin: low, size}};
    },
    assembly(node, children, wires) {
      const sockets = new Map(children.map((c) => [c.id, c.ports]));
      const ports = {};
      for (const {from, to} of wires) {
        const [a, p] = from.split('.'),
          [b, q] = to.split('.');
        const out = sockets.get(a)?.[p],
          input = sockets.get(b)?.[q];
        if (a === node.id) ports[p] = input;
        else if (b === node.id) ports[q] = out;
        else if (out && input) requireFaceMating(out, input);
      }
      return {id: node.id, ports, children, bounds: bounds(children.map((c) => c.bounds))};
    },
  });
  for (const id of Object.keys(placements)) if (!placed.has(id)) throw Error('Unused placement ' + id);
  for (const [port, mouth] of Object.entries(tree.ports)) {
    if (!mouth) continue;
    const neighbor = xyz(adjacentCell(mouth));
    if (used.has(neighbor) && !reserved.has(neighbor))
      throw Error('Blocked public socket ' + port + ' at ' + neighbor);
  }
  if (available.size) throw Error('Unassigned support cube');
  const cells = new Map([...used].filter(([cell]) => !reserved.has(cell)));
  return {tree, cells, reserved, open, status: open.length ? 'open' : 'assembled'};
}
