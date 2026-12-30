from __future__ import annotations

import os
import re
import shutil
from pathlib import Path

PACKAGE_NAME = "id.nurqalbu.app"
ADMOB_TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713"

MAIN_ACTIVITY_KT = """package id.nurqalbu.app

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity()
"""


def find_repo_root() -> Path:
    env_root = os.environ.get("GITHUB_WORKSPACE")
    if env_root:
        candidate = Path(env_root)
        if (candidate / "pubspec.yaml").exists():
            return candidate

    here = Path(__file__).resolve()
    for parent in [here.parent, *here.parents]:
        if (parent / "pubspec.yaml").exists():
            return parent
    return Path.cwd()


def remove_v1_embedding_files(app_src_main: Path) -> None:
    keep_activity = (
        app_src_main / "kotlin" / "id" / "nurqalbu" / "app" / "MainActivity.kt"
    ).resolve()

    for root_name in ("java", "kotlin"):
        base_dir = app_src_main / root_name
        if not base_dir.exists():
            continue

        for file_path in list(base_dir.rglob("*")):
            if not file_path.is_file():
                continue
            resolved = file_path.resolve()
            if resolved == keep_activity:
                continue

            if file_path.suffix == ".java":
                content = file_path.read_text(encoding="utf-8", errors="ignore")
                if "io.flutter.app.FlutterActivity" in content or file_path.name == "MainActivity.java":
                    file_path.unlink(missing_ok=True)
            elif file_path.suffix == ".kt" and file_path.name == "MainActivity.kt":
                file_path.unlink(missing_ok=True)

        # Hapus direktori kosong setelah pembersihan
        for dir_path in sorted(base_dir.rglob("*"), reverse=True):
            if dir_path.is_dir() and not any(dir_path.iterdir()):
                dir_path.rmdir()


def ensure_main_activity(app_src_main: Path) -> None:
    target = (
        app_src_main / "kotlin" / "id" / "nurqalbu" / "app" / "MainActivity.kt"
    )
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(MAIN_ACTIVITY_KT, encoding="utf-8")


def ensure_manifest(app_src_main: Path) -> None:
    manifest_path = app_src_main / "AndroidManifest.xml"
    if not manifest_path.exists():
        manifest_path.parent.mkdir(parents=True, exist_ok=True)
        manifest_path.write_text(
            f"""<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />

    <application
        android:label="Nur Qalbu"
        android:name="${{applicationName}}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:taskAffinity=""
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <meta-data
                android:name="io.flutter.embedding.android.NormalTheme"
                android:resource="@style/NormalTheme" />
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <meta-data
            android:name="com.google.android.gms.ads.APPLICATION_ID"
            android:value="{ADMOB_TEST_APP_ID}" />

        <meta-data
            android:name="flutterEmbedding"
            android:value="2" />
    </application>
</manifest>
""",
            encoding="utf-8",
        )
        return

    content = manifest_path.read_text(encoding="utf-8")

    # Paksa flutterEmbedding menjadi 2
    if re.search(r'android:name="flutterEmbedding"', content):
        content = re.sub(
            r'(<meta-data\b[^>]*android:name="flutterEmbedding"[^>]*android:value=")[^"]*(")',
            r"\g<1>2\g<2>",
            content,
        )
    else:
        meta = '\n        <meta-data\n            android:name="flutterEmbedding"\n            android:value="2" />'
        content = re.sub(r"</application\s*>", f"{meta}\n    </application>", content, count=1)

    # Pastikan AdMob APPLICATION_ID ada agar manifest merger release tidak gagal
    if "com.google.android.gms.ads.APPLICATION_ID" not in content:
        ads_meta = (
            "\n        <meta-data\n"
            '            android:name="com.google.android.gms.ads.APPLICATION_ID"\n'
            f'            android:value="{ADMOB_TEST_APP_ID}" />'
        )
        content = re.sub(r"</application\s*>", f"{ads_meta}\n    </application>", content, count=1)

    manifest_path.write_text(content, encoding="utf-8")


def ensure_gradle_namespace(android_dir: Path) -> None:
    kts_path = android_dir / "app" / "build.gradle.kts"
    groovy_path = android_dir / "app" / "build.gradle"

    if kts_path.exists():
        text = kts_path.read_text(encoding="utf-8")
        if re.search(r'namespace\s*=\s*"[^"]+"', text):
            text = re.sub(r'namespace\s*=\s*"[^"]+"', f'namespace = "{PACKAGE_NAME}"', text, count=1)
        if re.search(r'applicationId\s*=\s*"[^"]+"', text):
            text = re.sub(r'applicationId\s*=\s*"[^"]+"', f'applicationId = "{PACKAGE_NAME}"', text, count=1)
        kts_path.write_text(text, encoding="utf-8")
    elif groovy_path.exists():
        text = groovy_path.read_text(encoding="utf-8")
        if re.search(r"namespace\s+['\"][^'\"]+['\"]", text):
            text = re.sub(r"namespace\s+['\"][^'\"]+['\"]", f'namespace "{PACKAGE_NAME}"', text, count=1)
        if re.search(r"applicationId\s+['\"][^'\"]+['\"]", text):
            text = re.sub(r"applicationId\s+['\"][^'\"]+['\"]", f'applicationId "{PACKAGE_NAME}"', text, count=1)
        groovy_path.write_text(text, encoding="utf-8")


def main() -> int:
    repo_root = find_repo_root()
    android_dir = repo_root / "android"
    app_src_main = android_dir / "app" / "src" / "main"

    if not android_dir.exists():
        shutil.copytree(repo_root / "android", android_dir, dirs_exist_ok=True)

    remove_v1_embedding_files(app_src_main)
    ensure_main_activity(app_src_main)
    ensure_manifest(app_src_main)
    ensure_gradle_namespace(android_dir)
    print(f"Prepared Android v2 embedding at {android_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
