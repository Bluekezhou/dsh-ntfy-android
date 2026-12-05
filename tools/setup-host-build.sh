#!/usr/bin/env bash
# Userspace Android build toolchain for this fork: JDK, Android SDK, then an fdroid debug APK.
# Nothing needs root. Everything lives under $ANDROID_BUILD_BASE (default ~/.local/share/android-build).
set -euo pipefail
BASE="${ANDROID_BUILD_BASE:-$HOME/.local/share/android-build}"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
SDK="$BASE/sdk"; JDK="$BASE/jdk"; TMP="${ANDROID_BUILD_TMP:-/var/tmp/dsh-ntfy-android-build}"
mkdir -p "$BASE" "$SDK/cmdline-tools" "$TMP"
log() { printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }

if [ ! -x "$JDK/bin/java" ]; then
  log "installing Temurin JDK 21"
  tarball="$(curl -fsSL --retry 3 https://mirrors.tuna.tsinghua.edu.cn/Adoptium/21/jdk/x64/linux/ | grep -o 'OpenJDK21U-jdk_x64_linux_hotspot_[^"<]*\.tar\.gz' | sort -uV | tail -1)"
  curl -fsSL --retry 3 -o "$TMP/jdk21.tar.gz" "https://mirrors.tuna.tsinghua.edu.cn/Adoptium/21/jdk/x64/linux/$tarball"
  rm -rf "$JDK"; mkdir -p "$JDK"; tar -xzf "$TMP/jdk21.tar.gz" -C "$JDK" --strip-components=1; rm -f "$TMP/jdk21.tar.gz"
fi
export JAVA_HOME="$JDK"; export PATH="$JAVA_HOME/bin:$PATH"
log "java: $("$JAVA_HOME/bin/java" -version 2>&1 | head -1)"

if [ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  log "installing Android command-line tools"
  curl -fsSL --retry 3 -o "$TMP/cmdline-tools.zip" https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
  rm -rf "$SDK/cmdline-tools/latest"; mkdir -p "$SDK/cmdline-tools/latest"
  unzip -q "$TMP/cmdline-tools.zip" -d "$SDK/cmdline-tools/latest"; mv "$SDK"/cmdline-tools/latest/cmdline-tools/* "$SDK/cmdline-tools/latest/"
  rmdir "$SDK/cmdline-tools/latest/cmdline-tools"; rm -f "$TMP/cmdline-tools.zip"
fi
export ANDROID_HOME="$SDK" ANDROID_SDK_ROOT="$SDK"
SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"
yes | "$SDKMANAGER" --sdk_root="$SDK" --licenses >/dev/null 2>&1 || true
log "installing SDK packages"
"$SDKMANAGER" --sdk_root="$SDK" platform-tools "platforms;android-36" "build-tools;36.0.0" 2>&1 | grep -vE '^\[=|^\s*$' | tail -3
log "sdk: $(ls "$SDK/platforms" | tr '\n' ' ') build-tools: $(ls "$SDK/build-tools" | tr '\n' ' ')"

cd "$REPO"
log "building assembleFdroidDebug (first run downloads Gradle 9.2.1 and dependencies)"
./gradlew --no-daemon --console=plain assembleFdroidDebug 2>&1 | grep -vE '^\s*$' | tail -40
APK="$(ls "$REPO"/app/build/outputs/apk/fdroid/debug/*.apk | head -1)"
log "APK: $APK ($(du -h "$APK" | cut -f1))"
