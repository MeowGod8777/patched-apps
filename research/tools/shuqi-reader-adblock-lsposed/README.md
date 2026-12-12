# ShuQi Reader AdBlock — LSPosed test module

Exact target:

- package: `com.shuqi.controller`
- version: `12.7.3.271`
- versionCode: `350`
- source APK SHA-256: `fe3d21b8e5eb3398a3198914fd2b994e6dbc4af2139e5ca1275a9988303bc0f8`

This test module does only two hooks:

1. `com.shuqi.reader.ad.b.w0(d6.g, com.aliwx.android.readsdk.bean.m): boolean` -> always `false`
   - prevents dynamic ad-page insertion during page turns.
2. `com.shuqi.reader.ad.a.e(com.aliwx.android.readsdk.bean.m, d6.g, String, String, boolean, boolean): void` -> no-op
   - prevents compose-time ad index/page insertion.

It does **not** patch or re-sign ShuQi, and does not hook login, payment, bookshelf, book APIs, chapter download, or core reader activities.

The module refuses to install hooks if ShuQi version name/code do not exactly match the target.

Test only with LSPosed scope set to `com.shuqi.controller`.
