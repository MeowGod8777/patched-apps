#!/system/bin/sh
# Resume the already-built V2329A IG 456 APK. Run from Shizuku Runner WITHOUT su.
set -eu
PKG=com.instagram.android
JOB=/sdcard/Download/IG_Piko_OneKey/20261204_113141
APK=$JOB/Instagram_456.0.0.53.78_Piko_3.12.0-dev.7.apk
EXPECTED=65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055
SELF=$0
stop() { echo "STOP: $*" >&2; exit 1; }

if [ "${1:-}" = --finish-flags ]; then
    [ "$(id -u)" = 0 ] || stop "底欄設定階段需要既有臨時 Root。"
    BB=
    for p in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox /data/adb/ap/bin/busybox /data/adb/modules/mountify/bin/busybox; do
        if [ -x "$p" ]; then BB=$p; break; fi
    done
    [ -n "$BB" ] || stop "找不到既有 BusyBox；新版已安裝，底欄可在 Piko 設定手動開啟。"
    WORK=
    for p in /data/local/tmp/IG_Piko_OneKey_20261204_113141_*; do
        if [ -r "$p/output.sha256" ] && [ "$(cat "$p/output.sha256")" = "$EXPECTED" ] && [ -r "$p/flags.xml" ]; then WORK=$p; break; fi
    done
    [ -n "$WORK" ] || stop "新版已安裝；先前的底欄暫存不在。請到 Piko → Recommended flags 開 Floating tab bar。"
    am force-stop --user 0 "$PKG" </dev/null >/dev/null 2>&1 || stop "無法停止 IG；請手動強制停止後再開底欄。"
    DATA=/data/user/0/$PKG
    PREFDIR=$DATA/shared_prefs
    PREF=$PREFDIR/piko_recommended_flags_v3.xml
    OWNER=$("$BB" stat -c '%u:%g' "$DATA")
    if [ ! -d "$PREFDIR" ]; then
        mkdir "$PREFDIR"; chown "$OWNER" "$PREFDIR"; chmod 700 "$PREFDIR"
        CONTEXT=$(ls -Zd "$DATA" | "$BB" awk '{print $1}')
        case "$CONTEXT" in u:object_r:*:s0*) chcon "$CONTEXT" "$PREFDIR";; *) stop "App SELinux context 無法確認。";; esac
    fi
    CONTEXT=$(ls -Zd "$PREFDIR" | "$BB" awk '{print $1}')
    case "$CONTEXT" in u:object_r:*:s0*) ;; *) stop "SharedPreferences SELinux context 無法確認。";; esac
    [ ! -f "$PREF" ] || "$BB" cp "$PREF" "$JOB/flags-before-resume.xml"
    [ ! -f "$PREF.bak" ] || "$BB" cp "$PREF.bak" "$JOB/flags-android-backup-before-resume.xml"
    "$BB" cp "$WORK/flags.xml" "$PREF.resume-new"
    chown "$OWNER" "$PREF.resume-new"; chmod 600 "$PREF.resume-new"; chcon "$CONTEXT" "$PREF.resume-new"
    "$BB" mv -f "$PREF.resume-new" "$PREF"
    [ ! -f "$PREF.bak" ] || "$BB" rm -f "$PREF.bak"
    CATALOG=$DATA/files/piko_recommended_flags_v3.json
    if [ ! -s "$CATALOG" ] && [ -d "$DATA/files" ]; then
        "$BB" unzip -p "$WORK/helper.jar" recommended-flags.json > "$CATALOG.resume-new"
        [ -s "$CATALOG.resume-new" ] || stop "Catalog 讀取失敗；浮動底欄開關已寫入。"
        chown "$OWNER" "$CATALOG.resume-new"; chmod 600 "$CATALOG.resume-new"
        CONTEXT=$(ls -Zd "$DATA/files" | "$BB" awk '{print $1}')
        case "$CONTEXT" in u:object_r:*:s0*) chcon "$CONTEXT" "$CATALOG.resume-new";; *) stop "Files SELinux context 無法確認。";; esac
        "$BB" mv -f "$CATALOG.resume-new" "$CATALOG"
    fi
    echo "FLOATING_TAB_FLAG_APPLIED 126024::12=enable"
    exit 0
fi

[ "$(id -u)" = 2000 ] || stop "這次請在 Shizuku Runner 直接執行 sh 腳本，不要加 su -c。安裝要使用 uid=2000 的 Shell。"
[ "$(getprop ro.product.model)" = V2329A ] || stop "此接續腳本只對應 V2329A。"
[ -r "$APK" ] || stop "找不到已產出的 APK：$APK"
ACTUAL=$(sha256sum "$APK" | cut -d ' ' -f 1)
[ "$ACTUAL" = "$EXPECTED" ] || stop "成品雜湊不符；不會安裝其他檔案。"
SIZE=$(stat -c %s "$APK")
[ "$SIZE" -gt 0 ] || stop "APK 為空。"
echo "[IG Resume] 已確認先前成品，不重跑修補。"
echo "[IG Resume] 以 Shizuku Shell 串流覆蓋安裝…"
STATUS=0
cat "$APK" | /system/bin/pm install -r --user 0 -S "$SIZE" - > "$JOB/install-shell-stream.log" 2>&1 || STATUS=$?
cat "$JOB/install-shell-stream.log"
[ "$STATUS" = 0 ] && grep -qx Success "$JOB/install-shell-stream.log" || stop "Shell 安裝未成功；紀錄：$JOB/install-shell-stream.log"
echo "[IG Resume] 安裝成功，接續套用底欄設定…"
case "$SELF" in *"'"*) stop "腳本路徑含單引號；請改用原始檔名。";; esac
if ! su -c "sh '$SELF' --finish-flags"; then
    echo "新版已成功安裝；底欄可在 Piko → Recommended flags → Floating tab bar 手動啟用。"
    exit 2
fi
COMPONENT=$(cmd package resolve-activity --brief --user 0 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$PKG" 2>/dev/null | tail -n 1)
case "$COMPONENT" in "$PKG"/*) am start --user 0 -n "$COMPONENT" >/dev/null 2>&1 || true;; esac
echo "[IG Resume] 完成：新版已安裝，浮動底欄開關已套用。"
