function ok(v,msg='Assertion failed'){if(!v)throw Error(msg);}
function equal(a,b,msg='Equality assertion failed'){ok(a===b,msg);}
export default Object.freeze({ok,equal});
