#!/usr/bin/env bash
# Compile and test the modern Android variant, then validate a universal debug APK.
# Do not publish the resulting APK before dependency licensing and signing review.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
out="$PWD/fork-build"
mkdir -p "$out"
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
if [[ -z "$sdk" || ! -d "$sdk" ]]; then
    echo "Android SDK is required" >&2
    exit 1
fi
# The upstream Secrets Gradle Plugin requires local.properties to exist.
# Do not overwrite local developer credentials, or inject any upstream secrets.
if [[ ! -f local.properties ]]; then
    printf 'sdk.dir=%s\nPOSTHOG_API_KEY=\nPOSTHOG_HOST=\nSTEAMGRIDDB_API_KEY=\nCLOUD_PROJECT_NUMBER=\n' "$sdk" > local.properties
fi
for cmd in java keytool unzip sha256sum; do command -v "$cmd" >/dev/null; done
apksigner="$sdk/build-tools/34.0.0/apksigner"
[[ -x "$apksigner" ]] || { echo "Install build-tools;34.0.0 first" >&2; exit 1; }
git submodule update --init --recursive iq80-leveldb/upstream snappy-java/upstream
# CI compiles a very large Kotlin/Compose module. Do not reduce the compiler
# heap below the project requirement. Bound the other JVM and worker pools.
kotlin_heap="${FORK_KOTLIN_HEAP:-8g}"
gradle_heap="${FORK_GRADLE_HEAP:-4g}"
workers="${FORK_GRADLE_WORKERS:-2}"
{
    echo "Kotlin heap: $kotlin_heap; Gradle heap: $gradle_heap; workers: $workers"
    free -h
    df -h .
    if [[ -r /sys/fs/cgroup/memory.max ]]; then cat /sys/fs/cgroup/memory.max; fi
} | tee "$out/runner-resources.txt"
gradle_args=(
    --daemon --console=plain --stacktrace --no-parallel "--max-workers=$workers"
    "-Dorg.gradle.jvmargs=-Xmx$gradle_heap -Dfile.encoding=UTF-8"
    "-Pkotlin.daemon.jvmargs=-Xmx$kotlin_heap"
    -Pkotlin.daemon.useFallbackStrategy=false
)
trap './gradlew --stop >/dev/null 2>&1 || true' EXIT
./gradlew "${gradle_args[@]}" :app:testModernDebugUnitTest \
  --tests 'app.gamenative.powercontrol.PowerProfilesCapabilityTest' \
  2>&1 | tee "$out/targeted-tests.log"
./gradlew "${gradle_args[@]}" :app:bundleModernDebug \
  2>&1 | tee "$out/build.log"
# Release compiler and Gradle memory before bundletool constructs the universal APK.
./gradlew --stop
bundle="app/build/outputs/bundle/modernDebug/app-modern-debug.aab"
[[ -s "$bundle" ]]
debug_keystore="$HOME/.android/debug.keystore"
if [[ ! -s "$debug_keystore" ]]; then
    mkdir -p "$(dirname "$debug_keystore")"
    keytool -genkeypair -keystore "$debug_keystore" -storepass android -keypass android \
        -alias androiddebugkey -dname "CN=Android Debug,O=Android,C=US" \
        -keyalg RSA -keysize 2048 -validity 10000 -noprompt
fi
java -Xmx3g -jar tools/bundletool-all-1.17.2.jar build-apks \
  --bundle="$bundle" --output="$out/modern-debug.apks" --mode=universal --overwrite \
  --ks="$debug_keystore" --ks-key-alias=androiddebugkey --ks-pass=pass:android --key-pass=pass:android
unzip -p "$out/modern-debug.apks" universal.apk > "$out/GameNative-modern-debug.apk"
unzip -tq "$out/GameNative-modern-debug.apk"
"$apksigner" verify --verbose --print-certs "$out/GameNative-modern-debug.apk" | tee "$out/apk-verification.txt"
{
    git rev-parse HEAD
    sha256sum "$out/GameNative-modern-debug.apk"
    "$sdk/build-tools/34.0.0/aapt" dump badging "$out/GameNative-modern-debug.apk" | sed -n '1p'
} | tee "$out/build-provenance.txt"
echo "Build verified. Debug signature and original package ID are not suitable for replacing the official app."
