# Repeating the lift raises the outlet but fails the join assembly screen

The fourth modeled ferry repeats the exact displacement of the existing
tandem. Its inlet is approximately (-257.717, 61.598, 1083) mm and outlet
(-257.717, 121.598, 1263) mm, heading +z. The actual reader launch reference
is (90, 73, 5) mm at the marble center and heads +z. The fourth height is a
geometric port coordinate, not measured marble height; it does not establish a
usable route. The join requires the same custom beveled passive plate plus
the estimated, not stock-verified, ferry. Four driven rotors would be needed
in this translated stack; a common motor/coupling was not modeled or qualified.

Nominal plate separation is 0.04935 mm. Of six frozen ±0.50 mm axial placement
perturbations, four produce penetration. Vertical shifts produce 0.04016 mm
penetration of one of the two floors; longitudinal shifts produce 0.44257 mm.
The ±lateral placement cases stay separated. These are SAT projection
distances and an assembly sensitivity result, not manufacturing measurements.
No loaded physics run, same-marble return, interrupted-return control or
claim against all other fourth-stage designs. Next decisive geometric demand:
a mechanically keyed coupler or a different lift whose required joins pass
prospective tolerance checks before committing to a return topology.

```sh
sha256sum -c frozen.sha256
bash reproduce.sh /path/to/umc | cmp - receipt.json
```
