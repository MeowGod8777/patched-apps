# Instagram／Threads 更新與原生浮動導覽列核對 — 2026-12-04

本次為上游版本、patch metadata 與推薦 flags 的唯讀調查紀錄。沒有製作、發布或安裝新版 APK；沒有新的 V2329A runtime PASS。config.toml 與原日用基線不變。

## 已確認的使用者歷史基線

| App | App 版本 | Patch | 已確認成品 |
| --- | --- | --- | --- |
| Instagram | 439.0.0.37.89 | Piko 3.9.0 | R8；com.instagram.android；非 Root 修補 APK；外部 deep link 實機通過 |
| Threads | 434.0.0.41.74 | Chiggi 1.19.0 | R6；com.instagram.barcelona；Hide ads + Remove AD_ID permission；實機可用 |

以 TEST_LEDGER.md、VERIFIED_DAILY_APPS_AND_RETENTION_2026-11-18.zh-TW.md 和 config.toml 交叉核對。README 的 R6 IG build checkpoint 不能覆蓋後續 R8 runtime 基線。Threads 的 patch source 是 Chiggi，不是 Piko。

## 截至本次查詢的上游版本

| Source | 最新正式版 | 最新預覽版 | 對應 Meta App |
| --- | --- | --- | --- |
| crimera/piko | v3.11.1，2026-11-10 | v3.12.0-dev.7，2026-11-29 | 正式版 metadata：IG 452.1.0.53.64，ARM64 versionCode 385811006；dev.7 metadata：IG 456.0.0.53.78，ARM64 versionCode 386214534 |
| durgesh0505/chiggi_morphe_patches | v1.27.8，2026-11-09（UTC） | 本次最新四筆 release 均為正式版 | Threads 仍明列 434.0.0.41.74 |

Piko 的 IG 456 支援在 v3.12.0-dev.5 加入。dev.6／dev.7 包含自訂 emoji 字體、鍵盤 GIF、下載品質／預覽及已刪訊息等修正，也新增暫停 Reels 觀看紀錄等選項。新版 bundle 存在不代表任意更新的官方 IG 都相容。

Chiggi 最新 release 的修正主要屬 CapCut；不能把整包版本上升解讀成 Threads 已支援新版。v1.27.8 patches-list.json 的 Threads 四項 patch 與支援版本仍為原先組合。

## 原生 Floating tab bar：已找到具體 flag

Piko v3.12.0-dev.7 的 docs/mappings/piko_recommended_flags_v3.json 已列：

- 名稱：Floating tab bar
- 類別：profile
- code：126024::12
- 上游限制：Unavailable with the Homecoming navigation layout

2026-12-04 讀取的 dev 動態 catalog 另外給出完整名稱：

`ig_android_modern_ui_edge_to_edge::is_floating_tab_bar_enabled`

因此可評估的路徑為：重新製作 IG 456.0.0.53.78 + Piko v3.12.0-dev.7 修補 APK，包含 Add settings、Unlock developer options、Recommended flags 等所需項目，再從 Piko 設定的 Recommended flags 開啟 Floating tab bar。實際 UI 分類與翻譯依版本而異。

同一動態 catalog 還有：

- Pill background for the selected tab：126411::0，完整名稱 `ig_android_modernization::enable_active_pills_on_tab_bar`。這項不在 dev.7 tag 固定的 catalog 中，不能混稱為 dev.7 內建固定選項；RecommendedFlags.java 顯示 catalog 可從 dev 下載更新。
- Edge-to-edge layout：126024::2～9 的組合，Android 15 以上可選；這與浮動導覽列分別控制，不是必要的玻璃特效開關。

上述證據確認的是「原生浮動導覽列的控制項存在」。不能據此保證 V2329A 顯示效果、模糊／折射、每個頁面表現，或 Homecoming 配置相容。

## 與第三方 Liquid Glass 的區別

Piko 並沒有自己的完整 Liquid Glass renderer。其 iOS 玻璃 UI 提案 #1673 為 closed / not_planned（讀取 GitHub API 核對）。

若需求確實包含即時背景模糊、邊緣折射及拖動膠囊，另有：

- maciasdav/InstaGlass v1.0.3：Android 13+，Root + LSPosed／Vector。需要給 Instagram scope。與此專案 IG 439／456 修補 APK 共存尚未實機驗證。
- southstar21dev/southstar21-patches：查詢時 README 列 v1.6.0、IG 457.0.0.55.73，提供 Liquid Glass navigation bar。這是另一套修補來源，不能直接視為 Piko 的更新，也沒有核實兩者混合修補可行。

先評估原生 Floating tab bar 可避免為了外觀直接加入新 hook。

## 若後續授權製作新版

- 保留官方 package、arm64-v8a、非 Root APK 模式與既有合法簽章更新路徑；不要順帶遷移成 Root mount。
- 逐項遷移 R8 allow-list，避免整包新預設改變使用者原功能選擇。
- Piko v3.11.1 已移除 Unlock Plus benefits；舊 config 不能照抄。
- 舊 Validate links 在新 patch list 不再以同名項目出現；需重新核實新版 signer／signature 處理與 deep link 回歸。
- 建置／簽章／雜湊通過後仍只列 BUILD PASS，安裝、登入、deep link、DM／去廣與底欄畫面另待使用者回報。
- Threads 沒有明確新版相容目標，暫無更新基底版本的證據。

## 原始來源

- [本專案 config](../config.toml)、[TEST_LEDGER](../TEST_LEDGER.md)、[日用保留清單](../VERIFIED_DAILY_APPS_AND_RETENTION_2026-11-18.zh-TW.md)
- [Piko v3.11.1](https://github.com/crimera/piko/releases/tag/v3.11.1)
- [Piko v3.12.0-dev.7](https://github.com/crimera/piko/releases/tag/v3.12.0-dev.7)
- [dev.7 patch metadata](https://github.com/crimera/piko/blob/v3.12.0-dev.7/patches-list.json)
- [dev.7 固定 flags catalog](https://github.com/crimera/piko/blob/v3.12.0-dev.7/docs/mappings/piko_recommended_flags_v3.json)
- [dev 動態 flags catalog](https://github.com/crimera/piko/blob/dev/docs/mappings/piko_recommended_flags_v3.json)
- [RecommendedFlags catalog 下載邏輯](https://github.com/crimera/piko/blob/v3.12.0-dev.7/extensions/instagram/src/main/java/app/morphe/extension/instagram/patches/devFlags/RecommendedFlags.java)
- [Piko 玻璃 UI 提案 #1673](https://github.com/crimera/piko/issues/1673)
- [Chiggi v1.27.8](https://github.com/durgesh0505/chiggi_morphe_patches/releases/tag/v1.27.8)
- [Chiggi v1.27.8 patch metadata](https://github.com/durgesh0505/chiggi_morphe_patches/blob/v1.27.8/patches-list.json)
- [InstaGlass](https://github.com/maciasdav/InstaGlass)
- [southstar21 patches](https://github.com/southstar21dev/southstar21-patches)
