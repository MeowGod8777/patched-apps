# IG／Threads 更新工具與實機紀錄

**下次更新先讀：[IG／Threads 更新與腳本維護手冊](IG_THREADS_UPDATE_RUNBOOK.zh-TW.md)。** 已整理成功流程、原始碼入口、每次要同步的版本／hash／簽章／補丁參數、Root 管線安裝、mksh 相容性、互跳驗收及完整清理規則。以下各舊版本保留重現紀錄；不能把未修改的 OneKey 0.1.1 安裝分支直接當成新版可用入口。

供 V2329A / OriginOS 7 / Android 17 / user 0 透過 Shizuku Runner 執行。
沿用既有非 Root Piko APK 路線：使用已下載的原版檔案在手機本機修補、以原 build key 簽章、直接覆蓋安裝並開啟原生 Floating tab bar。

## 目前狀態：新版 IG、浮動底欄與 Threads 跳轉已完成

2026-12-04 V2329A 實機回報已確認：bootstrap 四份資產雜湊、原版 IG 456 / 386214534 辨識、與 R8 的原簽章比對、14 項 explicit patches（56 dependency closure）、新成品簽章／package／version 驗證均通過。

初次更新成品（Threads 修正前）SHA-256：`65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055`。
歷史成品路徑：`/sdcard/Download/IG_Piko_OneKey/20261204_113141/Instagram_456.0.0.53.78_Piko_3.12.0-dev.7.apk`。

**目前已安裝成品** SHA-256：`d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3`。
當時另存於手機：`/sdcard/Download/IG_Piko_ThreadsFix/20261204_140312/Instagram_456_Piko_ThreadsFix_v0.1.apk`；此 Download 副本之後已完整清理，已安裝 APK 仍保留。
2026-12-04，0.1.2 + mksh 原地改名修正完成單點修補、驗簽與 Android 安裝 `Success`；使用者確認個人頁 Threads 入口與貼文「都可以跳轉了」。此問題 **DEVICE PASS／CLOSED**，已完成裝置不需重跑腳本。

2026-12-04 使用者回報，修正後的接續腳本已完成：

```text
[IG Resume] 沿用已完成 APK；Root 安裝，輸入／輸出使用管線。
Success
[IG Resume] Android 已回報 Success，接續底欄設定。
FLOATING_TAB_FLAG_APPLIED 126024::12=enable
[IG Resume] 完成，請開啟 IG；實際底欄外觀仍需在 App 確認。
```

| 項目 | 目前證據與狀態 |
| --- | --- |
| 目標成品 | IG 456.0.0.53.78 / build 386214534，Piko 3.12.0-dev.7 + Threads signer helper 修正；目前 SHA-256 為上述 `d3201f...` |
| 覆蓋安裝 | DEVICE PASS：`pm install -r --user 0 -S SIZE -- -` 經管線執行，exit 0 且 Android 明確回報 Success |
| 底欄設定 | DEVICE PASS：先前暫存 XML 已寫入 App preferences，腳本回報 `126024::12=enable` 已 APPLIED |
| 資料處理 | 流程未解除安裝或清除 IG 資料；登入與資料內容未另外驗收 |
| 浮動底欄 | DEVICE PASS：使用者已確認「底部有浮動欄位」；玻璃透明／模糊程度沒有另外確認 |
| IG → Threads | DEVICE PASS／CLOSED：單點 signer helper 修正已安裝；使用者確認個人頁入口與貼文皆可跳轉 |
| 其他日用項目 | Homecoming 相容性、其他 deep link 等未另外驗收 |
| 完整單檔腳本 | 本次成功路徑為 0.1.1 修補 + 修正後接續安裝（與 0.3 相同）+ 0.1 的 flags 分支；未修改的 0.1.1 舊安裝分支不因此視為通過 |

安裝、寫旗標、浮動底欄外觀與 IG → Threads 的兩種入口皆已確認。詳見 [互跳 regression 結案紀錄](IG_Threads_Regression_20261204.md)；修法沿用 HushGram same-key signer 原理，實機結果已補齊。

## Threads 更新：455 已覆蓋安裝，IG 互跳 DEVICE PASS

使用者已重新要求先更新 Threads。已在此處對原版 455.0.0.55.72 / 512508369 完整套用 HushThreads 0.0.18 的 21 項預設補丁、以原 repo build key 簽名、獨立驗簽並保留原正式包名。產物 `Threads_455.0.0.55.72_Hush_0.0.18_iQOO12Pro.apk`，SHA-256 `6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510`。完整 APK 已交付準備，不需手機再解 JVM 或跑補丁。

本機已透過 [Threads_Hush_455_Install_v0.1.sh](Threads_Hush_455_Install_v0.1.sh) 完成安裝，實機工作 `/sdcard/Download/Threads_Hush_OneKey/20261204_151240` 回報 `Success`、`THREADS_INSTALL_VERIFIED version=455.0.0.55.72 build=512508369` 與 `IG_UNCHANGED`；使用者確認按鈕、貼文「都可以跳轉」。**手機目前為 Threads 455 + HushThreads 0.0.18，更新與這兩個入口 DEVICE PASS。** 詳見 [Threads 455 更新紀錄](Threads_Hush_455_UPDATE.md)。

重現入口：下載成品 APK 與腳本到 Download，執行 `su -c 'sh /sdcard/Download/Threads_Hush_455_Install_v0.1.sh'`。已完成裝置不需重跑。修正前 Threads APK／hash 與 install log 原保留於上述 15:12 目錄，之後已依使用者要求，與本次下載 APK／腳本一起由完整清理 v0.2 移除。

## IG → Threads 修法與接續腳本（已完成裝置不需重跑）

本機成功路徑為 0.1.2 + [原地修正指令](IG_Piko_ThreadsFix_v0.1.2_MKSH_RUN.txt)：把現有 loader 的 `hash` 名稱改為 `ig_sha256`，沿用既有 payload；完整 payload／APK 校驗保持不變。mksh 的預設 `hash` alias 會優先於同名函式，先前 Linux `sh` 測試漏掉這個差異。此接續入口只供仍停在舊 hash guard 的裝置；本機已完成，不要再套用。

全新入口為 `IG_Piko_ThreadsFix_v0.1.3.zip`，搭配 [整段執行指令](IG_Piko_ThreadsFix_v0.1.3_RUN.txt)。外層 SHA-256 `f1d4865d18b88e6ebbc5fae2bea1129e1d53ae865d3b4349d49383485685ca7c`，109,437 bytes；使用不同名的校驗函式。內層二進位 payload 與 0.1.2 逐位元組相同，沒有更改 Java／DEX 修法。入口仍先核對外層 ZIP、自動解壓並明確傳入 `IG_THREADS_PAYLOAD`。

歷史失敗：0.1.0 在舊下載成品 guard 停止；0.1.1 和未修正的 0.1.2 在工具 hash guard 停止，當時尚未修補／安裝。0.1.2 實機外層 ZIP SHA-256 正確、payload 為正確的 104,755 bytes，但兩項內層 `hash` 呼叫都回空值。已用實際 mksh R59c 重現「直接 sha256sum 正確、同名函式呼叫空值且 exit 0」；AOSP mksh 原始碼與 alias 優先順序測試也吻合。改名後實機 legacy 檔與 payload 完整 SHA-256 均吻合，安裝與兩種互跳入口均通過。0.1.3 與成功路徑的 Java payload 相同且通過離線 Shell 測試，但其整份封裝入口沒有另外在手機重跑。

0.1.2 沿用 0.1.1 的 installed-source 路線：直接查詢 user 0 已安裝的 IG，複製為本次 snapshot、另存 Download 備份及 SHA-256。來源與已安裝檔案必須保持相同；再核對 IG 456.0.0.53.78 / build 386214534、雙方既有 build key、精確 Piko helper fingerprint、輸出驗簽與 ZIP 保留。舊 `65eab2...` 只作歷史資訊。此次沒有再改動 helper／DEX 修補邏輯；所有 preference／浮動底欄設定不改。

腳本已內附原先核對過的 helper／ART bootstrap 與本 repo 公開追蹤的原 build key，不產生新 key，也不再要求某個日期的舊工作目錄。先搜尋、驗證並重用既有 JVM；若已清掉，才從已下載或已安裝的**原版 Morphe Manager 2.10.2 APK**重建 JVM（該階段 180 秒上限）。單點修補階段 300 秒上限；仍不重做 14 項完整 Piko 補丁。

本次當時的備份為 `Download/IG_Piko_ThreadsFix/20261204_140312/before_Instagram456_Piko.apk` 與 `before.sha256`，hash 為上述 `65eab2...`。程式保留 `run-mksh-fixed.sh --rollback`／0.1.3 `run.sh --rollback` 分支，恢復前核對 metadata、原 key、hash 和原 Piko helper；恢復功能未另外於手機驗收。**這些手機備份及執行腳本之後已由完整清理移除，不能再從該路徑執行恢復。** APK 備份不等於 App 資料備份，也不保證跨版本降版可用。

## 更新後清理

**目前應使用完整清理 v0.2**：[IG_Threads_Update_Cleanup_v0.2.sh](IG_Threads_Update_Cleanup_v0.2.sh)。使用者已確認 IG 456／Threads 455 與互跳均正常，並重新明確要求清理兩者更新相關檔案。v0.2 會包含前次刻意留下的原版安裝包、Morphe 下載 APK、補丁、已知公開 repo key、成功 APK、備份、紀錄、腳本與工作目錄；先核對目前已安裝的兩個成品，刪後重新掃描及回報數量。詳見 [完整清理範圍與驗證](IG_Threads_FULL_CLEANUP_20261204.md)。**手機已回報 v0.2：`REMOVED_ITEMS=10`、`REMAINING_MATCHES=0`、`CLEANUP_COMPLETE`，且 `INSTALLED_IG_THREADS_UNCHANGED`。完整清理 DEVICE PASS；本次更新、互跳與已辨識更新檔的清理均完成，不需重跑。**

下文是前次部分清理的歷史紀錄；其中「保留」只指當時的結果，所列下載、成品、備份及 log 之後均已由完整清理移除，不是目前保留規則。

`IG_Piko_Cleanup_20261204.sh`／`IG_Piko_Cleanup_20261204_RUN.txt` 只清除這次 2026-12-04 的 IG 工作目錄、JVM cache、失敗輸出與已知版本的 OneKey／Resume／ThreadsFix 腳本及封包。先檢查工作鎖和成功 APK 的完整 SHA-256；檢查失敗就不清理。

保留 `/sdcard/Download/IG_Piko_ThreadsFix/20261204_140312`，其中包含已驗證的成功 APK、修正前備份與最後紀錄；原始下載檔、Morphe、補丁、簽章檔、其他日期工作及已安裝 App／資料均不改動。實際 mksh 的暫存目錄測試已驗證刪除範圍，以及錯 hash、缺少成品、兩種工作鎖均能在刪除前停止。**2026-12-04 使用者已執行本文貼上的清理指令並回報 `CLEANUP_DONE`，成功結果／備份／紀錄保留於上述目錄；收尾清理 DEVICE PASS。** 沒有另外採集回收空間數字。

今天的 IG 工作目錄與 JVM cache 已清除，後續建置不要再假設舊 cache 仍存在；原版 Morphe Manager 下載檔也已於之後的完整清理移除，未來建置需重新取得相應輸入，不能假設舊檔仍在。成功成品已安裝於 App 自己的安裝目錄，不依賴這些工作檔執行。該次 IG 清理本身沒有更新 Threads；後續 15:12 已另行完成 Threads 455 更新。

Threads 更新選項與過程見 [2026-12-04 版本評估](Threads_Update_Assessment_20261204.md)；手機目前已是經安裝和 IG 互跳驗收的 HushThreads／Threads 455。

## 已解決的安裝問題與接續路徑

以下保留失敗與修正過程供重現；不是目前仍待安裝的狀態。

先前 Root `pm install -r <path>` 與隨後 uid 2000 Shell 串流安裝均回報 `cmd: Failure calling service package: Failed transaction (2147483646)`，屬服務呼叫／傳輸失敗；不能把這筆紀錄解讀為簽章衝突、IG 不相容，或已完成安裝。當時 Floating tab flag 只完成 STAGED，尚未 APPLIED。

**不要為了重試安裝而重新解壓和修補。0.1 接續版的強制 uid 2000 限制沒有足夠依據；那是腳本自行設定的 guard，不是 Android 要求。** 使用者降權後仍出現相同錯誤，已無法將失敗歸因於 Root 身分。

0.2 實機越過原本 Binder 錯誤，進入 `PackageManagerShellCommand.makeInstallParams`，但出現 `IllegalArgumentException: Unknown option -`。原因是指令把 stdin 的 `-` 直接放在選項後，漏了結束選項解析的 `--`；這是腳本參數錯誤，並非新證據顯示 Root 或 APK 不相容。該次安裝尚未成功、flag 尚未套用。

`IG_Piko_ResumeInstall_v0.3.sh` 只在 0.2 安裝參數增加 `--`，完整安裝指令為 `pm install -r --user 0 -S SIZE -- -`。仍沿用既有 APK 與 v0.1 的 `--finish-flags` 分支，不重跑解壓或修補。已下載 0.2 的使用者不需再下載，可在 Runner 直接修正副本並執行：

```sh
su -c '
sed "s/ - 2>/ -- - 2>/" /sdcard/Download/IG_Piko_ResumeInstall_v0.2.sh > /data/local/tmp/IG_Piko_ResumeInstall_fixed.sh &&
sh /data/local/tmp/IG_Piko_ResumeInstall_fixed.sh
'
```

也可直接下載 0.3 至 Download，執行 `su -c 'sh /sdcard/Download/IG_Piko_ResumeInstall_v0.3.sh'`；保留已下載的 v0.1 接續腳本供底欄設定使用。

0.3 仍先核對上述成品 hash；安裝時用 `OUTPUT=$(cat APK | pm install -r --user 0 -S SIZE -- - 2>&1)`，讓 `pm` 的 stdin/stdout/stderr 全部接管線，取得結果後才由 Shell 寫紀錄檔。Android 同時回報 exit 0 和獨立的 Success 行後，才以既有臨時 Root 套用先前的單一底欄 flag。全程不解除安裝、不清資料、不重跑 patcher。

AOSP `cmd.cpp` 在 `IBinder::shellCommand` 中同時傳入 in/out/err，該交易失敗時才輸出本次錯誤。前兩條安裝路徑均直接將 stdout/stderr 導向 Download log；這是兩者未因換 UID 而改變的共通點，但目前**尚無手機端 AVC／Binder 紀錄證明這就是根因**。可比對 [AOSP cmd.cpp](https://android.googlesource.com/platform/frameworks/native/+/refs/heads/main/cmds/cmd/cmd.cpp) 與 [APatch 原始回報 #1324](https://github.com/bmax121/APatch/issues/1324) 的相同錯誤及 stdio 差異；後者是其他裝置的重現，不能代替 V2329A 實測。

前次測試只驗證管線與 byte sink，漏驗 Android 參數解析，無法代表安裝指令有效。此次加入原始 [AOSP BasicShellCommandHandler](https://android.googlesource.com/platform/frameworks/libs/modules-utils/+/refs/heads/main/java/com/android/modules/utils/BasicShellCommandHandler.java)（blob `32e6f792ad886aa348d4902c5fd402b3580d0007`），編譯完整原始類別、只替換 Binder/Log 外部依賴。取腳本實際 argv 驗證：0.2 可重現 `Unknown option -`，0.3 在 `--` 後留下位置參數 `-`。`PackageManagerShellCommand.doRunInstall` 將該值視為 stdin；此處並未模擬或驗收 Android PackageManager 安裝本身。

另驗證修正副本與 0.3 逐位元組相同、shell 語法，以及 fd 0/1/2 全為管線、stderr 捕捉、APK 位元組完整、含空白路徑、拒絕非零 exit 的假 Success 和 exit 0 的 Failure。之後使用者已回報 Android 安裝 Success、flag APPLIED，並確認浮動底欄出現；玻璃透明／模糊程度未另外驗收。

## 下載與執行

本節保留原始建置入口。此次裝置已完成建置及接續安裝，不需重跑。0.1.1 的舊安裝分支仍需上節已驗證的接續修正。

下載本目錄的 `IG_Piko_OneKey_v0.1.1.sh` 到 `/sdcard/Download/`。
在 Shizuku Runner 貼上：

```sh
su -c 'sh /sdcard/Download/IG_Piko_OneKey_v0.1.1.sh'
```

需要目前已取得的臨時 Root，以及 KernelSU/Magisk 提供、提供基本檔案操作的 BusyBox（不再使用 BusyBox 的 XZ 解碼器）。
腳本不安裝新的 Root／Zygisk／LSPosed 模組，不重開機，不解除安裝 IG、不清除其資料。
修補過程需保持 Runner 執行；輸出與紀錄在 `Download/IG_Piko_OneKey/<時間>/`。

以下四份下載檔案放在 Download 或其下一層資料夾即可；檔名有 `(1)` 不影響 SHA-256 辨識：

| 檔案 | 版本／條件 |
| --- | --- |
| Morphe Manager APK | 2.10.2，官方原始附件；未安裝也可 |
| Piko `.mpp` | 3.12.0-dev.7 |
| 原版 IG APK/APKM/APKS/XAPK | 456.0.0.53.78、arm64、versionCode 386214534；原版 Meta 簽章 |
| `ks.keystore` | 本專案原來公開追蹤的 upstream build key；不是手機 Morphe 自行產生的新 key |

這不是已修補的 IG APK，而是本機建置腳本。它沒有網路下載步驟。

## 執行行為

1. 核對裝置、user、空間與 BusyBox；逐一核對 Manager、Piko、keystore 的完整 SHA-256。
2. 以內附 XZ for Java 1.10 解碼器在 Android ART / app_process 解開原始 arm64 JVM 與 patcher host；支援 ARM64 BCJ，逐一驗證四份產物的 size 與 SHA-256。每 8 MiB 輸出進度，啟動準備有 180 秒上限；不修改 Morphe App 資料。
3. 在 Download 中用 manifest 辨識 IG 456 / 386214534；bundle 的所有 APK splits 都驗證 Meta 原簽章，避免把已修補 APK 再修補。
4. 核對目前已安裝 IG 的簽章與原 build key 相同，再載入 Piko、核對 14 項 explicit patch 及 `originalSignersPatch` dependency。
5. 以官方 `PatchRequest` / `HostCommand` JSON 協定執行原始 host；要求 14 項成功、正確完成事件與無失敗，不能只靠程序 exit 0 判定成功。
6. 核對修補期間既有 APK 未改動；簽章、重新驗證 package/version/build/signature。
7. 保存舊 APK（含 splits）與新成品；以 `pm install -r` 更新。Android 若拒絕，不改採解除安裝或簽章繞過。
8. 停止 IG，保留既有 shared preferences 的其他值，只把 `126024::12` 寫成 `enable`，並維持 App UID 和目錄 SELinux categories；沒有 flag catalog 時補入該 tag 的固定原始 catalog。
9. 開啟 IG。腳本能確認的是 APK 安裝及 flag 寫入；本機使用者已確認浮動底欄畫面，Homecoming 相容性和玻璃透明效果仍待真機確認。

若檔案、原版版本、簽章或補丁不符，會停止並輸出 `STOP` 與紀錄目錄。正式安裝前不會清除、移除或覆蓋原 IG。
若 Android 已回報安裝成功、後續 flag 寫入才失敗，會明確顯示「新版已覆蓋安裝」；這時可在 Piko → Recommended flags 手動開 Floating tab bar。

## Patch 遷移

保留 R8 原功能的 11 項仍存在補丁，加上 Add settings、Unlock developer options、Recommended flags，共 14 項；未選 Clone。
上游已移除的 Unlock Plus benefits 不再選取。**修正先前的遷移判斷：`originalSignersPatch` 不是舊 `Validate links` 的完整跨 App 替代。** 新版 helper 僅在 `PackageInfo.applicationInfo.uid == Process.myUid()` 且 package 一致時回傳 IG 原始證書；其他 App（包括一般獨立 UID 的 Threads）回傳 null。舊 helper 則對包括 `com.instagram.barcelona` 在內的 Meta package 名單處理 AppIdentity trust。這是已確認的原始碼差異，尚未證明就是本機跳轉錯誤的觸發路徑；不得將依賴存在或 14 項 patch 成功等同於跨 App 跳轉通過。

## 簽章相容性

`ks.keystore` 是此 repository 原本就公開追蹤的 upstream BKS build key，SHA-256 為
`a399c9779776fd78c5a435c3d311196cee87fadea22756b54a4fdf977924a551`。
實際證書 SHA-256 為
`7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c`。

Manager 的 shrunk host 不含 BKS provider mappings，因此 build-time 將這份既有公開 key 原樣轉成 PKCS12，放入小型 helper；沒有產生新簽章。輸入 BKS 的 hash 以及手機目前 IG 的證書都必須通過，才允許使用此相容格式。
`resources/compat-signing.p12.b64` 是這份公開 key 的格式轉換，沒有任何使用者私有 keystore。

## 0.1.0 啟動失敗與 0.1.1 修正

2026-12-04 使用者實機回報：`unxz: corrupted data`，發生在 JVM bootstrap，尚未執行 IG 修補或安裝。0.1.0 不可列為日用可用。

原始 `arm64-v8a.zip.xz` 的 filter chain 為 ARM64 BCJ + LZMA2（32 MiB dictionary）及 CRC64。BusyBox 1.36.1 的 BCJ decoder 不含 ARM64 filter，會以 unsupported filter 拒絕有效資料。手機 BusyBox 的確切版本未採集，但錯誤與此相容性邊界一致。0.1.0 原測試只驗證桌面解壓，漏驗手機 bootstrap decoder。

0.1.1 將完整解碼器編譯成 Android DEX 並內嵌於同一腳本，先由系統 ART 啟動，因此不需要先有 Java/JVM，也不依賴 BusyBox XZ 支援。已用**同一份原始 Manager APK**完整解開全部三個 XZ assets、核對全部四份結果 size/SHA-256，並補做 truncated stream / zip traversal / 錯誤 APK 拒絕檢查。2026-12-04 手機回報 ART bootstrap、arm64 JVM、全部 14 項修補與簽章驗證已通過；其後修正的接續安裝、flag 寫入與浮動底欄外觀亦已確認。

## 離線驗證範圍

- 18 項測試：實際 APK manifest／簽章驗證、真實 Piko 14 項選取與 signer dependency、BKS→PKCS12 證書一致與 APK 重簽驗證、不同舊簽章／錯誤 package／錯誤 build／假下載頁拒絕、未完成或失敗事件拒絕、XML 保留／重複執行／拒絕外部實體。
- 實際 Manager host：在桌面 JVM 透過相同 JSON 協定跑無補丁 APK 寫出路徑，確認 `finished/failure=null` 並產生可解析 APK。
- shell 語法、內嵌 payload／helper／DEX 解碼與雜湊已檢查；0.1.1 新 bootstrap 已解出原始 Manager 全部 runtime assets，四份輸出均比對 SHA-256。
- V2329A 已實測通過 arm64 JVM、IG 456 的 14 項修補與簽章驗證、修正後接續安裝（與 0.3 相同）、底欄 flag 寫入與浮動底欄外觀。其後 IG → Threads 的 signer helper 單點修正亦完成驗證／安裝，個人頁入口與貼文皆可跳轉，DEVICE PASS／CLOSED。

## 重建與測試

需 Java 21+ 的 compiler/jar modules；bootstrap 編譯另需 `vendor/xz-1.10.jar` 與 Google 的 `vendor/r8-8.3.37.jar`。準備 `vendor/morphe-manager-2.10.2.apk`，將其 `assets/jvm/patcher-host.jar.xz` 解開成 `vendor/host.jar`。
保留此目錄的 resources，執行 `python3 build_onekey.py` 即可重建同一組 Java source 與 shell template。
測試另需原 `vendor/ks.keystore` 與 `vendor/patches-3.12.0-dev.7.mpp`，以 `tests/OneKeyTests.java` 執行。
`src/ConvertPublicKey.java` 僅用於 build-time 的公開 BKS 轉換，需 Bouncy Castle；手機不需額外 Java、Termux 或 Bouncy Castle 下載。

## 上游來源

- [Morphe Manager 2.10.2](https://github.com/MorpheApp/morphe-manager/releases/tag/v2.10.2)，引擎、JVM 及 Android frameworks 由使用者已下載的 APK 讀取；本腳本未重打包或替換它們。
- [HostMain / HostCommand / PatchRequest](https://github.com/MorpheApp/morphe-manager/tree/v2.10.2/patcher-core/src/main/kotlin/app/morphe/manager/patcher)，是此次 interop 的固定版本。
- [Piko dev.7](https://github.com/crimera/piko/releases/tag/v3.12.0-dev.7)，補丁另由使用者原始 `.mpp` 讀取。
- [Piko 固定 catalog](https://github.com/crimera/piko/blob/v3.12.0-dev.7/docs/mappings/piko_recommended_flags_v3.json) 與 [Instagram 原始證書](https://github.com/crimera/piko/blob/v3.12.0-dev.7/extensions/instagram/src/main/java/app/morphe/extension/instagram/utils/InstagramSignature.java)。catalog 為 Piko 原始資料，依其 GPL-3.0 授權及 NOTICE 使用。

原本 `config.toml` 的自動建置 targets 未在這次手機更新流程中改動；不能把它當作手機目前安裝版。V2329A 的最新日用基線以上方狀態表與根目錄 `IQOO12PRO_PATCH_STATUS.zh-TW.md` 為準。

XZ bootstrap 來源：[XZ for Java](https://tukaani.org/xz/java.html)、[1.10 Maven artifact](https://repo.maven.apache.org/maven2/org/tukaani/xz/1.10/)、[BusyBox 1.36.1 BCJ decoder](https://github.com/mirror/busybox/blob/1_36_1/archival/libarchive/unxz/xz_dec_bcj.c)。XZ upstream 的 license 資料隨內嵌 payload 保存。
