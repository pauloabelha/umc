#!/usr/bin/env python3
"""Inventory Lean sources; lexical triage is not a semantic theorem audit."""
from pathlib import Path
import hashlib
import json
import re
import subprocess

ROOT=Path(__file__).resolve().parents[4]
def erase_noncode(src):
    """Replace comments and strings while preserving line numbers.
    Lean comments can nest. Escapes inside ordinary strings are skipped.
    This deliberately does not parse Lean quotation syntax."""
    out=[]; i=0; depth=0; string=False
    while i<len(src):
        if depth:
            if src.startswith('/-',i): depth+=1; out.extend('  '); i+=2; continue
            if src.startswith('-/',i): depth-=1; out.extend('  '); i+=2; continue
            out.append('\n' if src[i]=='\n' else ' '); i+=1; continue
        if string:
            if src[i]=='\\' and i+1<len(src): out.extend('  '); i+=2; continue
            if src[i]=='"': string=False
            out.append('\n' if src[i]=='\n' else ' '); i+=1; continue
        if src.startswith('/-',i): depth=1;out.extend('  ');i+=2;continue
        if src.startswith('--',i):
            j=src.find('\n',i)
            if j<0:j=len(src)
            out.extend(' '*(j-i));i=j;continue
        if src[i]=='"': string=True;out.append(' ');i+=1;continue
        out.append(src[i]);i+=1
    return ''.join(out)

def scan(text):
    code=erase_noncode(text)
    findings=[]
    patterns={
        'direct_axiom_declaration':r'^\s*(?:(?:private|protected|noncomputable)\s+)*axiom\b',
        'sorry_token':r'\bsorry\b',
        'admit_tactic_candidate':r'(?<!\.)\badmit\b(?!\s*:)',
        'native_decide_token':r'\bnative_decide\b',
        'trust_compiler_token':r'\b(?:Lean\.trustCompiler|Lean\.ofReduceBool|sorryAx)\b',
        'literal_or_true':r'(?:∨\s*True\b|\bTrue\s*∨)',
        'literal_false_implication':r'\bFalse\s*→',
        'trivial_definition_body_candidate':r'(?m)^\s*(?:def|abbrev)\s+[^\n]+:=\s*(True|False)\s*(?:$|\n)'
    }
    for kind,p in patterns.items():
        for m in re.finditer(p,code,re.M):
            findings.append(dict(kind=kind,line=1+code.count('\n',0,m.start()),token=m.group().strip()[:180]))
    return sorted(findings,key=lambda z:(z['line'],z['kind']))

def main():
    assert scan('/- sorry /- native_decide -/ -/\n-- axiom x : False\n#eval "admit"')==[]
    assert {x['kind'] for x in scan('axiom o : False\ntheorem bad : False := by sorry\ntheorem t : False ∨ True := by trivial\n')}=={'direct_axiom_declaration','sorry_token','literal_or_true'}
    tracked=subprocess.check_output(['git','ls-files','-z'],cwd=ROOT).decode().split('\0')
    additions=['prior-art/ProofDomainChecks.lean','prior-art/Marbly8DomainWitness.lean','prior-art/Marbly8Observation.lean','prior-art/UniversalityWitness.lean']
    paths=sorted(set(x for x in tracked+additions if x.endswith('.lean') and (ROOT/x).is_file()))
    res=[]
    for name in paths:
        raw=(ROOT/name).read_bytes()
        res.append(dict(path=name,sha256=hashlib.sha256(raw).hexdigest(),findings=scan(raw.decode())))
    kinds={}
    for row in res:
        for f in row['findings']: kinds[f['kind']]=kinds.get(f['kind'],0)+1
    print(json.dumps(dict(scope='Tracked Lean files plus explicit candidate additions; lexical triage, not proof of nonvacuity',sources=len(res),counts=kinds,files=res),indent=2))
if __name__=='__main__':main()
