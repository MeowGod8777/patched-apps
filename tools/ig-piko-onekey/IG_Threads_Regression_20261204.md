# V2329A：IG 更新後的 Threads 互跳問題

日期：2026-12-04（Asia/Taipei）

## 實機結果

- 環境：iQOO 12 Pro / V2329A，OriginOS 7 / Android 17；Shizuku Runner + 既有臨時 Root。
- IG：456.0.0.53.78 / build 386214534，Piko 3.12.0-dev.7，沿用原公開 build key 與官方 package `com.instagram.android`。
- APK hash：`65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055`。
- Android 覆蓋安裝已 Success；浮動底欄 flag `126024::12=enable` 已 APPLIED。
- 使用者已確認「底部有浮動欄位」。這驗證浮動底欄，不代表另行驗證玻璃模糊程度。
- 使用者回報 IG 無法直接跳 Threads；釐清時選擇「顯示錯誤訊息」。完整錯誤文字尚未取得，沒有 runtime trust exception 或目標 URI 證據。

## 舊紀錄與此次問題的界線

`config.toml` 中 Threads 為 Chiggi、434.0.0.41.74、non-root APK，保留 `com.instagram.barcelona`、排除 app/package rename。此為既有 repository 基線，不是本輪重新採集的 Threads 安裝資訊。

2026-09 已結案的是「聊天 App → Threads」路由；這次是「新版 IG → Threads」。不能因同為 Threads 跳轉便重啟舊問題、推定有 clone package，或套用舊結論。

## 已確認的原始碼差異

1. [IG 456 適配 commit 9ae877b](https://github.com/crimera/piko/commit/9ae877b3e3acad985c79f5936419b58e689b4e49) 刪除 `ValidateLinksPatch.kt`、其 fingerprints、`Links.signatureCheck` 與 Meta packages 名單，也從 Add settings 依賴中移除舊 link fix。
2. 舊 [v3.9.0 Links.java](https://github.com/crimera/piko/blob/v3.9.0/extensions/instagram/src/main/java/app/morphe/extension/instagram/patches/Links.java) 的 `signatureCheck` 對 AppIdentity 的單一 package 名稱判斷；其中 `META_PACKAGES` 包含 `com.instagram.barcelona`。舊 Validate links 把它接到 AppIdentity trust 路徑。
3. [original signers commit 2cac26d](https://github.com/crimera/piko/commit/2cac26d4bc1f01c80f94ab1b3b3ac51b929413a5) 新增 self-package compatibility。`InstagramSignature.originalSigners` 要求 app UID 等於本程序 UID 且 package 一致，否則回傳 null。它會還原 IG 自己的原始 certificate list，不會自動還原另一個獨立 UID 的 Threads 證書或替 Threads 移除 IG 信任檢查。
4. 實際已下載的 `patches-3.12.0-dev.7.mpp` 存在 `OriginalSignersPatchKt.class` 與 `extensions/instagram.mpe`，沒有舊 Validate links 類別；建置已驗證 Add settings 的 originalSigners dependency 在 56 項 closure 內。

先前宣稱「originalSigners 是舊 Validate links 的完整遷移」不準確，已修正文檔。依賴存在只能證明該 self-signature hook 被選取，不能證明 Meta 跨 App 互跳通過。

## 尚未確定與下一步

- 上述 scope 差異是具體候選，尚不能證明此裝置的失敗確實走該 trust 路徑。
- 已請使用者提供完整錯誤文字；先依文字判別，必要時再針對單次 IG → Threads 取得窄範圍 runtime 記錄與目標 URI。
- 未取得對應證據前，不宣稱預設連結設定可修好、不建置盲目重打補丁、不移除 Threads，不清資料，也不要求重開機。
- 不把反向「Threads → IG」的上游 issue 當作本機同方向根因的直接證據。

狀態：浮動底欄 DEVICE PASS；IG → Threads ACTIVE / ROOT CAUSE UNCONFIRMED。
