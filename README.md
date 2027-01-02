# Carnage Heart EXA Debugged v1.2

**[パッチをダウンロード / Download the patch — EXA-JP-v1.2.0-PRX.zip](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/download/v1.2.0/EXA-JP-v1.2.0-PRX.zip)**

[日本語の導入手順](#ja) · [English installation](#en) · [Five fixes](#five-bugs-fixed-in-v12) · [GitHub Releases](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/tag/v1.2.0)

**旧版との併用は避け、ゲームを通常起動してください。RC1と同一のPRXです。ターゲットの動作を検出するタイミングや戦闘結果が変わります。**

**Replace older versions and start the game fresh. The PRX is identical to RC1. Target detection timing and battle outcomes can change.**

## v1.2で修正した五つの不具合

日本語UMD版 **ULJM05698 1.01** が対象です。Windows版 PPSSPP Gold 2.0.2 で検証しました。五つの修正は通常起動時にまとめて適用されます。ROMは変更しません。

### 1. 仰角・俯角が大きいと弾道が砲身の向きから外れる

真上や真下に近い目標へ撃つと、一部の弾は砲身が正しく向いていても、実際には狙いより水平に近い方向へ飛びました。発射直後から小さい水平速度が、減速用の下限まで引き上げられるためです。

**修正後**　最初の更新で下限にかかる弾だけ、その下限処理を除外します。角度で一律に切り替える方式ではありません。通常弾が飛行中に減速して下限に達した場合は従来の処理を維持します。[弾道と減速の検証](tools/v02-notes.md)

### 2. 姿勢によって命中するはずの弾を見落とす

機体の部位が回転すると、詳細な判定の前に使う外枠（AABB）が一部の方向で小さくなり、弾が部位を横切っても詳細判定に進めないことがありました。境界試験では、命中が遅れた例と観測中に命中しなかった例を確認しました。

**修正後**　回転した各部位の広がりをワールド座標の軸ごとに計算し直し、外枠に収めます。部位そのものの判定形状や被弾時のモーションは変更していません。[境界試験](tools/Aabb.md)

### 3. 自動旋回がロック対象とは別の機体を向く

ロック対象と射撃・格闘の攻撃対象が異なると、自動旋回が攻撃対象の座標を使い、ロックした機体から機首がそれることがありました。

**修正後**　自動旋回はロック対象の座標を取得します。射撃・格闘は選択済みの攻撃対象を維持します。対象を意図的に分けた試験で両方の識別番号と取得座標を確認しました。[旋回と攻撃対象の検証](tools/Validation10.md)

### 4. 射撃停止後も「自機射撃中」が残り、直後の再射撃が無効になる

連射中に射撃停止チップを実行すると、残りの弾は止まっても射撃動作が残る場合がありました。そのため直後の条件分岐で射撃中と判定され、同じ処理周期に再射撃を指示しても重複扱いで発射予約が入らないことがありました。

**修正後**　停止時に射撃動作も終了させ、直後の状態判定と再射撃予約を正常化しました。次弾までの準備時間や冷却時間は残ります。徹甲弾の範囲・ガンサイト・方向指定射撃で計144通りの停止時点を検証しました。[射撃停止と連射の検証](tools/Validation11.md)

### 5. ホームとアウェイで相手の動作を検出する時刻がずれる

各機のプログラムが順番に動くため、先に処理された機体が射撃やジャンプを開始すると、後の機体だけが同じ周期内にそれを検出できました。同じ陣営の機体同士でも処理順によって差が生じます。

**修正後**　全機のプログラム実行直前に動作、シールド、ロック状態を記録します。ターゲットの状態判断にこの記録を使い、自機の判断と対象の選択はその時点の状態を使います。7動作×30通りで、新しい動作を検出する時刻が次の周期にそろいました。熱量や座標の更新、物理演算の式は変更していません。[検証結果](tools/Validation12.md)

## Five bugs fixed in v1.2

All five fixes load together at startup for Japanese UMD **ULJM05698 1.01**. Tested on PPSSPP Gold 2.0.2 for Windows. The ROM stays unchanged.

### 1. Steep shots flew flatter than the barrel indicated

A horizontal speed floor intended for deceleration could increase horizontal speed on the first update of a steep upward or downward shot. The fix exempts rounds that trigger the floor on that first update. Rounds that slow to the floor later retain normal drag and limiting. [Flight tests](tools/v02-notes.md)

### 2. A change in pose could hide a hit

The preliminary bounding box could exclude part of a rotated component, skipping the detailed hit test. Controlled shots showed both a late hit and a missed hit within the observation window. The fix computes each extent along the correct world axis. Detailed part shapes and hit reactions stay unchanged. [Boundary tests](tools/Aabb.md)

### 3. Auto Rotate could turn toward the wrong OKE

When the lock and attack targets differed, steering could use the attack target’s coordinates. Auto Rotate now reads the lock point while shooting and melee retain their own target. Tests checked target IDs and coordinates with conflicting targets. [Target tests](tools/Validation10.md)

### 4. Stop firing could leave a stale firing state and lose the next burst

Stopping a burst could cancel the remaining rounds while leaving the firing motion active. A firing check could still return true, and the duplicate-command guard could discard a new burst in the same update. Stop firing now ends that motion so the next request can queue. Preparation and cooldown still apply. Tests covered 144 AP stop timings across range, gun sight and directional fire. [Burst tests](tools/Validation11.md)

### 5. Target detection depended on execution order

An OKE running later could detect an earlier OKE starting to fire or jump in the same tick. Reversing the order delayed detection by a tick. This could happen within a team as well as across sides.

The plugin samples actions, shields and locks before any OKE program runs. Target checks share this snapshot. Self checks and target selection stay live. Across 210 directed action checks, all observers detected the new action on the next tick. Heat, coordinates and physics formulas retain their original updates. [Release tests](tools/Validation12.md)

<a id="ja"></a>

## 日本語での導入手順（Windows 11）

日本語UMD版 **ULJM05698 1.01** 用です。仰角・俯角、被弾判定枠、自動旋回、射撃停止と再射撃、ターゲット状態の取得時刻差を修正します。Windows 版 PPSSPP Gold 2.0.2 で検証しました。オフライン専用です。GitHubのアカウント、デバッガ、チート設定は不要です。

### 1. 配布用ZIPをダウンロードする

1. 上の「パッチをダウンロード」を押します。すでに配布用ZIPを入手した方は手順2へ進んでください。
2. GitHubのトップページから探す場合は、右側の「Releases」から [v1.2.0 の配布ページ](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/tag/v1.2.0) を開きます。
3. ページ下部の「Assets」を開き、**EXA-JP-v1.2.0-PRX.zip** をクリックします。

**間違えやすい点**　緑の「Code」→「Download ZIP」や「Source code (zip)」は開発用です。`CarnageHeartEXA-Debugged-main.zip` にはパッチ本体が入っていません。上のリンクから配布用ZIPを入手してください。

### 2. ZIPを展開し、コピー元を開く

1. **Windowsキー + E** でエクスプローラーを開き、「ダウンロード」を選びます。保存先を変更した場合はそのフォルダーを開きます。
2. `EXA-JP-v1.2.0-PRX.zip` を右クリックし、「すべて展開」→「展開」を押します。
3. 展開されたフォルダーで **PSP → PLUGINS** と開きます。
4. `EXACombined` の中に `combined.prx` と `plugin.ini` があることを確認し、一つ上の `PLUGINS` に戻ります。このウィンドウを開いたままにします。

### 3. PPSSPPから貼り付け先を開く

1. 普段遊んでいるPPSSPPを起動します。ゲームはまだ起動しません。
2. ホーム画面で「設定」→「システム」を開き、「プラグインを有効化」にチェックを入れます。
3. 同じ画面の **「メモリスティックフォルダーの場所を開く」** を押します。保存場所を変更する必要はありません。
4. 新しく開いたエクスプローラーを残し、PPSSPPだけを終了します。
5. 新しいウィンドウで `PSP` を開きます。すでに `SYSTEM` や `SAVEDATA` が見えていれば、その場所が `PSP` の中です。
6. `PLUGINS` を開きます。なければ空白を右クリックし、「新規作成」→「フォルダー」で `PLUGINS` を作って開きます。

### 4. EXACombined をフォルダーごとコピーする

1. 貼り付け先に旧版の `EXAElevation` や `EXACombined` があれば、デスクトップなど `PLUGINS` の外へ移動して保管します。ほかのパッチとの併用は避けてください。
2. 手順2のウィンドウで **EXACombined** を一度クリックし、**Ctrl + C** を押します。
3. 手順3で開いたPPSSPP側の **PLUGINS** の空白部分をクリックし、**Ctrl + V** を押します。
4. 次の2ファイルがあることを確認します。説明書のコピーは不要です。

```text
PSP\PLUGINS\EXACombined\combined.prx
PSP\PLUGINS\EXACombined\plugin.ini
```

`PSP\PSP` や `EXACombined\EXACombined` と二重になっていないか確認してください。ISOの保存先や `SAVEDATA` には貼り付けません。

### 5. 起動して適用を確認する

1. PPSSPPを開き、日本語版EXAのISOを選んでタイトル画面まで通常起動します。ゲーム内のロード機能で続きを遊べます。
2. PPSSPP側の `EXACombined` を開き、**F5** で表示を更新します。起動時に `status.txt` が作られます。ZIPには入っていません。
3. `status.txt` の更新日時が今回の起動時刻で、中身が **APPLIED** なら成功です。
4. 表示されない場合はPPSSPPを終了し、配置、プラグイン設定、ゲームの版を確認します。古い `status.txt` があれば別の場所に移してから再起動します。

**ステートロードに注意**　古いステートを読み込むと、APPLIEDの表示が残っていても修正が消えることがあります。自動ステート読込も無効にし、通常起動してゲーム内セーブを使ってください。

### 6. 元に戻す

PPSSPPを終了し、`EXACombined` を `PLUGINS` の外へ移してから通常起動します。ISOやセーブデータを削除する必要はありません。

---

<a id="en"></a>

## English installation guide (Windows 11)

For the **Japanese UMD release ULJM05698 1.01**. The patch fixes projectile elevation and depression, hit bounds, Auto Rotate, Stop firing / immediate reissue and target state timing. Tested on PPSSPP Gold 2.0.2 for Windows. Use offline only. No GitHub account, debugger or cheats required.

### 1. Download the release ZIP

1. Click **Download the patch** at the top. If you already have the release ZIP, skip to step 2.
2. To find it from the GitHub project page, look for **Releases** on the right and open the [v1.2.0 release](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/tag/v1.2.0).
3. Expand **Assets** near the bottom and click **EXA-JP-v1.2.0-PRX.zip**.

**Common mistake** — The green **Code → Download ZIP** button and **Source code (zip)** provide developer files. If your file is named `CarnageHeartEXA-Debugged-main.zip`, it lacks the compiled plugin. Use the download link above.

### 2. Extract the ZIP and find the folder to copy

1. Press **Windows key + E** to open File Explorer. Select **Downloads** or the folder where you saved the ZIP.
2. Right-click `EXA-JP-v1.2.0-PRX.zip`, select **Extract All**, then **Extract**.
3. In the extracted folder, open **PSP → PLUGINS**.
4. Check that `EXACombined` contains `combined.prx` and `plugin.ini`. Go back up one level to `PLUGINS`. Keep this window open.

### 3. Open the destination from PPSSPP

1. Start the copy of PPSSPP you normally use. Stay on the home screen.
2. Open **Settings → System** and check **Enable plugins**.
3. On the same screen, click **Show Memory Stick folder**. Leave the storage location unchanged.
4. Keep the new File Explorer window open and close PPSSPP.
5. In the new window, open `PSP`. If you already see `SYSTEM` or `SAVEDATA`, you are inside `PSP`.
6. Open `PLUGINS`. If it is missing, right-click an empty space, select **New → Folder**, name it `PLUGINS` and open it.

### 4. Copy the entire EXACombined folder

1. If the destination contains an older `EXAElevation` or `EXACombined`, move it outside `PLUGINS`, for example to your desktop. Avoid stacking patches.
2. In the window from step 2, click **EXACombined** once and press **Ctrl + C**.
3. In the PPSSPP **PLUGINS** window from step 3, click an empty space and press **Ctrl + V**.
4. Check for these two files. You can leave the instructions in the extracted folder.

```text
PSP\PLUGINS\EXACombined\combined.prx
PSP\PLUGINS\EXACombined\plugin.ini
```

Check for duplicate folders such as `PSP\PSP` or `EXACombined\EXACombined`. Keep the plugin out of your ISO folder and `SAVEDATA`.

### 5. Check that the patch loaded

1. Open PPSSPP and launch the Japanese EXA ISO normally. Wait for the title screen. You can continue using the game's own load menu.
2. Open the installed `EXACombined` folder and press **F5** to refresh it. The plugin creates `status.txt` at startup. This file is absent from the ZIP.
3. Check that `status.txt` was updated during this launch and contains **APPLIED**.
4. If the check fails, close PPSSPP and verify the folder layout, plugin setting and game edition. Move any old `status.txt` elsewhere before trying again.

**Save states** — Loading an old emulator state can remove the fixes while leaving APPLIED on disk. Disable automatic state loading, start the game normally and use in-game saves.

### 6. Uninstall

Close PPSSPP, move `EXACombined` outside `PLUGINS`, then launch the game normally. Keep your ISO and saves.

## Release and verification

[Release tests](tools/Validation12.md) · [Source](tools/prx12/combined.c) · [Build and RC1 tests](tools/prx12/) · [Install](tools/prx12/INSTALL.md)

- ZIP SHA-256 `ebe419efcf4d905780e291d5ed834b7bf5371ae9fcbea6a97fe11b46df2c5018`
- PRX SHA-256 `fa3de763398f38a0ef97ecd84530379a58fc5f5546e768eea6b52014911b76a3`
- Earlier tests for [v1.1](tools/Validation11.md), [v1.0](tools/Validation10.md) and [v0.4](tools/Validation04.md).

## Evidence and open questions

- [Elevation and weapon coverage](tools/v02-notes.md) · [Depression and Chayka](tools/Depression.md)
- [Controlled projectile miss](tools/HitBoundary.md) · [Collision bounds](tools/Aabb.md)
- [Auto Rotate](tools/Rotation.md) is corrected in v0.4. [Mechanism and controls](tools/RotationFix.md).
- [Earlier findings and input preparation](tools/History.md) · [Body glossary](https://w.atwiki.jp/chex/pages/299.html) · [Weapon names](https://w.atwiki.jp/chex/pages/307.html)

Clone into `<project>/code/`. Game files, saves and raw captures stay private.

## TRACE adoption

TRACE v1.7.2 adopted 2026-12-31T10:16:55.7817272-05:00.
Baseline source snapshot 82067c8e575cda761cd045c66b620c98274f4800.
Reference environment for this work is Windows 11 x64 and PPSSPP Gold
2.0.2 x64. Existing studies are preserved as historical documentation.

<details>
<summary>Historical elevation-only releases and experiments</summary>

## Archived elevation-only patch 0.2

[Download ZIP](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/download/v0.2.0-experimental/EXA-JP-Elevation-0.2.zip) · [日本語の適用手順](tools/Elevation.md) · [Validation and limitations](tools/v02-notes.md)

ZIP SHA-256 `6ccf143250298e228ed1b00572e34c09df0bce72b86262c61fc3b785cfad17b2`

For Japanese UMD ULJM05698 1.01 on Windows PPSSPP Gold 2.0.2 x64.
Use PowerShell 7.2+ in an isolated offline session. From the extracted
folder, check the build with `./Invoke-ExaElevation.ps1 -Port 43892`
at the pre-battle menu, then repeat with `-Apply`. Fully exit to reset.
Never save a patched state or use multiplayer.

The launch update now determines whether the original speed floor
would activate. The normal control retained the original deceleration
and matched over 63 updates. A separate spawn guard clears the marker
before the next projectile inherits the slot. See the validation
report for paired controls, stress fixtures and input requirements.

Historical 0.1 results follow. Use the 0.1 tag to reproduce those tests.

## Experimental JP runtime patch 0.1

[Download the experimental ZIP](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/download/v0.1.0-experimental/EXA-JP-Elevation-0.1.zip) · [v0.1 instructions](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/blob/v0.1.0-experimental/tools/Elevation.md)

ZIP SHA-256 7843b3d2bc5148d63ce32d83fca1d565393598e6c082af7d801ac4383d0c5065

 Windows x64 PPSSPP Gold 2.0.2,
Japanese UMD ULJM05698 1.01, PowerShell 7.2+. Use an isolated offline
session with the local WebSocket debugger enabled. At a pre-battle menu
from the extracted folder run `./Invoke-ExaElevation.ps1 -Port 43892` to check the build.
Repeat with `-Apply` to install in RAM. Fully exit to reset. Do not save
a patched state or use this for multiplayer or replay verification.
A state load can replace the code. A failed write requires a fresh boot.
The installer checks game ID, revision and hashes of the update block
and three vector helpers. It derives relocated instructions from local
memory. No external game files are needed beyond the user's installation.

In the drag path, skip only the horizontal floor when the launch axis
has Y squared above 0.75. For a unit vector this means an absolute
elevation over 60 degrees, after spread. This decision is independent of
the current decelerated velocity. A command of exactly 60 can land on
either side of the boundary. The change applies to all rounds reaching
that path. It is not restricted to a weapon ID. The physical boundary
of all affected weapon types has not been established.

| Paired test | Launch | First displacement, original / patched | Observed 30 Hz updates |
| --- | ---: | ---: | --- |
| AP 76 | 76.051° | 62.716° / 76.067° | 57, vertical velocity unchanged |
| AP 60 | 59.722° | 59.748° / 59.748° | 60 bitwise identical |
| Argon 76 | 76.035° | 76.035° / 76.035° | 18 bitwise identical |
| Three concurrent rounds | −0.367°, +0.541°, −0.304° | unchanged | 27, 26, 29 bitwise identical |

Bitwise comparisons cover sampled previous/current position and velocity
records. They do not imply identical whole battles. The 60-degree AP test
crossed into the speed floor on update four. Its prior regression is gone.
The installer also reproduced the high AP correction and refused a second
application. Extreme depression, pellets, splits, unusual speed modifiers,
long flights, other builds and hardware remain unverified. Changed hits can
desynchronize replays and multiplayer.

For private replication, reload the same pre-shot state before each run,
with the Rusty Nail setup in the historical notes. Use the local package helper named
Capture-ElevationPair.ps1 with -OutputDirectory pointing outside the repo,
-Node set to the live first projectile node (16 bytes before the previous
position), -Trial set to a label with suffix 0 for original or 1 for
patched, and -Test only for suffix 1. The helper restores the original
block after the trial. Use normal (60 AP, 60 steps, 24500 us), ap76long
(76 AP, 57 steps, 33000 us), bm76 (76 Argon, 18 steps, 33000 us). Supply counts via -Steps and time intervals via -Interval.
Node addresses were 0x094ECEF0, 0x094EF2F0 and 0x094ECEF0 respectively
in these allocations. Do not assume fixed addresses in new runs. Run
the numbered elevation validator with the private directory as its sole
argument. Python 3.9+ standard library. No random draws in analysis.
Exact reproduction requires the private starting states and captures.
The patch module SHA-256 is 6f30d2ed263cbdfd2dad794468a52a25dbef5518a1b6fc6a511ee72517e12c69. No independent hardware or native build comparison was performed.

Two acquisition attempts timed out and an initial 60-degree pair missed
update 27. All three were excluded. The 76-degree AP test requested 60
steps and observed 57 consecutive active steps. No later steps are scored.
The three near-horizontal rounds are secondary observations in the same
fight. No population miss rate or universal compatibility is claimed.


## Cross-weapon validation of v0.1

Same isolated JP setup and released patch, Rusty Nail W1 directional
fire. The prediction was that rounds sharing the drag path would improve
above the gate, with pellets classified after spread and fragments
requiring separate checks. Paired trials reloaded the same private
pre-shot state. Each row pairs the same first-update time, owner zero,
projectile type, pool slot and exact birth vector. Primary origins must
match. All 16 fragment origins moved with their corrected parent.
The shorter preliminary burst window is excluded to avoid double counting.

| Command and ammunition | Observed | Selected and improved | Max selected error (degrees) |
| --- | ---: | ---: | ---: |
| 76° 185 mm cannon | 1 | 1 | 0.0141 |
| 76° F8 | 8 | 8 | 0.0281 |
| 76° F10 | 10 | 10 | 0.0317 |
| 76° F12 | 12 | 12 | 0.0257 |
| 76° Molecule Explosive parent | 4 | 4 | 0.0204 |
| 76° fragments | 16 | 9 | 0.0385 |
| 60° F8 | 8 | 4 | 0.0355 |

Errors are absolute differences between launch elevation and the first
measured displacement angle. Maxima are rounded up. All 48 selected
projectiles improved. All 11 others retained their initial velocity
vectors. The largest residual was an unselected F8 pellet at 58.09546°
that traveled at 57.38976° in both runs. The angle-only gate can miss
cases. This does not determine the cause of that residual. No universal
threshold, population frequency or full-flight equivalence is claimed.
The 59 observations include correlated pellets and fragments.

For replication, use tools/Capture-WeaponWindow.ps1 with -Interval 24500,
-OutputDirectory outside the project and -Trial equal to the label plus
0 for original or 1 with -Test for patched. Use -Steps 34 for c185 and
f8, 32 for f10, f12 and f8low, 104 for burst. Restore before each run.
The first projectile pool must be in the 128 KiB window at 0x094e0000.
Each birth must have age 1/30 s. The numerical validator takes the
private directory as its sole argument and checks displacement against
velocity/30 within 0.0001 game units. No game data is distributed.

## 300-second endurance pair

Six Rusty Nails, 550 F8 shells each, W1 directional fire at +60°.
Both runs reached a draw with all six surviving at 100% team durability.
Both used the same private checkpoint at the start of a 300-second test.
The debugger sampled the full pool about once per second during continuous
execution, with no cursor edits. Japanese UMD 1.01 and PPSSPP Gold 2.0.2.

| Metric | v0.2 | Original |
| --- | ---: | ---: |
| Samples with live rounds | 305 | 304 |
| Highest sampled occupancy | 275 | 272 |
| Slots observed | 1280 | 1280 |
| Observed cursor wraps | 18 | 18 |
| Same-shot marker checks | 50452 | 50198 |

No observed freeze, occupancy discrepancy, invalid marker, marker change
within a tracked flight or nonfinite position, axis or velocity. The
patched run included 4202 observations of a marked slot later seen with
a different unmarked round. Counts are sampled, not exhaustive. Equal
outcomes do not establish equal trajectories or long-term stability
outside this fixture. Draw screens were verified locally.

Restore before each arm. Use tools/Capture-Endurance.ps1 with -Duration
305, -Trial allp with -Test and allc without it. This capture assumes
the same pool location. Run the endurance validator on their parent
directory. The pool was released on the results transition. The script
verified the original update block after restoration. Earlier setup
attempts excluded a debugger screenshot error, an allocation mismatch
and two early victories with different rosters. No partial run counted.

</details>
