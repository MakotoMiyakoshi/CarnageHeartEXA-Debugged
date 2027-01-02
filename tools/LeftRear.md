# Left-rear movement · p4700 literature and test design

Scope is separate from the five fixes in v1.2. No JP experiment or fix
for these movement reports is claimed here.

- [Eggnog](https://w.atwiki.jp/chex/pages/23.html) reports difficulty
  moving back-left and describes a rapid left / rapid back-left
  cancellation sequence at three-frame intervals. The latter does not
  prove that a complete rapid diagonal step works.
- [Nidhogg](https://w.atwiki.jp/chex/pages/75.html) reports back-left
  failure without specifying the command type.
- [Community log, 2010-10-30, post 192](https://mattz.sakura.ne.jp/isweb/cgi-bin/che/index.cgi?d=1288404004)
  reports NO-ACT on Eggnog after trying left reverse. Source available
  via indexed excerpt during this search. The quoted player inquiry is
  not a manufacturer response. Neither the intended behavior nor the
  reason for the failure has been confirmed by the publisher here.

## Competing explanations

[North American port at 67f87167](https://github.com/ComfyShorts/Carnage-Heart-EXA-Decomp/blob/67f87167ea19bb81797f62986831df7e1c0eb0a2/src/game/battle_sim.c)
models an unavailable script as refusal (return 3). Its diagonal order
is explicitly assumed. Direction 6 would select normal 10 and quick 27,
direction 7 normal 9 and quick 26. These are leads only. Verify Japanese
selector values independently before labeling directions or functions.

1. Determine whether the editor accepts each command and preserves its
   direction after reopening. Compare displayed command, execution and
   next chip. A persistent NO-ACT alone cannot identify the cause.
2. Start unmodified JP from rest, center of flat field, fixed heading,
   no auto-turn, no incoming fire, no collisions. Test Eggnog, Nidhogg
   and an independently verified diagonal-capable control. Cross all
   eight directions with normal and quick movement (48 cells per repeat).
   Repeat with heading rotated 180 degrees. Keep the opponent stationary.
3. For each cell record body ID, command, direction, dispatch result,
   selected script, available length, transition frame, facing and
   forward/lateral displacement in body coordinates. Use identical command
   durations and sample to completion. Compare left-back with mirrored
   right-back, straight back and pure left. Test the Eggnog cancel sequence
   separately from sustained movement.
4. Separate unavailable scripts, wrong selection, accepted zero motion
   and motion masked by interruption. Compare with v1.2 in a separate run.
   Do not synthesize missing assets or change general refusal logic.
   A design restriction remains possible even when refusal is confirmed.
