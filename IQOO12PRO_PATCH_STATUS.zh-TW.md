# iQOO 12 Pro App 修補狀態

更新：2026-12-04（Asia/Taipei）

這份文件是 `iQOO 12 Pro / V2329A / PD2329` 日用 App / non-root 修補的目前 source of truth。詳細反編譯、A/B、build 與 runtime 證據保留在各專項文件；本檔只保留目前可執行結論與是否仍需投入。

## 2026-12-04：OriginOS 7 的 IG 更新與 Threads 跳轉

目前 V2329A 已是 OriginOS 7 / Android 17，日常使用 Shizuku Runner 與既有臨時 Root。以下 OS6 裝置基線及 2026-09 結案項目為歷史紀錄，不代表手機仍停留在 OS6。

後續更新的統一入口：[IG／Threads 更新與腳本維護手冊](tools/ig-piko-onekey/IG_THREADS_UPDATE_RUNBOOK.zh-TW.md)。已保存成功建置／安裝路線、程式與測試入口、每次必換的參數、Root pipe-only／`-- -`／mksh 寫法、互跳簽章檢查、驗收及完整清理流程；下一次由此接續，不重走已失敗的舊入口，也不依賴已刪除的手機工作目錄。

- IG 456.0.0.53.78 / Piko 3.12.0-dev.7 已沿用原 key 覆蓋安裝；原生 Floating tab bar 已出現（使用者確認）。玻璃模糊程度未另行驗收。
- **IG → Threads 已修復，DEVICE PASS／CLOSED**：原本個人頁入口與貼文皆顯示「抱歉！我們無法載入網站。」；0.1.2 + mksh 原地改名接續於 `20261204_140312` 完成驗證、覆蓋安裝 `Success`，使用者確認兩種入口「都可以跳轉了」。Threads 實際讀取為 434.0.0.41.74 / build 510406907，與 IG 同 key；新成品 SHA-256 `d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3`。
- 新版 self-signature helper 不等同於舊跨 Meta App trust patch；修法是在 `classes35.dex` 的 signer helper 前加入同 key Threads 原始 Meta 證書映射。實機驗證原方法 body 保留、只增加一類別，25,825 個原壓縮 entry 不變、8,242 個 stored entry 對齊，安裝後功能通過。腳本不改底欄 preference、Threads 或 App 資料。
- 先前 0.1.1／0.1.2 的「下載不完整」實為 `hash()` 撞 mksh 預設 alias；改名後手機 legacy／payload SHA-256 均正確。**本機已完成，不需再執行腳本。** 0.1.3 是相同 payload 的重新封裝入口，已通過離線 mksh／ash 測試，未另外在手機重跑整份入口；不得把已結案功能退回 pending，也不得把這次成功擴張成未測的反向 Threads → IG。
- **IG 部分清理已回報 `CLEANUP_DONE`**：保留 `/sdcard/Download/IG_Piko_ThreadsFix/20261204_140312` 的成功 APK、修正前備份與最後紀錄；指定的當日 IG 建置／JVM cache、失敗工作與舊腳本／ZIP 已按指令清理。原始下載檔、Morphe、補丁、簽章檔均有保留，使用者指出檔案仍在；此事不能記成 Download 已完整清乾淨。未量測回收空間。該清理步驟本身沒有更新 Threads；舊 JVM cache 也不能假設仍存在。
- **Threads 455 更新與 IG 互跳 DEVICE PASS**：使用者重新要求先更新 Threads 後，已完整建置、交付並安裝 Threads 455.0.0.55.72 / build 512508369 + HushThreads 0.0.18，21 項預設補丁／33 項 dependency closure，原包名／原 key 保留。手機工作 `/sdcard/Download/Threads_Hush_OneKey/20261204_151240` 回報 `Success`、`THREADS_INSTALL_VERIFIED`、`IG_UNCHANGED`，使用者確認兩個 IG 入口「都可以跳轉」。新 Threads 完整 hash `6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510`；IG 仍是 `d3201f…30e3c3`，沒有重跑 IG 修補。修正前 Threads APK／hash／install log 當時保留於上述目錄，後來已依使用者要求由完整清理 v0.2 移除。 見 [Threads 455 更新](tools/ig-piko-onekey/Threads_Hush_455_UPDATE.md)。
- **IG／Threads 完整清理 DEVICE PASS**：使用者明確要求兩者更新檔清理；新入口 `IG_Threads_Update_Cleanup_v0.2.sh` 包含前次保留的成功 APK／備份／紀錄，以及原版安裝包、Morphe 下載 APK、補丁、已知公開 repo key、腳本與工作暫存。先核對已安裝 IG／Threads 完整 hash，不改 App 本體／資料；再列出實際移除項目、重掃剩餘，只在 `REMAINING_MATCHES=0` 時回報 `CLEANUP_COMPLETE`。未知私人 key 不刪、會明列需要檢視。真實 mksh／ash 共 28 個情形通過。**使用者已回報 `INSTALLED_IG_THREADS_VERIFIED`、10 個實際 `REMOVED` 項目、`INSTALLED_IG_THREADS_UNCHANGED`、`REMOVED_ITEMS=10`、`REMAINING_MATCHES=0` 及 `CLEANUP_COMPLETE`**。包含原版 IG APKM、Morphe 2.10.2 APK、Piko bundle、公開 `ks.keystore`、Threads 455 下載 APK、installer、清理腳本自己，以及三個工作／備份／紀錄目錄。已安裝的 IG／Threads 未變；沒有量測回收空間。下次不能假設手機還有舊下載或備份。詳見 [完整清理](tools/ig-piko-onekey/IG_Threads_FULL_CLEANUP_20261204.md)。
- 詳細紀錄：[IG Threads regression](tools/ig-piko-onekey/IG_Threads_Regression_20261204.md)。
- 原「聊天 App → Threads」結案紀錄保留；不要將其與本次 IG → Threads 問題混為同一個已解決事件。

## 2026-09-04 裝置基線（歷史）

```text
Device: iQOO 12 Pro / V2329A / PD2329
OS: Android 16 / OriginOS 6 中國版
Exact build: PD2329B_A_16.2.19.1.W10.V0101L17
Bootloader: locked
Persistent root: none
Shell 操作工具: Runner
```

**Runner 是此機的日常 shell 執行方式；不要再預設 `rish -c`。**

---

# 2026-09-04 總結（歷史）

截至 2026-09-04，iQOO 12 Pro 的 `patched-apps` / non-root App 修補主線已基本清空。

目前狀態：

- YouTube Music / OriginPlayer：**結案**。
- LINE 26.11.0：**已進入日用且目前正常，結案 / maintenance only**。
- Threads：**外部 App 連結跳轉問題已解決，結案**。
- Instagram HDR：**使用者主動放棄，不再投入時間**；保留既有 RE 與證據，但不列 active backlog。
- Google Quick Share：**結案**；LocalSend 作跨平台備援。
- Google Maps Timeline / 移動路線軸：**結案**，不重跑已完成診斷。
- Origin Isle / SuperX：**已打通**。

除非日用出現新的明確 regression / pain point，**目前沒有新的 iQOO 12 Pro App 修補主線待辦**。

**Temporary Root / Scene root mode / scheduler / thermal / 續航研究屬另一權限層級與另一研究專案，不計入本 non-root patched-apps 完成度。**

---

# YouTube Music / OriginPlayer：FINAL SUCCESS

## 最終產品目標

修復 iQOO 12 Pro / OriginOS 6 上 patched YouTube Music 的 OriginPlayer：

- richer OriginPlayer / lockscreen / media island 正常；
- 「播放列表」可打開；
- 顯示 real current + upcoming queue；
- row title / artist 正常；
- 點 playlist row 可切歌；
- main card artwork / title / artist 可跟著切歌刷新；
- elapsed / duration / progress 正常。

以上項目目前均已實機 PASS。

## 最終 known-good baseline

```text
APK: YouTube_Music_9.15.51_Luna_VIVO_C0_V5_MEDIA_IDENTITY.apk
stock version: 9.15.51
package: com.luna.music
APK SHA256: 547d7b1d31a68e32d273a770e4575f50fef6948246f984ae5d310ad0195b8427
signer SHA256: 7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c
workflow run: 33832184688
artifact: 9922079285
```

Build-success checkpoint：

`IQOO12PRO_YTMUSIC_V5_MEDIA_IDENTITY_BUILD_SUCCESS_CHECKPOINT_2026-09-04.md`

Runtime-success checkpoint：

`IQOO12PRO_YTMUSIC_V5_MEDIA_IDENTITY_RUNTIME_SUCCESS_2026-09-04.md`

## 最終已驗證 contract

完整成功組合不是單一 queue/action bit，而是：

```text
1. Vivo cooperation service / controller c0 path
2. real current-list MediaBrowser browse
3. V5 playable row mediaId
   Lnoq.n() -> Lazmi.b:Lboht -> Llgl.d(...)
4. playFromMediaId(native playable mediaId)
5. official Luna normal-track support_event = 0x9DF
6. android.media.metadata.MEDIA_ID = 同一個 native playable identity
```

其中：

- `queue + ACTION_SKIP_TO_QUEUE_ITEM` 已反證不足；
- `Lnoq.o()` 已證明是 queue DELETE endpoint，不可作 selection mediaId；
- `Lid` queueId parser / `skipToQueueItem` 路線已退休，不可重做；
- `support_event=0x9DF` 修復 Vivo timing/progress capability；
- metadata `MEDIA_ID` 與 current-list / selection playable identity 對齊後，Vivo title / artist refresh 正常。

**V5 media-identity APK 是目前 iQOO 12 Pro 的正式 regression baseline。不要再從早期 V2/V3/V4/V4N 分支重開。**

---

# LINE 26.11.0：DAILY / CLOSED

使用者已確認目前 12 Pro 上 LINE 26.11.0 進入日用，現階段功能正常。

先前關注的 patch / integration 包括廣告與入口精簡、push、LINE Pay、GMS / MicroG、Google Drive backup / restore 等；目前沒有新的日用 blocker，因此：

- 狀態：**CLOSED / maintenance only**
- 不主動重做 RE；
- 只有出現明確 regression、登入 / push / backup / link / payment 等實際問題時再開單點修補。

---

# Threads：CLOSED

先前問題：從其他聊天 App 內點 Threads 連結無法正常跳轉，而瀏覽器直接開正常。

目前使用者已確認：**跳轉問題已解決。**

- 狀態：**CLOSED**
- 不再列 active backlog。

---

# Instagram HDR：ABANDONED BY USER

既有 RE 已證明：

- Android / vivo HDR display path 正常；
- YouTube HDR 可正常工作；
- Instagram Reels 的真正缺口位於 Meta / Instagram HDR request eligibility / device classification / rendition delivery gate，而非面板或 Android HDR 顯示能力。

截至 2026-09-04，使用者判斷繼續投入的時間成本不值得，**主動放棄此修補方向**。

因此：

- 狀態：**ABANDONED / ARCHIVED**
- 保留既有 RE / traces / workflows 作歷史證據；
- 不再主動研究、build 或要求 device probe；
- 只有使用者未來明確要求重開時才恢復。

---

# 其他已結案 / 已打通

- Google Quick Share：本修補主線結案；LocalSend 作跨平台備援。
- Google Maps Timeline / 移動路線軸：結案，不重跑已完成診斷。
- Origin Isle / SuperX：已打通。
- `com.autonavi.minimap` 導航島失敗根因已證明曾是 vivo 原子通知 policy `NAVIGATION=false`，不是 payload / template / signature。
- MiCTS / Google Circle to Search：已有可接受實機解法，暫停研究。
- Ghost Player：不安裝、不修、不列主線；先前與 Wavelet 有無聲問題，而且目前核心播放器已不需要 Ghost 中介。

---

# 2026-09-04 backlog（歷史，不含上述新 regression）

```text
Historical iQOO 12 Pro patched-apps backlog as of 2026-09-04: none
```

若未來出現新問題，先確認是否屬：

1. App 本身 regression；
2. OriginOS / Vivo framework integration；
3. package identity / MediaSession / MediaBrowser cooperation；
4. 另一個獨立 temporary-root / scheduler / thermal 專案。

不要因新對話而把已結案項目重新從頭研究。

---

## 操作原則

- GitHub repo 是本專案唯一 source of truth。
- 每次要產出新的候選 APK 前，先把已確認的新證據、A/B 結果、retired hypothesis 與下一步同步 GitHub。
- 已結案項目不要因新對話再次從頭診斷。
- Runner 是 V2329A shell 執行工具。
- 新 patch 優先維持 single-variable / narrow hypothesis；避免一次改多層導致不可歸因。
- 對候選修補先看日用價值，不因公開存在方案就自動納入。

