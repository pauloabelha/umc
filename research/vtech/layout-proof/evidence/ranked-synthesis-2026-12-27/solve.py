"""Finite exact reachability encoding with a rank certificate.
Uses the installed Z3 C API via ctypes, no packages or network.
"""
import ctypes as C,math,pathlib,sys,time,json
N=int(sys.argv[1]);timeout=int(sys.argv[2]);pin='pin' in sys.argv[3:]
K=2*N;S=1<<N; P=(K+3).bit_length();R=(K*S).bit_length()
B=lambda x,w:f'(_ bv{x} {w})'
bv=lambda w:f'(_ BitVec {w})'
f=[]
def emit(s):f.append(s)
def assert_(s):emit(f'(assert {s})')
def d(name,w):emit(f'(declare-const {name} {bv(w)})')
def fn(name,w):emit(f'(declare-fun {name} ({bv(P)} {bv(N)}) {bv(w)})')
def app(name,p,s):return f'({name} {p} {s})'
emit(f'(set-option :timeout {timeout})');emit('(set-option :produce-models true)');emit('(set-logic QF_UFBV)')
ws=[f'w{i}' for i in range(3*N)]
for w in ws:d(w,P);assert_(f'(bvule {w} {B(K+3,P)})')
es=[f'e{i}' for i in range(4)]
for e in es:d(e,N)
assert_(f'(= e0 {B(0,N)})');assert_('(distinct '+' '.join(es)+')')
d('ip',P);d('dp',P);assert_(f'(or (= ip {B(0,P)}) (= ip {B(1,P)}))')
assert_(f'(bvult dp {B(K,P)})');assert_('(distinct ip dp)')
for name,w in [('rank',R),('last',N),('exit',P)]:fn(name,w)
for p in range(K):
 for s in range(S):
  i=p//2;t=s^(1<<i);o=3*i+(2 if p%2 else (t>>i)&1);w=ws[o]
  bp,bs,bt=B(p,P),B(s,N),B(t,N)
  ra,la,ea=[app(n,bp,bs) for n in ['rank','last','exit']]
  rb,lb,eb=[app(n,w,bt) for n in ['rank','last','exit']]
  forward=f'(and (bvugt {rb} {B(0,R)}) (bvult {rb} {ra}) (= {la} {lb}) (= {ea} {eb}))'
  terminal=f'(and (= {la} {bt}) (= {ea} {w}))'
  assert_(f'(=> (bvugt {ra} {B(0,R)}) (ite (bvult {w} {B(K,P)}) {forward} {terminal}))')
for n,e in enumerate(es):
 for op in ['ip','dp']:
  dest=(n+1)%4 if op=='ip' else max(n-1,0);label=(K+(n==3)) if op=='ip' else (K+2 if n==0 else K+3)
  assert_(f'(bvugt {app("rank",op,e)} {B(0,R)})')
  assert_(f'(= {app("last",op,e)} {es[dest]})')
  assert_(f'(= {app("exit",op,e)} {B(label,P)})')
# Canonical six-switch board has INC entry 3. Swap site0 and site1 to
# satisfy the symmetry convention; translate wire/pose consistently.
if pin:
 assert N==6
 perm=[1,0,2,3,4,5];w0=[7,-2,2,-5,5,0,9,-2,6,-5,11,4,-3,3,10,-4,11,8]
 cv=lambda p:2*perm[p//2]+p%2 if p>=0 else K+(-p-2)
 for j,x in enumerate(w0):assert_(f'(= w{3*perm[j//3]+j%3} {B(cv(x),P)})')
 for n,e in enumerate([0,3,12,15]):assert_(f'(= e{n} {B(e,N)})')
 assert_(f'(= ip {B(cv(3),P)})');assert_(f'(= dp {B(cv(1),P)})')
emit('(check-sat)')
source='\n'.join(f)+'\n'
tag=f'{N}'+('-pin' if pin else '');pathlib.Path(tag+'.smt2').write_text(source)
lib=C.CDLL('libz3.so.4')
def bind(name,args,ret):
 x=getattr(lib,name);x.argtypes=args;x.restype=ret;return x
ptr=C.c_void_p;cfg=bind('Z3_mk_config',[],ptr)();ctx=bind('Z3_mk_context',[ptr],ptr)(cfg)
bind('Z3_del_config',[ptr],None)(cfg)
ev=bind('Z3_eval_smtlib2_string',[ptr,C.c_char_p],C.c_char_p)
get_version=bind('Z3_get_full_version',[],C.c_char_p)
start=time.monotonic();result=ev(ctx,source.encode()).decode();print('version',get_version().decode(),'elapsed',time.monotonic()-start,'result',result,flush=True)
if result.strip()=='sat':
 values=ev(ctx,('(get-value (ip dp '+' '.join(es+ws)+'))').encode()).decode()
 print(values,flush=True)
 pathlib.Path(tag+'.model').write_text(values)
elif result.strip()=='unknown':
 print(ev(ctx,b'(get-info :reason-unknown)').decode(),flush=True)
bind('Z3_del_context',[ptr],None)(ctx)
