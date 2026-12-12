package dev.meowgod.shuqireaderadblock;

import android.app.Application;
import android.content.Context;
import android.content.pm.PackageInfo;

import java.util.concurrent.atomic.AtomicBoolean;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XC_MethodReplacement;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

public final class HookEntry implements IXposedHookLoadPackage {
    private static final String TAG = "ShuQiReaderAdBlock";
    private static final String TARGET_PKG = "com.shuqi.controller";
    private static final String TARGET_VERSION = "12.7.3.271";
    private static final long TARGET_VERSION_CODE = 350L;
    private static final AtomicBoolean INSTALLED = new AtomicBoolean(false);

    @Override
    public void handleLoadPackage(final XC_LoadPackage.LoadPackageParam lpparam) throws Throwable {
        if (!TARGET_PKG.equals(lpparam.packageName)) {
            return;
        }

        XposedHelpers.findAndHookMethod(
                Application.class,
                "attach",
                Context.class,
                new XC_MethodHook() {
                    @Override
                    protected void afterHookedMethod(MethodHookParam param) {
                        if (INSTALLED.get()) {
                            return;
                        }
                        final Context context = (Context) param.args[0];
                        if (context == null) {
                            log("attach: context=null; skip");
                            return;
                        }

                        try {
                            PackageInfo pi = context.getPackageManager().getPackageInfo(TARGET_PKG, 0);
                            long code = pi.getLongVersionCode();
                            String name = pi.versionName;
                            if (!TARGET_VERSION.equals(name) || code != TARGET_VERSION_CODE) {
                                log("version gate refused: installed=" + name + " (" + code + ") expected="
                                        + TARGET_VERSION + " (" + TARGET_VERSION_CODE + ")");
                                return;
                            }
                        } catch (Throwable t) {
                            log("version check failed; refusing hooks");
                            XposedBridge.log(t);
                            return;
                        }

                        if (!INSTALLED.compareAndSet(false, true)) {
                            return;
                        }

                        final ClassLoader cl = context.getClassLoader();
                        int ok = 0;

                        // Dynamic page-turn insertion.
                        // Exact APK signature:
                        // com.shuqi.reader.ad.b.w0(d6.g, com.aliwx.android.readsdk.bean.m) -> boolean
                        try {
                            Class<?> dynamicAd = XposedHelpers.findClass("com.shuqi.reader.ad.b", cl);
                            Class<?> markInfo = XposedHelpers.findClass("d6.g", cl);
                            Class<?> chapterInfo = XposedHelpers.findClass("com.aliwx.android.readsdk.bean.m", cl);
                            XposedHelpers.findAndHookMethod(
                                    dynamicAd,
                                    "w0",
                                    markInfo,
                                    chapterInfo,
                                    new XC_MethodReplacement() {
                                        @Override
                                        protected Object replaceHookedMethod(MethodHookParam param) {
                                            return false;
                                        }
                                    }
                            );
                            ok++;
                            log("hooked b.w0 -> false (dynamic ad-page insertion disabled)");
                        } catch (Throwable t) {
                            log("FAILED hook b.w0");
                            XposedBridge.log(t);
                        }

                        // Chapter compose-time ad-index calculation / insertion.
                        // Exact APK signature:
                        // com.shuqi.reader.ad.a.e(m, d6.g, String, String, boolean, boolean) -> void
                        try {
                            Class<?> adConfig = XposedHelpers.findClass("com.shuqi.reader.ad.a", cl);
                            Class<?> chapterInfo = XposedHelpers.findClass("com.aliwx.android.readsdk.bean.m", cl);
                            Class<?> markInfo = XposedHelpers.findClass("d6.g", cl);
                            XposedHelpers.findAndHookMethod(
                                    adConfig,
                                    "e",
                                    chapterInfo,
                                    markInfo,
                                    String.class,
                                    String.class,
                                    boolean.class,
                                    boolean.class,
                                    new XC_MethodReplacement() {
                                        @Override
                                        protected Object replaceHookedMethod(MethodHookParam param) {
                                            return null; // void method: skip all ad-index mutation.
                                        }
                                    }
                            );
                            ok++;
                            log("hooked a.e -> no-op (compose-time ad-page index insertion disabled)");
                        } catch (Throwable t) {
                            log("FAILED hook a.e");
                            XposedBridge.log(t);
                        }

                        log("install complete: hooks=" + ok + "/2 process=" + lpparam.processName);
                    }
                }
        );
    }

    private static void log(String msg) {
        XposedBridge.log(TAG + ": " + msg);
    }
}
