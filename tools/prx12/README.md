# v1.2 RC1 • JP ULJM05698 revision 1.01

[Installation / インストール](INSTALL.md) • [Final normal-boot results](../Validation12.md) • The limitations below describe RC1 testing before p4620.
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

## TRACE 1.7.2 • p4600 and p4610

Windows PPSSPP Gold 2.0.2 x64, offline JP ULJM05698 1.01.
Build dc19c16 on f483920. Copy the same SHA-256 sources used in
tools/prx11 into a clean build directory with combined.c, phase.S and
build.sh. Run sh build.sh in the pinned PSP toolchain. Verify PRX below.

### Prediction and observations

One actor issues a command during N. Later observers used to see it
immediately. Predict first detection at N+1 for both execution orders,
with the original self branch still taken at N. Use the [original
six-unit design](../HomeAway.md). Exchange program roles over all six
native slots. Side and numeric ID remain coupled. Counts describe
deterministic comparisons on one fixture, not independent random trials.

- Movement, turn, jump, fire, melee, guard and special. All 7 × 30
  directed pairs switched at N+1. Previously 105 at N and 105 at N+1.
  Actor records matched. Target action codes stayed zero at N in this
  fixture and matched baseline at the other three samples.
- Fire tested as jump gave 0/30 positives. Reciprocal lock picked just
  the intended observer in each of six runs at N+1. The other 24 stayed
  false. Shield activation on slots 2 and 5 gave 10/10 reads at N+1
  with timers starting at N. This uses a synthetic equipped option.
  Heat decisions and heat values matched for both slots through N+15.
- Against the five v1.1 blocks alone, seven immediate self checks on
  slot 3 still reached the true branch at N. All 224 paired samples
  (N-1 through N+30) matched for program state, motion, ammo, sampled
  position/pose bytes, pool cursor and header plus first 64 projectile
  records. F8 ammo 550 to 548, cursor 0 to 15. Discarded the first
  pool measurement using a fixed address and repeated all seven pairs
  using checkpoint-specific pool addresses. These checks hold commands
  fixed. Decisions based on the new target view can change later physics.
- Eight stop/control × judge/retry × airap/c215 traces matched the
  v1.1 panel excluding elapsed emulator microseconds. Legacy filenames
  retain v11 for pairing. The new stop arm runs all five fixes.
- Five debugger-free starts. Enabled twice produced APPLIED, absent,
  disabled and wrong ID produced no new marker. The isolated projectile,
  AABB and auto-turn replay report matched the archived v1.1 digest.

### Scope and reproduction

Startup and battle tests are separate. Restoring a pre-plugin state
removes the install. The debugger fixture captures the installed code
privately, restores original states and reapplies verified blocks.
For these tests only, the module moves down 0x20000 into checked zero
space with 11 internal adjustments and six retargeted calls.
The distributed plugin uses its own allocation. No debugger is needed
to play. A full fresh-boot battle without instrumentation, long runs,
additional chassis, natural shield loadouts, real PSP, multiplayer and
replay compatibility have not been validated for this build.

Use only disposable local data. LAB contains private anchors and ranges.
RUN contains the emulator, plugin and private verification inputs as in
v1.1. OLD contains the previous ha2 and panel captures. Use a fresh
directory for each run. Never commit private runtime blocks or states.
The consolidated capture checks the recorded module layout and refuses
unrecognized builds. Smoke-tested the consolidated guard case on slot 4.

~~~powershell
./tools/prx12/Test-Boot.ps1 RUN ISO RUN/r45
./tools/prx11/Test-Replay.ps1 RUN ISO RUN/r46
python -B p4600_startup.py LAB RUN
# Separate isolated debugger session at title after APPLIED, before battle
foreach ($stage in 'Save','Actions','Self','Stop') {
    ./tools/prx12/Capture-Snapshot.ps1 -Lab LAB -Run RUN -Port PORT -Stage $stage
}
python -B p4610_snapshot.py RUN OLD
~~~

SHA-256 for this run (startup observations include variable wall time)

- PRX `fa3de763398f38a0ef97ecd84530379a58fc5f5546e768eea6b52014911b76a3`
- ZIP `80f5f3c7f139b69424a4af69f655f0ec70c5fb5f9850780bc2f8fbacf5ba189b`
- boots.json `4f7ef515cb09f968e7608219880932bc9a9885ffaa24ef57fd39360dce945da5`
- replay.json `e56cb9c6b933030d4d5bb0b64e5ec08197d1d68294b01c881c4a18b4d5fa9353`
- report.json `46a5d4e8e67900173a239b0788477736eb72a8864e302af8f96efabd890a5a52`
