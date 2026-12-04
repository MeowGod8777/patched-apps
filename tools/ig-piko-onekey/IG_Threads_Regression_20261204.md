# V2329A：IG 更新後的 Threads 互跳問題

日期：2026-12-04（Asia/Taipei）

狀態：**CLOSED／DEVICE PASS**。0.1.2 + mksh 原地改名修正已完成安裝，使用者確認 IG 的 Threads 個人頁入口與貼文「都可以跳轉了」。不代表另外驗收反向 Threads → IG 或未測入口。

後續更新：同日 15:12 已將 Threads 由 Chiggi／434 覆蓋更新至 HushThreads 0.0.18／455.0.0.55.72，IG APK hash 不變，使用者再次確認按鈕與貼文都能跳轉。現行 Threads 基線為 455，見 [更新實機紀錄](Threads_Hush_455_UPDATE.md)。下文 434 為 IG 單點修正當時的基線。

後續完整清理也已實機通過：v0.2 移除 10 個項目，剩餘匹配 0，兩個已安裝 APK hash 未變。下文記錄的手機下載成品、備份與 log 目錄已刪，不能再當成仍存在的來源；已安裝 App 本體未刪。完整清單見 [清理 receipt](IG_Threads_Full_Cleanup_Receipt_20261204.json)。

## 2026-12-04 14:03 實機結案

成功路徑為已下載的 0.1.2 ZIP + `IG_Piko_ThreadsFix_v0.1.2_MKSH_RUN.txt`；沒有要求重新下載或重跑 14 項 Piko 補丁。Job：`/sdcard/Download/IG_Piko_ThreadsFix/20261204_140312`。

| 項目 | 實機證據 |
| --- | --- |
| mksh 改名後校驗 | legacy 0.1.1 檔 151,919 bytes、SHA-256 `cd8b72ce1f529ac7d5519dbc427ece22bca1e6a8128bb0bfdc5faf3564f86673`；binary payload 104,755 bytes、SHA-256 `01c0f208a32d57103ae696ad6ba4e47550ad407f66508d63f78bd3389afb3c8e` |
| 來源與備份 | 已安裝 snapshot SHA-256 `65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055`；備份建立，`historical_hash_match=true` |
| JVM | 找到並重用已驗證 cache，未重建 |
| Threads 實際安裝版 | `com.instagram.barcelona`、434.0.0.41.74、build 510406907、minSdk 28、split=null；signer SHA-256 `7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c` |
| DEX | `classes35.dex`；`SINGLE_HELPER_DEX_VERIFIED original_body=preserved classes_added=1` |
| Archive／驗簽 | `ARCHIVE_VERIFIED unchanged_raw_entries=25825 stored_aligned=8242`；`THREADS_FIX_APK_VERIFIED` |
| 新成品 SHA-256 | `d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3` |
| 覆蓋安裝 | Android 回報 `Success`，腳本接續回報候選已安裝 |
| 功能驗收 | 使用者確認先前失敗的個人頁 Threads 入口與貼文均可跳轉 |

已保存新成品：`/sdcard/Download/IG_Piko_ThreadsFix/20261204_140312/Instagram_456_Piko_ThreadsFix_v0.1.apk`。同目錄的 `before_Instagram456_Piko.apk` 與 `before.sha256` 是修正前備份。只紀錄使用者提供的公開建置摘要與結果；未上傳手機 APK 或取得完整 log 檔。

當時的部分清理：使用者後續執行清理並回報 `CLEANUP_DONE`，明確保留上述成功目錄。指定的 IG 建置／JVM cache、失敗工作與舊腳本／ZIP 已按指令清除；原始下載、Morphe、補丁、簽章檔都有保留，不能說所有下載檔已清完。該步驟本身未更新 Threads，當時仍為 434；之後的 455 更新與互跳驗收見上方連結。沒有量測回收空間。

這次實機通過涵蓋 mksh 改名接續、來源／peer／DEX／archive／簽章檢查、安裝和兩個 IG → Threads 入口。腳本不改 preference、Threads 或 App 資料；浮動底欄是先前已確認的功能。0.1.3 二進位 payload 與成功路徑相同，整份入口未額外重跑；rollback 和玻璃模糊程度未另行驗收。

## 初次更新後的實機結果（修正前）

- 環境：iQOO 12 Pro / V2329A，OriginOS 7 / Android 17；Shizuku Runner + 既有臨時 Root。
- IG：456.0.0.53.78 / build 386214534，Piko 3.12.0-dev.7，沿用原公開 build key 與官方 package `com.instagram.android`。
- APK hash：`65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055`。
- Android 覆蓋安裝已 Success；浮動底欄 flag `126024::12=enable` 已 APPLIED。
- 使用者已確認「底部有浮動欄位」。這驗證浮動底欄，不代表另行驗證玻璃模糊程度。
- 使用者回報 IG 無法直接跳 Threads，並補充「點貼文也無法跳轉脆」。截圖確認錯誤原文為「抱歉！我們無法載入網站。」；因此個人頁入口與貼文均失敗。沒有取得本機 runtime trust exception 或目標 URI，仍不可將推論當作本機 trace。

## 舊紀錄與此次問題的界線

`config.toml` 中 Threads 為 Chiggi、434.0.0.41.74、non-root APK，保留 `com.instagram.barcelona`、排除 app/package rename。這是既有 repository 基線；本次成功工作另外實際讀取、驗簽了目前 Threads 434，詳細 metadata 見上表，並非只引用舊設定。

2026-09 已結案的是「聊天 App → Threads」路由；這次是「新版 IG → Threads」。不能因同為 Threads 跳轉便重啟舊問題、推定有 clone package，或套用舊結論。

## 已確認的原始碼差異

1. [IG 456 適配 commit 9ae877b](https://github.com/crimera/piko/commit/9ae877b3e3acad985c79f5936419b58e689b4e49) 刪除 `ValidateLinksPatch.kt`、其 fingerprints、`Links.signatureCheck` 與 Meta packages 名單，也從 Add settings 依賴中移除舊 link fix。
2. 舊 [v3.9.0 Links.java](https://github.com/crimera/piko/blob/v3.9.0/extensions/instagram/src/main/java/app/morphe/extension/instagram/patches/Links.java) 的 `signatureCheck` 對 AppIdentity 的單一 package 名稱判斷；其中 `META_PACKAGES` 包含 `com.instagram.barcelona`。舊 Validate links 把它接到 AppIdentity trust 路徑。
3. [original signers commit 2cac26d](https://github.com/crimera/piko/commit/2cac26d4bc1f01c80f94ab1b3b3ac51b929413a5) 新增 self-package compatibility。`InstagramSignature.originalSigners` 要求 app UID 等於本程序 UID 且 package 一致，否則回傳 null。它會還原 IG 自己的原始 certificate list，不會自動還原另一個獨立 UID 的 Threads 證書或替 Threads 移除 IG 信任檢查。
4. 實際已下載的 `patches-3.12.0-dev.7.mpp` 存在 `OriginalSignersPatchKt.class` 與 `extensions/instagram.mpe`，沒有舊 Validate links 類別；建置已驗證 Add settings 的 originalSigners dependency 在 56 項 closure 內。

先前宣稱「originalSigners 是舊 Validate links 的完整遷移」不準確，已修正文檔。依賴存在只能證明該 self-signature hook 被選取，不能證明 Meta 跨 App 互跳通過。

## 對上同方向、同錯誤的上游修法

[HushThreads #8](https://github.com/SysAdminDoc/HushThreads/issues/8) 記錄 IG 點 Threads 貼文失敗，訊息為 `Sorry, we weren't able to load that website`。維護者說明 IG 的目標簽章檢查，後續於 2026-11-13 回報同 key 的 HushGram → HushThreads 已可開啟。這是相同方向與錯誤的原始回報，不再借用反向 Threads → IG issue 當本機證據。

[HushGram InstagramSignature.java](https://github.com/SysAdminDoc/HushGram/blob/ba0a3f1938027af9f1c853da519f8782a820e84e/extensions/instagram/src/main/java/app/hushgram/extension/instagram/misc/InstagramSignature.java) 已實作 same-key family signers：同 key 的 Threads 交回 Threads 的原始 Meta 證書，讓 IG 自己的 trust table 判斷；不同 key 或其他 package 走原路徑。此次候選只移植該原理到 Threads，不移植其他 provider、登入、Play 或外部瀏覽器 hooks。

## 單點接續修法：0.1.2 原地修正／0.1.3

0.1.2 實機（`20261204_135341`）外層 SHA-256 與已發布 ZIP 完全一致；`LEGACY_011_BYTES=151919`、`PAYLOAD_BYTES=104755` 也正確，但兩項內層 digest 都為空字串。沒有進入 APK snapshot、修補或安裝，不能說使用者下載不完整。

**根因重現：自訂 `hash()` 與 mksh 預設 `hash` alias 撞名。** 用實際 mksh R59c 執行已發布的函式，`sha256sum` 可輸出正確 digest，但 `$(hash "$file")` 為空且 exit 0。原 Linux `sh` 測試無此 alias，因此錯過。對照 [AOSP mksh main.c](https://android.googlesource.com/platform/external/mksh/+/95541002559cd8834d7093898453dcb3f5061b6e/src/main.c) 的 `hash=\\builtin alias -t` 與 [check.t aliases-funcdef](https://android.googlesource.com/platform/external/mksh/+/2e46594a0b7f5014d1a6751020dabe80e576c954/src/check.t)，alias 優先順序一致。沒有取得手機 shell 的版本字串或 xtrace；本機原樣重現與實機空值相符，不宣稱新增手機 trace。

已發布 [原地修正指令](IG_Piko_ThreadsFix_v0.1.2_MKSH_RUN.txt)：只將現有 loader 的 `hash` 改名為 `ig_sha256`，沿用已解壓 payload，不需要再次下載。新建置版為 0.1.3，內層 payload 與 0.1.2 完全相同；外層 109,437 bytes、SHA-256 `f1d4865d18b88e6ebbc5fae2bea1129e1d53ae865d3b4349d49383485685ca7c`。沒有略過任何 hash／簽章／版本／安裝 gate。

`tests/test_mksh_hash_collision.py` 取使用者指令的實際 sed 行改寫原 loader，再於實際 mksh R59c、BusyBox ash 1.35、POSIX sh 測試：原地修正版與 0.1.3 都接受正確二進位，拒絕截斷／損壞／缺少工具檔，完整保留 SHA 值。另將 stdin binary loader、installed snapshot／cache、pipe-only install gate 三組測試全部在 mksh 和 BusyBox ash 執行通過。測試二進位來自 Debian mksh 59c-43、busybox-static 1.35.0-4+deb12u1+b1 amd64 套件；測試可用 `IG_TEST_SHELL`、`MKSH_TEST_BIN`、`BUSYBOX_TEST_BIN` 指定執行檔。這是實際 Shell 的桌面回歸測試，不宣稱已在手機安裝候選。

以下保留 0.1.0～0.1.2 的歷史失敗記錄；本機已完成改名接續與互跳驗收，不需重新套用。

0.1.0 實機回報 `STOP: 先前已完成 APK 不在或 hash 不符。`，發生在任何修補或安裝之前。這行無法區分下載檔被移動／刪除或 bytes 不同；不能據此斷定已安裝 APK 已損毀。錯誤在腳本依賴舊下載成品，並非 Meta 互跳修法已被實機反證。

0.1.1 實機回報 `STOP: 腳本下載不完整。`，LOG_DIR=`/sdcard/Download/IG_Piko_ThreadsFix/20261204_133309`。當時只執行工具封裝讀取與 hash guard，尚未建立 installed snapshot 或修改／安裝 IG。

本機 0.1.1 原檔為 151,919 bytes、SHA-256 `cd8b72ce1f529ac7d5519dbc427ece22bca1e6a8128bb0bfdc5faf3564f86673`；一般 sed/base64 實際管線及 Python 解碼都得到 104,756 bytes、SHA-256 `dfdacffdbb8af6c963aa3afc5bb04a5e6724cf237811efd0433453404f0662d6`，與腳本期望一致。沒有取得手機端原檔 bytes／解碼檔；**不能據此宣稱下載損壞、BusyBox 有 bug、CRLF 或 Runner 模式就是本次根因。**

目前入口改為 `IG_Piko_ThreadsFix_v0.1.2.zip`，包含 LF 的 `run.sh`、二進位 `payload.zip` 與 README。封包為 109,430 bytes、SHA-256 `f542091445d12a8e45b11815ae7af61f7a26859ab4968f261e27e233178ebbaa`；主腳本只有 11,092 bytes，完全不再讀取自身或解碼 Base64。Runner 指令在外層核對 ZIP hash，解壓後明確傳入 `IG_THREADS_PAYLOAD`。helper／Java DEX 編輯邏輯沒有改動。

保留目前版本、package、原簽章 key 與 App 資料；不寫任何 IG preference、不動 Threads、不裝 Root/LSP 模組，不重開機，也不重新跑完整 Piko。

1. 直接查詢 user 0 的目前 IG APK，建立私有 snapshot、Download 備份與本次 SHA-256。metadata 必須是 IG 456.0.0.53.78 / 386214534、無 split；雙方 APK 都必須驗證為既有 build key。來源／已安裝 APK 於修補期間變動就停止；安裝前重新查詢實際 package path，避免只核對已過時的路徑。舊固定成品 hash 改為歷史資訊，沒有略過 metadata、簽章或 helper 檢查。
2. 內附 byte-identical 的原 OneKey helper、ART bootstrap 與原公開 BKS key。可重用任意日期、核對過 launcher/modules/host 的 JVM cache；沒有才從已下載／已安裝的原版 Morphe Manager 2.10.2 APK 重建，180 秒上限。此路徑不需要舊 Download APK、舊日期工作目錄或 Piko `.mpp`。
3. 以真實 dev.7 `.mpe` 得到原始 `InstagramSignature.originalSigners` 方法 fingerprint：`5232e611e8641f71ffb7980e5f88f93e459d89f8f608788b89c7c94824d406d6`。目標 APK 方法不符就停止。
4. 只在該方法前加四條 DEX 指令呼叫新 helper；helper 只對精確 Threads package 處理。它從 PackageManager 重新讀雙方目前的 SigningInfo、確認獨立 UID 與固定 build key；吻合才交回 SHA-256 `5367570bad488d8da6a0fab78d9766a1a4c23c3c70fac0ad2e91c8f0bd58b432` 的原始 Threads 證書。IG 自己、其他 App 或資料不足一律保留原 Piko/native 邏輯。
5. 同一 DEX 加入一個類別。驗證舊方法 body／其他方法不變；ZIP 其他 entry 的原壓縮資料逐項 SHA-256 比對，保留原 signing-block metadata，以同一 Morphe signer 重簽。Stored native ZIP entry 對齊 16 KiB。
6. 重驗 package/version/build、簽章與 archive 後，才用已實機通過的管線 + `-S SIZE -- -` 覆蓋安裝。單點修補階段 300 秒上限；與必要時重建 JVM 的 180 秒是分開的階段上限。

舊 [0.1.2 完整指令](IG_Piko_ThreadsFix_v0.1.2_RUN.txt) 保留供重現 hash alias 失敗；成功接續使用上文的 mksh 原地改名指令。全新來源尚未套用此修正時，可使用 0.1.3 ZIP／指令。已完成的本機不需重跑；重複修補會被原 helper fingerprint guard 拒絕。載入時列出 payload 的實際路徑／大小／SHA-256，並記錄仍存在的舊 0.1.1 檔案摘要。

候選 APK、`before_Instagram456_Piko.apk` 備份、`before.sha256` 與紀錄：`/sdcard/Download/IG_Piko_ThreadsFix/<時間>/`。同腳本 `--rollback` 會尋找最新備份，亦可加指定完整備份路徑；恢復前核對檔案 hash、版本、原 key 與原 Piko helper。它只覆蓋 APK，不清資料。

## 離線驗證與限制

- 18 項 helper 判斷：同 key 對應真實 Threads X.509 證書；IG 自己／其他 App／相似 package／不同目前 key／舊 signing history／錯 UID／shared UID／缺少 context、PackageInfo 或 SigningInfo 等情形保留原決策。
- 真實 Piko dev.7 extension DEX：修改後只增加一個類別，原方法 body 與其他方法逐項比對；fallback 分支的 offset 指向原本入口；拒絕錯 fingerprint 與重複套用。另確認 dev.7 shared Utils 的 public static context API 符合注入參照。
- 真實 Morphe Manager 47.7 MB APK 作 archive/signing fixture：190 個未改 entry 的原壓縮內容一致、manifest metadata 一致、使用原 build key 的 APK 驗簽通過。這不是實際 IG 456 APK 的離線完整修改驗收。
- 額外 stored `.so` ZIP fixture 以獨立 Python ZIP header parser 核對 16 KiB data offset，並驗證 bytes 不變。此驗證 ZIP 對齊，不宣稱改變 ELF 的 page alignment。
- 實際 shell install function 測試：含空白路徑、完整 APK bytes、三個 fd 皆管線、`--` delimiter、同時檢查 exit status 與 Success 行；拒絕假成功。內嵌 payload hash 核對，未打包 Android/Utils 編譯 stub。
- 0.1.1 source regression：不存在舊下載檔仍能從 installed APK snapshot／備份；來源在複製時改動、snapshot 損壞、備份損壞、已安裝來源消失均拒絕。Java 的本次 digest guard 接受不同於歷史 hash 的一致 snapshot，並拒絕變動的來源／installed APK。另以真實先前 runtime assets 驗證不依賴日期的 cache 核對，host 改動會拒絕。
- 0.1.1 配套：核對 payload 中的原 helper／bootstrap／公開 BKS hash，並加入 XZ for Java v1.10 的 upstream COPYING。原 ART bootstrap bytes 已於前一輪在此手機成功解壓；本輪測試的是相同 bytes 的封裝與來源選擇，沒有宣稱已在手機重新走 fallback。
- 0.1.2 delivery regression：確認外層／內層 ZIP CRC、程式固定 LF、binary payload hash 與 Runner 指令的外層 hash。取實際 `load_payload` 函式透過 `sh -s` 執行（`$0` 不是程式檔），明確的 payload 路徑仍可正確載入；截斷、損壞、缺少 binary 檔案均拒絕，含空白路徑可用。移植到 ZIP 內的 installed snapshot／cache 與實際安裝函式測試也通過。
- 舊 self-reader 的 CR 標記行及非程式 `$0` 兩種失敗模式已在本機重現；這是流程脆弱點的測試，不是本次手機實際根因。當時尚未安裝測試用 BusyBox；其後已用實際 mksh／BusyBox ash 補做回歸測試，手機則以改名後的 0.1.2 完成驗收。

本環境沒有使用者目前安裝的完整 IG 456；完整 IG 的驗證與修改在手機執行。**0.1.0、0.1.1 與未修正的 0.1.2 曾停在各 guard；改名後的 0.1.2 已在手機完成全部檢查、安裝及兩個互跳入口驗收。** 0.1.3 的相同二進位 payload 與桌面 Shell 測試不能等同於該整份入口另有手機驗收。

狀態：浮動底欄 DEVICE PASS；IG → Threads 個人頁入口與貼文跳轉 DEVICE PASS／CLOSED。
