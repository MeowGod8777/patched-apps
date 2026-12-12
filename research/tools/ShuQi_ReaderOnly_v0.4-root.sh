#!/system/bin/sh
# ShuQi Reader-Only hardening v0.4-root for com.shuqi.controller 12.7.3.271
# Exact source APK SHA-256: fe3d21b8e5eb3398a3198914fd2b994e6dbc4af2139e5ca1275a9988303bc0f8
# Android 16+: component-level enable/disable is blocked for shell UID on non-test apps.
# This version requires UID 0 and will try to re-exec itself through su when launched from Shizuku/adb shell.
# Modes: apply | audit | restore

PKG="com.shuqi.controller"
EXPECT_VER="12.7.3.271"
MODE="${1:-apply}"
ROOT_MARK="${2:-}"
SELF="$0"

# Root preflight. Android's PackageManager rejects component-state changes from shell UID.
if [ "$(id -u 2>/dev/null)" != "0" ]; then
  if command -v su >/dev/null 2>&1; then
    ROOT_UID="$(su -c 'id -u' 2>/dev/null | tr -d '\r' | tail -n1)"
  else
    ROOT_UID=""
  fi
  if [ "$ROOT_UID" = "0" ]; then
    exec su -c "sh '$SELF' '$MODE' __root"
  fi
  echo "ERROR: UID 0 required for component-level hardening on Android 16+."
  echo "Current UID: $(id -u 2>/dev/null) (Shizuku/adb shell is normally 2000)."
  echo "Grant root to the shell/runner or execute this script from a root-capable terminal, then rerun."
  exit 10
fi

USER_ID="$(am get-current-user 2>/dev/null | tr -d '\r' | head -n1)"
case "$USER_ID" in ""|*[!0-9]*) USER_ID=0 ;; esac
LOG="/sdcard/Download/ShuQi_ReaderOnly_v04_$(date +%Y%m%d_%H%M%S).log"

say() { echo "$*" | tee -a "$LOG"; }

if ! pm path --user "$USER_ID" "$PKG" >/dev/null 2>&1; then
  echo "ERROR: $PKG not installed for user $USER_ID"; exit 2
fi
VER=$(dumpsys package "$PKG" 2>/dev/null | sed -n 's/.*versionName=//p' | head -n1 | tr -d '\r')
if [ "$VER" != "$EXPECT_VER" ] && [ "${FORCE:-0}" != "1" ]; then
  echo "REFUSE: installed version=$VER, expected=$EXPECT_VER"
  echo "For another version only if you accept the risk: FORCE=1 sh $0 $MODE"
  exit 3
fi

COMPONENTS='service|com.qq.e.comm.DownloadService
service|com.kwad.sdk.api.proxy.app.FileDownloadService$SharedMainProcessService
service|com.kwad.sdk.api.proxy.app.FileDownloadService$SeparateProcessService
service|com.kwad.sdk.api.proxy.app.DownloadService
service|com.kwad.sdk.api.proxy.app.ServiceProxyRemote
service|com.ss.android.socialbase.downloader.downloader.IndependentProcessDownloadService
service|com.noah.plugin.api.install.remote.SplitInstallService
service|com.noah.plugin.api.install.SplitCleanService
service|com.noah.plugin.api.request.SplitUpdateService
activity|com.shuqi.ad.activity.AdApkDetailActivity
activity|com.shuqi.controller.ad.huichuan.view.rewardvideo.HCRewardVideoActivity
activity|com.shuqi.controller.ad.huichuan.webview.HCBrowserActivity
provider|com.uapp.adversdk.file.FileProvider
activity|com.uapp.adversdk.webview.BrowserActivity
provider|com.heytap.msp.mobad.api.MobFileProvider_Decorated_adn_oppo
service|com.opos.mobad.service.DownloadService
provider|com.opos.mobad.provider.MobAdGlobalProvider_Decorated_adn_oppo
service|com.opos.mobad.service.AdService
activity|com.opos.mobad.activity.AdActivity
activity|com.opos.mobad.activity.VideoActivity
activity|com.opos.mobad.ui.feedback.FeedBackWebViewActivity
receiver|com.byazt.ir.Collector
activity|com.ss.android.downloadlib.activity.TTDelegateActivity
activity|com.byazt.nr.JumpKllkActivity
receiver|com.byazt.ab.DownloadReceiver
activity|com.ss.android.socialbase.appdownloader.view.DownloadHandleNotificationActivity
service|com.byazt.a.DownloadHandlerService
activity|com.ss.android.socialbase.appdownloader.view.DownloadTaskDeleteActivity
activity|com.byazt.ep.JumpUnknownSourceActivity
service|com.byazt.a.RetryJobSchedulerService
service|com.byazt.cz.DownloadNotificationService
service|com.byazt.j.CSJDownloadService
service|com.byazt.g.DownloadHandleService
service|com.byazt.j.SqlDownloadCacheService
service|com.byazt.j.CSJIndependentProcessDownloadService
activity|com.bytedance.sdk.openadsdk.core.activity.base.TTNativePageActivity
activity|com.bytedance.sdk.openadsdk.core.activity.base.TTWebPageActivity
activity|com.bytedance.sdk.openadsdk.core.activity.base.TTSevenScreenWebPageActivity
activity|com.bytedance.sdk.openadsdk.core.activity.base.TTVideoWebPageActivity
activity|com.bytedance.sdk.openadsdk.core.activity.base.TTVideoScrollWebPageActivity
activity|com.bytedance.sdk.openadsdk.core.activity.base.TTDelegateActivity
activity|com.bytedance.sdk.openadsdk.core.component.reward.activity.TTRewardVideoActivity
activity|com.bytedance.sdk.openadsdk.core.component.reward.activity.TTFullScreenVideoActivity
activity|com.bytedance.sdk.openadsdk.core.component.reward.activity.TTRewardVideoLandscapeActivity
activity|com.bytedance.sdk.openadsdk.core.component.reward.activity.TTFullScreenVideoLandscapeActivity
service|com.byazt.tp.BinderPoolService
activity|com.byazt.nz.Stub_Standard_Activity
activity|com.byazt.nz.Stub_Standard_Portrait_Activity
activity|com.byazt.nz.Stub_Standard_Activity_T
activity|com.byazt.nz.Stub_Standard_Landscape_Activity
activity|com.byazt.nz.Stub_Activity
activity|com.byazt.nz.Stub_SingleTask_Activity_T
activity|com.byazt.nz.Stub_SingleTask_Activity
service|com.byazt.tf.ApiDownloadHandlerService
activity|com.byazt.tf.ApiDownloadHandleNotificationActivity
activity|com.bytedance.android.openliveplugin.stub.activity.DouyinAuthorizeActivityProxy
activity|com.bytedance.android.openliveplugin.stub.activity.DouyinAuthorizeActivityLiveProcessProxy
activity|com.bytedance.android.openliveplugin.stub.activity.StubActivity$Activity_Portrait
activity|com.bytedance.android.openliveplugin.stub.activity.StubActivity$Activity_Portrait2
activity|com.bytedance.android.openliveplugin.stub.activity.StubActivity$Activity_Portrait3
activity|com.bytedance.android.openliveplugin.stub.activity.StubActivity$Activity_Portrait4
activity|com.bytedance.android.openliveplugin.stub.activity.StubActivity$Activity_Portrait5
activity|com.byted.live.lite.Activity_bytelive_singleTask4
activity|com.byted.live.lite.Activity_bytelive_singleTop3
activity|com.byted.live.lite.Activity_bytelive_singleTop2
activity|com.byted.live.lite.Activity_bytelive_singleTop5
activity|com.byted.live.lite.Activity_bytelive_singleTop4
activity|com.byted.live.lite.Activity_bytelive_standard
activity|com.byted.live.lite.Activity_bytelive_singleTop1
activity|com.byted.live.lite.Activity_bytelive_singleTask1
activity|com.byted.live.lite.Activity_bytelive_singleTop6
activity|com.byted.live.lite.Activity_bytelive_singleTask2
activity|com.byted.live.lite.Activity_bytelive_singleTask3
activity|com.byted.live.lite.Activity_main_singleTask1
activity|com.byted.live.lite.Activity_main_singleTask2
activity|com.byted.live.lite.Activity_main_singleTask3
activity|com.byted.live.lite.Activity_main_singleTask4
activity|com.byted.live.lite.Activity_main_standard
activity|com.byted.live.lite.Activity_main_singleTop1
activity|com.byted.live.lite.Activity_main_singleTop2
activity|com.byted.live.lite.Activity_main_singleInstance1
activity|com.byted.live.lite.Activity_main_singleTop5
activity|com.byted.live.lite.Activity_main_singleTop6
activity|com.byted.live.lite.Activity_main_singleTop3
activity|com.byted.live.lite.Activity_main_singleTop4
activity|com.byted.live.lite.Activity_bytelive_singleInstance1
provider|com.bytedance.sdk.openadsdk.TTFileProvider
provider|com.byazt.rpm.TTMultiProvider_Decorated_adn_pangolin_sdk
provider|com.byazt.eh.DownloaderServerManager_Decorated_adn_pangolin_sdk
provider|com.byazt.eh.MainServerManager_Decorated_adn_pangolin_sdk
provider|com.byazt.qk.MainProcessProviderProxy_Decorated_adn_pangolin_sdk
provider|com.byazt.kl.FileProvider_Decorated_adn_pangolin_sdk
provider|com.bytedance.android.openliveplugin.process.server.LiveServerManager_Decorated_adn_pangolin_sdk
provider|com.byted.live.lite.ServerManager_bytelive_Decorated_adn_pangolin_sdk
provider|com.byted.live.lite.ServerManager_push_Decorated_adn_pangolin_sdk
provider|com.byted.live.lite.ServerManager_downloader_Decorated_adn_pangolin_sdk
provider|com.baidu.mobads.sdk.api.BdFileProvider
activity|com.baidu.mobads.sdk.api.AppActivity
activity|com.baidu.mobads.sdk.api.MobRewardVideoActivity
activity|com.baidu.mobads.sdk.api.BdShellActivity
activity|com.kwad.sdk.api.proxy.app.AdWebViewActivity
activity|com.kwad.sdk.api.proxy.app.KsFullScreenVideoActivity
activity|com.kwad.sdk.api.proxy.app.KsFullScreenLandScapeVideoActivity
activity|com.kwad.sdk.api.proxy.app.KsRewardVideoActivity
activity|com.kwad.sdk.api.proxy.app.KSRewardLandScapeVideoActivity
activity|com.kwad.sdk.api.proxy.app.FeedDownloadActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$KsTrendsActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$ProfileHomeActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$ProfileVideoDetailActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$TubeProfileActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$ChannelDetailActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$TubeDetailActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$EpisodeDetailActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$RequestInstallPermissionActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity1
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$GoodsPlayBackActivity
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity2
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity3
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity4
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity5
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity6
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity7
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity8
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity9
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity10
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity11
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity12
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity13
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity14
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity15
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity16
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity17
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity18
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity19
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity20
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity21
provider|com.kwad.sdk.api.proxy.app.AdSdkFileProvider
provider|com.kwad.sdk.api.proxy.app.AdSdkProvider
receiver|com.kwad.sdk.api.proxy.app.AdDownloadReceiver
service|com.kwad.sdk.api.proxy.app.ServiceProxy
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity22
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity23
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity24
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity25
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity26
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity27
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity28
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity29
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity30
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity31
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity32
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity33
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity34
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity35
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity36
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity37
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity38
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity39
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity40
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity41
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity42
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity43
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity44
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity45
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity46
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity47
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity48
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity49
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity50
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity51
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity52
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity53
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity54
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity55
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity56
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity57
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity58
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity59
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity60
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity61
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity62
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity63
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity64
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity65
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity66
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity67
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity68
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity69
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity70
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity71
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity72
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity73
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity74
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity75
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity76
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity77
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity78
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity79
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity80
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity81
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity82
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity83
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity84
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity85
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity86
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity87
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity88
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity89
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity90
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity91
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity92
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity93
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity94
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity95
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity96
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity97
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity98
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity99
activity|com.kwad.sdk.api.proxy.app.BaseFragmentActivity$FragmentActivity100
receiver|com.ubix.blk.base.common.DownloadAPK$NotificationActionReceiver
service|com.ubix.ssp.open.comm.DownloadService
activity|com.ubix.ssp.open.comm.AdActivity
activity|com.ubix.ssp.open.comm.UBiXWebViewActivity
activity|com.ubix.ssp.open.comm.UBiXVideoActivity
provider|com.ubix.blk.api.AFFileProvider
provider|com.ubix.ssp.open.comm.UBiXFileProvider_Decorated_adn_ubix_sdk
activity|com.noah.plugin.api.extension.fakecomponents.FakeActivity
service|com.noah.plugin.api.extension.fakecomponents.FakeService
activity|com.noah.adn.huichuan.view.rewardvideo.HCRewardVideoActivity
activity|com.noah.adn.huichuan.webview.BrowserActivity
activity|com.noah.adn.huichuan.webview.AdHybridBrowserActivity
activity|com.noah.adn.huichuan.webview.AdHybridBrowserTransparentActivity
activity|com.noah.adn.huichuan.view.ui.dialog.HcDownLoadDialog
activity|com.noah.adn.huichuan.view.HCCommonActivity
provider|com.noah.adn.huichuan.file.FileProvider
activity|com.shuqi.controller.ad.common.view.rewardvideo.RewardVideoActivity
provider|com.qq.e.comm.GDTFileProvider
activity|com.qq.e.ads.ADActivity
activity|com.qq.e.ads.PortraitADActivity
activity|com.qq.e.ads.LandscapeADActivity
activity|com.qq.e.ads.RewardvideoPortraitADActivity
activity|com.qq.e.ads.RewardvideoLandscapeADActivity
activity|com.qq.e.ads.DialogActivity
activity|com.jd.ad.sdk.bl.adinteraction.deeplink.JADWebViewActivity
provider|com.jd.ad.sdk.dl.cache.multiprocess.JADMultiProvider
activity|com.jd.ad.sdk.bl.adinteraction.deeplink.JADTransparentActivity
activity|com.huawei.openalliance.ad.activity.FeedbackActivity
activity|com.huawei.openalliance.ad.activity.PPSLauncherActivity
activity|com.huawei.openalliance.ad.activity.PPSBridgeActivity
activity|com.huawei.openalliance.ad.activity.PPSNotificationActivity
activity|com.huawei.openalliance.ad.activity.AgProtocolActivity
activity|com.huawei.openalliance.ad.activity.TemplateStubActivity
activity|com.huawei.openalliance.ad.activity.ComplianceActivity
activity|com.huawei.openalliance.ad.activity.PPSShareActivity
provider|com.huawei.openalliance.ad.provider.PPSECProvider
'

count_components() {
  printf '%s\n' "$COMPONENTS" | awk -F'|' 'NF>=2 && $2!="" {n++} END {print n+0}'
}

dumpsys_user_block() {
  dumpsys package "$PKG" 2>/dev/null | awk -v u="$USER_ID" '
    $0 ~ "^[[:space:]]*User " u ":" {on=1; print; next}
    on && $0 ~ "^[[:space:]]*User [0-9]+:" {exit}
    on {print}
  '
}

audit_components() {
  EXPECT="$(count_components)"
  HIT=0
  MISS=0
  USER_BLOCK="$(dumpsys_user_block)"
  if [ -z "$USER_BLOCK" ]; then
    say "AUDIT_WARNING: dumpsys package did not expose User $USER_ID state."
    return 2
  fi
  DISABLED_LIST="$(printf '%s\n' "$USER_BLOCK" | awk '
    /disabledComponents:/ {inside=1; next}
    inside && /enabledComponents:/ {exit}
    inside && /^[[:space:]]*[A-Za-z0-9_.$]+[[:space:]]*$/ {
      line=$0
      sub(/^[[:space:]]+/, "", line)
      sub(/[[:space:]]+$/, "", line)
      print line
      next
    }
    inside && /^[[:space:]]*[A-Za-z][A-Za-z0-9 _-]*:/ {exit}
  ')"
  if [ -z "$DISABLED_LIST" ]; then
    say "AUDIT_WARNING: User $USER_ID has no readable disabledComponents list in dumpsys output."
    printf '%s\n' "$USER_BLOCK" >>"$LOG"
    return 2
  fi
  while IFS='|' read T C; do
    [ -z "$C" ] && continue
    if printf '%s\n' "$DISABLED_LIST" | grep -Fxq "$C"; then
      HIT=$((HIT + 1))
      echo "AUDIT_DISABLED $T $C" >>"$LOG"
    else
      MISS=$((MISS + 1))
      echo "AUDIT_NOT_DISABLED $T $C" >>"$LOG"
    fi
  done <<EOF
$COMPONENTS
EOF
  say "AUDIT_RESULT: expected=$EXPECT disabled=$HIT not_disabled=$MISS"
  [ "$MISS" -eq 0 ]
}

case "$MODE" in
  apply)
    say "=== ShuQi ReaderOnly APPLY v0.4-root ==="
    say "package=$PKG version=$VER user=$USER_ID uid=$(id -u)"
    for OP in android:request_install_packages android:system_alert_window android:manage_external_storage; do
      if cmd appops set --user "$USER_ID" "$PKG" "$OP" deny >>"$LOG" 2>&1; then
        echo "APPOP_SET $OP deny" >>"$LOG"
      else
        echo "APPOP_FAILED $OP" >>"$LOG"
      fi
    done
    for P in android.permission.CAMERA android.permission.RECORD_AUDIO android.permission.READ_CALENDAR android.permission.WRITE_CALENDAR; do
      pm revoke --user "$USER_ID" "$PKG" "$P" >>"$LOG" 2>&1 || true
    done

    EXPECT="$(count_components)"
    FIRST="$(printf '%s\n' "$COMPONENTS" | awk -F'|' 'NF>=2 && $2!="" {print $2; exit}')"
    say "Preflight: disabling one ad component as root: $FIRST"
    OUT="$(pm disable --user "$USER_ID" "$PKG/$FIRST" 2>&1)"
    RC=$?
    printf '%s\n' "$OUT" >>"$LOG"
    if [ "$RC" -ne 0 ] || ! printf '%s\n' "$OUT" | grep -Fq 'new state: disabled'; then
      say "PREFLIGHT_FAILED: PackageManager still refused the component change. No bulk run performed."
      say "PM_OUTPUT: $OUT"
      say "Log: $LOG"
      exit 11
    fi
    say "PREFLIGHT_OK"

    while IFS='|' read T C; do
      [ -z "$C" ] && continue
      OUT="$(pm disable --user "$USER_ID" "$PKG/$C" 2>&1)"
      RC=$?
      printf 'PM %s %s :: %s\n' "$T" "$C" "$OUT" >>"$LOG"
      if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -Fq 'new state: disabled'; then
        echo "DISABLED $T $C" >>"$LOG"
      else
        echo "FAILED $T $C" >>"$LOG"
      fi
    done <<EOF
$COMPONENTS
EOF

    am force-stop "$PKG" >/dev/null 2>&1 || true
    cmd package wait-for-handler >/dev/null 2>&1 || true
    cmd package wait-for-background-handler >/dev/null 2>&1 || true
    sync >/dev/null 2>&1 || true
    sleep 1
    OK="$(awk '/^DISABLED /{n++} END{print n+0}' "$LOG")"
    FAIL="$(awk '/^FAILED /{n++} END{print n+0}' "$LOG")"
    say "COMMAND_RESULT: expected=$EXPECT disabled_cmd_ok=$OK failed_cmd=$FAIL"

    if audit_components; then
      say "DONE: all listed ad/download components are reported by PackageManager as disabled."
    else
      say "PARTIAL/FAILED: PackageManager-state audit did not reach 100%; inspect AUDIT_NOT_DISABLED lines."
    fi
    say "KEPT: core reading activities, book APIs, com.shuqi.download, com.aliwx.android.downloads, OkDownload, login/sync."
    say "Log: $LOG"
    chmod 0644 "$LOG" 2>/dev/null || true
    ;;

  audit)
    say "=== ShuQi ReaderOnly AUDIT v0.4-root ==="
    say "package=$PKG version=$VER user=$USER_ID uid=$(id -u)"
    for OP in android:request_install_packages android:system_alert_window android:manage_external_storage; do
      cmd appops get --user "$USER_ID" "$PKG" "$OP" 2>&1 | tee -a "$LOG"
    done
    audit_components || true
    say "Log: $LOG"
    chmod 0644 "$LOG" 2>/dev/null || true
    ;;

  restore)
    say "=== ShuQi ReaderOnly RESTORE v0.4-root ==="
    say "package=$PKG version=$VER user=$USER_ID uid=$(id -u)"
    EXPECT="$(count_components)"
    OK=0
    FAIL=0
    while IFS='|' read T C; do
      [ -z "$C" ] && continue
      OUT="$(pm default-state --user "$USER_ID" "$PKG/$C" 2>&1)"
      RC=$?
      printf 'RESTORE %s %s :: %s\n' "$T" "$C" "$OUT" >>"$LOG"
      if [ "$RC" -eq 0 ]; then OK=$((OK + 1)); else FAIL=$((FAIL + 1)); fi
    done <<EOF
$COMPONENTS
EOF
    for OP in android:request_install_packages android:system_alert_window android:manage_external_storage; do
      cmd appops set --user "$USER_ID" "$PKG" "$OP" default >>"$LOG" 2>&1 || true
    done
    am force-stop "$PKG" >/dev/null 2>&1 || true
    say "RESTORE_RESULT: expected=$EXPECT default_cmd_ok=$OK failed_cmd=$FAIL"
    say "Runtime permissions are not re-granted."
    say "Log: $LOG"
    chmod 0644 "$LOG" 2>/dev/null || true
    ;;

  *)
    echo "Usage: sh $0 {apply|audit|restore}"
    exit 1
    ;;
esac
