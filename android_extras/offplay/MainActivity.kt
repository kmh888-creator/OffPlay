package com.kmh.offplay

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/**
 * v1.6 开发者工具的原生支撑（Android 端）：
 *  - 查询 / 拉起独立隐藏的「OffPlay 打包器」(com.kmh.offplay.packager)
 *  - 从内嵌 assets/packager.apk 用 PackageInstaller 安装打包器并回报进度
 *  - 记录并回报安装状态（安装结果由 [PkgInstallReceiver] 写入）
 */
object PackagerInstallState {
    const val IDLE = 0
    const val PREPARING = 1
    const val INSTALLING = 2
    const val WAITING_USER = 3
    const val SUCCESS = 4
    const val FAILED = 5

    @Volatile var state: Int = IDLE
    @Volatile var progress: Int = 0
    @Volatile var message: String = ""
    @Volatile var sessionId: Int = -1

    fun reset() {
        state = IDLE
        progress = 0
        message = ""
        sessionId = -1
    }
}

class MainActivity : FlutterActivity() {
    private val channelName = "offplay/dev"
    private val audioChannelName = "offplay/audio"
    private val packagerPkg = "com.kmh.offplay.packager"
    private val actionOpenPackager = "com.kmh.offplay.action.OPEN_PACKAGER"
    private val executor = Executors.newSingleThreadExecutor()
    private val reqCounter = AtomicInteger(4100)
    private var audioChannel: MethodChannel? = null
    private var player: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // v1.9：背景音乐播放器（MediaPlayer，纯本地文件播放）
        val audio = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioChannelName)
        audioChannel = audio
        audio.setMethodCallHandler { call, result ->
            when (call.method) {
                "play" -> {
                    val path = call.argument<String>("path") ?: ""
                    result.success(playAudio(path))
                }
                "pause" -> { try { if (player?.isPlaying == true) player?.pause() } catch (_: Throwable) {} ; result.success(true) }
                "resume" -> { try { if (player != null && !player!!.isPlaying) player?.start() } catch (_: Throwable) {} ; result.success(true) }
                "stop" -> { stopAudio(); result.success(true) }
                "setVolume" -> {
                    val v = (call.argument<Double>("volume") ?: 1.0).toFloat()
                    try { player?.setVolume(v, v) } catch (_: Throwable) {}
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "packagerInfo" -> result.success(mapOf(
                    "installed" to isPackagerInstalled(),
                    "version" to packagerVersion(),
                    "canRequestInstall" to canRequestInstall()
                ))
                "canRequestInstall" -> result.success(canRequestInstall())
                "openInstallPermission" -> { openInstallPermission(); result.success(true) }
                "openPackager" -> result.success(openPackager())
                "installPackager" -> {
                    if (canRequestInstall()) {
                        startInstallPackager()
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "installStatus" -> result.success(mapOf(
                    "state" to PackagerInstallState.state,
                    "progress" to PackagerInstallState.progress,
                    "message" to PackagerInstallState.message
                ))
                else -> result.notImplemented()
            }
        }
    }

    private fun playAudio(path: String): Map<String, Any> {
        stopAudio()
        if (path.isEmpty()) return mapOf("ok" to false, "error" to "empty path")
        return try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            mp.setDataSource(path)
            mp.setOnCompletionListener {
                try { audioChannel?.invokeMethod("onComplete", null) } catch (_: Throwable) {}
            }
            mp.setOnErrorListener { _, _, _ ->
                try { audioChannel?.invokeMethod("onError", null) } catch (_: Throwable) {}
                true
            }
            mp.prepare()
            mp.start()
            player = mp
            mapOf("ok" to true, "duration" to mp.duration)
        } catch (e: Throwable) {
            stopAudio()
            mapOf("ok" to false, "error" to (e.message ?: "无法播放该音频"))
        }
    }

    private fun stopAudio() {
        try { player?.stop() } catch (_: Throwable) {}
        try { player?.release() } catch (_: Throwable) {}
        player = null
    }

    override fun onDestroy() {
        stopAudio()
        try { executor.shutdownNow() } catch (_: Throwable) {}
        super.onDestroy()
    }

    private fun isPackagerInstalled(): Boolean {
        return try {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageInfo(packagerPkg, 0)
            true
        } catch (_: Throwable) { false }
    }

    private fun packagerVersion(): String {
        return try {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageInfo(packagerPkg, 0).versionName ?: ""
        } catch (_: Throwable) { "" }
    }

    private fun canRequestInstall(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else true
    }

    private fun openInstallPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                val it = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(it)
            } catch (_: Throwable) {}
        }
    }

    private fun openPackager(): Boolean {
        return try {
            val it = Intent(actionOpenPackager)
            it.setPackage(packagerPkg)
            it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(it)
            true
        } catch (_: Throwable) {
            // 退路：直接按包名启动
            try {
                val it = context.packageManager.getLaunchIntentForPackage(packagerPkg)
                if (it == null) return false
                it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(it)
                true
            } catch (_: Throwable) { false }
        }
    }

    private fun startInstallPackager() {
        PackagerInstallState.reset()
        PackagerInstallState.state = PackagerInstallState.PREPARING
        PackagerInstallState.message = "正在准备安装包…"
        executor.execute {
            try {
                val apk = File(context.cacheDir, "packager_update.apk")
                context.assets.open("packager.apk").use { input ->
                    apk.outputStream().use { out -> input.copyTo(out, 64 * 1024) }
                }
                val size = apk.length()
                val pi = context.packageManager.packageInstaller
                val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
                params.setSize(size)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
                }
                val sessionId = pi.createSession(params)
                PackagerInstallState.sessionId = sessionId
                PackagerInstallState.state = PackagerInstallState.INSTALLING
                PackagerInstallState.progress = 0
                PackagerInstallState.message = "正在写入安装包…"
                val session = pi.openSession(sessionId)
                try {
                    val out: java.io.OutputStream = session.openWrite("packager.apk", 0, size)
                    try {
                        apk.inputStream().use { input ->
                            val buf = ByteArray(128 * 1024)
                            var written = 0L
                            while (true) {
                                val n = input.read(buf)
                                if (n <= 0) break
                                out.write(buf, 0, n)
                                written += n
                                PackagerInstallState.progress = if (size > 0) ((written * 100) / size).toInt() else 0
                            }
                            out.flush()
                            session.fsync(out)
                        }
                    } finally {
                        try { out.close() } catch (_: Throwable) {}
                    }
                    val cb = Intent(context, PkgInstallReceiver::class.java).setAction(PkgInstallReceiver.ACTION_STATUS)
                    var flags = PendingIntent.FLAG_UPDATE_CURRENT
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
                    val piIntent = PendingIntent.getBroadcast(context, reqCounter.incrementAndGet(), cb, flags)
                    session.commit(piIntent.intentSender)
                    apk.delete()
                } finally {
                    try { session.close() } catch (_: Throwable) {}
                }
            } catch (e: Throwable) {
                if (PackagerInstallState.state != PackagerInstallState.SUCCESS) {
                    PackagerInstallState.state = PackagerInstallState.FAILED
                    PackagerInstallState.message = "安装失败：" + (e.message ?: e.javaClass.simpleName)
                }
            }
        }
    }
}

/** 接收 PackageInstaller 的状态广播（显式 PendingIntent，exported=false 也收得到）。 */
class PkgInstallReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_STATUS = "com.kmh.offplay.action.PACKAGER_INSTALL_STATUS"
    }

    override fun onReceive(ctx: Context, intent: Intent) {
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                PackagerInstallState.state = PackagerInstallState.WAITING_USER
                PackagerInstallState.message = "请在系统弹窗里点「安装」"
                @Suppress("DEPRECATION")
                val fillIn = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                if (fillIn != null) {
                    try {
                        fillIn.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        ctx.startActivity(fillIn)
                    } catch (_: Throwable) {}
                }
            }
            PackageInstaller.STATUS_SUCCESS -> {
                PackagerInstallState.state = PackagerInstallState.SUCCESS
                PackagerInstallState.progress = 100
                PackagerInstallState.message = "打包器已安装"
            }
            else -> {
                val msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: ""
                if (status == PackageInstaller.STATUS_FAILURE_ABORTED) {
                    PackagerInstallState.state = PackagerInstallState.FAILED
                    PackagerInstallState.message = "已取消安装"
                } else {
                    PackagerInstallState.state = PackagerInstallState.FAILED
                    PackagerInstallState.message = "安装失败（$status）$msg"
                }
            }
        }
    }
}
