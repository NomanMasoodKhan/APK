#!/bin/bash
set -e

ANDROID_JAR=/usr/lib/android-sdk/platforms/android-23/android.jar
AAPT=/usr/lib/android-sdk/build-tools/29.0.3/aapt
APKSIGNER=/usr/lib/android-sdk/build-tools/29.0.3/apksigner
ZIPALIGN=/usr/lib/android-sdk/build-tools/29.0.3/zipalign
BUILD=build
PROJECT=.

mkdir -p $BUILD

echo "[1/5] Packaging resources..."
$AAPT package -f -m \
    -M $PROJECT/AndroidManifest.xml \
    -S $PROJECT/res \
    -I $ANDROID_JAR \
    -F $BUILD/hello.unaligned.apk

echo "[2/5] Assembling DEX from smali..."
smali assemble $PROJECT/src/com/example/helloworld/MainActivity.smali \
    -o $BUILD/classes.dex

echo "[3/5] Adding classes.dex to APK..."
cp $BUILD/hello.unaligned.apk $BUILD/hello.unsigned.apk
zip -j $BUILD/hello.unsigned.apk $BUILD/classes.dex

echo "[4/5] Aligning APK..."
$ZIPALIGN -f 4 $BUILD/hello.unsigned.apk $BUILD/hello.aligned.apk

echo "[5/5] Signing APK..."
if [ ! -f $BUILD/debug.keystore ]; then
    keytool -genkeypair -keystore $BUILD/debug.keystore \
        -alias androiddebugkey \
        -keyalg RSA -keysize 2048 -validity 10000 \
        -storepass android -keypass android \
        -dname "CN=Android Debug,O=Android,C=US"
fi
$APKSIGNER sign \
    --ks $BUILD/debug.keystore \
    --ks-key-alias androiddebugkey \
    --ks-pass pass:android \
    --key-pass pass:android \
    --out $BUILD/HelloWorld.apk \
    $BUILD/hello.aligned.apk

echo "Done! APK: $BUILD/HelloWorld.apk ($(du -h $BUILD/HelloWorld.apk | cut -f1))"
