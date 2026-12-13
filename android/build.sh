#!/bin/sh
# Build the viewer APK without Gradle.
# Needs: JDK, Android SDK (platforms;android-34, build-tools;34.0.0).
# Usage: [URL=http://<collector-host>:8088/] ./build.sh   (optional default address baked into the APK, never committed;
#        without it the app asks for the address on first run; long-press the page title to change it later)
# Optional: ANDROID_HOME, KEYSTORE/KEYPASS (default: throwaway ~/.android/heatzy-debug.keystore)
set -eu
cd "$(dirname "$0")"
SDK=${ANDROID_HOME:-$HOME/android-sdk}
BT=$SDK/build-tools/34.0.0
JAR=$SDK/platforms/android-34/android.jar
KEYSTORE=${KEYSTORE:-$HOME/.android/heatzy-debug.keystore}
KEYPASS=${KEYPASS:-android}
if [ ! -f "$KEYSTORE" ]; then
  mkdir -p "$(dirname "$KEYSTORE")"
  keytool -genkeypair -keystore "$KEYSTORE" -storepass "$KEYPASS" -keypass "$KEYPASS" -alias heatzy \
    -dname "CN=heatzy" -keyalg RSA -keysize 2048 -validity 10000 >/dev/null
fi
rm -rf build && mkdir -p build/assets build/classes
echo "${URL:-}" > build/assets/url.txt
javac -nowarn -source 8 -target 8 -bootclasspath "$JAR" -d build/classes src/io/heatzy/dashboard/*.java
"$BT/d8" --min-api 26 --lib "$JAR" --output build $(find build/classes -name '*.class')
"$BT/aapt" package -f -M AndroidManifest.xml -S res -A build/assets -I "$JAR" -F build/unsigned.apk
(cd build && "$BT/aapt" add unsigned.apk classes.dex >/dev/null)
"$BT/zipalign" -f 4 build/unsigned.apk build/aligned.apk
"$BT/apksigner" sign --ks "$KEYSTORE" --ks-pass "pass:$KEYPASS" --out build/heatzy-dashboard.apk build/aligned.apk
"$BT/apksigner" verify build/heatzy-dashboard.apk
