# ShuQi Reader AdBlock LSPosed — runtime confirmation — 2026-12-12

Target:

- package: `com.shuqi.controller`
- version: `12.7.3.271`
- versionCode: `350`
- source APK SHA-256: `fe3d21b8e5eb3398a3198914fd2b994e6dbc4af2139e5ca1275a9988303bc0f8`

Purpose: remove ShuQi's host-reader full-page ad/member page inserted between normal novel pages. This is separate from the previously verified 209/209 third-party ad/download component hardening.

## Hooks

- `com.shuqi.reader.ad.b.w0(d6.g, com.aliwx.android.readsdk.bean.m): boolean` -> always `false`
- `com.shuqi.reader.ad.a.e(com.aliwx.android.readsdk.bean.m, d6.g, String, String, boolean, boolean): void` -> no-op

The module does not patch or re-sign ShuQi and does not intentionally hook login, bookshelf, payment, book APIs, core reader activities, or chapter download.

## Runtime evidence

LSPosed logs on 2026-12-12 repeatedly showed:

```text
(com.shuqi.controller) ShuQiReaderAdBlock: hooked b.w0 -> false (dynamic ad-page insertion disabled)
(com.shuqi.controller) ShuQiReaderAdBlock: hooked a.e -> no-op (compose-time ad-page index insertion disabled)
(com.shuqi.controller) ShuQiReaderAdBlock: install complete: hooks=2/2 process=com.shuqi.controller

(com.shuqi.controller:channel) ShuQiReaderAdBlock: hooked b.w0 -> false (dynamic ad-page insertion disabled)
(com.shuqi.controller:channel) ShuQiReaderAdBlock: hooked a.e -> no-op (compose-time ad-page index insertion disabled)
(com.shuqi.controller:channel) ShuQiReaderAdBlock: install complete: hooks=2/2 process=com.shuqi.controller:channel
```

Repeated restarts reproduced `hooks=2/2`; no failed hook was observed in the supplied evidence.

User runtime result after enabling the module: normal page turning continued and the previously observed full-page member/video-ad interruption had not reappeared during the observation window.

## Status

- Hook installation: **CONFIRMED 2/2** in main and `:channel` processes.
- Behavioral result: **effective in current observation window**.
- Keep the separate ReaderOnly 209/209 component hardening and app-scoped AdGuard rules enabled.
- Re-audit after any ShuQi update because the hook targets obfuscated classes/methods and exact signatures.
