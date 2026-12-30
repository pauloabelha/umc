"""Compile both dependency graphs in separate clean Lean 4.24.0 environments."""
import argparse
import json
import os
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory

SOURCE = Path(__file__).resolve().parent / 'lean'
LINE = SOURCE / 'line492'
PIN = '4abacd66342141f2e424cad7db5fbe5e43b92794'
GRAPH = '18d3b0b7ba2bc62f0710b5e7c85c62c1b0eb86ff9c8691355bcd7a3b0effe33d'
ALLOWED = {'propext', 'Classical.choice', 'Quot.sound'}
REPORT = re.compile(
    r"^'([^\n]+)' (?:does not depend on any axioms|depends on axioms:\s*\[([^\]]*)\])$",
    re.M,
)
MAIN = [
    'Strip.nested_cut', 'Strip.dead_iff_no_path', 'Strip.escape_complete',
    'Strip.stops', 'Strip.solve_iff', 'Strip.all_orders', 'NoHoldingStrip.solveAll_iff',
    'NoHoldingStrip.solveDesignated_iff', 'Travellers.simulation', 'Travellers.absorption_iff',
    'Production.realise', 'Dispatch.emitter', 'Machine.reduction', 'StrongProduction.seed',
    'StrongProduction.added_gates', 'StrongProduction.bounded_iff', 'StrongProduction.machine',
    'StrongWire.all_runs', 'StrongWire.machine',
]
PAIR = [
    'Seven.universal', 'Travellers.simulation', 'Travellers.absorption_iff',
    'Travellers.no_deadlock', 'Traveller492.paths', 'Traveller492.physical',
    'Traveller492.raw', 'Traveller492.outputs', 'Traveller492.universal',
]


def require(ok, message):
    if not ok:
        raise RuntimeError(message)


def interpreter():
    entries = json.loads((LINE / 'manifest.json').read_text())
    require(len(entries) == 67 and entries['Graph']['staged_sha256'] == GRAPH,
            'Wrong graph or dependency closure')
    print(f'UMC reference {PIN}, {len(entries)} staged modules, Graph.lean {GRAPH}')
    paths = {}
    for name, record in entries.items():
        path = LINE / 'source' / (name.replace('.', '/') + '.lean')
        src = path.read_bytes().replace(b'\r\n', b'\n')
        require(sha256(src).hexdigest() == record['staged_sha256'], f'Source mismatch in {name}')
        paths[name] = path
    paths['Traveller492'] = LINE / 'Traveller492.lean'
    paths['Travellers'] = SOURCE / 'Travellers.lean'
    return paths


def verify(paths, names, expected, jobs):
    with TemporaryDirectory() as directory:
        work = Path(directory)
        env = dict(os.environ, ELAN_TOOLCHAIN='leanprover/lean4:v4.24.0', LEAN_PATH='.')
        version = subprocess.check_output(['lean', '--version'], text=True, env=env).strip()
        require('version 4.24.0,' in version, f'Wrong Lean version: {version}')
        print(version, flush=True)
        deps = {}
        for name, path in paths.items():
            src = path.read_text(encoding='utf-8')
            code = re.sub(r'/-.*?-/|--[^\n]*', '', src, flags=re.S)
            bare = re.sub(r'^\s*#print\s+axioms\b', '', code, flags=re.M)
            bad = re.search(r'\b(sorry|admit|axiom|axioms|native_decide|sorryAx|unsafe|partial|extern|implemented_by)\b', bare)
            require(not bad, f'Unexpected token in {path}: {bad}')
            dest = work / (name.replace('.', '/') + '.lean')
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_text(src, encoding='utf-8')
            deps[name] = set(re.findall(r'^\s*import\s+([\w.]+)', code, re.M)) - {'Std'}

        def compile_module(name):
            key = name.replace('.', '/')
            result = subprocess.run(
                ['lean', '-j1', '-t0', '-DwarningAsError=true', '-o', key + '.olean', key + '.lean'],
                cwd=work, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
            )
            out = result.stdout
            require(result.returncode == 0, f'{name}\n{out}')
            reports = REPORT.findall(out)
            src = (work / (key + '.lean')).read_text(encoding='utf-8')
            queries = re.findall(r'^\s*#print\s+axioms\s+(\S+)', src, re.M)
            require(len(queries) == len(reports), f'Incomplete output in {name}\n{out}')
            for query, (decl, axioms) in zip(queries, reports):
                require(decl == query or decl.endswith('.' + query),
                        f'Wrong dependency report for {query}: {decl}')
                found = {x.strip() for x in axioms.split(',') if x.strip()}
                require(found <= ALLOWED, f'Unexpected axioms in {decl}: {found}')
            return out, len(reports)

        done = set()
        count = 0
        with ThreadPoolExecutor(max_workers=jobs) as pool:
            while deps:
                ready = sorted(k for k in deps if deps[k] <= done)
                require(ready, f'Missing dependency or cycle: {deps}')
                for name, (out, size) in zip(ready, pool.map(compile_module, ready)):
                    print('Checked', name, flush=True)
                    print(out, end='', flush=True)
                    count += size
                    done.add(name)
                    del deps[name]
        require(count == expected, f'Expected {expected} embedded reports, got {count}')
        imports = ''.join('import ' + name + '\n' for name in sorted(done))
        checks = ''.join('#check @' + n + '\n#print axioms ' + n + '\n' for n in names)
        if 'Traveller492' in done:
            checks += '#print Traveller492.go\n#print Traveller492.AddressPair\n'
        (work / 'Audit.lean').write_text(imports + checks, encoding='utf-8')
        report, size = compile_module('Audit')
        print(report, end='')
        require(set(dict(REPORT.findall(report))) == set(names), 'Missing paper statements')
        print('PASS', len(done), 'modules,', count, 'embedded checks,', size, 'named checks', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument('--main-only', action='store_true')
    group.add_argument('--interpreter-only', action='store_true')
    args = parser.parse_args()
    jobs = int(os.environ.get('JOBS', '3'))
    core = {p.stem: p for p in SOURCE.glob('*.lean')}
    pair = interpreter() if not args.main_only else {}
    if not args.main_only:
        sources = set(core.values()) | set(pair.values())
        require(set(SOURCE.rglob('*.lean')) == sources and len(sources) == 99,
                'Unexpected or missing Lean source')
    if not args.interpreter_only:
        verify(core, MAIN, 67, jobs)
    if not args.main_only:
        verify(pair, PAIR, 121, jobs)


if __name__ == '__main__':
    main()
