# V2329A：IG 更新後的 Threads 互跳問題

日期：2026-12-04（Asia/Taipei）

## 實機結果

- 環境：iQOO 12 Pro / V2329A，OriginOS 7 / Android 17；Shizuku Runner + 既有臨時 Root。
- IG：456.0.0.53.78 / build 386214534，Piko 3.12.0-dev.7，沿用原公開 build key 與官方 package `com.instagram.android`。
- APK hash：`65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055`。
- Android 覆蓋安裝已 Success；浮動底欄 flag `126024::12=enable` 已 APPLIED。
- 使用者已確認「底部有浮動欄位」。這驗證浮動底欄，不代表另行驗證玻璃模糊程度。
- 使用者回報 IG 無法直接跳 Threads，並補充「點貼文也無法跳轉脆」。截圖確認錯誤原文為「抱歉！我們無法載入網站。」；因此個人頁入口與貼文均失敗。沒有取得本機 runtime trust exception 或目標 URI，仍不可將推論當作本機 trace。

## 舊紀錄與此次問題的界線

`config.toml` 中 Threads 為 Chiggi、434.0.0.41.74、non-root APK，保留 `com.instagram.barcelona`、排除 app/package rename。此為既有 repository 基線，不是本輪重新採集的 Threads 安裝資訊。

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

## 單點接續候選 0.1.0

入口：`IG_Piko_ThreadsFix_v0.1.0.sh`。保留目前版本、package、原簽章 key 與 App 資料；不寫任何 IG preference、不動 Threads、不裝 Root/LSP 模組，不重開機，也不重新跑完整 Piko。

1. 僅接受本次已完成 APK 與目前安裝 IG 皆符合上述固定 SHA-256。Threads 必須保留 `com.instagram.barcelona`，實際 APK 與 IG 都驗證為既有 build key。不同 key 會停止並列出 peer metadata／公開證書摘要。
2. 重用先前工作目錄中已驗證的 Morphe JVM；核對 launcher、modules、host、舊 helper hash，不重新解 XZ 或下載引擎。
3. 以真實 dev.7 `.mpe` 得到原始 `InstagramSignature.originalSigners` 方法 fingerprint：`5232e611e8641f71ffb7980e5f88f93e459d89f8f608788b89c7c94824d406d6`。目標 APK 方法不符就停止。
4. 只在該方法前加四條 DEX 指令呼叫新 helper；helper 只對精確 Threads package 處理。它從 PackageManager 重新讀雙方目前的 SigningInfo、確認獨立 UID 與固定 build key；吻合才交回 SHA-256 `5367570bad488d8da6a0fab78d9766a1a4c23c3c70fac0ad2e91c8f0bd58b432` 的原始 Threads 證書。IG 自己、其他 App 或資料不足一律保留原 Piko/native 邏輯。
5. 同一 DEX 加入一個類別。驗證舊方法 body／其他方法不變；ZIP 其他 entry 的原壓縮資料逐項 SHA-256 比對，保留原 signing-block metadata，以同一 Morphe signer 重簽。Stored native ZIP entry 對齊 16 KiB。
6. 重驗 package/version/build、簽章與 archive 後，才用已實機通過的管線 + `-S SIZE -- -` 覆蓋安裝。準備階段 300 秒上限，超過就停止且尚未安裝。

下載到 Download 後，在 Shizuku Runner：

```sh
su -c 'sh /sdcard/Download/IG_Piko_ThreadsFix_v0.1.0.sh'
```

候選 APK 與紀錄：`/sdcard/Download/IG_Piko_ThreadsFix/<時間>/`。若要回到已確認浮動欄位可用、但 Threads 互跳失敗的原 IG 456，可執行同腳本加 `--rollback`；它只覆蓋回原 APK，不清資料。

## 離線驗證與限制

- 18 項 helper 判斷：同 key 對應真實 Threads X.509 證書；IG 自己／其他 App／相似 package／不同目前 key／舊 signing history／錯 UID／shared UID／缺少 context、PackageInfo 或 SigningInfo 等情形保留原決策。
- 真實 Piko dev.7 extension DEX：修改後只增加一個類別，原方法 body 與其他方法逐項比對；fallback 分支的 offset 指向原本入口；拒絕錯 fingerprint 與重複套用。另確認 dev.7 shared Utils 的 public static context API 符合注入參照。
- 真實 Morphe Manager 47.7 MB APK 作 archive/signing fixture：190 個未改 entry 的原壓縮內容一致、manifest metadata 一致、使用原 build key 的 APK 驗簽通過。這不是實際 IG 456 APK 的離線完整修改驗收。
- 額外 stored `.so` ZIP fixture 以獨立 Python ZIP header parser 核對 16 KiB data offset，並驗證 bytes 不變。此驗證 ZIP 對齊，不宣稱改變 ELF 的 page alignment。
- 實際 shell install function 測試：含空白路徑、完整 APK bytes、三個 fd 皆管線、`--` delimiter、同時檢查 exit status 與 Success 行；拒絕假成功。內嵌 payload hash 核對，未打包 Android/Utils 編譯 stub。

本機沒有使用者那份完整 IG 456 成品；候選會在手機上先驗證固定 input 與實際 DEX，驗證失敗不安裝。**尚未取得手機端候選執行結果，不能標記修復成功。**

狀態：浮動底欄 DEVICE PASS；同 key Threads 接續候選完成離線驗證，DEVICE PENDING。
