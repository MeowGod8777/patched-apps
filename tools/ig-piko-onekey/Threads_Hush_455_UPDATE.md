# V2329A：Threads 434 → 455 覆蓋更新

日期：2026-12-04（Asia/Taipei）。**DEVICE PASS：Threads 455 覆蓋安裝完成，IG 按鈕與貼文跳轉均已驗收。**

## 15:12 實機驗收

使用者回報：

```text
[Threads Update] 成品 SHA-256 已核對。
[Threads Update] 已備份目前 APK，開始同包名、同簽章覆蓋安裝。
Success
THREADS_INSTALL_VERIFIED version=455.0.0.55.72 build=512508369
IG_UNCHANGED
LOG_DIR=/sdcard/Download/Threads_Hush_OneKey/20261204_151240
```

使用者接續確認「都可以跳轉」，對應本次要求驗收的 IG 個人頁 Threads 按鈕與 Threads 貼文入口。這證明安裝後兩種 IG → Threads 路徑可用；沒有將其擴張成反向跳轉、全部 HushThreads 功能、登入資料逐項或 rollback 的額外驗收。

目前手機為 Threads 455.0.0.55.72 / 512508369 + HushThreads 0.0.18；安裝後完整 APK hash 與交付的 `6998a8…11e510` 吻合。IG 完整 hash 仍是既有 `d3201f…30e3c3`，沒有重新修補或替換 IG。修正前 Threads APK／hash 與 install log 當時保存在上述目錄。之後使用者執行完整清理 v0.2，已移除該工作目錄、下載 APK 與 installer，並回報 `CLEANUP_COMPLETE`、剩餘匹配 0；兩個已安裝 APK 未變。手機備份／log 已不存在，不可再要求使用者從舊目錄找檔。公開摘要與原交付檔的遠端副本仍在，本次沒有操作遠端檔案。

使用者已重新明確要求「重新再一次，先更新脆」。本輪先交付可安裝 APK，不再讓手機解壓 JVM 或執行全部補丁。原包名 `com.instagram.barcelona`、原 repo build key 與正常版本碼保留；IG APK 不修改。

## 交付

| 項目 | 實際結果 |
| --- | --- |
| APK | `Threads_455.0.0.55.72_Hush_0.0.18_iQOO12Pro.apk`，162,246,240 bytes |
| SHA-256 | `6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510` |
| Metadata | `com.instagram.barcelona`、455.0.0.55.72、build 512508369、minSdk 28、standalone |
| 簽章 | 原 repo 證書 SHA-256 `7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c`；與手機上已讀取的 IG／Threads 證書相同 |
| 補丁 | HushThreads 0.0.18，21 個預設選取、33 個 dependency closure，實際完整 APK 修補成功 |
| 排除 | Change app/package name、Change version code、Remove share targets、Trust user-added certificates |
| 原生函式庫 | 81 個 entry 與原版逐一 SHA-256 相同；stored ZIP data offset 為 16 KiB 對齊，ELF LOAD alignment 至少 16 KiB |
| 獨立驗簽 | AOSP apksigner 對 API 28～37 驗簽通過，單一原 repo certificate、APK v2 |
| 互跳 helper | 產物包含 HushThreads `ThreadsSignature` 與 `FamilySignatureTrust`；IG d3201f… 內保留既有同 key 映射。手機安裝後按鈕與貼文跳轉均 DEVICE PASS |

完整公開摘要：[build receipt](Threads_Hush_455_Build_Receipt_20261204.json)。APK 私下交付使用者，不將大型二進位檔或個人檔案下載位置加入 Git。

## 手機操作

將 APK 與 [Threads_Hush_455_Install_v0.1.sh](Threads_Hush_455_Install_v0.1.sh) 下載到 `/sdcard/Download`，在 Shizuku Runner 執行：

```sh
su -c 'sh /sdcard/Download/Threads_Hush_455_Install_v0.1.sh'
```

腳本先核對完整 APK bytes／SHA-256，支援下載檔名有 `(1)`；核對 V2329A／SDK 37、目前已修好的 IG 完整 hash，再備份現有 Threads APK／SHA-256。安裝前再查目前 Threads path／hash，期間變動就停止。安裝使用此機已成功的 root 管線與 `pm install -r --user 0 -S SIZE -- -`；不含解除安裝、清除資料或 IG 寫入命令。

只有同時得到 exit 0、獨立 `Success` 行、安裝後 APK hash 完全相同及 IG hash 未變，才回報 `THREADS_INSTALL_VERIFIED` 和 `IG_UNCHANGED`。Android 已成功後若額外核對出錯，會明說 Threads 已安裝，不能誤稱尚未安裝。備份／紀錄在 `Download/Threads_Hush_OneKey/<時間>/`。APK 備份不代表已備份 App 登入資料，也不保證跨版本降版可直接回復；目前沒有提供或驗收自動降版。

本次實際完成的驗收：Android 安裝 Success、完整安裝後 APK hash 吻合、IG 未變，以及使用者確認兩個 IG → Threads 入口均可跳轉。**手機更新與上述互跳已通過；其他功能保持各自的未測狀態。** 已完成裝置不需要再執行安裝腳本。

## 輸入與重建

原版是 APKPure 的 455 / 512508369 XAPK（外層 hash `5b1fb780…1010cf9`），每個 split 均透過 APK Signature Scheme 驗證 Meta 真正證書；不是使用第三方預修補 APK。Threads 450 起有 v3.1 證書輪替；本例 current signer `8f38da6b…c90500` 與舊 `5367570b…58b432` 均在 [HushThreads v0.0.18 的官方來源](https://github.com/SysAdminDoc/HushThreads/blob/d50db1f74898db1f593af13ee31b722a23b52689/extensions/threads/src/main/java/app/morphe/extension/hushthreads/coexist/FamilySignatureTrust.java) 固定列出。

官方 `.mpp` 的完整 SHA-256 `d2ea9f291e71aaebaeb5ab0d91ff054185eabd14077c74c206afd67554c83005` 與 Release digest／receipt 一致。使用原始 Manager 2.10.2 host；Manager APK 本身放入 classpath 提供原封不動的 Android frameworks，沒有修改引擎或放寬簽章驗證。

重建入口：[build_threads_455.py](build_threads_455.py)，驗證器：[src/ThreadsOneKey.java](src/ThreadsOneKey.java)。需要 JDK 21+、已核對的原版 Manager APK 與 repo 公開 build key；工具可從已追蹤的 0.1.3 ZIP 取得 byte-identical helper。重新建置的 APK 可能 hash 不同，必須重做獨立驗簽／native 核對並同步 installer pin，不能直接宣稱等於本次交付檔。

安裝腳本測試：[tests/test_threads_455_install.py](tests/test_threads_455_install.py)。在真實 mksh 和 BusyBox ash 各測 9 種情形：成功、壞 APK、IG 不符、Android 拒絕、非零 exit 的假 Success、exit 0 的 Failure、安裝後 bytes 錯誤、IG 期間變動、Threads 備份期間變動。核對所有 PackageManager fd 都是 pipe、APK bytes 完整、`--` delimiter、APK 備份正確、狀態不誤報，App 資料 fixture 未被改動。這些是桌面測試，不冒充手機安裝驗收。
