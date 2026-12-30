from __future__ import annotations

import os
import re
import xml.etree.ElementTree as ET
from pathlib import Path

PACKAGE_NAME = "id.nurqalbu.app"
ADMOB_TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713"
ANDROID_NS = "http://schemas.android.com/apk/res/android"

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
        raise FileNotFoundError(f"AndroidManifest.xml tidak ditemukan: {manifest_path}")

    ET.register_namespace("android", ANDROID_NS)
    tree = ET.parse(manifest_path)
    root = tree.getroot()

    name_attr = f"{{{ANDROID_NS}}}name"
    value_attr = f"{{{ANDROID_NS}}}value"

    required_perms = [
        "android.permission.INTERNET",
        "android.permission.ACCESS_COARSE_LOCATION",
        "android.permission.ACCESS_FINE_LOCATION",
    ]
    existing_perms = {
        elem.attrib.get(name_attr)
        for elem in root.findall("uses-permission")
    }
    for perm in required_perms:
        if perm not in existing_perms:
            elem = ET.Element("uses-permission", {name_attr: perm})
            root.insert(0, elem)

    app_elem = root.find("application")
    if app_elem is None:
        raise RuntimeError("Tag <application> tidak ditemukan di AndroidManifest.xml")

    app_elem.attrib[f"{{{ANDROID_NS}}}label"] = "Nur Qalbu"

    # Hapus semua meta-data flutterEmbedding lama lalu pasang ulang nilai 2
    for meta in list(app_elem.findall("meta-data")):
        if meta.attrib.get(name_attr) == "flutterEmbedding":
            app_elem.remove(meta)

    app_elem.append(
        ET.Element("meta-data", {name_attr: "flutterEmbedding", value_attr: "2"})
    )

    has_ads_id = any(
        meta.attrib.get(name_attr) == "com.google.android.gms.ads.APPLICATION_ID"
        for meta in app_elem.findall("meta-data")
    )
    if not has_ads_id:
        app_elem.append(
            ET.Element(
                "meta-data",
                {
                    name_attr: "com.google.android.gms.ads.APPLICATION_ID",
                    value_attr: ADMOB_TEST_APP_ID,
                },
            )
        )

    tree.write(manifest_path, encoding="utf-8", xml_declaration=True)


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

    print(f"Prepared Android v2 embedding at {android_dir}")
    manifest_path = app_src_main / "AndroidManifest.xml"
    for line in manifest_path.read_text(encoding="utf-8").splitlines():
        if "flutterEmbedding" in line or "APPLICATION_ID" in line:
            print(f"MANIFEST: {line.strip()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
