# v1.1 · Halt Action / Stop firing

TRACE 1.7.2. JP ULJM05698 1.01. Base e64a20e. Windows x64
PPSSPP Gold 2.0.2. Build as in ../prx08 using this folder.
Candidate PRX SHA-256 43b44232b7069cb64deb8356a2b1f1830b41b37305055ca734cc8c7bb5d9018e.

## p3800 and p3900 diagnosis

In unmodified JP directional fire the stop chip cancels the burst but can
leave weapon motion 42 active. The next action assessment still reports
firing. The duplicate script guard then prevents the two-round request
from reaching the queue store at 0x08842A08, although the outer call
returns zero. These are related effects. The same-clock control with no
stop retains the original burst. Two repeats per weapon and condition
(16 status trials, 28 reissue trials) and eight additional internal traces.
A one-tick delay recovered in the tested cases only. See the
[community report](https://yoshiexa.blog25.fc2.com/blog-entry-12.html).

## Change

Only the Stop firing path changes. A single NOP at 0x08844408 permits
the existing weapon cleanup call whenever the firing category is active.
The category guard, duplicate-script guard, cooldown and reservation
clearing loop remain. The installer verifies the original routine,
helpers and resulting digest and restores all four fixes on postcheck failure.
The three v1.0 payloads are unchanged.

## Regression criteria

Cold boot the plugin. For the private checkpoint panel, restore its four
original v1.0 blocks for controls and include the fifth verified block
for treatment. The observer uses the debugger. Old states overwrite PRX
effects. Never use these test scripts for normal play.

Two independent chip paths directly after intervention test firing status
and immediate two-shot reissue. Require a false result and exactly two
new rounds respectively. Compare uninterrupted eight-round bursts, duplicate
fire without stop, all-action halt and reticle off. Require equal shot
timing and ammo and cooldown traces for these controls. Require repeated
treatment results. Repeat the v1.0 geometry, flight and turn panel and
the five cold-start controls.
