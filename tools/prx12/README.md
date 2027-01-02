# v1.2 development build • JP ULJM05698 revision 1.01

Experimental PRX on research/prx-v12. No release or compatibility promise.
TRACE 1.7.2, base f483920. See [the measured problem](../HomeAway.md).
Build with the v1.1 toolchain using build.sh and phase.S here.

The view exists only during the program loop. After per-unit preparation,
before any unit runs, evaluate the stock classifiers and action codes for
the current roster. Use the stock category mapping including queued turn.
Preserve the observer's live target selection and validity check. Read
the target's previously sampled motion, shield and reciprocal lock.
Leave heat and coordinates on their existing update phases. Do not
redirect self queries, shared physics routines or unrelated callers.
Close the view before integration. Fail back to live reads outside that
phase and for unknown units. Six additional call sites are checked and
installed together with the four v1.1 fixes. No ROM writes.

Acceptance plan: repeat the directed slot crossover from p4510, the
p4520 shield and heat tests, matched v1.1 self branches, motion and F8
pool trajectories. Check cold startup and the earlier regression panels
separately. A timing-sensitive OKE may intentionally choose different
actions and produce different battle results. Do not use with old
savestates, replays or multiplayer.
