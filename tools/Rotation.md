# Auto Rotate target priority

[Wiki report and related techniques](https://w.atwiki.jp/chex/pages/296.html#id_0958b865). JP ULJM05698 1.01, PPSSPP Gold 2.0.2, no executable patch. Controlled RAM experiment only.

In the ordinary melee recording, slot 0 selected attack index 4 at samples 11–24. That fixture did not have a competing lock. In a separate moving Death Sphere fixture we injected Auto Rotate with zero direction and tolerance, varying only lock and attack indices. Capture-HitTrial with Discover, RamFirst 0, StepUs 400000. Use Rotation and Trial set to lock, override or direct. Restore the same checkpoint each time. CaptureSteps 15 with TickUs 10000 or 11 with TickUs 100000. Changes begin after four samples. The fixture check requires the private checkpoint.

With lock 4 and attack 3, bone zero's forward X at 80 ms was negative and identical to directly locking 3. Lock 4 alone gave positive X. The lock stayed 4. Attack cleared between 80 and 90 ms in the repeating directional launch program. The same direction difference appeared at 100 ms in the coarse run. A redundant manual reset after clearing was excluded. These are orientation observations. Natural Select and Fire, competing-lock melee and the reported recovery commands still require separate tests. No correction shipped.

## Other candidates from the techniques page

Investigate recoverable energy depletion ending battles before generation restarts, and early airborne crashes in high gravity. Test special-action first-round timing against reload state. Treat jump quantization, movement turn rates, cancellation, primary fire rotation, knockdown chains, option shutdown, mine altitude and lock tactics as gameplay behavior pending evidence of a defect. Do not change them based on the guide alone.
