#!/system/bin/sh
# IG Piko OneKey 0.1.0 — V2329A, main Android user, existing Piko APK.
# Uses the unchanged JVM and patcher host in Morphe Manager 2.10.2.
# No network, app-data wipe, uninstall, mount module, or reboot.
set -eu
umask 077
VERSION=0.1.0
MANAGER_SHA=51f182516d93f46bf783e9e1878301ca9153cc3c44dc22f0d0a882f1469e4226
PATCH_SHA=91c76897c7f05feffd7bc0363796d44d06a96341edfaf0956a11d3c36f748fae
KEY_SHA=a399c9779776fd78c5a435c3d311196cee87fadea22756b54a4fdf977924a551
HELPER_SHA=43ea7f5c4bc1e6f74395c11cffc3a7c8caf13bf58338bc5d7c6b85c37cc4f0dc
DOWNLOADS=${IG_DOWNLOADS:-/sdcard/Download}
PKG=com.instagram.android
SELF=$0
PATCH_PID=
LOCK=/data/local/tmp/ig_piko_onekey.lock
WORK=
OUT=
INSTALLED=0

die() { echo "STOP: $*" >&2; exit 1; }
say() { echo "[IG OneKey] $*"; }
[ "$(id -u)" = 0 ] || die "請在 Shizuku Runner 用 su -c 'sh /sdcard/Download/IG_Piko_OneKey_v0.1.0.sh' 執行。"
[ "$(getprop ro.product.model)" = V2329A ] || die "此版本只適用 V2329A。"
[ "$(getprop ro.build.version.sdk)" = 37 ] || die "此版本以目前 Android 17 / SDK 37 為範圍。"
[ "$(am get-current-user | tr -d '\r\n')" = 0 ] || die "請在手機主要使用者（user 0）執行。"
case "$(getprop ro.product.cpu.abi)" in arm64-v8a) ;; *) die "需要 arm64-v8a。";; esac
[ -d "$DOWNLOADS" ] || die "找不到下載目錄：$DOWNLOADS"

BB=
for b in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox /data/adb/ap/bin/busybox /data/adb/modules/mountify/bin/busybox /system/bin/busybox; do
    if [ -x "$b" ] && "$b" --list 2>/dev/null | /system/bin/grep -qx unxz; then BB=$b; break; fi
done
if [ -z "$BB" ]; then
    b=$(command -v busybox 2>/dev/null || true)
    if [ -n "$b" ] && "$b" --list 2>/dev/null | /system/bin/grep -qx unxz; then BB=$b; fi
fi
[ -n "$BB" ] || die "找不到支援 unxz 的 BusyBox；未改動 IG。把這行回傳即可。"
mkdir "$LOCK" 2>/dev/null || die "另一個工作可能仍在執行：$LOCK"

finish() {
    code=$?
    trap - EXIT INT TERM HUP
    if [ -n "$PATCH_PID" ] && kill -0 "$PATCH_PID" 2>/dev/null; then kill "$PATCH_PID" 2>/dev/null || true; fi
    if [ -n "$OUT" ] && [ -n "$WORK" ] && [ -d "$WORK" ]; then
        for n in events.jsonl jvm.log prepare.log signing.log plan.json request.json output.sha256; do
            [ ! -f "$WORK/$n" ] || "$BB" cp "$WORK/$n" "$OUT/$n" 2>/dev/null || true
        done
    fi
    rmdir "$LOCK" 2>/dev/null || true
    if [ "$code" -ne 0 ]; then
        if [ "$INSTALLED" = 1 ]; then
            echo "新版已覆蓋安裝；後續底欄設定未完成。可在 Piko → Recommended flags 手動開 Floating tab bar。" >&2
        else
            echo "本次未完成更新；腳本沒有解除安裝或清除 IG 資料。" >&2
        fi
        [ -z "$OUT" ] || echo "LOG_DIR=$OUT" >&2
        if [ -n "$WORK" ]; then
            [ ! -f "$WORK/jvm.log" ] || "$BB" tail -n 12 "$WORK/jvm.log" >&2
            [ ! -f "$WORK/prepare.log" ] || "$BB" tail -n 12 "$WORK/prepare.log" >&2
            [ ! -f "$WORK/signing.log" ] || "$BB" tail -n 12 "$WORK/signing.log" >&2
            [ ! -f "$WORK/events.jsonl" ] || "$BB" tail -n 3 "$WORK/events.jsonl" >&2
        fi
    fi
    exit "$code"
}
trap finish EXIT
trap 'exit 130' INT TERM HUP

STAMP=$(/system/bin/date +%Y%m%d_%H%M%S)
WORK=/data/local/tmp/IG_Piko_OneKey_${STAMP}_$$
OUT=$DOWNLOADS/IG_Piko_OneKey/$STAMP
mkdir -p "$WORK" "$OUT"
chmod 700 "$WORK"
FREE_KB=$("$BB" df -Pk /data | "$BB" awk 'END {print $4}')
[ "$FREE_KB" -ge 2097152 ] || die "請保留至少 2 GiB 內部空間。"

find_hash() {
    pat=$1; expected=$2
    "$BB" find "$DOWNLOADS" -maxdepth 2 -type f -iname "$pat" -print > "$WORK/find-list"
    while IFS= read -r p; do
        h=$("$BB" sha256sum "$p" | "$BB" cut -d ' ' -f 1)
        if [ "$h" = "$expected" ]; then echo "$p"; return 0; fi
    done < "$WORK/find-list"
    return 1
}
say "核對已下載檔案與原版修補引擎…"
MANAGER=$(find_hash '*morphe*.apk' "$MANAGER_SHA" || true)
if [ -z "$MANAGER" ]; then
    p=$(pm path app.morphe.manager 2>/dev/null | "$BB" sed -n 's/^package://p' | "$BB" head -n 1)
    if [ -n "$p" ] && [ "$("$BB" sha256sum "$p" | "$BB" cut -d ' ' -f 1)" = "$MANAGER_SHA" ]; then MANAGER=$p; fi
fi
[ -n "$MANAGER" ] || die "找不到原版 morphe-manager-2.10.2.apk（已下載版本或內容不符）。"
PATCH=$(find_hash '*.mpp' "$PATCH_SHA" || true)
[ -n "$PATCH" ] || die "找不到完整的 patches-3.12.0-dev.7.mpp。"
KEY=$(find_hash '*.keystore' "$KEY_SHA" || true)
[ -n "$KEY" ] || die "找不到你 GitHub 原本的 ks.keystore。"
pm path "$PKG" 2>/dev/null | "$BB" sed -n 's/^package://p' > "$WORK/installed-paths"
BASE=$("$BB" head -n 1 "$WORK/installed-paths")
[ -n "$BASE" ] && [ -r "$BASE" ] || die "目前主使用者未安裝可讀取的 IG。"
"$BB" cp "$MANAGER" "$WORK/manager.apk"
"$BB" cp "$PATCH" "$WORK/patches.mpp"
"$BB" cp "$KEY" "$WORK/ks.keystore"
"$BB" sed '1,/^__IG_HELPER_BASE64__$/d' "$SELF" | "$BB" base64 -d > "$WORK/helper.jar"
[ "$("$BB" sha256sum "$WORK/helper.jar" | "$BB" cut -d ' ' -f 1)" = "$HELPER_SHA" ] || die "腳本內容不完整，請重新下載。"

say "解開 Morphe 內建 JVM（第一次需要一點時間）…"
mkdir -p "$WORK/runtime"
"$BB" unzip -p "$WORK/manager.apk" assets/jvm/arm64-v8a.zip.xz > "$WORK/runtime.zip.xz"
"$BB" unxz -c "$WORK/runtime.zip.xz" > "$WORK/runtime.zip"
"$BB" unzip -oq "$WORK/runtime.zip" -d "$WORK/runtime"
"$BB" unzip -p "$WORK/manager.apk" assets/jvm/modules.xz > "$WORK/modules.xz"
"$BB" unxz -c "$WORK/modules.xz" > "$WORK/runtime/lib/modules"
"$BB" unzip -p "$WORK/manager.apk" assets/jvm/patcher-host.jar.xz > "$WORK/host.jar.xz"
"$BB" unxz -c "$WORK/host.jar.xz" > "$WORK/host.jar"
"$BB" unzip -p "$WORK/manager.apk" lib/arm64-v8a/libjava_exec.so > "$WORK/java"
chmod 700 "$WORK/java"
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
export IG_DENSITY=$(wm density | "$BB" awk '/density:/ {n=$NF} END {if(n>0)print n;else print 480}')
CP=$WORK/helper.jar:$WORK/host.jar:$WORK/manager.apk
jrun() {
    LD_LIBRARY_PATH=$WORK/runtime/lib "$WORK/java" -Xms64m -Xmx2048m -XX:-UsePerfData --enable-native-access=ALL-UNNAMED \
        "-Djava.io.tmpdir=$WORK/tmp" "-XX:ErrorFile=$WORK/hs_err_pid%p.log" -cp "$CP" "$@"
}
mkdir -p "$WORK/tmp"
if ! jrun -version > "$WORK/jvm.log" 2>&1; then die "內建 JVM 未能啟動；未更新 IG。"; fi
say "辨識 IG 原版、驗證 Meta 簽章、核對 R8 簽章與 14 項補丁…"
if ! jrun IGOneKey prepare "$WORK" "$DOWNLOADS" "$BASE" > "$WORK/prepare.log" 2>&1; then die "前置核對未通過。"; fi
"$BB" cat "$WORK/prepare.log"

say "開始修補，請讓 Runner 保持執行；通常需要數分鐘。"
: > "$WORK/events.jsonl"
jrun app.morphe.manager.patcher.host.HostMainKt "$WORK/commands.jsonl" "$WORK/events.jsonl" > "$WORK/jvm.log" 2>&1 &
PATCH_PID=$!
LAST=
while kill -0 "$PATCH_PID" 2>/dev/null; do
    L=$("$BB" tail -n 1 "$WORK/events.jsonl" | "$BB" cut -c 1-260)
    if [ -n "$L" ] && [ "$L" != "$LAST" ]; then echo "$L"; LAST=$L; fi
    "$BB" sleep 5
done
STATUS=0
wait "$PATCH_PID" || STATUS=$?
PATCH_PID=
[ "$STATUS" = 0 ] || die "修補程序結束碼 $STATUS。"
if ! jrun IGOneKey events "$WORK/events.jsonl"; then die "補丁未全部通過，停止安裝。"; fi

say "沿用原簽章，驗證輸出 APK…"
SIGNED=$WORK/Instagram_456.0.0.53.78_Piko_3.12.0-dev.7.apk
if ! jrun IGOneKey sign "$WORK" "$BASE" "$SIGNED" > "$WORK/signing.log" 2>&1; then die "簽章或輸出檢查未通過。"; fi
"$BB" cat "$WORK/signing.log"
"$BB" cp "$SIGNED" "$OUT/Instagram_456.0.0.53.78_Piko_3.12.0-dev.7.apk"
mkdir -p "$OUT/previous-apks"
while IFS= read -r p; do
    [ -z "$p" ] || "$BB" cp "$p" "$OUT/previous-apks/$("$BB" basename "$p")"
done < "$WORK/installed-paths"

APP_DATA=/data/user/0/$PKG
PREF_DIR=$APP_DATA/shared_prefs
PREF=$PREF_DIR/piko_recommended_flags_v3.xml
PREF_SOURCE=$PREF
am force-stop "$PKG"
if [ -f "$PREF.bak" ]; then PREF_SOURCE=$PREF.bak; fi
if [ -f "$PREF_SOURCE" ]; then "$BB" cp "$PREF_SOURCE" "$OUT/recommended-flags-before.xml"; fi
if ! jrun IGOneKey flags "$PREF_SOURCE" "$WORK/flags.xml"; then die "無法保留既有底欄設定，未更新 IG。"; fi

say "覆蓋安裝新版 IG（保留現有資料）…"
am force-stop "$PKG"
if ! pm install -r "$SIGNED" > "$OUT/install.log" 2>&1; then
    "$BB" cat "$OUT/install.log"; die "Android 拒絕更新；不會解除安裝舊版。"
fi
"$BB" cat "$OUT/install.log"
"$BB" grep -qx Success "$OUT/install.log" || die "安裝結果未明確回報 Success，停止後續設定。"
INSTALLED=1

# Android preferences must retain the application's UID and its existing SELinux categories.
am force-stop "$PKG"
APP_OWNER=$("$BB" stat -c '%u:%g' "$APP_DATA")
if [ ! -d "$PREF_DIR" ]; then
    mkdir "$PREF_DIR"; chown "$APP_OWNER" "$PREF_DIR"; chmod 700 "$PREF_DIR"
    DATA_CONTEXT=$(/system/bin/ls -Zd "$APP_DATA" | "$BB" awk '{print $1}')
    case "$DATA_CONTEXT" in u:object_r:*:s0*) chcon "$DATA_CONTEXT" "$PREF_DIR";; *) die "App 目錄 SELinux context 無法確認。";; esac
fi
PREF_CONTEXT=$(/system/bin/ls -Zd "$PREF_DIR" | "$BB" awk '{print $1}')
case "$PREF_CONTEXT" in u:object_r:*:s0*) ;; *) die "SharedPreferences 的 SELinux context 無法確認。";; esac
PREF_NEW=$PREF.onekey-new
"$BB" cp "$WORK/flags.xml" "$PREF_NEW"
chown "$APP_OWNER" "$PREF_NEW"
chmod 600 "$PREF_NEW"
chcon "$PREF_CONTEXT" "$PREF_NEW"
"$BB" mv -f "$PREF_NEW" "$PREF"
if [ -f "$PREF.bak" ]; then "$BB" cp "$PREF.bak" "$OUT/recommended-flags-android-backup.xml"; "$BB" rm -f "$PREF.bak"; fi

# Supply the fixed upstream catalog if this install has never downloaded it.
CATALOG=$APP_DATA/files/piko_recommended_flags_v3.json
if [ ! -s "$CATALOG" ] && [ -d "$APP_DATA/files" ]; then
    jrun IGOneKey catalog "$WORK/catalog.json"
    "$BB" cp "$WORK/catalog.json" "$CATALOG.onekey-new"
    chown "$APP_OWNER" "$CATALOG.onekey-new"; chmod 600 "$CATALOG.onekey-new"
    FILE_CONTEXT=$(/system/bin/ls -Zd "$APP_DATA/files" | "$BB" awk '{print $1}')
    case "$FILE_CONTEXT" in u:object_r:*:s0*) chcon "$FILE_CONTEXT" "$CATALOG.onekey-new";; *) die "Files 目錄 SELinux context 無法確認。";; esac
    "$BB" mv -f "$CATALOG.onekey-new" "$CATALOG"
fi
"$BB" grep -q '126024::12' "$PREF" || die "底欄設定寫入未通過。"
say "完成：新版已安裝，Floating tab bar 開關已啟用。"
say "APK、紀錄與舊版安裝檔：$OUT"
say "底欄實際外觀仍以 IG 畫面為準；Homecoming 配置可能不支援此開關。"
COMPONENT=$(cmd package resolve-activity --brief --user 0 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$PKG" 2>/dev/null | "$BB" tail -n 1)
case "$COMPONENT" in "$PKG"/*) am start --user 0 -n "$COMPONENT" >/dev/null 2>&1 || true;; esac
# Do not leave the copied signing key or large disposable JVM/patcher workspace behind after success.
"$BB" rm -rf "$WORK/runtime" "$WORK/tmp" "$WORK/patch-workspace"
"$BB" rm -f "$WORK/ks.keystore" "$WORK/input.apk" "$WORK/input.apkm" "$WORK/input.apks" "$WORK/input.xapk" \
    "$WORK/unsigned.apk" "$WORK/merged.apk" "$WORK/runtime.zip" "$WORK/runtime.zip.xz" "$WORK/modules.xz" \
    "$WORK/host.jar.xz" "$WORK/manager.apk" "$WORK/patches.mpp" "$SIGNED"
exit 0
__IG_HELPER_BASE64__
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
