# Threads 更新選項（2026-12-04，Asia/Taipei）

手機現況：HushThreads 0.0.18 修補的 `com.instagram.barcelona`，455.0.0.55.72 / build 512508369。2026-12-04 15:12 已完成同包名、同簽章覆蓋安裝，IG 未變，個人頁入口與貼文跳轉均實機通過。原 Chiggi／434 為升級前基線。

**最新進度**：使用者重新明確要求先更新 Threads 後，已交付完整建置與獨立驗簽的 455 APK。手機回報 `Success`、`THREADS_INSTALL_VERIFIED`、`IG_UNCHANGED`，使用者確認「都可以跳轉」，故安裝及兩種 IG 入口為 **DEVICE PASS**。詳細 [Threads_Hush_455_UPDATE.md](Threads_Hush_455_UPDATE.md)。本次下載 APK／腳本／新備份尚未進一步清理，不把更新成功當成所有下載檔清理完成。

## 同套修補與另一套方案

| 方案 | 已查證的來源與限制 |
| --- | --- |
| 保留 Chiggi | [上游 README](https://github.com/durgesh0505/chiggi_morphe_patches) 仍把 Threads 版本固定為 434.0.0.41.74。最新公開 Release 1.27.8（2026-11-09）及前幾次更新為 CapCut 修正；不能把 bundle 版號增加當作 Threads 新版適配。保留現況無需再修補。 |
| 改用 HushThreads | [已發布 v0.0.18](https://github.com/SysAdminDoc/HushThreads/releases/tag/v0.0.18) 支援 Threads 455.0.0.55.72、26 項補丁，Morphe Manager 最低 2.5.0。除去廣告外有媒體下載、留言過濾、精確時間、保留返回時的閱讀位置等功能。這是換修補套件，需要原版 Threads 455 與重新建置，不能直接對已修補的 434 再疊補丁。 |

查詢發現來源不一致：HushThreads main README 已寫 0.0.19／Threads 457／30 補丁，但 GitHub Release 列表與 latest API 仍回 0.0.18，`releases/tags/v0.0.19` 回 404。**目前可核對下載資產的版本為 0.0.18；不把 README 的下一版內容當成已發布附件。** 若之後實際更新，須再次核對發布狀態。

已發布 0.0.18 bundle：[patches-0.0.18.mpp](https://github.com/SysAdminDoc/HushThreads/releases/download/v0.0.18/patches-0.0.18.mpp)，GitHub Release digest：`d2ea9f291e71aaebaeb5ab0d91ff054185eabd14077c74c206afd67554c83005`。這是補丁包，非可直接安裝的 Threads APK。

## 保留目前互跳與安裝資料的條件

本次改用 HushThreads 時保留正式 package `com.instagram.barcelona`、排除 rename／clone，沿用 repo 原 build key（證書 SHA-256 `7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c`）。現有 IG 單點 helper 對這個 package／key 執行映射，沒有固定 Threads 434 版本條件；這層映射在 455 安裝後已通過兩個 IG 入口的實機驗收。輸入原版 Meta 簽章、版本、輸出 key、package 與安裝後完整 hash 均核對；腳本未解除安裝或清資料。

使用者先前已執行 IG 部分清理並回報 `CLEANUP_DONE`；成功 APK、修正前備份與最後紀錄保留於 `/sdcard/Download/IG_Piko_ThreadsFix/20261204_140312`。那一步沒有更新 Threads，當時仍為 Chiggi／434；之後使用者重新要求先更新，才完成上方 15:12 的 455 安裝。IG 清理只觸及指定工作檔，原始下載、Morphe、補丁與簽章檔均有保留，不能宣稱 Download 全部清乾淨。

今天的 IG JVM cache 已清除，若之後決定更新 Threads，不能再假定可重用該 cache；原始下載檔、Morphe、補丁與原 build key 仍保留，可按新建置需求準備。未量測清理回收的空間。

查核來源：GitHub `releases/latest`、`releases?per_page=4`、`releases/tags/v0.0.18`／`v0.0.19` API 與兩個 upstream README。API 回覆與 README 的版本落差已明列，沒有以第三方預製 APK 作為覆蓋安裝來源。
