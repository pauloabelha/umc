import ast, json, pathlib, re, sys

source = pathlib.Path(sys.argv[1]) / "research/shared-toggle/minsky-parity/verify.py"
base = next(
    ast.literal_eval(stmt.value)
    for stmt in ast.parse(source.read_text()).body
    if isinstance(stmt, ast.Assign) and getattr(stmt.targets[0], "id", "") == "base_rules"
)
rules = dict((key, val.split()) for key, val in (row.split(":") for row in base.split(";")))
assert len(rules) == 16 and rules["A"] == ["C", "c"]
lean = pathlib.Path(__file__).with_name("WriteOne.lean").read_text()
name = lambda x: x.strip().removeprefix("S.")
literal = {
    name(key): list(map(name, value.split(",")))
    for key, value in re.findall(r"^  \| (\w+(?:\.\w+)?) => some \[([^\]]*)\]$", lean, re.M)
}
assert literal == (rules | {"A": ["C", "c", "c", "c"]})
counts = {"rows": 0, "min_queue": 1 << 30, "max_steps": 0}
for write in (0, 1):
    rules["A"] = ["C"] + ["c"] * (1 + 2 * write)
    for n in range(12):
        for k in range(12):
            for p in (0, 1):
                q = ["A"] + ["a"] * (2*n+1) + ["B"] + ["b"] * (4*k+2*p+1)
                first = n + 2*k + p + 2
                second = first + 2*n + write + k + 2
                third = 5*n + 4*k + p + 6 + 2*write
                expected = {
                    first: ["C"] + ["c"] * (4*n+1+2*write) + ["S"] + ["s"] * (2*k+p),
                    second: ["D1"] * p + ["D0"] + ["d1", "d0"] * (2*n+write) + ["T1", "T0"] + ["t1", "t0"] * k,
                    third: [f"A{p}"] + [f"a{p}"] * (4*n+1+2*write) + [f"B{p}"] + [f"b{p}"] * (2*k+1),
                }
                for t in range(third+1):
                    counts["min_queue"] = min(counts["min_queue"], len(q))
                    if t in expected:
                        assert q == expected[t], (write, n, k, p, t, q, expected[t])
                    if t < third:
                        assert len(q) >= 2 and q[0] in rules
                        q = q[2:] + rules[q[0]]
                    else:
                        assert q[0] not in rules
                counts["rows"] += 1
                counts["max_steps"] = max(counts["max_steps"], third)
print(json.dumps(counts, sort_keys=True))
