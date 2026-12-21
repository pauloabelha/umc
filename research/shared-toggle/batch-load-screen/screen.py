"""Integer-unit certificate for a shared helper count in the static load model."""

from itertools import combinations_with_replacement, product


def ceil_div(numerator, denominator):
    return -(-numerator // denominator)


def bounds(control, helper, barrel):
    c0, c1 = control
    h0, h1 = helper
    lo, hi = barrel
    if not (0 < c0 <= c1 and 0 < h0 <= h1 and 0 < lo <= hi):
        raise ValueError("closed intervals must be ordered and positive")
    return (
        max(1, ceil_div(hi - c0, h0)),
        min(ceil_div(lo, h1) - 1, ceil_div(lo - c1, h1)),
    )


def common_bounds(control, helper, barrels):
    low, high = zip(*(bounds(control, helper, barrel) for barrel in barrels))
    return max(low), min(high)


def explicit(control, helper, barrel, count):
    for masses in product(
        range(control[0], control[1] + 1),
        combinations_with_replacement(range(helper[0], helper[1] + 1), count),
        range(barrel[0], barrel[1] + 1),
    ):
        control_mass, helper_masses, threshold = masses
        load = (control_mass, *helper_masses)
        if sum(load) < threshold:
            return False
        for subset in product((False, True), repeat=len(load)):
            if not all(subset) and sum(m for m, included in zip(load, subset) if included) >= threshold:
                return False
    return True


def main():
    small = list(combinations_with_replacement(range(1, 4), 2))
    thresholds = list(combinations_with_replacement(range(1, 8), 2))
    cases = 0
    for control, helper, barrel in product(small, small, thresholds):
        first, last = bounds(control, helper, barrel)
        for count in range(1, 8):
            assert (first <= count <= last) == explicit(control, helper, barrel, count)
            cases += 1
    assert bounds((3, 3), (1, 1), (4, 4)) == (1, 1)
    assert bounds((3, 3), (1, 1), (5, 5)) == (2, 2)
    assert common_bounds((3, 3), (1, 1), ((4, 4), (5, 5))) == (2, 1)
    print(f"{cases:,} exact oracle comparisons passed; disjoint-barrel control passed")


if __name__ == "__main__":
    main()
