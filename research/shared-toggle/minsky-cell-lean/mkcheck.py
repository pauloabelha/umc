from pathlib import Path
Path('Arcs').mkdir(exist_ok=True)
for n in range(28):
    Path(f'Arcs/A{n:02}.lean').write_text(
        f'import Fixture\nset_option maxRecDepth 100000\nset_option maxHeartbeats 0\n'
        f'theorem arc{n} : checkArc {n} = true := by decide +kernel\n#print axioms arc{n}\n')
p=Path('Check.lean')
bridge=p.read_text().split('theorem bitEq_sound',1)[1]
bridge=bridge.replace('List.all_eq_true.mp kernelAllArcs n (List.mem_range.mpr hn)','allArcs n hn')
p.write_text(''.join(f'import Arcs.A{n:02}\n' for n in range(28))+
    'theorem allArcs (n : Nat) (hn : n < 28) : checkArc n = true := by\n'
    '  have h : '+' ∨ '.join(f'n = {i}' for i in range(28))+' := by omega\n'
    '  rcases h with '+' | '.join(['rfl']*28)+'\n'+
    ''.join(f'  · exact arc{i}\n' for i in range(28))+
    '#print axioms allArcs\n\ntheorem bitEq_sound'+bridge)
