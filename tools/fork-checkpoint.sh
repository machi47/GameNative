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
./gradlew --no-daemon --console=plain --stacktrace -Pkotlin.daemon.jvmargs=-Xmx3g \
  :app:testModernDebugUnitTest --tests 'app.gamenative.powercontrol.PowerProfilesCapabilityTest' \
  2>&1 | tee "$out/targeted-tests.log"
./gradlew --no-daemon --console=plain --stacktrace -Pkotlin.daemon.jvmargs=-Xmx3g :app:bundleModernDebug \
  2>&1 | tee "$out/build.log"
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
