#!/system/bin/sh
# Install only the independently verified Threads 455 build, preserving package data.
set -eu
umask 077
HUSH_APK_SHA=6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510
HUSH_APK_BYTES=162246240
HUSH_IG_SHA=d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3
HUSH_INSTALLED=0
hush_stop() {
    echo "STOP: $*" >&2
    [ "$HUSH_INSTALLED" = 0 ] || echo "Threads 已安裝成功，但後續核對未完成；請保留紀錄。" >&2
    exit 1
}
hush_path() {
    HUSH_PATH_OUTPUT=$(printf "" | /system/bin/pm path --user 0 "$1" 2>&1) || hush_stop "無法查詢 $1：$HUSH_PATH_OUTPUT"
    HUSH_BASE=$(printf "%s\n" "$HUSH_PATH_OUTPUT" | sed -n "s/^package://p")
    [ -n "$HUSH_BASE" ] && [ -r "$HUSH_BASE" ] || hush_stop "$1 不是可讀取的單一 APK。"
    printf "%s\n" "$HUSH_BASE"
}
hush_install() {
    HUSH_STATUS=0
    HUSH_RESULT=$(cat "$1" | /system/bin/pm install -r --user 0 -S "$HUSH_APK_BYTES" -- - 2>&1) || HUSH_STATUS=$?
    printf "%s\n" "$HUSH_RESULT"
    printf "%s\n" "$HUSH_RESULT" > "$HUSH_OUT/install.log"
    [ "$HUSH_STATUS" = 0 ] && printf "%s\n" "$HUSH_RESULT" | grep -qx Success
}
[ "$(id -u)" = 0 ] || hush_stop "請在 Shizuku Runner 用 su -c 執行。"
[ "$(getprop ro.product.model)" = V2329A ] || hush_stop "此入口只供目前的 V2329A。"
[ "$(getprop ro.build.version.sdk)" = 37 ] || hush_stop "此入口只供目前的 SDK 37。"
HUSH_APK=
for HUSH_FILE in /sdcard/Download/Threads_455.0.0.55.72_Hush_0.0.18_iQOO12Pro*.apk; do
    [ -f "$HUSH_FILE" ] || continue
    [ "$(stat -c %s "$HUSH_FILE")" = "$HUSH_APK_BYTES" ] || continue
    HUSH_SUM=$(sha256sum "$HUSH_FILE")
    if [ "${HUSH_SUM%% *}" = "$HUSH_APK_SHA" ]; then HUSH_APK=$HUSH_FILE; break; fi
done
[ -n "$HUSH_APK" ] || hush_stop "Download 裡找不到完整的 Threads 455 成品；沒有執行安裝。"
echo "[Threads Update] 成品 SHA-256 已核對。"
HUSH_BEFORE=$(hush_path com.instagram.barcelona)
HUSH_IG=$(hush_path com.instagram.android)
HUSH_SUM=$(sha256sum "$HUSH_IG")
[ "${HUSH_SUM%% *}" = "$HUSH_IG_SHA" ] || hush_stop "目前 IG 不是已驗收的互跳修正版；先停止安裝。"
HUSH_SUM=$(sha256sum "$HUSH_BEFORE"); HUSH_BEFORE_SHA=${HUSH_SUM%% *}
HUSH_OUT=/sdcard/Download/Threads_Hush_OneKey/$(date +%Y%m%d_%H%M%S)
mkdir -p "$HUSH_OUT"
cp "$HUSH_BEFORE" "$HUSH_OUT/before_Threads.apk"
HUSH_SUM=$(sha256sum "$HUSH_OUT/before_Threads.apk")
[ "${HUSH_SUM%% *}" = "$HUSH_BEFORE_SHA" ] || hush_stop "Threads APK 備份核對不符；未安裝。"
printf "%s\n" "$HUSH_BEFORE_SHA" > "$HUSH_OUT/before.sha256"
HUSH_CURRENT=$(hush_path com.instagram.barcelona)
HUSH_SUM=$(sha256sum "$HUSH_CURRENT")
[ "${HUSH_SUM%% *}" = "$HUSH_BEFORE_SHA" ] || hush_stop "備份期間 Threads 已變動；未安裝。"
echo "[Threads Update] 已備份目前 APK，開始同包名、同簽章覆蓋安裝。"
hush_install "$HUSH_APK" || hush_stop "Android 未確認安裝成功；不會解除安裝或清資料。LOG_DIR=$HUSH_OUT"
HUSH_INSTALLED=1
HUSH_AFTER=$(hush_path com.instagram.barcelona)
HUSH_SUM=$(sha256sum "$HUSH_AFTER")
[ "${HUSH_SUM%% *}" = "$HUSH_APK_SHA" ] || hush_stop "Android 回報成功，但安裝後 APK hash 不符。LOG_DIR=$HUSH_OUT"
HUSH_IG=$(hush_path com.instagram.android)
HUSH_SUM=$(sha256sum "$HUSH_IG")
[ "${HUSH_SUM%% *}" = "$HUSH_IG_SHA" ] || hush_stop "Threads 已更新，但 IG 對照核對不符。LOG_DIR=$HUSH_OUT"
echo "THREADS_INSTALL_VERIFIED version=455.0.0.55.72 build=512508369"
echo "IG_UNCHANGED"
echo "請開啟 Threads，再從 IG 點 Threads 按鈕及一則貼文確認互跳。"
echo "LOG_DIR=$HUSH_OUT"
