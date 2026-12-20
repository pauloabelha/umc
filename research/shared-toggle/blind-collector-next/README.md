# Downhill blind collector

The guide control's collector was uphill toward its designated +z
outlet: a negative pitch about x maps +z to +y. Reverse the pitch
of the assembly while fixing its center and preserving the rails'
normal offset. Both empty tests and all 52 loaded calls pass:
32 branch qualification calls, then 12 blind calls and eight
subsequent readbacks in BR/BBR. For the split control the read bit
remains unchanged by each blind call, while every coupled blind
call changes it. External placement/reinjection between calls does
not reset the mechanisms; this is not autonomous recirculation.
The separate 3-second observer replay passed all four unloaded
holds (both bits and coupling conditions), with no rocker recontact.
Geometry is provisional and simulated with nominal inputs only.

Run from UMC root:
```sh
D=research/shared-toggle/blind-collector-next
bash "$D/reproduce.sh" guide | cmp - <(gzip -dc "$D/control.json.gz")
bash "$D/reproduce.sh" downhill | cmp - <(gzip -dc "$D/downhill.json.gz")
bash "$D/reproduce.sh" downhill hold | cmp - <(gzip -dc "$D/hold.json.gz")
```
