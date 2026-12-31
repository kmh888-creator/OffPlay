package com.kmh.offplay.packager;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.Base64;
import android.view.View;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

import java.io.OutputStream;

/**
 * OffPlay 打包器（独立 APK，无 LAUNCHER 入口，只能由 OffPlay 通过
 * action com.kmh.offplay.action.OPEN_PACKAGER 拉起）。
 * 内部就是一个 WebView 加载 assets/maker.html（与仓库 tools/maker.html 同源的离线单页），
 * 并通过 window.OffPlaySave.save(name, base64) 桥接到系统的「保存到…」对话框写入 .offpack。
 */
public class MainActivity extends Activity {
    private static final int REQ_SAVE = 1001;
    private static final int REQ_PICK = 1002;

    private WebView web;
    private final Handler ui = new Handler(Looper.getMainLooper());
    private byte[] pendingBytes;
    private String pendingName;
    private ValueCallback<Uri[]> fileCallback;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        web = new WebView(this);
        web.setBackgroundColor(0xFF0B1220);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setAllowFileAccess(true);
        s.setAllowContentAccess(true);
        s.setTextZoom(100);
        s.setSupportZoom(false);
        s.setBuiltInZoomControls(false);
        web.setWebViewClient(new WebViewClient());
        web.addJavascriptInterface(new SaveBridge(), "OffPlaySave");
        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> callback, FileChooserParams params) {
                if (fileCallback != null) fileCallback.onReceiveValue(null);
                fileCallback = callback;
                try {
                    Intent it = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                    it.addCategory(Intent.CATEGORY_OPENABLE);
                    it.setType("*/*");
                    it.putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"*/*"});
                    startActivityForResult(Intent.createChooser(it, "选择脚本文件"), REQ_PICK);
                    return true;
                } catch (Throwable t) {
                    fileCallback = null;
                    return false;
                }
            }
        });
        setContentView(web);
        web.loadUrl("file:///android_asset/maker.html");
    }

    @Override
    public void onBackPressed() {
        if (web != null && web.canGoBack()) {
            web.goBack();
        } else {
            super.onBackPressed();
        }
    }

    @Override
    protected void onDestroy() {
        if (web != null) {
            try {
                web.destroy();
            } catch (Throwable ignored) {
            }
            web = null;
        }
        super.onDestroy();
    }

    /** 暴露给 JS：window.OffPlaySave.save(fileName, base64) */
    private class SaveBridge {
        @JavascriptInterface
        public void save(final String fileName, final String base64) {
            try {
                final byte[] data = Base64.decode(base64, Base64.DEFAULT);
                final String name = (fileName == null || fileName.trim().isEmpty()) ? "mygame.offpack" : fileName.trim();
                ui.post(new Runnable() {
                    @Override
                    public void run() {
                        pendingBytes = data;
                        pendingName = name;
                        try {
                            Intent it = new Intent(Intent.ACTION_CREATE_DOCUMENT);
                            it.addCategory(Intent.CATEGORY_OPENABLE);
                            it.setType("application/octet-stream");
                            it.putExtra(Intent.EXTRA_TITLE, name);
                            startActivityForResult(it, REQ_SAVE);
                        } catch (Throwable t) {
                            Toast.makeText(MainActivity.this, "无法打开保存对话框：" + t.getMessage(), Toast.LENGTH_LONG).show();
                            pendingBytes = null;
                        }
                    }
                });
            } catch (Throwable t) {
                ui.post(new Runnable() {
                    @Override
                    public void run() {
                        Toast.makeText(MainActivity.this, "生成数据失败：" + t, Toast.LENGTH_LONG).show();
                    }
                });
            }
        }
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQ_SAVE) {
            final byte[] bytes = pendingBytes;
            final String name = pendingName;
            pendingBytes = null;
            pendingName = null;
            if (resultCode != RESULT_OK || data == null || data.getData() == null) {
                Toast.makeText(this, "已取消保存", Toast.LENGTH_SHORT).show();
                return;
            }
            Uri uri = data.getData();
            try {
                OutputStream out = getContentResolver().openOutputStream(uri);
                if (out == null) throw new IllegalStateException("无法写入该位置");
                out.write(bytes);
                out.flush();
                out.close();
                Toast.makeText(this, "✅ 已保存 " + name + "（" + bytes.length + " 字节）\n打开 OffPlay → 设置 → 第三方游戏 → 导入游戏包 选择它", Toast.LENGTH_LONG).show();
            } catch (Throwable t) {
                Toast.makeText(this, "保存失败：" + t.getMessage(), Toast.LENGTH_LONG).show();
            }
            return;
        }
        if (requestCode == REQ_PICK) {
            ValueCallback<Uri[]> cb = fileCallback;
            fileCallback = null;
            if (cb == null) return;
            Uri[] result = null;
            if (resultCode == RESULT_OK && data != null && data.getData() != null) {
                result = new Uri[]{data.getData()};
            }
            cb.onReceiveValue(result);
        }
    }
}
