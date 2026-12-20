#!/bin/bash
# Builds MilkCalculator.apk from ../home3.html + assets. No Gradle needed.
# Needs: openjdk@17, Android SDK (build-tools 36, platform android-35).
set -euo pipefail
cd "$(dirname "$0")"
SDK=${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}
BT=$SDK/build-tools/36.0.0
JAR=$SDK/platforms/android-35/android.jar
export JAVA_HOME=${JAVA_HOME:-/opt/homebrew/opt/openjdk@17}
export PATH=$JAVA_HOME/bin:$PATH
KS=${KEYSTORE:-$HOME/.android/debug.keystore}

rm -rf build && mkdir -p build/assets build/classes build/gen
# web assets: home3.html becomes index.html, bootstrap bundled so it works offline
cp ../home3.html build/assets/index.html
cp ../*.svg ../lassi.png ../lightbg.jpg build/assets/
curl -fsSL https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css -o build/assets/bootstrap.min.css
sed -i '' -E 's#<link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css"[^>]*>#<link href="bootstrap.min.css" rel="stylesheet">#' build/assets/index.html

$BT/aapt2 compile --dir res -o build/res.zip
$BT/aapt2 link -I $JAR --manifest AndroidManifest.xml -A build/assets build/res.zip \
  --java build/gen -o build/unsigned.apk
javac -Xlint:-options -source 8 -target 8 -classpath $JAR -d build/classes \
  $(find src build/gen -name "*.java")
$BT/d8 --lib $JAR --min-api 24 --output build $(find build/classes -name '*.class')
(cd build && zip -qj unsigned.apk classes.dex)
$BT/zipalign -f 4 build/unsigned.apk build/aligned.apk
$BT/apksigner sign --ks "$KS" --ks-pass pass:${KS_PASS:-android} --out ../MilkCalculator.apk build/aligned.apk
echo "Built: $(cd .. && pwd)/MilkCalculator.apk"
