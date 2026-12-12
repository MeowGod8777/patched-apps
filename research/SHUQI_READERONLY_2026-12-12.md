# ShuQi ReaderOnly hardening — 2026-12-12

## Scope

Target:

- App: ShuQi / 書旗小說
- Package: `com.shuqi.controller`
- Version: `12.7.3.271`
- Source APK SHA-256: `fe3d21b8e5eb3398a3198914fd2b994e6dbc4af2139e5ca1275a9988303bc0f8`
- Original signer subject: `CN=Shuqi, O=Shuqi.com`
- Signer MD5 observed: `9A:EF:DA:46:E4:B9:93:63:BD:A3:60:CA:44:C9:75:B6`

Goal: keep bookshelf / login / sync / novel reading / page turns / normal chapter download, while disabling ad SDK surfaces and their APK-download / install-related components. Keep the original APK/signature; do not rebuild or re-sign the app.

## Why this was needed

AdGuard VPN/network filtering removed much of the ad payload, but the host app still retained ad containers and ad SDK download/install components. Accidental taps could trigger background APK downloads even with ordinary runtime permissions denied, because network access and app-private storage do not require a user-granted storage permission.

The exact APK contains ad/download components from multiple SDK families, including Noah/Huichuan, Tencent GDT, Pangle/ByteDance, Kuaishou, OPPO MobAd, Baidu, UBiX, JD, Huawei and others.

## Implementation

Final retained artifacts:

- `research/tools/ShuQi_ReaderOnly_v0.4-root.sh`
- `research/tools/ShuQi_AdGuard_Rules_v0.1.txt`

ReaderOnly v0.4-root disables a curated list of 209 ad / webview / reward-video / file-provider / APK-download / installer-jump components while deliberately keeping core reading and ordinary book-download paths such as:

- core reader activities
- book APIs
- `com.shuqi.download`
- `com.aliwx.android.downloads`
- OkDownload
- login / sync

The component operation requires UID 0 on Android 16+ because shell/Shizuku cannot change individual component enabled state for a normal non-test app.

## Iteration history

### v0.1

Attempted component disable from Shizuku/shell. Result:

- disabled: 0
- failed: 209

No component state changed.

### v0.2

Changed PackageManager invocation, but the underlying shell-UID restriction remained. Result again:

- disabled: 0
- failed: 209

Also exposed a counter bug where `grep -c ... || echo 0` could print two zero lines.

### v0.3-root

Re-exec through `su`, verify UID 0, preflight one component, then bulk-disable. Runtime output:

- `PREFLIGHT_OK`
- `COMMAND_RESULT: expected=209 disabled_cmd_ok=209 failed_cmd=0`

The follow-up audit attempted to parse `/data/system/users/0/package-restrictions.xml`; on this device/build that parser could not locate the expected package block and produced a false-negative audit warning. The disable commands themselves had succeeded.

### v0.4-root — accepted

Audit was changed to query PackageManager live state with `dumpsys package` and read the per-user `disabledComponents:` list.

User verification on 2026-12-12:

```text
=== ShuQi ReaderOnly AUDIT v0.4-root ===
package=com.shuqi.controller version=12.7.3.271 user=0 uid=0
No operations.
Default mode: default
SYSTEM_ALERT_WINDOW: default
MANAGE_EXTERNAL_STORAGE: default; rejectTime=+1m22s423ms ago
AUDIT_RESULT: expected=209 disabled=209 not_disabled=0
```

Accepted result:

- component list expected: 209
- reported disabled by PackageManager: 209
- not disabled: 0
- status: PASS

## AppOps note

Do **not** record the AppOps portion as verified deny. The final audit still reported default mode for the queried operations. The verified hardening result is the 209/209 component disable state plus the separate AdGuard app-scoped network rules.

The user had already denied ordinary runtime permissions; this record does not claim that AppOps deny states persisted.

## AdGuard layer

`ShuQi_AdGuard_Rules_v0.1.txt` is app-scoped to `com.shuqi.controller` and blocks:

- obvious `.apk` payload URLs
- selected Noah/Insight/Yolink ad endpoints
- Tencent GDT endpoints
- ShuQi/Alibaba analytics endpoints not needed for reading

This is complementary to the PackageManager component hardening. It does not replace the component disable layer.

## Restore / regression

The final root script contains `restore` mode to return all listed components to default state.

After any ShuQi app update, do not assume the 209-component list is still complete. The script intentionally checks version `12.7.3.271`; a newer version should be re-audited before forcing the old list.

## Final status

**PASS for ShuQi 12.7.3.271 component hardening: 209/209 disabled, 0 missing.**

Still to observe in normal use:

- bookshelf
- login / sync
- reading / page turns
- optional chapter offline download
- whether any ad-triggered APK download survives through an unlisted host-app path
