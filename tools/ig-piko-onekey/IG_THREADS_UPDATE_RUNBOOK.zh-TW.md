# iQOO 12 Pro：IG／Threads 更新與腳本維護手冊

整理日期：2026-12-04（Asia/Taipei）。本文件記錄這次**已成功的做法、原始碼入口與下次更新要改的地方**；不是要求已完成裝置重新執行。裝置為 V2329A、OriginOS 7／Android 17（SDK 37）、user 0；手機操作使用 Shizuku Runner 與既有臨時 Root。

下次先讀根目錄 [目前修補狀態](../../IQOO12PRO_PATCH_STATUS.zh-TW.md)，再看本手冊。`config.toml` 的舊 CI targets 沒有隨這次手動更新改動，不能用來判斷手機現況。

## 1. 已驗收基線與已清掉的檔案

| 項目 | 2026-12-04 最終狀態 |
| --- | --- |
| IG | `com.instagram.android`，456.0.0.53.78／386214534；Piko 3.12.0-dev.7，14 項明確選取／56 項含依賴補丁，另加 Threads signer helper 單點修正 |
| Threads | `com.instagram.barcelona`，455.0.0.55.72／512508369；HushThreads 0.0.18，21 項明確選取／33 項含依賴補丁 |
| IG APK SHA-256 | `d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3` |
| Threads APK SHA-256 | `6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510`，162,246,240 bytes |
| 共用 build certificate SHA-256 | `7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c` |
| 實機功能 | 浮動底欄出現；更新 Threads 前後，使用者均確認 IG 個人頁 Threads 按鈕與 Threads 貼文可跳轉 |
| 完整清理 | `REMOVED_ITEMS=10`、`REMAINING_MATCHES=0`、`CLEANUP_COMPLETE`；兩個已安裝 APK hash 未變 |

**手機 Download 的原版安裝包、補丁、公開 key 副本、成品副本、備份、紀錄、腳本及 JVM cache 已清理。** 舊 `20261204_113141`、`140312`、`151240` 工作路徑是歷史證據，不再是可用輸入。下次需要重新取得建置輸入；若需要目前成品，可透過 PackageManager 讀取仍安裝於 `/data/app` 的 APK，再建立新的 snapshot。不要要求使用者從已刪的目錄找檔。

初次 IG 更新、尚未加互跳修正的 `65eab2f9…f36055` 只作歷史基線；目前完整 hash 是表中的 `d3201f17…30e3c3`。本次沒有額外驗收反向 Threads → IG、每一項 HushThreads 開關、玻璃模糊程度或降版恢復。

## 2. 原始碼與可重用入口

以下連結均在本目錄；表內版本是可重現的固定基線，**換版本前要同步修改及驗證，不是通用新版安裝器**。

| 工作 | 檔案與用途 |
| --- | --- |
| Threads 完整建置 | [build_threads_455.py](build_threads_455.py)：原版 XAPK → 原版 Morphe host → 21 項補丁 → 原 key 簽名；[ThreadsOneKey.java](src/ThreadsOneKey.java) 負責輸入、補丁事件與輸出驗證 |
| IG 完整建置 | [build_onekey.py](build_onekey.py)、[IGOneKey.java](src/IGOneKey.java)、[OneKey 模板](src/IG_Piko_OneKey.sh.in)：保留原版引擎的手機建置路線；舊安裝分支須先修正，見下文 |
| 手機 JVM 準備 | [IGBootstrap.java](src/IGBootstrap.java)：以系統 ART 和 XZ for Java 解碼 ARM64 BCJ，逐項驗證資產；不依賴 BusyBox 的 `unxz` |
| IG 互跳修正 | [IGThreadsFix.java](src/IGThreadsFix.java)、[IGThreadsTrust.java.in](src/IGThreadsTrust.java.in)、[build_threads_fix.py](build_threads_fix.py)：精確 helper fingerprint、同 key Threads 映射、保留原方法 body 與其他 ZIP entries |
| IG 接續安裝 | [ResumeInstall v0.3](IG_Piko_ResumeInstall_v0.3.sh)：Root 管線安裝的成功參考；固定舊成品 guard 需隨目標更新 |
| Threads 手機安裝 | [Threads_Hush_455_Install_v0.1.sh](Threads_Hush_455_Install_v0.1.sh)：此次實機成功的完整安裝入口，含大小／SHA-256、APK 備份、前後核對與狀態回報 |
| 完整清理 | [清理模板](src/IG_Threads_Update_Cleanup.sh.in)、[產生器](build_full_cleanup.py)、[已知 checksum](IG_Threads_Update_Cleanup_v0.2_known.tsv)、[v0.2 成品](IG_Threads_Update_Cleanup_v0.2.sh)：精確範圍刪除及重掃，不清 App 資料 |
| 建置與實機證據 | [IG 互跳結案](IG_Threads_Regression_20261204.md)、[Threads 更新](Threads_Hush_455_UPDATE.md)、[Threads receipt](Threads_Hush_455_Build_Receipt_20261204.json)、[完整清理 receipt](IG_Threads_Full_Cleanup_Receipt_20261204.json) |

**本次 IG 成功組合**是 0.1.1 建置 → 修正後接續安裝（相同於 v0.3 的管線參數）→ flags 分支 → Threads signer helper 單點修正。未修改的 0.1.1 仍直接把安裝輸出寫進 Download log，不能因為建置通過就把整份舊腳本當成已修好的更新入口。

互跳修正的實機成功入口是 0.1.2 + [mksh 改名接續](IG_Piko_ThreadsFix_v0.1.2_MKSH_RUN.txt)。0.1.3 ZIP 使用相同 Java payload 並修正命名，離線測試已通過，沒有另外在手機重跑整份入口；已修好的 IG 也不該重複套用。

## 3. 下次更新順序

1. **讀取現況。** 比對最新 main 的狀態與 receipt；手機透過 pipe-only `pm path --user 0` 取得目前兩個 APK，保存 metadata、簽章、完整 SHA-256。若手機版本已不同，先更新基線，不能強塞舊 hash。發現 splits 就逐份備份／驗證，不能把只支援 standalone 的 installer 直接套上去。
2. **確認上游真正已發布的補丁。** 同時查 Release、實際附件、digest、支援的 App version／versionCode 與 ABI。2026-12-04 查詢時 HushThreads main README 已寫 0.0.19／457，但可下載 Release 仍是 0.0.18／455，v0.0.19 Release API 為 404；這是當日結果，下次重新查，不能只看 README 宣稱的新版本。
3. **取得未修補的原版 App。** 核對整個下載檔 size／SHA-256、每個內層 APK 的 cryptographic signature、Meta certificate／輪替關係、package、versionCode、arm64。config split 的 versionName／minSdk 可能為 null；仍須要求所有 split 和 base 的 build 一致，不能把 null 一概判成壞檔，也不能混版本。
4. **先完成建置再交付。** 優先在工作環境跑完整補丁與簽名，手機只接收已驗證 APK＋小型 installer。Threads 本次已具備此路線；IG 現有完整入口仍是手機 OneKey，若要移到工作環境，需先實際完成對應 adapter 與建置驗證，不能聲稱現成通用工具已存在。只更新 Threads 時不重建已正常的 IG。
5. **驗證輸出。** 除程序 exit 0，還要確認預定補丁全部完成、無 failure、正確 finished 事件；再獨立核對 package／version／signer、完整 APK hash、原生函式庫內容與 alignment。保留原包名／原 key，選取補丁與依賴分開記錄。新上游若已修好互跳，優先驗證其原生實作，避免重複加舊補丁。
6. **產生本次 installer。** 固定新成品 bytes／SHA-256、裝置條件、來源基線及另一個 App 的保護 hash；支援下載檔名含 `(1)`。安裝前建立 APK 備份並重新查目前來源，期間變動即停止。交付直接載點、腳本和 Shizuku Runner 的 `su -c 'sh /sdcard/Download/本次安裝腳本.sh'` 指令，不讓使用者自行猜檔名。
7. **同包名、同簽章覆蓋安裝。** 使用第 5 節的管線寫法，保留資料；Android 成功後，重新查實際 APK 路徑並核對完整 hash，同時確認未更新的 App 未變。IG 更新若需底欄，只寫經確認的單一 flag，保留其他 preferences、UID 及 SELinux categories；目前 `126024::12=enable` 不能不經檢查套到所有未來版本。
8. **實機驗收。** 開啟更新的 App；從 IG 點個人頁 Threads 按鈕，再點一則 Threads 貼文。建置、安裝、App 啟動、兩個跳轉入口各自記錄結果。補丁事件成功不能替代功能驗收；其他功能沒有測就不宣稱通過。
9. **驗收後再清理。** 按使用者要求清除本次原版包／補丁／工具／成品副本／備份／紀錄／腳本／暫存。先核對已安裝兩個成品，按精確版本／路徑與 checksum 列出並移除，重掃 remaining matches，再核對已安裝 hash 未變。只有剩餘匹配 0 才寫 `CLEANUP_COMPLETE`；保存 GitHub 摘要與 receipt。未量測空間就不虛報回收多少 GB。

安裝失敗而成品校驗正確時，接續安裝即可，不重跑補丁或解 JVM。APK 備份不等於 App 私有資料備份，也不保證資料庫升級後能直接降版；流程不自動解除安裝、清資料或以降版作為重試。

## 4. 建置參數、簽章與互跳

| 每次要重新核對／更新 | 程式與紀錄的同步位置 |
| --- | --- |
| 原版版本、build、ABI、下載 URL／bytes／SHA-256 | Java metadata guard、Python obtain/check、receipt；不能只換檔名 |
| 補丁 Release、`.mpp` digest、支援版本、選取項目／依賴 | Java bundle/events 驗證器、Host request、receipt；Threads 455 的 21 項名單由 receipt 讀取 |
| host、Manager APK 與 frameworks 的對應 | Python classpath／資產 guard、手機 ART bootstrap 的 launcher/modules/host digest；升引擎需重新驗證 |
| signer helper／原始方法 fingerprint | `IGThreadsFix.java`、trust 模板與產生器；新 Piko／Hush 實作先檢查，不能只替換 fingerprint 值繞過 guard |
| 新成品 bytes／hash、未更新 App 的實際 hash | 手機 installer、安裝後核對、清理模板、receipt、根目錄狀態 |
| 清理範圍與 checksum manifest | 清理模板、產生器、已知清單及本次 receipt；舊 v0.2 本身固定兩個已驗收 hash，不能跨版本硬跑 |

以下身份關係沿用：`com.instagram.android`、`com.instagram.barcelona` 及原 repo build certificate。不要選 Clone、改 package name 或另產生 key。BKS `ks.keystore` 是 repo 原本公開追蹤的 build key，SHA-256 為 `a399c9779776fd78c5a435c3d311196cee87fadea22756b54a4fdf977924a551`；手機副本清掉仍可從 repo 重新取得。相容用 PKCS12 是同一份 key／certificate 的格式轉換，不是新簽章。

**IG self-signature 修補不等於跨 Meta App 信任。** Piko 的 `originalSigners` dependency 只覆蓋自己的 UID；本次必須另對精確 Threads package、獨立 UID、雙方同原 build key 才映射原始 Threads certificate，其他 App 保留原行為。完整建置與同 key 都不能取代 IG 兩個入口驗收。現有 IG 單點修正要求精確的 456 metadata／helper body，遇到不同或已修過的 helper 就拒絕；未來升版要重新分析，不要關掉檢查。

Threads 原版另有 certificate 輪替：舊 SHA-256 `5367570bad488d8da6a0fab78d9766a1a4c23c3c70fac0ad2e91c8f0bd58b432`，較新的 API 33+ current signer 為 `8f38da6b4dc34b1900353bde4630043198cbe3ef7214151f86679cd000c90500`。兩者都已固定列於本次 HushThreads 0.0.18 上游來源。應驗證真正 APK 簽章與已知證書／輪替關係；不要將合法輪替誤判為檔案損壞，也不要因此放寬成接受任意 signer。

### Threads 455 的既有重現入口

在完整 repository checkout，準備 JDK 21+、`tools/ig-piko-onekey/vendor/morphe-manager-2.10.2.apk` 及 repo 原 `ks.keystore`，然後執行：

```sh
cd tools/ig-piko-onekey
python3 build_threads_455.py --output "$PWD/Threads_455.0.0.55.72_Hush_0.0.18_iQOO12Pro.apk"
```

這只重建固定 455，已完成裝置不需執行。原版來源是 [APKPure XAPK 512508369](https://d.apkpure.com/b/XAPK/com.instagram.barcelona?versionCode=512508369)，`.mpp` 是 [HushThreads v0.0.18 附件](https://github.com/SysAdminDoc/HushThreads/releases/download/v0.0.18/patches-0.0.18.mpp)，引擎來源是 [Morphe Manager v2.10.2](https://github.com/MorpheApp/morphe-manager/releases/tag/v2.10.2)。完整 input digest 與 selected patches 見 [receipt](Threads_Hush_455_Build_Receipt_20261204.json)。重建可能產生不同 APK hash，必須重新獨立驗證並更新 installer pin，不能直接沿用本次交付 hash。

原版 host 的執行 classpath 必須含 **`host.jar:manager.apk`**：Manager APK 提供原封不動的 Android frameworks/resources。只加入 helper／host 曾實際遇到 `No resource found for version: 0`；補上原 Manager APK 即完成全補丁建置，沒有修改 patcher 引擎。Java adapter 的 classpath 另含編譯 classes／helper.jar／host.jar；不要把兩者用途混淆。

手機若仍需 JVM，使用 ART bootstrap 解 ARM64 BCJ，驗證每份 size／SHA-256、顯示進度並設定 timeout；已刪的 cache 不能假設存在。工具交付優先採小腳本＋二進位 ZIP、明確傳 payload 路徑，避免長篇 Base64 自讀 `$0` 的輸入差異。

## 5. Shell 腳本的固定寫法

### 5.1 使用有前綴的 helper，核對完整 digest

Android mksh 預設存在名為 `hash` 的 alias，呼叫 `hash()` 會被 alias 搶走，造成**空輸出且 exit 0**。舊 0.1.1／0.1.2 因此誤報「下載不完整」，不是 payload 真的損壞。函式使用 `ig_sha256`／`hush_*`／`cm_*` 等前綴，並檢查結果格式；不要只看 command exit。

```sh
ig_sha256() (
    ig_sum=$(sha256sum "$1") || exit 1
    ig_sum=${ig_sum%% *}
    case "$ig_sum" in ''|*[!0-9a-f]*) exit 1 ;; esac
    [ "${#ig_sum}" -eq 64 ] || exit 1
    printf '%s\n' "$ig_sum"
)
```

確認 bytes 和完整 SHA-256 後才解壓、執行工具或安裝。保留錯誤的實際 expected／actual／bytes；缺資訊就說哪個檢查未完成，不先怪 Runner、下載中斷或 CRLF。本次 legacy 0.1.1 的 151,919 bytes 檔與 104,755 bytes payload 最終皆核對正確，詳見 regression 紀錄。

### 5.2 所有 PackageManager fd 走管線

以下是從已驗收 installer 摘出的**維護片段**，不是獨立更新指令。`IG_PKG`、`IG_APK`、`IG_BYTES`、`IG_LOG_DIR` 應由已完成 metadata／signer／digest 驗證的上層流程提供，且 log 目錄已建立。查詢時也讓 stdin／stdout／stderr 走管線：

```sh
ig_pm_output=$(printf '' | /system/bin/pm path --user 0 "$IG_PKG" 2>&1) || {
    printf 'STOP: 無法查詢目前 APK：%s\n' "$ig_pm_output" >&2
    exit 1
}
```

解析並核對所有 `package:` 路徑、來源 snapshot 與備份後，安裝使用以下形式：

```sh
IG_ANDROID_INSTALLED=0
ig_install_rc=0
ig_install_output=$(cat "$IG_APK" |
    /system/bin/pm install -r --user 0 -S "$IG_BYTES" -- - 2>&1) || ig_install_rc=$?
printf '%s\n' "$ig_install_output"
if [ "$ig_install_rc" -eq 0 ] &&
    printf '%s\n' "$ig_install_output" | grep -qx Success; then
    IG_ANDROID_INSTALLED=1
else
    printf '%s\n' "$ig_install_output" > "$IG_LOG_DIR/install.log"
    echo 'STOP: Android 未確認安裝成功；保留成品及紀錄。' >&2
    exit 1
fi
printf '%s\n' "$ig_install_output" > "$IG_LOG_DIR/install.log" || {
    echo 'STOP: Android 已安裝成功，但安裝紀錄寫入失敗。' >&2
    exit 1
}
# 接著重新 pm path、核對已安裝完整 hash，以及另一個 App 未變。
# 若後續檢查失敗，必須回報「已安裝，但後續核對未完成」。
```

保留 **`-- -`**：第一個 `--` 結束選項解析，最後的 `-` 才代表 stdin。缺少 `--` 本機實際出現 `Unknown option -`。不要直接對 `pm` 使用 `> /sdcard/Download/install.log`；先捕捉結果、由外層 Shell 寫 log。已驗收成功的是 Root 管線做法，沒有必要降成 uid 2000，也不要加強制 Shell guard。先前 Binder `2147483646` 的精確核心／SELinux 根因未採得，管線修正成功不等於已證明某一條 AVC 是根因。

### 5.3 狀態、備份與清理不可含糊

- 固定成品驗證通過才可安裝；出錯就保留可供接續的已驗證檔案，安裝傳輸失敗不觸發重新修補。
- Android 成功後立刻記錄安裝狀態，再做安裝後完整 hash／另一個 App 對照及 flag 寫入；後段失敗不能回報「沒有安裝」。
- APK 備份先核對 hash，再確認目前來源未變；原有 standalone installer 不自動推定支援 split，沒有 APK 備份就不冒充有回復保障。
- 清理限制到本次已確認的檔名／版本／hash／工作目錄，canonical path 和 symlink 另檢查，不刪整個 Download、不碰 `/data/app`、`/data/user` 或其他 App 私有資料。
- 只刪已核對為 repo 公開 key 的副本；未知私人 key 需明列檢視。使用者要求完整清理時，成功 APK 副本、備份及 log 也列入，不能默默保留後聲稱清完。
- 每項刪除後確認已不存在；重掃及已安裝 hash 核對完成，才回報 removed count／remaining count／complete。10 個 removed items 是頂層檔案或目錄數，不是目錄內總檔數。

## 6. 遇到同樣錯誤時直接沿用的判斷

| 訊息／現象 | 已確認原因或界線 | 接續方式 |
| --- | --- | --- |
| JVM `unxz: corrupted data` | 舊 BusyBox 缺 ARM64 BCJ 支援；不能用桌面 xz 成功推定手機同樣支援 | 用原 Manager 資產＋ART／XZ for Java bootstrap；核對輸出，不反覆盲解 |
| `Failed transaction (2147483646)` | Root／降權都曾發生，改管線後成功；不能直接判簽章衝突 | 保留已驗證 APK，用 stdin／stdout／stderr 全管線＋`-- -` 接續 |
| `Unknown option -` | 漏 `--` 的腳本參數錯誤 | 補 delimiter，不重跑補丁、不要求卸載 |
| SHA-256 空白但 bytes 正確 | 本次為 mksh `hash` alias 衝突 | 有前綴的 digest 函式＋格式檢查，實際 mksh 重現；再核對內容 |
| IG 顯示無法載入 Threads 網站 | 當時 Piko self helper 不包含跨 App 信任；單點 same-key 映射後兩入口實機通過 | 檢查雙方實際簽章與上游新 helper；新版本不可盲套既有 DEX 指紋 |
| `No resource found for version: 0` | 桌面 host classpath 漏原 Manager APK frameworks | 加回對應原 APK，不改引擎、不刪資源 |
| 舊成品不存在／hash 不符 | 可能已完整清理，或已換成互跳修正版；不能以舊歷史 hash 作唯一入口 | 從目前安裝 APK 建 snapshot，再核對 metadata／signer／helper；停止不符的版本 |
| `CLEANUP_DONE` 後下載檔還在 | 舊部分清理本來保留成品／備份與原始下載；不代表完整清除 | 更新清理範圍、實際列出移除與重掃結果；本次完整 v0.2 已結案 |

## 7. 修改腳本後要做的驗證

本次可重用的測試入口如下；**新版本程式／guard 有改動才執行相應回歸，單純補文件不重跑大型建置**。

| 修改範圍 | 測試與證據 |
| --- | --- |
| Shell digest／payload | [mksh alias 回歸](tests/test_mksh_hash_collision.py)、[二進位交付](tests/test_binary_delivery.py)；真實 mksh／BusyBox ash，不只 Linux sh |
| PackageManager 安裝參數 | [AOSP 參數解析測試](tests/test_android_install_args.py)、[Threads installer 測試](tests/test_threads_455_install.py)；核對所有 fd 為 pipe、完整 APK bytes、`-- -`、真假 Success、後續 hash 與來源變動 |
| Snapshot／互跳 | [來源 snapshot 測試](tests/test_installed_snapshot.py)、[helper 行為](tests/ThreadsTrustTests.java)、[DEX／archive 保留](tests/ThreadsFixTests.java)；新 upstream helper 必須另做實際分析 |
| 完整清理 | [實際 Shell 清理回歸](tests/test_full_update_cleanup.py)；包含錯 hash、工作鎖、深層／改名檔、未知 key、symlink、刪除假成功、來源變動、App 資料不變及 self-delete |

此次 Threads installer 為 mksh／ash 各 9 個情形，共 18；完整清理為各 14 個情形，共 28。這些是工作環境的 Shell 回歸，和使用者手機的 Android 安裝、互跳與清理回報分開記錄。每次改動用該版本的輸入與成品重驗，不把舊測試數字直接套在新版本上。

## 8. 每次更新留下的紀錄

每次新增當日更新文件／receipt，並同步根目錄狀態與本目錄 README；舊紀錄保留歷史語境。可直接沿用：

```text
日期／裝置／OS／執行工具：
目前 IG：package／version／build／signer／已安裝 APK SHA-256
目前 Threads：package／version／build／signer／已安裝 APK SHA-256
更新哪一個 App、目標 version／build／ABI：
補丁來源 Release／source commit／附件 URL／bytes／SHA-256：
原版 App URL／bytes／SHA-256／各 split 簽章與 metadata：
Manager／host／helper 版本與 SHA-256、原 key certificate：
選取補丁／排除項目／dependency closure：
互跳 helper 是否改變、是否需要新單點修正及分析證據：
建置命令／腳本版本／輸出 APK bytes／SHA-256／獨立驗簽：
原生函式庫內容及 alignment 驗證：
Installer guard／SHA-256／Shizuku Runner 指令：
Android exit／Success／安裝後 hash／另一個 App 未變：
App 啟動／IG Threads 按鈕／IG Threads 貼文：各自 PASS／FAIL／未測
備份與 log 當時位置、是否已清理（清掉後更新為已不存在）：
清理實際範圍／removed items／remaining matches／前後已安裝 hash：
尚未驗收項目／接續動作（全完成就寫 CLOSED）：
```

未來對話可以直接要求：「接續 patched-apps 最新 main，先讀 `IQOO12PRO_PATCH_STATUS.zh-TW.md` 與 `tools/ig-piko-onekey/IG_THREADS_UPDATE_RUNBOOK.zh-TW.md`，沿用已驗證的原 key、Root 管線及互跳驗收方式，查實際已發布版本再更新；手機舊下載和 JVM cache 已完整清理，不要依賴歷史工作目錄。完成建置、驗證及 installer 後一併給載點與 Runner 指令，將實際驗收與清理結果寫回 GitHub。」
