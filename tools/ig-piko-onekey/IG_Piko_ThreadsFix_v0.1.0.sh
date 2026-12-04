#!/system/bin/sh
# V2329A / SDK 37. Follow-up candidate: existing Piko APK, same-key Threads only.
# Reuses already-unpacked Morphe JVM. No full patch run, preference writes, reboot or uninstall.
set -eu
umask 077
PKG=com.instagram.android
THREADS=com.instagram.barcelona
BASE=/sdcard/Download/IG_Piko_OneKey/20261204_113141/Instagram_456.0.0.53.78_Piko_3.12.0-dev.7.apk
BASE_SHA=65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055
PAYLOAD_SHA=7da4c7ce371c12e5429fb0e21536b229c25fbf2956a364bd8fe8dd4353a70d1a
say() { echo "[IG Threads Fix] $*"; }
stop() { echo "STOP: $*" >&2; exit 1; }
hash() { sha256sum "$1" | cut -d ' ' -f 1; }
capture() { CAPTURE_STATUS=0; CAPTURE_OUTPUT=$("$@" </dev/null 2>&1) || CAPTURE_STATUS=$?; }
install_apk() {
    file=$1
    bytes=$(stat -c %s "$file")
    status=0
    result=$(cat "$file" | /system/bin/pm install -r --user 0 -S "$bytes" -- - 2>&1) || status=$?
    printf '%s\n' "$result"
    printf '%s\n' "$result" > "$OUT/install.log"
    [ "$status" = 0 ] && printf '%s\n' "$result" | grep -qx Success
}
[ "$(id -u)" = 0 ] || stop "請在 Runner 使用 su -c 執行。"
[ "$(getprop ro.product.model)" = V2329A ] || stop "只適用 V2329A。"
[ "$(getprop ro.build.version.sdk)" = 37 ] || stop "只適用目前 SDK 37。"
capture /system/bin/am get-current-user
[ "$CAPTURE_STATUS" = 0 ] && [ "$CAPTURE_OUTPUT" = 0 ] || stop "只適用 user 0。"
[ -r "$BASE" ] && [ "$(hash "$BASE")" = "$BASE_SHA" ] || stop "先前已完成 APK 不在或 hash 不符。"
STAMP=$(date +%Y%m%d_%H%M%S)
OUT=/sdcard/Download/IG_Piko_ThreadsFix/$STAMP
mkdir -p "$OUT"
if [ "${1:-}" = --rollback ]; then
    say "恢復原本已驗證的 IG 456 APK，保留 App 資料與底欄設定。"
    install_apk "$BASE" || stop "恢復安裝未成功；紀錄：$OUT/install.log"
    say "已恢復修補前的 IG 456。"
    exit 0
fi
[ "$#" = 0 ] || stop "不支援的參數。"
CACHE=
for p in /data/local/tmp/IG_Piko_OneKey_20261204_113141_*; do
    if [ -x "$p/java" ] && [ -r "$p/runtime/lib/modules" ] && [ -r "$p/helper.jar" ] && [ -r "$p/host.jar" ] && [ -r "$p/ks.keystore" ]; then CACHE=$p; break; fi
done
[ -n "$CACHE" ] || stop "找不到先前已解開的 JVM；先不要重跑原完整腳本。"
[ "$(hash "$CACHE/java")" = 66220f9a31a8717f0001371a21aba1520dd9b0d4f49422928636dd38dd9f2970 ] || stop "JVM launcher hash 不符。"
[ "$(hash "$CACHE/runtime/lib/modules")" = f076132b62772065686185c50a18271ad830cd1acbd1ba50bccde7157eb4e415 ] || stop "JVM modules hash 不符。"
[ "$(hash "$CACHE/host.jar")" = 8565a5f087d4c238212c36b0b5e15d3e5bd5bc247aed8f62546bc04bb2d80ce2 ] || stop "Host hash 不符。"
[ "$(hash "$CACHE/helper.jar")" = 43ea7f5c4bc1e6f74395c11cffc3a7c8caf13bf58338bc5d7c6b85c37cc4f0dc ] || stop "原 helper hash 不符。"
capture /system/bin/pm path --user 0 "$PKG"
[ "$CAPTURE_STATUS" = 0 ] || stop "無法讀取目前 IG：$CAPTURE_OUTPUT"
IG_PATH=$(printf '%s\n' "$CAPTURE_OUTPUT" | sed -n 's/^package://p' | head -n 1)
[ -n "$IG_PATH" ] && [ -r "$IG_PATH" ] && [ "$(hash "$IG_PATH")" = "$BASE_SHA" ] || stop "目前 IG 已與本次已驗證成品不同，停止覆蓋。"
capture /system/bin/pm path --user 0 "$THREADS"
[ "$CAPTURE_STATUS" = 0 ] || stop "無法讀取 Threads：$CAPTURE_OUTPUT"
THREADS_PATH=$(printf '%s\n' "$CAPTURE_OUTPUT" | sed -n 's/^package://p' | head -n 1)
[ -n "$THREADS_PATH" ] && [ -r "$THREADS_PATH" ] || stop "找不到官方 package 的 Threads。"
BB=
for p in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox /data/adb/ap/bin/busybox /data/adb/modules/mountify/bin/busybox; do
    if [ -x "$p" ]; then BB=$p; break; fi
done
[ -n "$BB" ] || stop "找不到既有 BusyBox。"
WORK=/data/local/tmp/IG_Piko_ThreadsFix_${STAMP}_$$
mkdir -p "$WORK"
LOCK=/data/local/tmp/ig_piko_threads_fix.lock
mkdir "$LOCK" 2>/dev/null || stop "另一個接續工作可能仍在執行。"
PID=
finish() {
    code=$?; trap - EXIT INT TERM HUP
    if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then kill "$PID" 2>/dev/null || true; fi
    [ ! -f "$WORK/patch.log" ] || cp "$WORK/patch.log" "$OUT/patch.log" 2>/dev/null || true
    rmdir "$LOCK" 2>/dev/null || true
    if [ "$code" != 0 ]; then echo "LOG_DIR=$OUT" >&2; fi
    exit "$code"
}
trap finish EXIT
trap 'exit 130' INT TERM HUP
"$BB" sed '1,/^__IG_THREADS_PAYLOAD_BASE64__$/d' "$0" | "$BB" base64 -d > "$WORK/threads-fix.jar"
[ "$(hash "$WORK/threads-fix.jar")" = "$PAYLOAD_SHA" ] || stop "腳本下載不完整。"
say "沿用已解開 JVM；只補 IG 的同 key Threads 證書處理。"
say "先核對 IG 與 Threads 的 package／原 build key，再處理單一 DEX。"
LD_LIBRARY_PATH=$CACHE/runtime/lib "$CACHE/java" -Xms64m -Xmx1536m -XX:-UsePerfData --enable-native-access=ALL-UNNAMED \
    "-Djava.io.tmpdir=$WORK" -cp "$WORK/threads-fix.jar:$CACHE/helper.jar:$CACHE/host.jar:$CACHE/manager.apk" \
    IGThreadsFix apply "$BASE" "$IG_PATH" "$THREADS_PATH" "$WORK" "$CACHE/ks.keystore" > "$WORK/patch.log" 2>&1 &
PID=$!
START=$(date +%s)
LAST=
while kill -0 "$PID" 2>/dev/null; do
    LINE=$(tail -n 1 "$WORK/patch.log")
    if [ -n "$LINE" ] && [ "$LINE" != "$LAST" ]; then echo "$LINE"; LAST=$LINE; fi
    NOW=$(date +%s)
    if [ "$((NOW-START))" -ge 300 ]; then
        kill "$PID" 2>/dev/null || true
        "$BB" sleep 1
        kill -9 "$PID" 2>/dev/null || true
        wait "$PID" 2>/dev/null || true
        PID=
        stop "準備超過 300 秒，已停止；尚未安裝。"
    fi
    "$BB" sleep 2
done
STATUS=0
wait "$PID" || STATUS=$?
PID=
cat "$WORK/patch.log"
[ "$STATUS" = 0 ] && grep -q '^THREADS_FIX_APK_VERIFIED ' "$WORK/patch.log" || stop "單點修補未通過驗證；IG 未被替換。"
SIGNED=$WORK/Instagram_456_Piko_ThreadsFix_v0.1.apk
[ -r "$SIGNED" ] && [ "$(hash "$SIGNED")" = "$(cat "$WORK/output.sha256" | tr -d '\r\n')" ] || stop "輸出 hash 不符。"
[ "$(hash "$IG_PATH")" = "$BASE_SHA" ] || stop "修補期間 IG 已改動，停止安裝。"
cp "$SIGNED" "$OUT/Instagram_456_Piko_ThreadsFix_v0.1.apk"
say "已驗證單點候選，覆蓋安裝；底欄偏好設定不改動。"
capture /system/bin/am force-stop --user 0 "$PKG"
[ "$CAPTURE_STATUS" = 0 ] || stop "停止 IG 失敗：$CAPTURE_OUTPUT"
install_apk "$SIGNED" || stop "安裝未成功；不會解除安裝。"
say "候選已安裝。請開 IG 點同一個 Threads 貼文／按鈕確認；這是待實測修正。"
echo "LOG_DIR=$OUT"
exit 0
__IG_THREADS_PAYLOAD_BASE64__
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
