#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
flutter create --platforms=linux,android .
python3 - <<'PY'
from pathlib import Path
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
for permission in ['INTERNET','ACCESS_FINE_LOCATION','ACCESS_COARSE_LOCATION']:
    name='android.permission.'+permission
    if name not in s:
        pos=s.index('>',s.index('<manifest'))+1
        s=s[:pos]+'\n    <uses-permission android:name="'+name+'" />'+s[pos:]
p.write_text(s)
PY
rm -f test/widget_test.dart
flutter pub get
dart format lib
flutter analyze
