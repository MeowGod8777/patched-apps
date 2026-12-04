#!/system/bin/sh
# Continue the verified APK. Root is used for flags, not required by pm itself.
# Reuses the v0.1 script's --finish-flags branch, which runs before its UID guard.
set -eu
stop() { echo "STOP: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || stop "請用 su -c 執行；安裝後的底欄設定需要既有臨時 Root。"
[ "$(getprop ro.product.model)" = V2329A ] || stop "此接續腳本只對應 V2329A。"
JOB=/sdcard/Download/IG_Piko_OneKey/20261204_113141
APK=$JOB/Instagram_456.0.0.53.78_Piko_3.12.0-dev.7.apk
FINISH=/sdcard/Download/IG_Piko_ResumeInstall_v0.1.sh
EXPECTED=65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055
[ -r "$APK" ] || stop "找不到先前成品：$APK"
[ -r "$FINISH" ] || stop "找不到已下載的 v0.1 接續腳本；不會開始安裝。"
ACTUAL=$(sha256sum "$APK"); ACTUAL=${ACTUAL%% *}
[ "$ACTUAL" = "$EXPECTED" ] || stop "成品雜湊不符。"
SIZE=$(stat -c %s "$APK")
[ "$SIZE" -gt 0 ] || stop "成品為空。"
echo "[IG Resume] 沿用已完成 APK；Root 安裝，輸入／輸出使用管線。"
# Never pass the Download log file or Runner's terminal as pm's fd 0/1/2.
# Capture pm's status separately: Success text alone must not imply success.
INSTALL_STATUS=0
INSTALL_OUTPUT=$(cat "$APK" | /system/bin/pm install -r --user 0 -S "$SIZE" -- - 2>&1) || INSTALL_STATUS=$?
printf '%s\n' "$INSTALL_OUTPUT" > "$JOB/install-pipe.log"
printf '%s\n' "$INSTALL_OUTPUT"
[ "$INSTALL_STATUS" = 0 ] && printf '%s\n' "$INSTALL_OUTPUT" | grep -qx Success || stop "覆蓋安裝未成功；紀錄：$JOB/install-pipe.log。未重跑修補或解除安裝。"
echo "[IG Resume] Android 已回報 Success，接續底欄設定。"
sh "$FINISH" --finish-flags || { echo "新版已安裝；底欄設定未完成，可在 Piko 設定手動開啟。"; exit 2; }
echo "[IG Resume] 完成，請開啟 IG；實際底欄外觀仍需在 App 確認。"
