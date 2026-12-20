# Why did the rocker recross?

Instrumented diagnostic, no new route or toy claim. We isolated the four centered 0.75 m/s cases at angular damping 15 and ran each at 960 Hz and 1920 Hz. The competing explanations were contact with the opposite cam versus a return after leaving contact, possibly driven by rebound and continued interaction with the original cam. Planned ablation: turn the opposite cam into a sensor without removing its inertia. A direct second impact with that cam predicts that the recross disappears; a post-contact return does not.

| Step rate | Normal | Opposite cam sensor | Last recorded contact | Second zero crossing |
|---|---:|---:|---:|---:|
| 960 Hz | 4/4 pass | 4/4 pass | 97.917 ms | None |
| 1920 Hz | 0/4 pass | 0/4 pass | 91.146 ms | 115.104 ms |

The ablation preserved all recorded trajectory entries exactly, and the baseline
logged no solver contacts with the opposite cam at either rate. At 1920 Hz the return
to the original side occurs about 24 ms after final solver contact. At that final
contact the rocker is only 0.045 rad into the new side and moving back toward zero
at about 2.51 rad/s, with estimated rotational kinetic plus model detent energy
13.20 µJ. The detent barrier is 10.74 µJ. At 960 Hz it instead leaves contact 0.181 rad
into the new side at only 0.27 rad/s toward zero, with energy about 2.49 µJ. This
excludes a second impact with the opposite cam for these cases and supports a
post-contact dynamic return. It does not isolate stop response from continued
contact on the original cam: the stop region is reached while the marble is still
touching that cam, and numerical response to both may matter. Energy here is for the
rocker only and is a diagnostic, not proof of conservation during impact. Next isolate
the stop and original contact-phase work separately before building a new housing.

Re-run from the UMC checkout with the repository's existing Rapier:

```sh
node path/to/diagnostic/trace.mjs
ROCKER_REMOVE_OPPOSITE=1 node path/to/diagnostic/trace.mjs
```

Set UMC_REPO if running elsewhere. Gzip files contain every sampled step, including
angular velocity, model energy, stop proximity, and cam identity for solver contacts.
