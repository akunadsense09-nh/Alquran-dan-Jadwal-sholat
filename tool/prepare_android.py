from __future__ import annotations

import os
import re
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
            if file_path.resolve() == keep_activity:
                continue

            content = file_path.read_text(encoding="utf-8", errors="ignore")
            if (
                "io.flutter.app.FlutterActivity" in content
                or "FlutterMain" in content
                or file_path.name == "MainActivity.java"
                or file_path.name == "MainActivity.kt"
            ):
                file_path.unlink(missing_ok=True)

        for dir_path in sorted(base_dir.rglob("*"), reverse=True):
            if dir_path.is_dir() and not any(dir_path.iterdir()):
                dir_path.rmdir()


def ensure_main_activity(app_src_main: Path) -> None:
    target = app_src_main / "kotlin" / "id" / "nurqalbu" / "app" / "MainActivity.kt"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(MAIN_ACTIVITY_KT, encoding="utf-8")


def ensure_manifest(app_src_main: Path) -> None:
    manifest_path = app_src_main / "AndroidManifest.xml"
    if not manifest_path.exists():
        return

    content = manifest_path.read_text(encoding="utf-8")

    # Hapus meta-data v1 lama jika ada
    content = re.sub(
        r'<meta-data[^>]*android:name="io\.flutter\.app\.android\.FdManaged[^"]*"[^>]*/>\s*',
        "",
        content,
    )

    for perm in (
        "android.permission.INTERNET",
        "android.permission.ACCESS_COARSE_LOCATION",
        "android.permission.ACCESS_FINE_LOCATION",
    ):
        if perm not in content:
            content = re.sub(
                r"(<manifest\b[^>]*>)",
                rf'\1\n    <uses-permission android:name="{perm}" />',
                content,
                count=1,
            )

    content = re.sub(r'android:label="[^"]*"', 'android:label="Nur Qalbu"', content, count=1)

    if re.search(r'android:name="flutterEmbedding"', content):
        content = re.sub(
            r'(<meta-data\b[^>]*android:name="flutterEmbedding"[^>]*android:value=")[^"]*(")',
            r"\g<1>2\g<2>",
            content,
        )
    else:
        meta = '\n        <meta-data\n            android:name="flutterEmbedding"\n            android:value="2" />'
        content = re.sub(r"</application\s*>", f"{meta}\n    </application>", content, count=1)

    if "com.google.android.gms.ads.APPLICATION_ID" not in content:
        ads_meta = (
            "\n        <meta-data\n"
            '            android:name="com.google.android.gms.ads.APPLICATION_ID"\n'
            f'            android:value="{ADMOB_TEST_APP_ID}" />'
        )
        content = re.sub(r"</application\s*>", f"{ads_meta}\n    </application>", content, count=1)

    manifest_path.write_text(content, encoding="utf-8")


def ensure_gradle_namespace(android_dir: Path) -> None:
    for rel in ("app/build.gradle.kts", "app/build.gradle"):
        path = android_dir / rel
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8")
        text = re.sub(r'namespace\s*=\s*"[^"]+"', f'namespace = "{PACKAGE_NAME}"', text, count=1)
        text = re.sub(r'applicationId\s*=\s*"[^"]+"', f'applicationId = "{PACKAGE_NAME}"', text, count=1)
        text = re.sub(r"namespace\s+['\"][^'\"]+['\"]", f'namespace "{PACKAGE_NAME}"', text, count=1)
        text = re.sub(r"applicationId\s+['\"][^'\"]+['\"]", f'applicationId "{PACKAGE_NAME}"', text, count=1)
        path.write_text(text, encoding="utf-8")


def main() -> int:
    repo_root = find_repo_root()
    android_dir = repo_root / "android"
    app_src_main = android_dir / "app" / "src" / "main"

    remove_v1_embedding_files(app_src_main)
    ensure_main_activity(app_src_main)
    ensure_manifest(app_src_main)
    ensure_gradle_namespace(android_dir)

    manifest_path = app_src_main / "AndroidManifest.xml"
    print(f"Prepared Android v2 embedding at {android_dir}")
    if manifest_path.exists():
        for line in manifest_path.read_text(encoding="utf-8").splitlines():
            if "flutterEmbedding" in line or "package=" in line:
                print(f"MANIFEST: {line.strip()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
