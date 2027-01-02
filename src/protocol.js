// Shared by semantic definitions, physical parts and placements. Each method
// consumes the public contract. Sessions, DOM nodes and worlds belong to callers.
import {describe, assertInterface} from './reflection.js';
import {compile, boundaryAliases} from './topology.js';
import {compileMechanics} from './mechanics/contract.js';
import {transitionCases, transitionRows} from './transition-table.js';
import {componentFigure} from './component-figure.js';
import {assertFrame} from './socket.js';

export class ComponentProtocol {
  definition() { return this; }
  describe() { return describe(this); }
  compile(options) { return compile(this, options); }
  boundaryAliases(side) { return boundaryAliases(this, side); }
  semantic(state) { return this.definition().session(state); }
  timed(model, options) { return compileMechanics(this, model, options); }
  transitionRows(mode) { return transitionRows(this.definition(), mode); }
  transitionTable(mode) { return transitionCases(this.definition(), mode); }

  // A marker session and its physical realization can share the same
  // admission controls. A setup inlet is private to the installation.
  admissions(rig) {
    if (typeof rig?.drop !== 'function' || typeof rig.canDrop !== 'function')
      throw Error('Missing physical admission contract');
    if (rig.component) assertInterface(this, rig.component);
    const {inputs, inputTypes, probe} = this.describe();
    const {request, setup} = probe ?? {};
    const accepts = (port, material) => inputTypes[port].includes(material) && rig.canDrop(material, port);
    const choices = () => inputs.flatMap(port => inputTypes[port]
      .filter(material => (request === undefined || material === request) && rig.canDrop(material, port))
      .map(material => ({port, material})));
    const canPrepare = () => !!setup && rig.canDrop(setup.material, setup.port);
    return Object.freeze({
      choices, canPrepare,
      prepare() {
        if (!canPrepare()) throw Error('Preparation unavailable');
        return rig.drop(setup.material, setup.port);
      },
      allowed: (material = request) => inputs.filter(port =>
        material === undefined ? inputTypes[port].some(m => rig.canDrop(m, port)) : accepts(port, material)),
      send(port, material = request) {
        if (!inputs.includes(port)) throw Error('Unknown inlet ' + port);
        if (material === undefined) {
          const ready = inputTypes[port].filter(m => rig.canDrop(m, port));
          if (ready.length > 1) throw Error('Specify a material at ' + port);
          if (!ready.length) throw Error('Not ready at ' + port);
          material = ready[0];
        } else if (!accepts(port, material)) throw Error('Not ready for ' + material + ' at ' + port);
        return rig.drop(material, port);
      },
    });
  }

  // A public port is an alias of one child port, recursively. Return the
  // occurrences, not a flattened name: a sibling may reuse a local ID.
  portPath(port) {
    let node=this.definition();
    const side=node.inputs.includes(port)?'inputs':node.outputs.includes(port)?'outputs':null;
    if(!side)throw Error('Unknown port '+node.id+'.'+port);
    const path=[];
    while(true){
      path.push(Object.freeze({node,port}));
      if(!node.children.length)break;
      const key=node.id+'.'+port,input=side==='inputs';
      const alias=node.wires.find(w=>input?w.from===key:w.to===key);
      if(!alias)throw Error('Missing public alias '+key);
      const [id,next]=(input?alias.to:alias.from).split('.');
      node=node.children.find(c=>c.id===id);
      if(!node)throw Error('Missing alias child '+id);
      port=next;
    }
    return Object.freeze(path);
  }

  // Resolve a public alias to its actual declared frame. A missing frame
  // is an explicit null: semantic wiring and a point do not imply mating.
  portFrames() {
    const node=this.definition(), axes=['position','normal','up'];
    const resolve=(port,side)=>{
      const direction=side==='inputs'?'input':'output';
      let inner=null;
      for(const {node:part,port:name} of [...this.portPath(port)].reverse()){
        const key=part.id+'.'+name,local=part.frames?.[name];
        if(local)try{assertFrame(local,direction)}catch(error){
          throw Error('Invalid declared port frame '+key+': '+error.message);
        }
        if(local&&inner&&axes.some(k=>local[k].some((v,i)=>Math.abs(v-inner[k][i])>1e-8)))
          throw Error('Declared alias frame disagrees at '+key);
        inner=local??inner;
      }
      return inner;
    };
    return Object.freeze(Object.fromEntries(['inputs','outputs'].flatMap(side=>node[side].map(name=>{
      const frame=resolve(name,side);
      return [name,frame?Object.freeze({direction:frame.direction,...Object.fromEntries(axes.map(k=>[k,Object.freeze([...frame[k]])]))}):null];
    }))));
  }

  // A child can place its geometry in a parent's world without owning its clock
  // or lifetime. The parent must dispose the world if a mount fails.
  async mountInto(world, options = {}) {
    const node=this.definition();
    if (!node.describe().capabilities.mount) throw Error('No shared-world mount for '+node.id);
    const placement=await node.mount(node,world,options);
    if(typeof placement?.component?.portFrames!=='function'||!placement.ports) throw Error('Incomplete mounted Component boundary');
    assertInterface(node,placement.component);
    const names=[...new Set([...node.inputs,...node.outputs])];
    const ports=Object.fromEntries(names.map(port=>{
      const point=placement.ports[port];
      if(!Object.hasOwn(placement.ports,port)||!Array.isArray(point)||point.length!==3||!point.every(Number.isFinite))
        throw Error('Missing mounted socket '+node.id+'.'+port);
      return [port,Object.freeze([...point])];
    }));
    if(Object.keys(placement.ports).length!==names.length)throw Error('Extra mounted socket');
    const frames=placement.component.portFrames();
    for(const name of names){
      const frame=frames[name];
      if(frame&&frame.position.some((v,i)=>Math.abs(v-ports[name][i])>1e-8))
        throw Error('Mounted point contradicts frame '+node.id+'.'+name);
    }
    return {...placement,ports:Object.freeze(ports),frames};
  }

  async physics(options) {
    const {openPhysical} = await import('./installation.js');
    return openPhysical(this.definition(), options);
  }

  render(host, options = {}) {
    const {renderer, view = 'boundary', record} = options;
    if (renderer) return renderer(this, host, options);
    if (view !== 'boundary') {
      if (!this.display) throw Error('Unsupported component view: ' + view);
      return this.display(this, host, options);
    }
    const figure = componentFigure(this, record);
    if (host) host.replaceChildren(figure);
    return figure;
  }
}
