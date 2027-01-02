import {circuitContract} from './circuit-contract.js';
import {placeCell, placeFace, requireFaceMating, validateFixtureScale} from './lattice-layout.js';
import {Composition} from './composition.js';
import {add, yawVector, yawRotation, multiply, scaleShape} from './geometry/transforms.js';
import {validateLattice} from './lattice.js';
import {passSemantically} from './backends/semantic.js';

// Definitions stay in real-size metres; this shared scale applies to all geometry.
export class Circuit {
  #instances;
  #contract;
  #routes;
  #cellRoutes = new Map();
  constructor(instances, {scale = 1, speed = 1, connections = [], cellSize = null, composition = null} = {}) {
    if (![scale, speed].every(v => Number.isFinite(v) && v > 0)) {
      throw new Error('Scale and speed must be positive and finite');
    }
    if (new Set(instances.map(i => i.id)).size !== instances.length) throw new Error('Duplicate component ID');
    this.instances = Object.freeze([...instances]);
    this.composition = composition ?? Composition.fromInstances('Circuit', instances);
    const leaves = this.composition.instances, members = new Set(instances);
    if (leaves.length !== instances.length || leaves.some(i => !members.has(i))) throw new Error('Composition must contain every circuit instance exactly once');
    this.level = this.composition.level;
    this.#instances = new Map(instances.map(instance=>[instance.id,instance]));
    this.#routes = new Map();
    this.lattice = cellSize === null ? null : validateLattice(instances, cellSize);
    this.elevationIssues = Object.freeze(instances.flatMap(i => i.component.elevationIssues.map(issue => Object.freeze({...issue,instance:i.id}))));
    this.physicalSupported = instances.every(i => i.component.physicalSupported);
    this.scale = scale;
    this.speed = speed;
    this.connections = Object.freeze(connections.map(({from, to}) => Object.freeze({
      from: Object.freeze({...from}), to: Object.freeze({...to}),
    })));
    const outputs = new Set(), inputs = new Set();
    for (const {from, to} of this.connections) {
      const a = this.port(from.component, from.port), b = this.port(to.component, to.port);
      if (a.direction !== 'output' || b.direction !== 'input') throw new Error('Connect an output to an input');
      if(a.cellFace&&b.cellFace) requireFaceMating(a.cellFace,b.cellFace);
      const key = `${from.component}/${from.port}`;
      if (outputs.has(key)) throw new Error('An output cannot duplicate a marble');
      outputs.add(key);
      const input = to.component+'/'+to.port;
      if (inputs.has(input)) throw new Error('Multiple wires at one input require a merge');
      inputs.add(input);
      this.#routes.set(key,to);
      if (a.position.some((v, i) => Math.abs(v - b.position[i]) > 1e-9 * scale) ||
          a.normal.some((v, i) => Math.abs(v + b.normal[i]) > 1e-9) ||
          a.up.some((v, i) => Math.abs(v - b.up[i]) > 1e-9)) {
        throw new Error('Connected port frames must meet and face each other');
      }
    }
    Object.freeze(this);
  }

  // Compute the integer placement from already validated lattice instances.
  #cellPlacement(instance) {
    return {origin:instance.position.map(x=>Math.round(x/instance.component.lattice.cellSize)),
      turns:Math.round(instance.yaw/(Math.PI/2))};
  }

  cellPort(id,name) {
    if (!this.lattice) return null;
    const instance=this.#instances.get(id), local=instance?.component.lattice?.cellPorts?.[name];
    if (!local) return null;
    const {origin,turns}=this.#cellPlacement(instance);
    return {cell:placeCell(local.cell,origin,turns),face:placeFace(local.face,turns)};
  }

  cellRoute(id,input,output,routeId) {
    if (routeId===undefined) return null;
    const instance=this.#instances.get(id), routes=instance?.component.lattice?.routes;
    const route=this.lattice&&routes&&Object.hasOwn(routes,routeId)?routes[routeId]:null;
    if (!route||route.input!==input||route.output!==output) throw new Error('Invalid selected cell route');
    const key=JSON.stringify([id,routeId]);
    if (!this.#cellRoutes.has(key)) {
      const {origin,turns}=this.#cellPlacement(instance);
      const steps=route.steps.map(({cell,startTick})=>Object.freeze({
        cell:Object.freeze(placeCell(cell,origin,turns)),startTick}));
      this.#cellRoutes.set(key,Object.freeze({id:routeId,total:route.total,steps:Object.freeze(steps)}));
    }
    return this.#cellRoutes.get(key);
  }

  // Executable recursive port contract over these same placed instances.
  contract(options) {
    if (options !== undefined) return circuitContract(this, options);
    return this.#contract ??= circuitContract(this);
  }

  // Introspection only: the runner never builds geometry or walks this tree.
  describeAssembly({marbleDiameter}={}) {
    if (marbleDiameter !== undefined) {
      if (!this.lattice) throw new Error('A physical cell scale requires a lattice');
      validateFixtureScale(this.lattice.cellSize*this.scale,marbleDiameter);
    }
    const bounds=new Map((this.lattice?.bounds??[]).map(box=>[box.id,box]));
    const describe=node=>{
      if (!node.instance) return {name:node.name,level:node.level,children:node.children.map(describe)};
      const {id,component,position,yaw}=node.instance;
      return {id,name:component.name,level:node.level,cellBounds:bounds.get(id)??null,
        cellPorts:Object.fromEntries(Object.keys(component.lattice?.cellPorts??{}).map(name=>[name,this.cellPort(id,name)])),
        // Local mechanism frames, shape hierarchy and joints, with a single
        // instance transform. Bounds are reserved cells, not swept-volume proof.
        geometry:{position:[...position],yaw,scale:this.scale,...component.physical(id)}};
    };
    return describe(this.composition);
  }

  componentName(id) {
    const instance=this.#instances.get(id);
    if(!instance)throw new Error('Unknown component');
    return instance.component.name;
  }

  initialState(id) {
    if (!this.#instances.has(id)) throw new Error('Unknown component');
    return structuredClone(this.#instances.get(id).component.initialState);
  }

  pass(id, marble, input = 'in', state = this.initialState(id)) {
    const instance = this.#instances.get(id);
    if (!instance) throw new Error('Unknown component');
    return passSemantically(instance, marble, input, {speed: this.speed, state});
  }

  next(component, port) {
    return this.#routes.get(`${component}/${port}`) ?? null;
  }

  // Relocate/name existing occurrences without substituting definitions or
  // flattening their structural tree. The constructor revalidates mating.
  remapPlacements(mapper) {
    const remapped = new Map(this.instances.map(instance=>{
      const placed=mapper(instance);
      if(!placed||placed.component!==instance.component)
        throw Error('A placement remap must preserve the Component definition');
      return [instance.id,placed];
    }));
    const rebuild = group=>new Composition(group.name,group.children.map(child=>
      child instanceof Composition?rebuild(child):Composition.leaf(remapped.get(child.instance.id))));
    const pin = socket=>({...socket,component:remapped.get(socket.component).id});
    return new Circuit([...remapped.values()],{
      scale:this.scale,speed:this.speed,cellSize:this.lattice?.cellSize??null,
      composition:rebuild(this.composition),
      connections:this.connections.map(({from,to})=>({from:pin(from),to:pin(to)})),
    });
  }

  bodies() {
    return this.instances.flatMap(instance => {
      const transform = frame => ({...frame,
        position: add(yawVector(frame.position, instance.yaw), instance.position).map(v=>v*this.scale),
        rotation: multiply(yawRotation(instance.yaw), frame.rotation)});
      return instance.component.physical(instance.id).bodies.map(body => ({...transform(body), owner:instance.id,
        shape: scaleShape(body.shape,this.scale),
        ...(body.mass?{mass:body.mass*this.scale**3}:{}),
        ...(body.collisionShape?{collisionShape:scaleShape(body.collisionShape,this.scale)}:{}),
        ...(body.visual?{visual:{...body.visual,radius:body.visual.radius*this.scale,pocketRadius:body.visual.pocketRadius*this.scale,ringRadius:body.visual.ringRadius*this.scale,depth:body.visual.depth*this.scale}}:{}),
        ...(body.drive?.kind==='rotation' ? {drive:{...transform(body.drive),angularSpeed:body.drive.angularSpeed/Math.sqrt(this.scale)}} : body.drive ? {drive:{period:body.drive.period*Math.sqrt(this.scale),frames:body.drive.frames.map(frame=>({...transform(frame),time:frame.time*Math.sqrt(this.scale)}))}} : {}),
      }));
    });
  }

  visuals() {
    return this.instances.flatMap(instance=>(instance.component.physical(instance.id).visuals??[]).map(visual=>({...visual,
      position:add(yawVector(visual.position,instance.yaw),instance.position).map(v=>v*this.scale),
      rotation:multiply(yawRotation(instance.yaw),visual.rotation),size:visual.size.map(v=>v*this.scale),
    })));
  }

  port(id, name) {
    const instance = this.#instances.get(id);
    const port = instance?.component.ports[name];
    if (!port) throw new Error('Unknown port');
    const cellFace=this.cellPort(id,name);
    return {...port, ...(cellFace?{cellFace}:{}),
      position:add(yawVector(port.position,instance.yaw),instance.position).map(v=>v*this.scale),
      normal:yawVector(port.normal,instance.yaw),up:yawVector(port.up,instance.yaw)};
  }
}
