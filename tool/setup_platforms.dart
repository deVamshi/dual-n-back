/// Run once after `flutter create .` to add the Android settings that the
/// reminder and text-to-speech plugins need. Safe to run more than once.
///
///     dart run tool/setup_platforms.dart
library;

import 'dart:io';

const _permissions = '''
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
''';

const _receivers = '''
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
            </intent-filter>
        </receiver>
''';

const _ttsIntent = '''
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE"/>
        </intent>
''';

const _desugar = 'com.android.tools:desugar_jdk_libs:2.1.4';

String patchManifest(String xml) {
  if (!xml.contains('POST_NOTIFICATIONS')) {
    xml = _insertBefore(xml, '    <application', _permissions);
  }
  if (!xml.contains('ScheduledNotificationReceiver')) {
    xml = _insertBefore(xml, '    </application>', _receivers);
  }
  if (!xml.contains('TTS_SERVICE')) {
    xml = xml.contains('</queries>')
        ? _insertBefore(xml, '    </queries>', _ttsIntent)
        : _insertBefore(
            xml,
            '</manifest>',
            '    <queries>\n$_ttsIntent    </queries>\n',
          );
  }
  return xml;
}

String patchGradle(String text, {required bool kotlin}) {
  if (text.contains('desugar_jdk_libs')) return text;
  const opening = 'compileOptions {';
  if (!text.contains(opening)) {
    throw StateError('No "compileOptions {" block found in the Gradle file');
  }
  final flag = kotlin
      ? 'isCoreLibraryDesugaringEnabled = true'
      : 'coreLibraryDesugaringEnabled true';
  final dependency = kotlin
      ? 'coreLibraryDesugaring("$_desugar")'
      : "coreLibraryDesugaring '$_desugar'";
  return '${text.replaceFirst(opening, '$opening\n        $flag')}'
      '\ndependencies {\n    $dependency\n}\n';
}

String _insertBefore(String text, String marker, String addition) {
  final at = text.indexOf(marker);
  if (at < 0) throw StateError('Could not find "${marker.trim()}"');
  return text.substring(0, at) + addition + text.substring(at);
}

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (!manifest.existsSync()) {
    stderr.writeln(
      'Android folder not found. Run this from the project root after '
      '`flutter create . --platforms=android,ios`.',
    );
    exitCode = 1;
    return;
  }
  manifest.writeAsStringSync(patchManifest(manifest.readAsStringSync()));

  final kts = File('android/app/build.gradle.kts');
  final gradle = kts.existsSync() ? kts : File('android/app/build.gradle');
  gradle.writeAsStringSync(
    patchGradle(gradle.readAsStringSync(), kotlin: gradle.path == kts.path),
  );
  stdout.writeln('Android project configured.');
}
