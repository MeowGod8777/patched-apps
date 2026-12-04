# Android option parser fixture

`BasicShellCommandHandler.java` is an unmodified AOSP source file, Apache-2.0.

- Source: https://android.googlesource.com/platform/frameworks/libs/modules-utils/+/refs/heads/main/java/com/android/modules/utils/BasicShellCommandHandler.java
- Retrieved: 2026-12-04
- Git blob SHA-1: `32e6f792ad886aa348d4902c5fd402b3580d0007`

The test verifies this blob ID and compiles the complete class with only Binder/Log stubs. The test harness recognizes the three used install options; it does not implement PackageManager or perform an APK installation. Real AOSP `getNextOption` classifies a bare `-` as an option until `--` is consumed. This catches the v0.2 argument bug that the earlier byte-stream sink did not validate.
