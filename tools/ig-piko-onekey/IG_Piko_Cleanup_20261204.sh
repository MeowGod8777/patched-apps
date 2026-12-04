#!/system/bin/sh
# Remove this day's IG build artifacts; keep the successful result and rollback backup.
set -eu
IG_KEEP=/sdcard/Download/IG_Piko_ThreadsFix/20261204_140312
IG_GOOD=$IG_KEEP/Instagram_456_Piko_ThreadsFix_v0.1.apk
IG_EXPECTED=d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3
for IG_LOCK in /data/local/tmp/ig_piko_onekey.lock /data/local/tmp/ig_piko_threads_fix.lock; do
    [ ! -d "$IG_LOCK" ] || { echo "STOP: IG 修補工作鎖仍在；未清理。"; exit 1; }
done
IG_SUM=$(sha256sum "$IG_GOOD")
[ "${IG_SUM%% *}" = "$IG_EXPECTED" ] || { echo "STOP: 保留成品核對不符；未清理。"; exit 1; }
rm -rf /data/local/tmp/IG_Piko_OneKey_20261204_* /data/local/tmp/IG_Piko_ThreadsFix_20261204_* \
    /data/local/tmp/ig_threads_fix_012 /data/local/tmp/ig_threads_fix_013
rm -f /data/local/tmp/IG_Piko_ResumeInstall_fixed.sh
for IG_DIR in /sdcard/Download/IG_Piko_OneKey/20261204_* /sdcard/Download/IG_Piko_ThreadsFix/20261204_*; do
    [ "$IG_DIR" = "$IG_KEEP" ] || rm -rf "$IG_DIR"
done
rm -f /sdcard/Download/IG_Piko_OneKey_v0.1.*.sh \
    /sdcard/Download/IG_Piko_ResumeInstall_v0.*.sh \
    /sdcard/Download/IG_Piko_ThreadsFix_v0.1.*.sh \
    /sdcard/Download/IG_Piko_ThreadsFix_v0.1.*.zip \
    /sdcard/Download/IG_Piko_ThreadsFix_v0.1.*_RUN.txt
echo "CLEANUP_DONE"
echo "已保留成功 APK、修正前備份與最後一次紀錄：$IG_KEEP"
echo "原始下載檔、Morphe、補丁與簽章檔未刪除；已安裝的 App 與資料未改動。"
