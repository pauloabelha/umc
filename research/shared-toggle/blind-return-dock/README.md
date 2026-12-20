# A direct blind outlet-to-lift handoff

At scale one, the qualified switch and ferry use the same spherical marble
(22 mm diameter, 5 g). The first left/coupled blind output is at COM
(-227.51,-105.78,480.25) mm and velocity approximately
(0,-0.205,+0.893) m/s. Rotate the unmodified ferry by -90° yaw and mount its
inlet at (-246.51,-117.26,480) mm. The chosen longitudinal origin makes the
collector and inlet meet, and the lateral and vertical offsets are the
separately observed ferry lane. The observer does not steer the ball.

| Matched case | Blind mouth | Powered rotor contact | Ferry outlet |
| --- | --- | --- | --- |
| Ferry removed | 1.290625 s | none | none |
| Ferry installed | same snapshot | 1.344792 s | 5.196875 s |

Just one placement at the blind entrance; the retained bit flips once and
is unchanged at rotor contact and at the ferry outlet. This is a same-ball
collision handoff to an existing powered mechanism for one initial state
and wheel phase. It does not restore a caller, repeat a cycle, or verify
any physical hardware. The mirrored coupled blind trace exits near +407.51
mm, 635 mm across the collector from the occupied lane; the same
76-mm-wide stock-style inlet does not directly span both nominal lanes.
The ferried COM finishes at -46.16 mm, still about 119 mm below the original
placement COM (+73 mm). This is a geometrical observation, not a proof
that another geometry or serial lifts cannot close the loop.

From UMC checkout root:
```sh
D=research/shared-toggle/blind-return-dock
bash "$D/reproduce.sh" | cmp - "$D/receipts.json"
```
