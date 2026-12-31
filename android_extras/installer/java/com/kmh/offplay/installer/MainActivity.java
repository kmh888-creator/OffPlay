package com.kmh.offplay.installer;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInstaller;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.TextView;

import java.io.BufferedReader;
import java.io.File;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;

/**
 * OffPlay 一键安装器：内嵌 offplay.apk 和 packager.apk（OffPlay 打包器）。
 * 打开后自动安装，自己写 PackageInstaller 会话逐块写入（可显示进度），两个包都装完后尝试自动卸载自己。
 *  - 有 root（su 可用）：pm install 静默安装，安装完静默 pm uninstall 卸载自己；
 *  - 无 root：用 PackageInstaller 会话安装，首次确认/覆盖确认会弹系统弹窗（普通 App 无法跳过），
 *    装完用系统卸载确认框卸载自己。
 */
public class MainActivity extends Activity {
    static final String[] ASSETS = {"offplay.apk", "packager.apk"};
    static final String[] LABELS = {"OffPlay", "OffPlay 打包器"};
    static final String[] PKGS = {"com.kmh.offplay", "com.kmh.offplay.packager"};

    static MainActivity current;

    private final Handler ui = new Handler(Looper.getMainLooper());
    private TextView titleView;
    private TextView statusView;
    private TextView percentView;
    private ProgressBar bar;
    private ScrollView logScroll;
    private TextView logView;
    private Button actionBtn;
    private Button openBtn;

    private final List<String> logs = new ArrayList<>();
    private int idx = 0;
    private boolean started = false;
    private boolean waitingPerm = false;
    private boolean rootMode = false;
    private boolean finished = false;
    private volatile int lastPercent = 0;
    private volatile int lastIdx = -1;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        current = this;
        buildUi();
        log("OffPlay 安装器 v1.7.0 启动");
        log("将依次安装：" + LABELS[0] + "、" + LABELS[1]);

        if (Build.VERSION.SDK_INT >= 26 && !getPackageManager().canRequestPackageInstalls()) {
            waitingPerm = true;
            setStatus("需要「安装未知应用」权限，正在打开设置…", 0);
            log("请在设置里打开「允许来自此来源的应用」开关，然后返回本页面");
            try {
                Intent it = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + getPackageName()));
                startActivity(it);
            } catch (Throwable t) {
                log("无法打开设置页：" + t.getMessage());
                actionBtn.setVisibility(View.VISIBLE);
                actionBtn.setText("我已授权，开始安装");
            }
        } else {
            startFlow();
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (waitingPerm && Build.VERSION.SDK_INT >= 26 && getPackageManager().canRequestPackageInstalls()) {
            waitingPerm = false;
            actionBtn.setVisibility(View.GONE);
            log("已获得安装权限");
            startFlow();
        }
    }

    @Override
    protected void onDestroy() {
        if (current == this) current = null;
        super.onDestroy();
    }

    // ---------------- UI ----------------

    private int dp(int v) {
        return (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, getResources().getDisplayMetrics());
    }

    private void buildUi() {
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(Color.parseColor("#0B1220"));
        root.setPadding(dp(20), dp(36), dp(20), dp(20));

        titleView = new TextView(this);
        titleView.setText("📦 OffPlay 安装器");
        titleView.setTextColor(Color.parseColor("#E6EDF7"));
        titleView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 24);
        titleView.setTypeface(Typeface.DEFAULT_BOLD);
        root.addView(titleView);

        TextView sub = new TextView(this);
        sub.setText("离线一键安装 OffPlay + OffPlay 打包器\n全自动进行，检测进度，安装完成后自动删除本安装器");
        sub.setTextColor(Color.parseColor("#93A4BD"));
        sub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        sub.setPadding(0, dp(6), 0, dp(20));
        root.addView(sub);

        statusView = new TextView(this);
        statusView.setTextColor(Color.parseColor("#E6EDF7"));
        statusView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        root.addView(statusView);

        percentView = new TextView(this);
        percentView.setTextColor(Color.parseColor("#38BDF8"));
        percentView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 34);
        percentView.setTypeface(Typeface.DEFAULT_BOLD);
        percentView.setPadding(0, dp(8), 0, dp(4));
        percentView.setText("0%");
        root.addView(percentView);

        bar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        bar.setMax(100);
        bar.setProgress(0);
        bar.setProgressTintList(android.content.res.ColorStateList.valueOf(Color.parseColor("#38BDF8")));
        bar.setProgressBackgroundTintList(android.content.res.ColorStateList.valueOf(Color.parseColor("#1A2438")));
        root.addView(bar, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(10)));

        actionBtn = new Button(this);
        actionBtn.setText("开始安装");
        actionBtn.setVisibility(View.GONE);
        stylePrimary(actionBtn);
        actionBtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                actionBtn.setVisibility(View.GONE);
                if (!started) startFlow();
            }
        });
        LinearLayout.LayoutParams alp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(48));
        alp.topMargin = dp(16);
        root.addView(actionBtn, alp);

        openBtn = new Button(this);
        openBtn.setText("打开 OffPlay");
        openBtn.setVisibility(View.GONE);
        stylePrimary(openBtn);
        openBtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                try {
                    Intent it = getPackageManager().getLaunchIntentForPackage("com.kmh.offplay");
                    if (it != null) startActivity(it);
                } catch (Throwable ignored) {
                }
            }
        });
        LinearLayout.LayoutParams olp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(48));
        olp.topMargin = dp(12);
        root.addView(openBtn, olp);

        logScroll = new ScrollView(this);
        logView = new TextView(this);
        logView.setTextColor(Color.parseColor("#7C8BA5"));
        logView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        logView.setTypeface(Typeface.MONOSPACE);
        logView.setLineSpacing(0, 1.25f);
        logScroll.addView(logView);
        LinearLayout.LayoutParams llp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f);
        llp.topMargin = dp(18);
        root.addView(logScroll, llp);

        setContentView(root);
    }

    private void stylePrimary(Button b) {
        b.setAllCaps(false);
        b.setTextColor(Color.parseColor("#05121F"));
        b.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        b.setTypeface(Typeface.DEFAULT_BOLD);
        GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT,
                new int[]{Color.parseColor("#38BDF8"), Color.parseColor("#0EA5E9")});
        g.setCornerRadius(dp(14));
        b.setBackground(g);
        b.setGravity(Gravity.CENTER);
    }

    // ---------------- 小工具 ----------------

    private void log(final String s) {
        ui.post(new Runnable() {
            @Override
            public void run() {
                logs.add(s);
                if (logs.size() > 300) logs.remove(0);
                StringBuilder sb = new StringBuilder();
                for (String l : logs) sb.append(l).append('\n');
                logView.setText(sb.toString());
                logScroll.post(new Runnable() {
                    @Override
                    public void run() {
                        logScroll.fullScroll(View.FOCUS_DOWN);
                    }
                });
            }
        });
    }

    private void setStatus(final String s, final int percent) {
        ui.post(new Runnable() {
            @Override
            public void run() {
                statusView.setText(s);
                if (percent >= 0) {
                    bar.setProgress(percent);
                    percentView.setText(percent + "%");
                }
            }
        });
    }

    // ---------------- 流程 ----------------

    private void startFlow() {
        if (started) return;
        started = true;
        setStatus("正在检测安装环境…", 0);
        new Thread(new Runnable() {
            @Override
            public void run() {
                final boolean rooted = detectRoot();
                rootMode = rooted;
                log(rooted ? "检测到 root：将静默安装并静默卸载安装器" : "未检测到 root：使用系统安装会话（会弹出系统确认框）");
                ui.post(new Runnable() {
                    @Override
                    public void run() {
                        if (rooted) runRootFlow();
                        else beginNext(0);
                    }
                });
            }
        }).start();
    }

    /** 检测 su 是否可用（最多等 12 秒，避免无 root 设备上卡住）。 */
    private boolean detectRoot() {
        final AtomicReference<String> out = new AtomicReference<>("");
        final CountDownLatch latch = new CountDownLatch(1);
        Thread t = new Thread(new Runnable() {
            @Override
            public void run() {
                try {
                    Process p = new ProcessBuilder("su", "-c", "id").redirectErrorStream(true).start();
                    BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()));
                    StringBuilder sb = new StringBuilder();
                    String l;
                    while ((l = r.readLine()) != null) sb.append(l).append('\n');
                    p.waitFor();
                    out.set(sb.toString());
                } catch (Throwable ignored) {
                } finally {
                    latch.countDown();
                }
            }
        });
        t.setDaemon(true);
        t.start();
        try {
            latch.await(12, TimeUnit.SECONDS);
        } catch (InterruptedException ignored) {
        }
        return out.get().contains("uid=0");
    }

    private String[] execSu(String cmd, long timeoutMs) {
        try {
            Process p = new ProcessBuilder("su", "-c", cmd).redirectErrorStream(true).start();
            final Process proc = p;
            final CountDownLatch done = new CountDownLatch(1);
            final StringBuilder sb = new StringBuilder();
            Thread reader = new Thread(new Runnable() {
                @Override
                public void run() {
                    try {
                        BufferedReader r = new BufferedReader(new InputStreamReader(proc.getInputStream()));
                        String l;
                        while ((l = r.readLine()) != null) sb.append(l).append('\n');
                    } catch (Throwable ignored) {
                    } finally {
                        done.countDown();
                    }
                }
            });
            reader.setDaemon(true);
            reader.start();
            done.await(timeoutMs, TimeUnit.MILLISECONDS);
            try {
                proc.destroy();
            } catch (Throwable ignored) {
            }
            return new String[]{sb.toString()};
        } catch (Throwable t) {
            return new String[]{"ERR " + t};
        }
    }

    /** root 模式：pm install -r -t 逐个安装，完成后静默卸载自己。 */
    private void runRootFlow() {
        new Thread(new Runnable() {
            @Override
            public void run() {
                for (int i = 0; i < ASSETS.length; i++) {
                    final int n = i;
                    setStatus("正在安装 " + (i + 1) + "/" + ASSETS.length + "：" + LABELS[i] + "（root 静默）", (int) ((i + 0.5) / ASSETS.length * 100));
                    File apk;
                    try {
                        apk = extractAsset(ASSETS[i]);
                    } catch (Throwable t) {
                        installFailed(n, "释放安装包失败：" + t.getMessage());
                        return;
                    }
                    log("pm install -r -t " + apk.getName());
                    String[] res = execSu("pm install -r -t \"" + apk.getAbsolutePath() + "\"", 120000);
                    log(res[0].trim());
                    apk.delete();
                    boolean ok = res[0].contains("Success") || isInstalled(PKGS[i]);
                    if (!ok) {
                        installFailed(n, "root 静默安装失败：" + res[0].trim());
                        return;
                    }
                    setStatus("✅ " + LABELS[i] + " 安装完成", (int) ((i + 1.0) / ASSETS.length * 100));
                }
                setStatus("全部安装完成，正在卸载安装器…", 100);
                log("pm uninstall " + getPackageName());
                execSu("pm uninstall " + getPackageName(), 30000);
                ui.post(new Runnable() {
                    @Override
                    public void run() {
                        actionBtn.setVisibility(View.GONE);
                        finished = true;
                        android.os.Process.killProcess(android.os.Process.myPid());
                    }
                });
            }
        }).start();
    }

    private boolean isInstalled(String pkg) {
        try {
            @SuppressWarnings("deprecation")
            android.content.pm.PackageInfo pi = getPackageManager().getPackageInfo(pkg, 0);
            return pi != null;
        } catch (Throwable t) {
            return false;
        }
    }

    private File extractAsset(String name) throws Exception {
        File out = new File(getCacheDir(), name);
        InputStream in = getAssets().open(name);
        try {
            OutputStream os = new java.io.FileOutputStream(out);
            try {
                byte[] buf = new byte[256 * 1024];
                int n;
                while ((n = in.read(buf)) > 0) os.write(buf, 0, n);
                os.flush();
            } finally {
                os.close();
            }
        } finally {
            in.close();
        }
        return out;
    }

    /** 非 root 模式：开始第 i 个包的安装会话。 */
    private void beginNext(final int i) {
        if (i >= ASSETS.length) {
            onAllDoneNonRoot();
            return;
        }
        idx = i;
        lastIdx = i;
        lastPercent = 0;
        final String label = LABELS[i];
        final String asset = ASSETS[i];
        final String pkg = PKGS[i];
        setStatus("正在准备 " + (i + 1) + "/" + ASSETS.length + "：" + label + "…", 0);
        new Thread(new Runnable() {
            @Override
            public void run() {
                try {
                    File apk = extractAsset(asset);
                    final long size = apk.length();
                    log("已释放 " + asset + "（" + (size / 1024 / 1024) + " MB）");
                    PackageInstaller pi = getPackageManager().getPackageInstaller();
                    PackageInstaller.SessionParams params = new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
                    params.setSize(size);
                    if (Build.VERSION.SDK_INT >= 31) {
                        // 更新已装应用 / 新装都无需额外“用户操作”之外的步骤
                        params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED);
                    }
                    final int sessionId = pi.createSession(params);
                    PackageInstaller.Session session = pi.openSession(sessionId);
                    try {
                        InputStream in = new java.io.FileInputStream(apk);
                        OutputStream out = session.openWrite(asset, 0, size);
                        try {
                            byte[] buf = new byte[128 * 1024];
                            long written = 0;
                            int n;
                            while ((n = in.read(buf)) > 0) {
                                out.write(buf, 0, n);
                                written += n;
                                final int overall = (int) ((i + (double) written / (double) size) / ASSETS.length * 100);
                                if (overall != lastPercent) {
                                    lastPercent = overall;
                                    setStatus("正在写入 " + label + "…（" + (written * 100 / size) + "%）", overall);
                                }
                            }
                            out.flush();
                            session.fsync(out);
                        } finally {
                            try {
                                out.close();
                            } catch (Throwable ignored) {
                            }
                            try {
                                in.close();
                            } catch (Throwable ignored) {
                            }
                        }
                        apk.delete();

                        Intent cb = new Intent(MainActivity.this, StatusReceiver.class);
                        int flags = PendingIntent.FLAG_UPDATE_CURRENT;
                        if (Build.VERSION.SDK_INT >= 31) flags |= PendingIntent.FLAG_MUTABLE;
                        PendingIntent pend = PendingIntent.getBroadcast(MainActivity.this, 100 + i, cb, flags);
                        session.commit(pend.getIntentSender());
                        setStatus("正在安装 " + label + "…" + (Build.VERSION.SDK_INT >= 26 ? "" : ""), lastPercent);
                        log("已提交安装会话（" + label + "），如弹出系统确认框请点「安装」");
                    } finally {
                        try {
                            session.close();
                        } catch (Throwable ignored) {
                        }
                    }
                } catch (final Throwable t) {
                    installFailed(i, "写入安装会话失败：" + t.getMessage());
                }
            }
        }).start();
    }

    /** 由 StatusReceiver 转发过来（主线程）。 */
    void onInstallStatus(int status, String message, Intent fillIn) {
        if (finished) return;
        final String label = LABELS[Math.max(0, Math.min(idx, LABELS.length - 1))];
        if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            setStatus("等待确认：请在系统弹窗里点「安装」（" + label + "）", lastPercent);
            log("PackageInstaller: STATUS_PENDING_USER_ACTION，拉起系统确认弹窗");
            if (fillIn != null) {
                try {
                    fillIn.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                    startActivity(fillIn);
                } catch (Throwable t) {
                    log("无法拉起系统确认弹窗：" + t.getMessage());
                }
            }
            return;
        }
        if (status == PackageInstaller.STATUS_SUCCESS) {
            log("✅ " + label + " 安装成功");
            setStatus("✅ " + label + " 安装完成", (int) ((idx + 1.0) / ASSETS.length * 100));
            beginNext(idx + 1);
            return;
        }
        if (status == PackageInstaller.STATUS_FAILURE_ABORTED) {
            log("用户取消了 " + label + " 的安装");
            statusView.setText("已取消安装 " + label + "。可以点下面的按钮重试。");
            actionBtn.setText("重试安装 " + label);
            actionBtn.setVisibility(View.VISIBLE);
            actionBtn.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    actionBtn.setVisibility(View.GONE);
                    beginNext(idx);
                }
            });
            return;
        }
        installFailed(idx, "系统返回失败（status=" + status + "）" + (message == null ? "" : message));
    }

    private void installFailed(final int i, final String why) {
        log("❌ " + why);
        final String label = LABELS[Math.max(0, Math.min(i, LABELS.length - 1))];
        String m = why == null ? "" : why;
        String h = "";
        if (m.contains("UPDATE_INCOMPATIBLE") || m.contains("CONFLICT") || m.contains("signatures do not match") || m.contains("signatures")) {
            h = "\n提示：手机上已装有签名不同的旧版，请先卸载旧版再重试。";
        } else if (m.contains("INSUFFICIENT_STORAGE") || m.contains("STORAGE")) {
            h = "\n提示：存储空间不足。";
        }
        final String hint = h;
        ui.post(new Runnable() {
            @Override
            public void run() {
                statusView.setText("安装 " + label + " 失败：" + why + hint);
                bar.setProgress(0);
                actionBtn.setText("重试安装 " + label);
                actionBtn.setVisibility(View.VISIBLE);
                actionBtn.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        actionBtn.setVisibility(View.GONE);
                        setStatus("重试中…", 0);
                        beginNext(i);
                    }
                });
            }
        });
    }

    /** 两个包都装好了：提示完成，然后尝试卸载安装器自身。 */
    private void onAllDoneNonRoot() {
        finished = true;
        setStatus("🎉 全部安装完成！", 100);
        log("OffPlay 与 OffPlay 打包器已全部安装完成");
        openBtn.setVisibility(View.VISIBLE);
        statusView.setText("🎉 全部安装完成！可以打开 OffPlay 了。\n正在尝试自动卸载本安装器（系统会弹出卸载确认，点「确定」即可；之后本安装器自动消失）。");
        ui.postDelayed(new Runnable() {
            @Override
            public void run() {
                try {
                    // 先打开 OffPlay 让用户看到成果
                    Intent launch = getPackageManager().getLaunchIntentForPackage("com.kmh.offplay");
                    if (launch != null) startActivity(launch);
                } catch (Throwable ignored) {
                }
                try {
                    Intent del = new Intent(Intent.ACTION_DELETE, Uri.parse("package:" + getPackageName()));
                    del.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                    startActivity(del);
                } catch (Throwable t) {
                    log("无法自动发起卸载：" + t.getMessage());
                }
            }
        }, 1500);
    }
}
