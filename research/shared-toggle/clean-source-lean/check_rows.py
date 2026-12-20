"""Compare the formal literal rows to the preceding fixed source fixture."""
import ast
import re
import sys
from pathlib import Path

fixture = Path(sys.argv[1]) / "research/shared-toggle/minsky-parity/verify.py"
assignment = next(a for a in ast.parse(fixture.read_text()).body if isinstance(a,ast.Assign)
                  and isinstance(a.targets[0],ast.Name) and a.targets[0].id == "base_rules")
expected = [(name, text.split()) for name,text in
            (row.split(":") for row in ast.literal_eval(assignment.value).split(";"))]
lean = Path(__file__).with_name("SourceMacro.lean").read_text()
literal = lean.split("def productionRows", 1)[1].split("theorem literalZeroRows", 1)[0]
actual = [(name.replace("S.S","S"), body.replace("S.S","S").split(",")) for name,body in
          re.findall(r"\(([\w.]+),\[([\w,.]+)\]\)", literal)]
assert actual == expected, (actual, expected)
print(f"{len(actual)} ordered source rows match")
