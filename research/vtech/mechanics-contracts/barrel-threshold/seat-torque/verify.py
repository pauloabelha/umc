"""Independent integer assignment enumeration; never stock measurement."""
from itertools import combinations, combinations_with_replacement, permutations, product
import json
assert __debug__
pairs=assignments=0
for k in range(1,6):
    vectors=list(combinations_with_replacement(range(4),k))
    for masses,arms in product(vectors,repeat=2):
        full_min=min(sum(m*a for m,a in zip(masses,perm)) for perm in permutations(arms))
        proper_max=0
        for j in range(k):
            for roles in combinations(masses,j):
                for seats in permutations(arms,j):
                    proper_max=max(proper_max,sum(m*a for m,a in zip(roles,seats)))
                    assignments+=1
        assert full_min==sum(m*a for m,a in zip(masses,reversed(arms)))
        assert proper_max==sum(m*a for m,a in zip(masses[1:],arms[1:]))
        pairs+=1
# Rectangular intervals for two roles and two seats (0..2).
# Exhaust every endpoint pair of actual moment and threshold per state.
intervals=list(combinations_with_replacement(range(3),2))
thresholds=list(combinations_with_replacement(range(10),2))
cases=accepted=checks=0
for (cl,ch),(wl,wh),(al,ah),(bl,bh) in product(intervals,repeat=4):
    lo=[0,cl*al,cl*bl,wl*al,wl*bl,cl*al+wl*bl,cl*bl+wl*al]
    hi=[0,ch*ah,ch*bh,wh*ah,wh*bh,ch*ah+wh*bh,ch*bh+wh*ah]
    for tl,th in thresholds:
        formula=max(ch,wh)*max(ah,bh)<tl and th<=min(cl*al+wl*bl,cl*bl+wl*al)
        exhaustive=True
        for i,(l,h) in enumerate(zip(lo,hi)):
            for m,t in product((l,h),(tl,th)):
                exhaustive &= ((m>=t)==(i>=5))
                checks+=1
        assert formula==exhaustive
        accepted+=formula
        cases+=1
assert 5*12+8*20==220 and 5*20+8*12==196
assert max(5,8)*max(12,20)==160
assert 160<208<=220 and 196<208
print(json.dumps({'scope':'Synthetic distinct-seat assignment and rectangular quasistatic moment model, not stock geometry.',
                  'general_sorted_vector_pairs_k1_to_5':pairs,'proper_assignment_checks':assignments,
                  'two_seat_interval_combinations':cases,'two_seat_endpoint_checks':checks,
                  'accepted_two_seat_screens':accepted,'disagreements':0,
                  'negative_control':{'largest_single':160,'full_min':196,'full_max':220,'threshold':208}},indent=2))
