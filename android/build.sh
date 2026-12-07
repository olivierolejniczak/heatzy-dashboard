#!/bin/sh
# Construit l'APK sans Gradle (Ubuntu : aapt apksigner zipalign dalvik-exchange android-sdk-platform-23, JDK, npm)
# Usage : KEYSTORE=/chemin/heatzy.keystore KEYPASS=... ./build.sh
set -eu
cd "$(dirname "$0")"
: "${KEYSTORE:?}" "${KEYPASS:?}"
JAR=${ANDROID_JAR:-/usr/lib/android-sdk/platforms/android-23/android.jar}
rm -rf build && mkdir -p build/assets build/classes build/npm
cp ../index.html build/assets/
(cd build/npm && npm pack --silent chart.js@4.4.1 >/dev/null && tar xzf chart.js-4.4.1.tgz)
cp build/npm/package/dist/chart.umd.js build/assets/
javac -nowarn -source 8 -target 8 -bootclasspath "$JAR" -d build/classes src/fr/olivier/heatzy/*.java
dalvik-exchange --dex --min-sdk-version=26 --output=build/classes.dex build/classes
aapt package -f -0 arsc -M AndroidManifest.xml -S res -A build/assets -I "$JAR" -F build/unsigned.apk
(cd build && aapt add unsigned.apk classes.dex >/dev/null)
zipalign -f 4 build/unsigned.apk build/aligned.apk
apksigner sign --ks "$KEYSTORE" --ks-pass "pass:$KEYPASS" --out build/heatzy-dashboard.apk build/aligned.apk
apksigner verify build/heatzy-dashboard.apk
