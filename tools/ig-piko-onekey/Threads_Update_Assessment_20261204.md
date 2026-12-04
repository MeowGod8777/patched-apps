# Threads 更新選項（2026-12-04，Asia/Taipei）

手機現況：Chiggi 修補的 `com.instagram.barcelona`，434.0.0.41.74 / build 510406907。IG 修正後個人頁入口與貼文跳轉已實機通過；本次查詢尚未更新 Threads。

**最新進度**：使用者重新明確要求「重新再一次，先更新脆」。現已完成 Threads 455 / HushThreads 0.0.18 的完整 APK 建置、原 key 簽名、獨立驗簽與安裝指令測試，準備直接交付可安裝 APK；不再要求手機重建 JVM。詳細 [Threads_Hush_455_UPDATE.md](Threads_Hush_455_UPDATE.md)。手機安裝及更新後互跳尚未回報，仍為 DEVICE PENDING，不能把準備完成說成已更新。

## 同套修補與另一套方案

| 方案 | 已查證的來源與限制 |
| --- | --- |
| 保留 Chiggi | [上游 README](https://github.com/durgesh0505/chiggi_morphe_patches) 仍把 Threads 版本固定為 434.0.0.41.74。最新公開 Release 1.27.8（2026-11-09）及前幾次更新為 CapCut 修正；不能把 bundle 版號增加當作 Threads 新版適配。保留現況無需再修補。 |
| 改用 HushThreads | [已發布 v0.0.18](https://github.com/SysAdminDoc/HushThreads/releases/tag/v0.0.18) 支援 Threads 455.0.0.55.72、26 項補丁，Morphe Manager 最低 2.5.0。除去廣告外有媒體下載、留言過濾、精確時間、保留返回時的閱讀位置等功能。這是換修補套件，需要原版 Threads 455 與重新建置，不能直接對已修補的 434 再疊補丁。 |

查詢發現來源不一致：HushThreads main README 已寫 0.0.19／Threads 457／30 補丁，但 GitHub Release 列表與 latest API 仍回 0.0.18，`releases/tags/v0.0.19` 回 404。**目前可核對下載資產的版本為 0.0.18；不把 README 的下一版內容當成已發布附件。** 若之後實際更新，須再次核對發布狀態。

已發布 0.0.18 bundle：[patches-0.0.18.mpp](https://github.com/SysAdminDoc/HushThreads/releases/download/v0.0.18/patches-0.0.18.mpp)，GitHub Release digest：`d2ea9f291e71aaebaeb5ab0d91ff054185eabd14077c74c206afd67554c83005`。這是補丁包，非可直接安裝的 Threads APK。

## 保留目前互跳與安裝資料的條件

若選擇改用 HushThreads，保留正式 package `com.instagram.barcelona`、不選 rename／clone，並沿用 repo 已公開追蹤的原 build key（證書 SHA-256 `7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c`）。現有 IG 單點 helper 對這個 package／key 執行映射，沒有固定 Threads 434 版本條件；這是來源判斷，455 實際互跳仍需更新後驗收。覆蓋安裝只能在輸入原版 Meta 簽章、版本、輸出 key 與 package 全部核對通過後進行，不應解除安裝或清資料。

使用者詢問清理範圍與升級互跳風險後，已執行 IG 收尾清理並回報 `CLEANUP_DONE`；成功 APK、修正前備份與最後紀錄保留於 `/sdcard/Download/IG_Piko_ThreadsFix/20261204_140312`。這輪沒有更新 Threads，現況維持已通過互跳的 Chiggi／434。清理僅觸及 IG 建置工作檔；不涉及已安裝 App、登入資料或浮動底欄 preference。

今天的 IG JVM cache 已清除，若之後決定更新 Threads，不能再假定可重用該 cache；原始下載檔、Morphe、補丁與原 build key 仍保留，可按新建置需求準備。未量測清理回收的空間。

查核來源：GitHub `releases/latest`、`releases?per_page=4`、`releases/tags/v0.0.18`／`v0.0.19` API 與兩個 upstream README。API 回覆與 README 的版本落差已明列，沒有以第三方預製 APK 作為覆蓋安裝來源。
