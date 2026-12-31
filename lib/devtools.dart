import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// 打包器安装状态（与 Android 端 MainActivity.kt 的 PackagerInstallState 一一对应）
class PackagerInstallStatus {
  /// 0 空闲 / 1 准备中 / 2 写入安装包 / 3 等待系统弹窗确认 / 4 成功 / 5 失败
  final int state;
  final int progress;
  final String message;

  const PackagerInstallStatus({this.state = 0, this.progress = 0, this.message = ''});

  static const int idle = 0, preparing = 1, installing = 2, waitingUser = 3, success = 4, failed = 5;

  bool get busy => state == preparing || state == installing || state == waitingUser;

  factory PackagerInstallStatus.fromMap(Map<Object?, Object?> m) => PackagerInstallStatus(
        state: (m['state'] as num?)?.toInt() ?? 0,
        progress: (m['progress'] as num?)?.toInt() ?? 0,
        message: (m['message'] as String?) ?? '',
      );
}

class PackagerInfo {
  final bool installed;
  final String version;
  final bool canRequestInstall;

  const PackagerInfo({this.installed = false, this.version = '', this.canRequestInstall = true});
}

/// 开发者页的原生桥（Android：MainActivity.kt 的 `offplay/dev` 通道；iOS/桌面无原生桥）
class DevTools {
  static const MethodChannel _ch = MethodChannel('offplay/dev');

  /// 是否运行在 Android 原生平台（有独立打包器 APK）
  static bool get isAndroidNative => !kIsWeb && Platform.isAndroid;
  static bool get isIOSNative => !kIsWeb && Platform.isIOS;

  static Future<PackagerInfo> packagerInfo() async {
    if (!isAndroidNative) return const PackagerInfo();
    try {
      final r = await _ch.invokeMethod<Map<Object?, Object?>>('packagerInfo');
      if (r == null) return const PackagerInfo();
      return PackagerInfo(
        installed: r['installed'] == true,
        version: (r['version'] as String?) ?? '',
        canRequestInstall: r['canRequestInstall'] != false,
      );
    } catch (_) {
      return const PackagerInfo();
    }
  }

  static Future<bool> openPackager() async {
    if (!isAndroidNative) return false;
    try {
      return await _ch.invokeMethod<bool>('openPackager') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 是否已获得「安装未知应用」权限
  static Future<bool> canRequestInstall() async {
    if (!isAndroidNative) return true;
    try {
      return await _ch.invokeMethod<bool>('canRequestInstall') ?? true;
    } catch (_) {
      return true;
    }
  }

  /// 打开系统的「安装未知应用 → 允许来自此来源」设置页
  static Future<void> openInstallPermission() async {
    if (!isAndroidNative) return;
    try {
      await _ch.invokeMethod('openInstallPermission');
    } catch (_) {}
  }

  /// 开始安装内嵌的打包器 APK；返回 false 表示还没有「安装未知应用」权限
  static Future<bool> installPackager() async {
    if (!isAndroidNative) return false;
    try {
      return await _ch.invokeMethod<bool>('installPackager') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<PackagerInstallStatus> installStatus() async {
    if (!isAndroidNative) return const PackagerInstallStatus();
    try {
      final r = await _ch.invokeMethod<Map<Object?, Object?>>('installStatus');
      return r == null ? const PackagerInstallStatus() : PackagerInstallStatus.fromMap(r);
    } catch (_) {
      return const PackagerInstallStatus();
    }
  }
}
