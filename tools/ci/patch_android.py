"""Patch the generated Android project: permissions, speech/TTS queries, app label, icon, release signing."""
import re, pathlib, shutil

# --- manifest
m = pathlib.Path('android/app/src/main/AndroidManifest.xml')
s = m.read_text()
if 'RECORD_AUDIO' not in s:
    s = re.sub(r'(<manifest[^>]*>)', r'\1\n    <uses-permission android:name="android.permission.RECORD_AUDIO"/>', s, count=1)
q = ('<intent><action android:name="android.speech.RecognitionService"/></intent>\n'
     '        <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>\n'
     '        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>\n'
     '        <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="mailto"/></intent>\n')
if '<queries>' in s:
    s = s.replace('<queries>', '<queries>\n        ' + q, 1)
else:
    s = s.replace('</manifest>', '    <queries>\n        ' + q + '    </queries>\n</manifest>')
s = re.sub(r'android:label="[^"]*"', 'android:label="تعلم لغة"', s, count=1)
admob = pathlib.Path('tools/ci/admob_app_id.txt').read_text().strip()
if 'com.google.android.gms.ads.APPLICATION_ID' not in s:
    s = s.replace('</application>', '    <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n    </application>' % admob, 1)
m.write_text(s)
print(s)

# --- launcher icon
for d in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']:
    shutil.copy(f'tools/ci/icon/ic_launcher_{d}.png', f'android/app/src/main/res/mipmap-{d}/ic_launcher.png')

# --- release signing (used only when the keystore file exists in CI)
kts = pathlib.Path('android/app/build.gradle.kts')
groovy = pathlib.Path('android/app/build.gradle')
if kts.exists():
    g = kts.read_text()
    block = '''    signingConfigs {
        create("release") {
            storeFile = file("upload-keystore.jks")
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = System.getenv("KEY_ALIAS") ?: "upload"
            keyPassword = System.getenv("KEYSTORE_PASSWORD")
        }
    }

    buildTypes {'''
    g = g.replace('    buildTypes {', block, 1)
    g = g.replace('signingConfig = signingConfigs.getByName("debug")',
                  'signingConfig = if (file("upload-keystore.jks").exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")', 1)
    kts.write_text(g)
    print(g)
elif groovy.exists():
    g = groovy.read_text()
    block = '''    signingConfigs {
        release {
            storeFile file("upload-keystore.jks")
            storePassword System.getenv("KEYSTORE_PASSWORD")
            keyAlias System.getenv("KEY_ALIAS") ?: "upload"
            keyPassword System.getenv("KEYSTORE_PASSWORD")
        }
    }

    buildTypes {'''
    g = g.replace('    buildTypes {', block, 1)
    g = g.replace('signingConfig signingConfigs.debug',
                  'signingConfig file("upload-keystore.jks").exists() ? signingConfigs.release : signingConfigs.debug', 1)
    groovy.write_text(g)
    print(g)
