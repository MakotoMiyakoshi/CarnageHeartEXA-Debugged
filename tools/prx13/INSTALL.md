# Carnage Heart EXA Debugged v1.3 RC1

**[パッチをダウンロード / Download the patch — EXA-JP-v1.3.0-rc1-PRX.zip](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/download/v1.3.0-rc1/EXA-JP-v1.3.0-rc1-PRX.zip)**

[日本語](#ja) · [English](#en) · [GitHub Releases](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/tag/v1.3.0-rc1)

**試験版です。v1.2の五修正に加え、エッグノッグとニーズヘッグの通常左後退を補完します。待機姿勢と装備に元々ある左右差は残ります。旧版は先に取り外してください。ステートを使わず通常起動してください。相手の動作を検出するタイミングや戦闘結果が変わります。**

**Test build. Adds normal back-left movement on Eggnog and Nidhogg to all five v1.2 fixes. Native rest and equipment asymmetry remains. Remove the previous plugin first. Boot fresh without savestates. Target detection timing and battle outcomes may change.**

<a id="ja"></a>

## 日本語での導入手順（Windows 11）

日本語UMD版 **ULJM05698 1.01** 用です。仰角・俯角、被弾判定枠、自動旋回、射撃停止と再射撃、ホーム・アウェイ間のターゲット状態の取得時刻差を修正します。Windows 版 PPSSPP Gold 2.0.2 で検証しました。オフライン専用です。GitHubのアカウント、デバッガ、チート設定は不要です。

### 1. 配布用ZIPをダウンロードする

1. 上の「パッチをダウンロード」を押します。すでに配布用ZIPを入手した方は手順2へ進んでください。
2. GitHubのトップページから探す場合は、右側の「Releases」から [v1.3.0-rc1 の配布ページ](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/tag/v1.3.0-rc1) を開きます。
3. ページ下部の「Assets」を開き、**EXA-JP-v1.3.0-rc1-PRX.zip** をクリックします。

**間違えやすい点**　緑の「Code」→「Download ZIP」や「Source code (zip)」は開発用です。`CarnageHeartEXA-Debugged-main.zip` にはパッチ本体が入っていません。上のリンクから配布用ZIPを入手してください。

### 2. ZIPを展開し、コピー元を開く

1. **Windowsキー + E** でエクスプローラーを開き、「ダウンロード」を選びます。保存先を変更した場合はそのフォルダーを開きます。
2. `EXA-JP-v1.3.0-rc1-PRX.zip` を右クリックし、「すべて展開」→「展開」を押します。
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

For the **Japanese UMD release ULJM05698 1.01**. The patch fixes projectile elevation and depression, hit bounds, Auto Rotate, Stop firing / immediate reissue and target state timing across sides. Tested on PPSSPP Gold 2.0.2 for Windows. Use offline only. No GitHub account, debugger or cheats required.

### 1. Download the release ZIP

1. Click **Download the patch** at the top. If you already have the release ZIP, skip to step 2.
2. To find it from the GitHub project page, look for **Releases** on the right and open the [v1.3.0-rc1 release](https://github.com/MakotoMiyakoshi/CarnageHeartEXA-Debugged/releases/tag/v1.3.0-rc1).
3. Expand **Assets** near the bottom and click **EXA-JP-v1.3.0-rc1-PRX.zip**.

**Common mistake** — The green **Code → Download ZIP** button and **Source code (zip)** provide developer files. If your file is named `CarnageHeartEXA-Debugged-main.zip`, it lacks the compiled plugin. Use the download link above.

### 2. Extract the ZIP and find the folder to copy

1. Press **Windows key + E** to open File Explorer. Select **Downloads** or the folder where you saved the ZIP.
2. Right-click `EXA-JP-v1.3.0-rc1-PRX.zip`, select **Extract All**, then **Extract**.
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
