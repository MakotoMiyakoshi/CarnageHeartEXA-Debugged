# JP posed AABB v0.1 (experimental)

Offline PPSSPP Gold 2.0.2 x64 on Windows, ULJM05698 1.01. Independent of the elevation patch. No combined run was tested. Use an isolated memory stick and a private loopback debugger. Do not expose the debugger to the network. Pause the CPU in the debugger at a quiet menu after the game has loaded, before combat. Use PowerShell 7.2+.

```powershell
./tools/Invoke-ExaAabb.ps1 -Port 43892
./tools/Invoke-ExaAabb.ps1 -Port 43892 -Apply
```

The first command checks compatibility. The second writes one 88-byte interval in emulated RAM, checks readback and leaves execution paused. Resume manually. The address checks cannot detect suspended callers in other threads. Avoid live fights during installation. Do not save or load states during patched play. Fully exit to reset and start clean. Treat a failed write as grounds to exit without saving. Hits can change battle outcomes, replay synchronization and other users of the same outline. Keep away from multiplayer and competitive use.

## Scope

See [upstream PR 291](https://github.com/ComfyShorts/Carnage-Heart-EXA-Decomp/pull/291) and [boundary controls](HitBoundary.md). JP code and measurements were checked separately. The scaled basis vectors are columns of R diag(h) for local half lengths h. The original helper effectively sums absolute values down each column. Transposing the temporary 3x3 basis lets that same helper compute row sums, giving |R|h. Translation stays intact. The first valid part initializes the destination directly to make room for three swaps. Later parts use the same union operation. The shared helper and its other call sites, detailed boxes, projectile integration, drag and hit reactions are untouched. No padding or extra storage.

## Paired experiment

Reference b88a8dc, patch ab7338c. TRACE 1.7.2, Python 3.9.1. Six Rusty Nails, W1 F8 horizontal operation test. Identical private start state per trial. Use Capture-HitTrial.ps1 with RamFirst 0 and 33,000 us steps, restoring the unmodified checkpoint before each branch and applying only to the treatment. Trial h uses 285 samples without intervention. Other trials use 20 samples and the same single-pellet X intervention at sample 15 in each arm. Indices are zero based.

| Trial | X shift | Original pellet 7 | Patched | Independent entry fraction |
|---|---:|---|---|---:|
| inside | 1.714865 | 15 | 15, unchanged | 0.970052 |
| delayed | 1.736865 | 16 | 15 | 0.970663 |
| outside | 1.754865 | no hit in window | 15 | 0.971163 |

All three patched impacts were on unit 4, part 11. Entry fractions measured by the game were 0.970051, 0.970662 and 0.971162 respectively. The independent segment test and contact point agreed within 0.0001. The outside case changed from a positive gap of about 0.020 to overlap of 0.285. These controlled cases do not estimate the frequency of natural misses.

The ordinary window had 51 matching impact records across arms including slot, target, part and fraction. Only 48 had continuous flight eligible for independent intersection checks. All 48 matched. Sampled HP, motion IDs and detailed poses agreed. Six projectile records at indices 40, 131 and 222 differed in age or integration phase and matched again at the next sample. Strict snapshot equality therefore failed.

Across all four patched captures, 2,066 of 2,070 unit samples matched independent transformed-corner extrema within 0.0001 (maximum among matches 0.00001092). Four ordinary samples failed. Three retained previous bounds (41, 42, 223), one matched the first nine parts (134). These exceptions and projectile differences were characterized after inspection. They remain in the analysis. A preliminary build truncated a delay slot and failed geometry checks. It was discarded, as was a mistimed overlapping capture. Length and payload digest checks now guard installation. Dry run, write verification and duplicate refusal were exercised.

## Timing follow-up

Repeat from the same start, without pellet shifts, once per arm. Use tags stock and fixed, CaptureSteps 7, RamFirst 0 and SampleUs set to the original h timestamps at 40, 41, 42, 131, 134, 222, 223 plus 6,000 us each. All 42 patched bounds matched within 0.00000901. Sampled shots, poses, HP and motion IDs agreed between arms. Consistent with sampling during updates. This does not prove the exact CPU phase or exclude every transient discrepancy.

```powershell
python p1600_aabb_trial.py PRIVATE_STOCK PRIVATE_PATCHED
python p1610_aabb_resample.py PRIVATE_STOCK PRIVATE_RESAMPLED
```

Repeated analysis produced identical output SHA-256 on Windows.

- paired.json 78107284312985D85FE1ED6374B121E42FD75EB1FDE0E40D875006A3B2E84976
- resample.json C6E54B533EE2B202B54B28267CFBE918C790C893E9860C2B778BA93EA1AD677F

Captures and states stay private. No endurance, alternate chassis, melee, mine, physical PSP or online validation.
