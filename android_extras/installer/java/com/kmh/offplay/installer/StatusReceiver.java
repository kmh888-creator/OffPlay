package com.kmh.offplay.installer;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInstaller;
import android.os.Handler;
import android.os.Looper;

/** 接收 PackageInstaller 会话状态（显式 PendingIntent，exported=false 也收得到）。 */
public class StatusReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(final Context ctx, final Intent intent) {
        if (intent == null) return;
        final int status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
        final String msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE);
        final Intent fillIn;
        if (android.os.Build.VERSION.SDK_INT >= 33) {
            fillIn = intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent.class);
        } else {
            @SuppressWarnings("deprecation")
            Intent tmp = intent.getParcelableExtra(Intent.EXTRA_INTENT);
            fillIn = tmp;
        }
        final PendingResult pr = goAsync();
        new Handler(Looper.getMainLooper()).post(new Runnable() {
            @Override
            public void run() {
                try {
                    MainActivity act = MainActivity.current;
                    if (act != null) {
                        act.onInstallStatus(status, msg, fillIn);
                    } else {
                        // 活动不在前台：若需要用户确认，直接在这里拉起系统弹窗
                        if (status == PackageInstaller.STATUS_PENDING_USER_ACTION && fillIn != null) {
                            try {
                                fillIn.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                                ctx.startActivity(fillIn);
                            } catch (Throwable ignored) {
                            }
                        }
                    }
                } finally {
                    try {
                        pr.finish();
                    } catch (Throwable ignored) {
                    }
                }
            }
        });
    }
}
