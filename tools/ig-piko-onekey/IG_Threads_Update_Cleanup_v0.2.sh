#!/system/bin/sh
# Full cleanup of the IG/Threads update artifacts in Download and our own work directories.
set -eu
umask 077
CM_DL=/sdcard/Download
CM_TMP=/data/local/tmp
CM_IG=d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3
CM_THREADS=6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510
CM_REMOVED=0
CM_WORK=
CM_OWN_LOCK=0
cm_stop() { echo "STOP: $*" >&2; echo "REMOVED_ITEMS=$CM_REMOVED" >&2; exit 1; }
[ "$#" = 0 ] || cm_stop "不接受自訂路徑或參數。"
[ "$(id -u)" = 0 ] || cm_stop "請在 Shizuku Runner 用 su -c 執行。"
[ "$(getprop ro.product.model)" = V2329A ] || cm_stop "只適用目前 V2329A。"
[ "$(getprop ro.build.version.sdk)" = 37 ] || cm_stop "只適用目前 SDK 37。"
CM_BB=${IG_THREADS_CLEAN_BB:-}
if [ -z "$CM_BB" ]; then
    for CM_CAND in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox /data/adb/ap/bin/busybox /data/adb/modules/mountify/bin/busybox /system/bin/busybox; do
        if [ -x "$CM_CAND" ]; then CM_BB=$CM_CAND; break; fi
    done
fi
[ -n "$CM_BB" ] && [ -x "$CM_BB" ] || cm_stop "找不到既有 BusyBox。"
CM_DL_REAL=$("$CM_BB" readlink -f "$CM_DL") || cm_stop "無法確認 Download 位置。"
CM_TMP_REAL=$("$CM_BB" readlink -f "$CM_TMP") || cm_stop "無法確認暫存位置。"
[ -d "$CM_DL_REAL" ] && [ -d "$CM_TMP_REAL" ] || cm_stop "清理目錄不存在。"
case "$CM_DL_REAL" in /data/media/0/Download) ;; /data/*|/system/*|/vendor/*|/product/*) cm_stop "Download 指向私人或系統目錄，已停止。";; esac
[ "$CM_TMP_REAL" = "$CM_TMP" ] || cm_stop "暫存根目錄不是預期的實際位置。"
cm_digest() {
    CM_DIGEST_LINE=$("$CM_BB" sha256sum "$1") || return 1
    CM_DIGEST_VALUE=${CM_DIGEST_LINE%% *}
    [ "${#CM_DIGEST_VALUE}" = 64 ] || return 1
    case "$CM_DIGEST_VALUE" in *[!0-9a-f]*) return 1;; esac
    printf '%s\n' "$CM_DIGEST_VALUE"
}
cm_inside() {
    CM_CANON=$("$CM_BB" readlink -f "$1") || return 1
    case "$CM_CANON" in "$CM_DL_REAL"/*|"$CM_TMP_REAL"/*) return 0;; *) return 1;; esac
}
cm_app_path() {
    CM_PM_OUTPUT=$(printf '' | /system/bin/pm path --user 0 "$1" 2>&1) || cm_stop "無法查詢 $1：$CM_PM_OUTPUT"
    CM_BASE=$(printf '%s\n' "$CM_PM_OUTPUT" | "$CM_BB" sed -n 's/^package://p')
    [ -n "$CM_BASE" ] && [ -r "$CM_BASE" ] || cm_stop "$1 不是可讀取的單一 APK。"
    cm_inside "$CM_BASE" && cm_stop "已安裝 APK 位於清理範圍，已停止。"
    printf '%s\n' "$CM_BASE"
}
cm_check_apps() {
    CM_INSTALLED_IG=$(cm_app_path com.instagram.android) || return 1
    CM_INSTALLED_THREADS=$(cm_app_path com.instagram.barcelona) || return 1
    [ "$(cm_digest "$CM_INSTALLED_IG")" = "$CM_IG" ] || return 1
    [ "$(cm_digest "$CM_INSTALLED_THREADS")" = "$CM_THREADS" ] || return 1
}
cm_check_apps || cm_stop "兩個已安裝成品與成功版本不符；沒有開始清理。"
echo 'INSTALLED_IG_THREADS_VERIFIED'
for CM_L in "$CM_TMP/ig_piko_onekey.lock" "$CM_TMP/ig_piko_threads_fix.lock"; do
    [ ! -e "$CM_L" ] || cm_stop "仍有 IG 修補工作鎖：$CM_L"
done
CM_LOCK=$CM_TMP/ig_threads_full_cleanup.lock
mkdir "$CM_LOCK" 2>/dev/null || cm_stop "另一個清理工作可能仍在執行。"
CM_OWN_LOCK=1
cm_finish() {
    if [ -n "$CM_WORK" ]; then "$CM_BB" rm -rf "$CM_WORK" || return 1; CM_WORK=; fi
    if [ "$CM_OWN_LOCK" = 1 ]; then "$CM_BB" rmdir "$CM_LOCK" || return 1; CM_OWN_LOCK=0; fi
}
trap 'cm_finish || true' EXIT
trap 'exit 130' INT TERM HUP
CM_ALLOCATED=$CM_TMP/ig_threads_cleanup_$$
mkdir "$CM_ALLOCATED" || cm_stop "無法建立清理暫存。"
CM_WORK=$CM_ALLOCATED
cat > "$CM_WORK/known.tsv" <<'CM_KNOWN_ARTIFACTS'
178 1247b031ce7d5fc4302af5d9dec7600ba5a1194cf28c6d9485e2dc3034bd4e11
648 aa3b96613efc67f676da1ce0d8a9919c84c47855ef9fd813ab173c6872adf72e
648 ff3c1673914982fc29386ad9dd001fd1989c08cb349aed55ca416eace4ff5ab2
1393 3c252ecfd01d35ad4bc873f66414dfa22e9454095c77b9931e4c2c21542083b3
1488 a6ff5ecc6c12ec097d179b758b23c396acb697e5a12cc1f7d48c3332ad034671
1887 45d52144178f78681a56739c367397996fd938a52536ba7ae3528436688e02a7
1890 b4862ee39faa8ed0f73e7c02f160eaa9f691fe1582b8f1e00cf16e7eb2608b40
3605 3f2e5c4817ee7ee458daf5c07f31c0e33d70b22725c4e8925cc48a881dbfb6ed
3714 a399c9779776fd78c5a435c3d311196cee87fadea22756b54a4fdf977924a551
4582 2d47e959d8aa5402c16942234783ab20df3cc5b8fe6a156f04c62085e3a498f7
11092 f3af2d774ea8cf10812244c818926d7b0503cb288b0745dc82ffecceb96979f8
11197 8c140f043adfb5f8e47c66cee16832cef89a8174b2648e4d80cd49f1e7152e01
15824 d9730ea8ad5266f805708a6591ad3637e542357bfd4349f48dce7a2805fb37b0
21235 43ea7f5c4bc1e6f74395c11cffc3a7c8caf13bf58338bc5d7c6b85c37cc4f0dc
26944 4c6a5f773f3fa5935ff116960471a7bd232718dc2d450ec69d45919bfa1783c1
39879 c1dabbf801ce4046e11afc8b5ccf77458de81705c0079810b5c516435e747ff5
62833 4df4e15ebdcd4622ed9c793aeec9b15237c216b142aa88b621e6ac9395217624
104755 01c0f208a32d57103ae696ad6ba4e47550ad407f66508d63f78bd3389afb3c8e
109430 f542091445d12a8e45b11815ae7af61f7a26859ab4968f261e27e233178ebbaa
109437 f1d4865d18b88e6ebbc5fae2bea1129e1d53ae865d3b4349d49383485685ca7c
125885 2b94f0688677930f637596c5f8706e7361297b2fd150863e9fcf0b345da0a7e3
151919 cd8b72ce1f529ac7d5519dbc427ece22bca1e6a8128bb0bfdc5faf3564f86673
2070517 d2ea9f291e71aaebaeb5ab0d91ff054185eabd14077c74c206afd67554c83005
12360843 91c76897c7f05feffd7bc0363796d44d06a96341edfaf0956a11d3c36f748fae
47664439 51f182516d93f46bf783e9e1878301ca9153cc3c44dc22f0d0a882f1469e4226
156917420 5b1fb7805763762b33057d1f7813a2d435e637ad064a7267edf24c6041010cf9
162246240 6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510
CM_KNOWN_ARTIFACTS
CM_SIZES=$("$CM_BB" awk '{print $1}' "$CM_WORK/known.tsv" | "$CM_BB" sort -u)

# Name matching is restricted to the exact tool families and app versions used in this task.
# Generic keystores are deleted only by an exact known digest, never by their extension/name.
cm_classify_file() {
    CM_ACTION=ignore
    CM_NAME=${1##*/}
    CM_LOWER=$(printf '%s' "$CM_NAME" | "$CM_BB" tr '[:upper:]' '[:lower:]')
    case "$CM_LOWER" in
        ig_piko_onekey_v0.1.*.sh*|ig_piko_resumeinstall_v0.*.sh*|ig_piko_threadsfix_v0.1.*.sh*|ig_piko_threadsfix_v0.1.*.zip*|ig_piko_threadsfix_v0.1.*_run*.txt*|ig_piko_cleanup_20261204*.sh*|ig_piko_cleanup_20261204*_run*.txt*|ig_threads_update_cleanup_v0.2*.sh*) CM_ACTION=remove; return;;
        threads_hush_455_install_v0.1*.sh*|threads_hush_455_build_receipt_20261204*.json*|threads_hush_455_update*.md*|threads_update_assessment_20261204*.md*|ig_threads_regression_20261204*.md*) CM_ACTION=remove; return;;
        *instagram*456.0.0.53.78*.apk*|*instagram*456.0.0.53.78*.xapk*|*instagram*456.0.0.53.78*.apks*|instagram_456_piko_threadsfix_v0.1*.apk*) CM_ACTION=remove; return;;
        *threads*455.0.0.55.72*.apk*|*threads*455.0.0.55.72*.xapk*|*threads*455.0.0.55.72*.apks*) CM_ACTION=remove; return;;
        *morphe*2.10.2*.apk*|patches-3.12.0-dev.7*.mpp*|patches-0.0.18*.mpp*) CM_ACTION=remove; return;;
    esac
    [ -f "$1" ] || return 0
    CM_SIZE=$("$CM_BB" stat -c %s "$1") || return 1
    if "$CM_BB" awk -v n="$CM_SIZE" '$1==n {found=1} END {exit !found}' "$CM_WORK/known.tsv"; then
        CM_SHA=$(cm_digest "$1") || return 1
        if "$CM_BB" awk -v n="$CM_SIZE" -v h="$CM_SHA" '$1==n && $2==h {found=1} END {exit !found}' "$CM_WORK/known.tsv"; then
            CM_ACTION=remove; return 0
        fi
    fi
    case "$CM_LOWER" in ks.keystore|ks\ \(*\).keystore) CM_ACTION=review;; esac
}
cm_collect() {
    # All depths below Download, with no symlink following. This also finds renamed exact copies.
    set -- "$CM_DL_REAL" -xdev '(' -type d -o -type l ')' '(' -name IG_Piko_OneKey -o -name IG_Piko_ThreadsFix -o -name Threads_Hush_OneKey -o -name 'IG_Piko_ThreadsFix_v0.1.[0-3]' -o -name 'IG_Piko_ThreadsFix_v0.1.[0-3] (*)' ')' -print0
    "$CM_BB" find "$@" > "$CM_WORK/dirs0" || return 1
    "$CM_BB" find "$CM_TMP" -maxdepth 1 '(' -name 'IG_Piko_OneKey_*' -o -name 'IG_Piko_ThreadsFix_*' -o -name 'ig_threads_fix_01[23]' -o -name 'IG_Piko_ResumeInstall*.sh' -o -name 'IG_Piko_Cleanup_20261204*.sh' -o -name 'Threads_Hush_455_Install_v0.1*.sh' -o -name 'IG_Threads_Update_Cleanup_v0.2*.sh' ')' -print0 >> "$CM_WORK/dirs0" || return 1
    set -- "$CM_DL_REAL" -xdev -type f '(' -iname 'IG_Piko_*' -o -iname 'IG_Threads_Update_Cleanup_v0.2*' -o -iname 'Threads_Hush_455*' -o -iname '*instagram*456.0.0.53.78*' -o -iname '*threads*455.0.0.55.72*' -o -iname '*morphe*2.10.2*' -o -iname 'patches-3.12.0-dev.7*' -o -iname 'patches-0.0.18*' -o -iname '*ks*.keystore' -o -iname 'Threads_Update_Assessment_20261204*' -o -iname 'IG_Threads_Regression_20261204*'
    for CM_SIZE_ARG in $CM_SIZES; do set -- "$@" -o -size "${CM_SIZE_ARG}c"; done
    set -- "$@" ')' -print0
    "$CM_BB" find "$@" > "$CM_WORK/files0" || return 1
}
echo '[Cleanup] 掃描更新安裝包、補丁、腳本、暫存與備份…'
cm_collect || cm_stop "掃描未完成；沒有開始刪除。"
cm_remove() {
    [ -e "$1" ] || [ -L "$1" ] || return 0
    if ! cm_inside "$1"; then printf 'PRESERVED_OUTSIDE_SCOPE %s\n' "$1"; return 0; fi
    "$CM_BB" rm -rf -- "$1" || cm_stop "刪除失敗：$1"
    [ ! -e "$1" ] && [ ! -L "$1" ] || cm_stop "項目刪除後仍存在：$1"
    CM_REMOVED=$((CM_REMOVED+1))
    printf 'REMOVED %s\n' "$1"
}
while IFS= read -r -d '' CM_PATH; do cm_remove "$CM_PATH"; done < "$CM_WORK/dirs0"
while IFS= read -r -d '' CM_PATH; do
    [ -e "$CM_PATH" ] || [ -L "$CM_PATH" ] || continue
    if ! cm_inside "$CM_PATH"; then printf 'PRESERVED_OUTSIDE_SCOPE %s\n' "$CM_PATH"; continue; fi
    cm_classify_file "$CM_PATH" || cm_stop "無法辨識檔案：$CM_PATH"
    [ "$CM_ACTION" != remove ] || cm_remove "$CM_PATH"
done < "$CM_WORK/files0"

cm_check_apps || cm_stop "已刪除部分檔案，但已安裝成品的後續核對未通過。"
echo 'INSTALLED_IG_THREADS_UNCHANGED'
cm_collect || cm_stop "剩餘項目掃描失敗，不能宣稱清理完成。"
CM_LEFT=0
while IFS= read -r -d '' CM_PATH; do
    CM_LEFT=$((CM_LEFT+1)); printf 'REMAINING %s\n' "$CM_PATH"
done < "$CM_WORK/dirs0"
while IFS= read -r -d '' CM_PATH; do
    if ! cm_inside "$CM_PATH"; then
        CM_LEFT=$((CM_LEFT+1)); printf 'REMAINING_OUTSIDE_SCOPE %s\n' "$CM_PATH"; continue
    fi
    cm_classify_file "$CM_PATH" || cm_stop "剩餘檔案辨識失敗：$CM_PATH"
    case "$CM_ACTION" in remove|review) CM_LEFT=$((CM_LEFT+1)); printf 'REMAINING_%s %s\n' "$CM_ACTION" "$CM_PATH";; esac
done < "$CM_WORK/files0"
cm_finish || cm_stop "清理本身的暫存移除未完成。"
trap - EXIT INT TERM HUP
echo "REMOVED_ITEMS=$CM_REMOVED"
echo "REMAINING_MATCHES=$CM_LEFT"
if [ "$CM_LEFT" = 0 ]; then
    echo 'CLEANUP_COMPLETE'
    echo '本次可辨識的 IG／Threads 更新檔、備份、紀錄已移除；已安裝 App 與資料未改動。'
else
    echo 'CLEANUP_NEEDS_REVIEW：以上剩餘項目沒有刪除，尚未全部清完。'
    exit 2
fi
