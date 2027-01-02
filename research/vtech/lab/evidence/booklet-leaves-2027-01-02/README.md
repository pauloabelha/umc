# Canonical booklet leaves: generic Component session and continuously rotating elevator

Model investigation, 2 January 2027. Source baseline 67cd8d2711088fc88fd25273e212e187f5d56da1; the subsequent web reader commit ac0b5a1 does not change physics. Use the exact three leaf occurrences of the published simple loop, as selected by the PDF's component-record generator. The track spans 60 mm, the ramp 180 mm with a 60 mm drop, and the elevator rises 60 mm. None is a stock-geometry qualification.

`campaign.mjs` calls the same public `Component.semantic()`, `Component.physics()`, `Component.admissions()`, `rig.step()` and `rig.snapshot()` methods with all three leaves. Both material labels deliberately use the same nominal test sphere in this generic path fixture; these are not material-specific physical tests. The engine observes an aperture crossing, not a prescribed result. No state set between requests. The previously released test body is reused at the public inlet; the rotor continues from its actual time.

* Semantic B/C pass for each leaf (6 trials). Repeated nominal physical drops: track 8/8, ramp 8/8, elevator 5/6 before lock on escape. At failure the wheel clock was 31.20625 s; its period is 8 s, hence phase 7.20625 s. All three models expose the same generic admission contract.
* Independent idle-wheel phase lattice 0, 0.5, ..., 7.5 s: 15/16 for each nominal material label, both escape at 2.0 s. This is a timing hole, not a material effect.
* `holdout.mjs` uses fresh worlds at interstitial 0.25, 0.75, ..., 7.75 s after observing the first lattice and does not change any shape or speed. 15/16 pass, failure at 1.25 s. The lattice does not establish an uninterrupted safe interval by interpolation.
* Additionally the same release time as the repeat failure and its modulo-period version, 31.20625 s and 7.20625 s, both pass in fresh idle worlds (2/2). Thus **clock phase alone does not predict the repeated failure** in these runs. Prior body/solver state or different admission history may matter; the observation does not identify a cause. The same phase plus a coarse ready status cannot certify reentry.

The next step is to expose readiness as a model-grounded contract and measure/record the inlet state at the actual release, not to force the wheel to a desired angle between marbles. This work also identifies the exact leaf components that should be given generic live windows in the virtual book. Preserve failures as visible outcomes rather than claiming full reliability.

Replay both scripts from a pinned source checkout; receipts contain actual event times and statuses. No manual reset, no stock reliability claim.
