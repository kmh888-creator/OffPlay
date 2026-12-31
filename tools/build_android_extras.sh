#!/usr/bin/env bash
# OffPlay v1.6 Android 扩展包构建脚本（不依赖 Gradle，直接用 Android SDK build-tools）
#
#   packager  → android_extras/packager 编译成 build_extras/packager.apk，并同步到 assets/packager.apk（内嵌进 OffPlay）
#   installer → android_extras/installer 编译成 build_extras/OffPlay-<ver>-installer.apk（内嵌 offplay.apk + packager.apk）
#   xapk      → build_extras/OffPlay-<ver>.xapk（manifest.json + OffPlay APK + 打包器 APK + icon.png）
#   all       → packager + xapk（调用前需先有 build_extras/offplay.apk 或 build/app/outputs/flutter-apk/app-release.apk）
#
# 用法：bash tools/build_android_extras.sh packager|installer|xapk|all
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VER="${OFFPLAY_VERSION:-2.2.0}"
VCODE="${OFFPLAY_VERSION_CODE:-13}"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/android-sdk}}"
BT="${BUILD_TOOLS:-}"
if [ -z "$BT" ]; then
  for v in 36.0.0 35.0.1 35.0.0 34.0.0 33.0.2; do
    if [ -x "$SDK/build-tools/$v/aapt2" ]; then BT="$SDK/build-tools/$v"; break; fi
  done
fi
if [ -z "$BT" ] || [ ! -x "$BT/aapt2" ]; then echo "找不到 Android build-tools（aapt2）" >&2; exit 1; fi
PLATFORM=""
for p in android-36 android-35 android-34 android-33; do
  if [ -f "$SDK/platforms/$p/android.jar" ]; then PLATFORM="$SDK/platforms/$p/android.jar"; break; fi
done
if [ -z "$PLATFORM" ]; then echo "找不到 android.jar" >&2; exit 1; fi
export JAVA_HOME="${JAVA_HOME:-/home/user/jdk17}"
export PATH="$JAVA_HOME/bin:$PATH"
command -v javac >/dev/null || { echo "找不到 javac（需要 JDK 17）" >&2; exit 1; }

EXTRA="$ROOT/build_extras"
mkdir -p "$EXTRA"

# ---- 签名：优先仓库内 release keystore；CI 无 keystore 时临时生成一把（同一次构建内共用，保证两包一致） ----
KEYSTORE="${OFFPLAY_KEYSTORE:-$ROOT/android/app/offplay-release.jks}"
KS_PASS="${OFFPLAY_KS_PASS:-offplay2026}"
KEY_ALIAS="${OFFPLAY_KEY_ALIAS:-offplay}"
if [ ! -f "$KEYSTORE" ]; then
  KEYSTORE="$EXTRA/ci-release.jks"
  if [ ! -f "$KEYSTORE" ]; then
    echo "→ 未找到 release keystore，生成临时 CI keystore"
    keytool -genkeypair -keystore "$KEYSTORE" -alias "$KEY_ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
      -storepass "$KS_PASS" -keypass "$KS_PASS" -dname "CN=OffPlay, OU=KMH, O=KMH, L=Beijing, ST=Beijing, C=CN" >/dev/null 2>&1
  fi
fi

# Java 8 目标 + Android 引导类：JDK17 下用 -source/-target 8 + -classpath android.jar（忽略 bootclasspath 警告）
JAVAC_FLAGS=(-encoding UTF-8 -nowarn -Xlint:-options -source 8 -target 8 -classpath "$PLATFORM" -d)

build_apk() {
  # $1=名称 $2=源码目录 $3=输出 apk $4=assets 目录
  local name="$1" src="$2" out="$3" assets="$4"
  local work="$EXTRA/_work_$name"
  rm -rf "$work"
  mkdir -p "$work/classes" "$work/dex" "$work/reszip"
  echo "→ [$name] aapt2 compile"
  "$BT/aapt2" compile --dir "$src/res" -o "$work/res.zip"
  echo "→ [$name] aapt2 link"
  "$BT/aapt2" link -o "$work/base.apk" -I "$PLATFORM" \
    --manifest "$src/AndroidManifest.xml" \
    -A "$assets" \
    --min-sdk-version 24 --target-sdk-version 36 \
    --version-code "$VCODE" --version-name "$VER" \
    --auto-add-overlay \
    "$work/res.zip"
  echo "→ [$name] javac"
  local srcs
  srcs="$(find "$src/java" -name '*.java' -print)"
  # shellcheck disable=SC2086
  javac "${JAVAC_FLAGS[@]}" "$work/classes" $srcs
  echo "→ [$name] d8"
  find "$work/classes" -name '*.class' -print0 | xargs -0 "$BT/d8" --release --lib "$PLATFORM" --min-api 24 --output "$work/dex"
  ( cd "$work/dex" && python3 - "$work/base.apk" <<'PY'
import sys, zipfile
apk, dex = sys.argv[1], 'classes.dex'
with zipfile.ZipFile(apk, 'a', zipfile.ZIP_DEFLATED) as z:
    z.write(dex, 'classes.dex')
PY
  )
  echo "→ [$name] zipalign + apksigner"
  "$BT/zipalign" -f -p 4 "$work/base.apk" "$work/aligned.apk"
  "$BT/apksigner" sign --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" \
    --ks-pass "pass:$KS_PASS" --key-pass "pass:$KS_PASS" \
    --min-sdk-version 24 --out "$out" "$work/aligned.apk"
  "$BT/apksigner" verify --print-certs "$out" | head -3
  echo "✓ 生成 $out ($(stat -c%s "$out") 字节)"
}

cmd_packager() {
  local src="$ROOT/android_extras/packager"
  # aapt2 -A 需要一个目录：把最新 maker.html 与图标放进临时 assets 目录
  local assets="$EXTRA/_assets_packager"
  rm -rf "$assets"; mkdir -p "$assets"
  cp "$ROOT/tools/maker.html" "$assets/maker.html"
  build_apk "packager" "$src" "$EXTRA/packager.apk" "$assets"
  mkdir -p "$ROOT/assets"
  cp "$EXTRA/packager.apk" "$ROOT/assets/packager.apk"
  echo "✓ 已同步到 assets/packager.apk（会被打进 OffPlay）"
}

find_offplay_apk() {
  if [ -f "$EXTRA/offplay.apk" ]; then echo "$EXTRA/offplay.apk"; return; fi
  if [ -f "$ROOT/build/app/outputs/flutter-apk/app-release.apk" ]; then
    cp "$ROOT/build/app/outputs/flutter-apk/app-release.apk" "$EXTRA/offplay.apk"
    echo "$EXTRA/offplay.apk"; return
  fi
  echo "找不到 offplay.apk（先 flutter build apk --release，或放到 build_extras/offplay.apk）" >&2
  return 1
}

cmd_installer() {
  local src="$ROOT/android_extras/installer"
  local off; off="$(find_offplay_apk)"
  [ -f "$EXTRA/packager.apk" ] || cmd_packager
  local assets="$EXTRA/_assets_installer"
  rm -rf "$assets"; mkdir -p "$assets"
  cp "$off" "$assets/offplay.apk"
  cp "$EXTRA/packager.apk" "$assets/packager.apk"
  build_apk "installer" "$src" "$EXTRA/OffPlay-$VER-installer.apk" "$assets"
}

cmd_xapk() {
  local off; off="$(find_offplay_apk)"
  [ -f "$EXTRA/packager.apk" ] || cmd_packager
  python3 - "$off" "$EXTRA/packager.apk" "$EXTRA/OffPlay-$VER.xapk" "$VER" "$VCODE" "$ROOT" <<'PY'
import hashlib, json, os, sys, zipfile
off, pack, out, ver, vcode, root = sys.argv[1:7]
def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()
manifest = {
    "xapk_version": 2,
    "package_name": "com.kmh.offplay",
    "name": "OffPlay",
    "version_code": vcode,
    "version_name": ver,
    "min_sdk_version": "24",
    "target_sdk_version": "36",
    "icon": "icon.png",
    "split_apks": [
        {"file": "com.kmh.offplay.apk", "id": "base"}
    ],
    # OffPlay 自有扩展：除主 APK 外还附带独立隐藏的打包器 APK（安装器 / 手动装均可）
    "apks": [
        {"package_name": "com.kmh.offplay", "file": "com.kmh.offplay.apk", "role": "base", "size": os.path.getsize(off), "sha256": sha(off)},
        {"package_name": "com.kmh.offplay.packager", "file": "com.kmh.offplay.packager.apk", "role": "packager", "size": os.path.getsize(pack), "sha256": sha(pack)},
    ],
    "installer": "OffPlay-%s-installer.apk" % ver,
}
icon = os.path.join(root, 'tools/icon_preview/icon_512.png')
if not os.path.exists(icon):
    icon = os.path.join(root, 'tools/icon_preview/icon_1024_master.png')
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    z.writestr('manifest.json', json.dumps(manifest, ensure_ascii=False, indent=2))
    z.write(off, 'com.kmh.offplay.apk')
    z.write(pack, 'com.kmh.offplay.packager.apk')
    if os.path.exists(icon):
        z.write(icon, 'icon.png')
print('✓ 生成', out, os.path.getsize(out), '字节')
with zipfile.ZipFile(out) as z:
    for i in z.infolist():
        print('   ', i.filename, i.file_size)
PY
}

case "${1:-all}" in
  packager) cmd_packager ;;
  installer) cmd_installer ;;
  xapk) cmd_xapk ;;
  all) cmd_packager; cmd_xapk ;;
  *) echo "用法: $0 packager|installer|xapk|all" >&2; exit 2 ;;
esac
