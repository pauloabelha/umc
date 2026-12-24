"""Independent constraint search. Only assign an outlet when first visited.
Every branch represents all completions of the partial wiring. No timing or
geometry is modelled. Ready-0 normalisation is argued in README."""
from itertools import permutations

def check(n):
    ports = 2*n
    attempted = 0
    cases = 0
    successes = 0

    def match(calls, wiring, p=None, s=None, visited=frozenset()):
        nonlocal attempted, successes
        if not calls:
            successes += 1
            return
        inlet, before, exit_, after = calls[0]
        if p is None:
            p, s = inlet, before
        if p >= ports:
            if p == ports + exit_ and s == after:
                match(calls[1:], wiring)
            return
        if (p,s) in visited:
            return
        rocker, target = divmod(p,2)
        old = (s >> rocker) & 1
        outlet = (rocker,target,old)
        new_state = (s & ~(1 << rocker)) | (target << rocker)
        now = visited | {(p,s)}
        if outlet in wiring:
            match(calls,wiring,wiring[outlet],new_state,now)
        else:
            for dest in range(ports+3):
                attempted += 1
                wiring[outlet] = dest
                match(calls,wiring,dest,new_state,now)
            del wiring[outlet]

    for sense, toggle in permutations(range(ports),2):
        for other in range(1,1<<n):
            cases += 1
            match([(sense,0,0,other),(sense,other,1,0),
                   (toggle,0,2,other),(toggle,other,2,0)],{})
    print(f'n={n} cases={cases} attempted_assignments={attempted} survivors={successes}')
    assert successes==0

if __name__=='__main__':
    check(1)
    check(2)
