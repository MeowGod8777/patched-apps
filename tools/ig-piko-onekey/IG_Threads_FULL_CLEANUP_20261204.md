# IG／Threads 更新檔完整清理

日期：2026-12-04（Asia/Taipei）。**DEVICE PASS：使用者已執行 v0.2，移除 10 項、剩餘匹配 0，兩個已安裝 APK 清理前後均通過驗證。** 這次使用者明確要求清理兩者更新相關檔案，包含前次留下的安裝包、備份及原始更新下載檔。

## 實機完成結果

使用者回報清理前 `INSTALLED_IG_THREADS_VERIFIED`，實際列出 10 個 `REMOVED` 項目，清理後 `INSTALLED_IG_THREADS_UNCHANGED`，最後 `REMOVED_ITEMS=10`、`REMAINING_MATCHES=0`、`CLEANUP_COMPLETE`。完整清單見 [實機 receipt](IG_Threads_Full_Cleanup_Receipt_20261204.json)。

實際移除三個工作／備份／紀錄目錄（IG OneKey、IG ThreadsFix、Threads Hush OneKey），以及公開 BKS key、Morphe 2.10.2 APK、Piko 3.12.0-dev.7 bundle、Threads 455 成品下載 APK、原版 IG 456 APKM、Threads installer 與清理腳本自己。10 是根層項目數，並非總共只有 10 個內部檔案；未量測回收空間。

先前保留的 14:03、15:12 手機備份與 log 也已移除。GitHub 摘要與私下交付的遠端 APK 不在這次手機清理範圍。IG／Threads 已安裝成品 hash 都仍吻合；沒有執行 App 資料寫入／移除命令。**本次可辨識更新檔清理已完成，不需重跑。**

## 入口與範圍

下載 [IG_Threads_Update_Cleanup_v0.2.sh](IG_Threads_Update_Cleanup_v0.2.sh) 到 Download，用 Shizuku Runner 的既有 Root 執行。預設完整清理，沒有再以保留備份作為隱含預設。

| 類別 | 處理 |
| --- | --- |
| IG／Threads 的成功 APK、修正前 APK、備份、flags 備份與紀錄 | 刪除本次工具建立的 `IG_Piko_OneKey`、`IG_Piko_ThreadsFix`、`Threads_Hush_OneKey` 目錄，包括之前保留的 14:03、15:12 工作 |
| 原版 IG 456／Threads 455 與本次修補 APK 的下載檔 | 限定本次版本／工具檔名；已知 byte-identical 產物改名亦可用 checksum 辨識 |
| Morphe 2.10.2 下載 APK、Piko 3.12.0-dev.7／HushThreads 0.0.18 `.mpp` | 刪除本次版本的下載檔；已安裝 Morphe App 不解除安裝 |
| 更新用公開 repo `ks.keystore` | 只有完整 digest 與已知公開 key 相符才刪；未識別的同名私人 key 留下並顯示需要檢視，不能默認刪除 |
| OneKey／Resume／ThreadsFix／舊清理／Threads installer 腳本、ZIP、RUN 指令副本 | 限定這次工具家族與版本，包含 `(1)` 重複檔名 |
| `/data/local/tmp` 中本工具建立的 JVM、工作副本、解壓目錄與暫存腳本 | 限定本次工具前綴／已知解壓目錄 |
| 新清理腳本自己 | 執行中會刪除自己的下載檔，結束後清掉自己建立的工作目錄及鎖 |
| 已安裝的 IG／Threads、登入資料、浮動底欄與其他 App 資料 | 不修改；只有查詢 package path 和讀取 APK hash |
| GitHub 紀錄、私下交付的遠端 APK、其他下載檔、其他私人 key | 不在手機清理範圍 |

Download 掃描涵蓋所有深度，透過精確版本／工具檔名與 [27 項已知 checksum](IG_Threads_Update_Cleanup_v0.2_known.tsv) 辨識。不是刪除整個 Download，也不是把所有 APK、所有 `.mpp` 或所有 keystore 一起刪。

## 驗證與回報

刪除前，從 PackageManager 取得 user 0 已安裝的實際 APK，要求 IG hash `d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3`、Threads hash `6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510` 都吻合。PackageManager 的 stdin／stdout／stderr 均用管線，沿用此機已排除 Binder 問題的做法。成品不符、權限不符或仍有修補工作鎖，會在刪除前停止。

所有刪除目標都必須經 canonical path 核對，只能位於 Download 或指定暫存根目錄之下；不能刪這兩個根目錄本身。掃描不跟隨 symlink，指向範圍外的目標不會追刪。未知私人 key 亦不刪。一般改名副本用大小＋SHA-256 核對，不能僅因大小相同便刪除。

每成功移除一項會列出 `REMOVED <路徑>`，並確認該路徑已不存在。`REMOVED_ITEMS` 是檔案或整個工作目錄的項目數，目錄內檔案不逐一加總。刪除後再核對兩個已安裝 APK hash 未變，並重新掃描候選項目；只有 `REMAINING_MATCHES=0` 且自身工作暫存已移除，才回報 `CLEANUP_COMPLETE`。不把掃描或刪除失敗、未知 key 尚在的情形標成完成，也沒有宣稱量測了實際回收空間。

若顯示 `CLEANUP_NEEDS_REVIEW`，輸出會列出仍在的相關候選，腳本返回非零；依實際路徑判斷，不再用一句 CLEANUP_DONE 當作全部已清除的證據。若檔案被改成無法透過名稱或已知 digest 辨識的其他內容，不能憑空宣稱已找到；其他未匹配檔案維持原樣。

## 測試

模板：[src/IG_Threads_Update_Cleanup.sh.in](src/IG_Threads_Update_Cleanup.sh.in)，產生器：[build_full_cleanup.py](build_full_cleanup.py)，測試：[tests/test_full_update_cleanup.py](tests/test_full_update_cleanup.py)。

真實 mksh 與 BusyBox ash 各 14 種情形，共 28 種：正常清理、IG／Threads 任一成品不符、uid 2000、兩種修補工作鎖、未知私人 key、範圍外 symlink、初次掃描失敗、刪除失敗、rm 假成功但檔案仍在、刪後掃描失敗、IG 期間變動，以及 Download 路徑是合法 alias。正常情形另驗證重跑和刪除自己的下載檔。

測試在隔離檔案樹執行，使用實際 Manager、Piko bundle 與公開 key 的 byte-identical 副本，確認深層／改名檔可移除、之前保留的備份全刪、同大小不同內容檔及私人 key 不誤刪、App 私有資料 sentinel 不變。這些是清理程式的實際 Shell 測試，不冒充手機已執行清理。
