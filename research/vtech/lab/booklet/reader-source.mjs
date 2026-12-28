// Independent interpreter for the student examples. It does not emit or
// execute Marbly, UMC, or native contacts.
import assert from 'node:assert/strict';
import {parseMarbleC} from '../../papers/umc-course/engine/marblec-forward.mjs';
export function evaluate(source, observe = null, retained = null) {
  const {declarations, body} = parseMarbleC(source);
  const state = {},
    widths = {};
  let done = false,
    fuel = 10000;
  for (const d of declarations) {
    assert.ok(!Object.hasOwn(state, d.name));
    widths[d.name] = {bit: 1, u4: 4, u8: 8}[d.type];
    state[d.name] = retained?.[d.name] ?? d.value;
  }
  const evalExpr = (e) => {
    switch (e.tag) {
      case 'number':
        return e.value;
      case 'var':
        assert.ok(Object.hasOwn(state, e.name));
        return state[e.name];
      case 'not':
        return !evalExpr(e.e);
      case 'and':
        return evalExpr(e.a) && evalExpr(e.b);
      case 'or':
        return evalExpr(e.a) || evalExpr(e.b);
      case '==':
        return evalExpr(e.a) === evalExpr(e.b);
      case '!=':
        return evalExpr(e.a) !== evalExpr(e.b);
      default:
        throw Error(e.tag);
    }
  };
  const record = (s, detail) =>
    observe?.(Object.freeze({statement: s.tag, span: s.span, detail, state: {...state}, halted: done}));
  observe?.(Object.freeze({statement: 'initial', state: {...state}, halted: false}));
  function sequence(statements) {
    for (let i = 0; i < statements.length; i++) {
      const s = statements[i];
      if (done) return;
      assert.ok(--fuel > 0);
      const name = s.name;
      switch (s.tag) {
        case 'halt':
          done = true;
          break;
        case 'label':
          continue;
        case 'goto': {
          const target = statements.findIndex((x) => x.tag === 'label' && x.name === s.target);
          assert.ok(target > i);
          record(s, s.target);
          i = target;
          continue;
        }
        case 'if': {
          const yes = Boolean(evalExpr(s.cond));
          record(s, yes ? 'true' : 'false');
          sequence(yes ? s.yes : s.no);
          continue;
        }
        case 'while':
          while (!done) {
            const yes = Boolean(evalExpr(s.cond));
            record(s, yes ? 'true' : 'false');
            if (!yes) break;
            assert.ok(--fuel > 0);
            sequence(s.body);
          }
          continue;
        case 'flip':
          assert.equal(widths[name], 1);
          state[name] = 1 - state[name];
          break;
        case 'inc':
        case 'dec': {
          const modulus = 2 ** widths[name];
          state[name] = (state[name] + (s.tag === 'inc' ? 1 : -1) + modulus) % modulus;
          break;
        }
        case 'assign':
          assert.ok(s.value < 2 ** widths[name]);
          state[name] = s.value;
          break;
        default:
          throw Error(s.tag);
      }
      record(s);
    }
  }
  sequence(body);
  assert.ok(done);
  return state;
}
