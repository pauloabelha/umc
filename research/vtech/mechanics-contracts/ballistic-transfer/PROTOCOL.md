# Frozen nominal separation-to-rocker transfer
Use the exact conservative output enclosure of edge-separation and exact
nominal source geometry. Derive ballistic position/velocity from gravity
and the release state. Check no recontact with the inlet floor using the
correlated release condition v²=rg cos(theta), not only a box of independent
coordinates. Check all other fixed bodies using sufficient AABB/distance
bounds, including front cheek using an exact rational time partition.
If the clearance test fails, retain the failed cells and do not assume
first contact is a rocker. Prove a nonzero minimum flight time and an
upper bound by contradiction if free flight would enter the rotor board.
Report what is not proved about exact impact location, subsequent motion,
stock parts and solver agreement. No new physics runs or tuning.
