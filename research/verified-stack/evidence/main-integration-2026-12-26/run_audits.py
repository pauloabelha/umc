#!/usr/bin/env python3
"""Recheck the prior module-origin inventory and current added modules.

The historical inventories are separated because multiple executable modules
export the same global name main. Retain those separate environments.
Run after building all listed libraries, with Lean 4.24.0 on PATH.
"""
import argparse
import re
import subprocess
from pathlib import Path

HERE=Path(__file__).resolve().parent
OLD=HERE.parent/'integration-2026-12-26'
PRIOR=HERE.parents[3]/'prior-art'
ADDED=['Marbly8DomainWitness','Marbly8Observation','ProofDomainChecks','UniversalityWitness','Native']
SOURCES=['AllModuleAudit.lean','CheckFullImportAudit.lean','ExportCertificatesAudit.lean','NativeExtraAudit.lean']
body=(HERE/'StatementScanBody.lean').read_text()
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("--only", choices=SOURCES, help="Audit one disjoint module group")
args=parser.parse_args()
total=0
for filename in ([args.only] if args.only else SOURCES):
    old=(OLD/filename).read_text()
    if filename=='AllModuleAudit.lean':
        for m in ADDED: old='import '+m+'\n'+old
        old=re.sub(r'(run_cmd auditModules \[)([^\n]+)(\])',lambda x:x[1]+x[2]+', '+', '.join('`'+m for m in ADDED)+x[3],old)
    modules=re.search(r'run_cmd auditModules (\[[^\n]+\])',old)[1]
    # Retain the original module-origin axiom audit, and add syntax triage.
    after=body[body.index('namespace UMC.StatementScan'):]
    generated=old+'\n'+after+'\nrun_cmd UMC.StatementScan.scan '+modules+'\n'
    output=HERE/('check-'+filename)
    output.write_text(generated)
    try:
        p=subprocess.run(['lake','env','lean','-DwarningAsError=true',str(output)],cwd=PRIOR,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        # Paths in diagnostics must not reveal any developer environment.
        text=p.stdout.replace(str(HERE)+'/', '')
        print(text,end='')
        if p.returncode or 'sorryAx' in text or re.search(r'\b(?:error|warning):',text): raise SystemExit(p.returncode or 1)
        m=re.search(r'MODULE AUDIT PASS: (\d+) modules, (\d+) theorems',text)
        if not m: raise SystemExit('missing module audit')
        total+=int(m[2])
    finally:
        output.unlink()
print(f'TOTAL {total} theorem declarations in disjoint module-origin audits')
