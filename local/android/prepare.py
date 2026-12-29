#!/usr/bin/env python3
"""Turns a copy of the web game into the Android project. Usage: prepare.py <copy> <apk|aab>

Only ever run this on a temporary copy, see local/build_android.sh. It stops with a message if a
new Pillowfort version no longer has the parts of the game that the Android version relies on.
"""
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = Path(sys.argv[1]).resolve()
FORMAT = sys.argv[2]
CAMERA = "scripts/camera_feed_controller.gd"

if PROJECT == HERE.parent.parent:
    sys.exit("Refusing to change the original project.")

problems = []


def read(path):
    file = PROJECT / path
    if not file.is_file():
        problems.append(f"{path} does not exist")
        return ""
    return file.read_text(encoding="utf-8")


def write(path, text):
    (PROJECT / path).write_text(text, encoding="utf-8")


def require(path, *patterns):
    text = read(path)
    for pattern in patterns if text else ():
        if not re.search(pattern, text, re.M):
            problems.append(f"{path}: not found: {pattern}")


def set_setting(text, section, key, value):
    text = re.sub(rf"^{re.escape(key)}=.*\n", "", text, flags=re.M)
    if f"[{section}]\n" not in text:
        return text + f"\n[{section}]\n\n{key}={value}\n"
    return re.sub(rf"^\[{section}\]\n\n?", lambda m: m[0] + f"{key}={value}\n", text, count=1, flags=re.M)


# What android_camera.gd and android_app.gd use
require(
    CAMERA,
    r"^class_name CameraFeedController", r"^func request_camera\(\) -> void:", r"^func stop_camera\(\) -> void:",
    r"^func _cleanup_stream_only\(\) -> void:", r"^func _capture_video_frame\(\) -> void:",
    r"^func _fail_camera\(german_message: String\) -> void:", r"^func _process\(delta: float\) -> void:",
    r"^func _process_optical_flow\(img: Image\) -> void:", r"^func _process_depth_estimation\(img: Image\) -> void:",
    r"^func _reset_depth_state\(\) -> void:", r"^func _reset_brightness_state\(\) -> void:",
    r"^var is_requesting\b", r"^var is_camera_active\b", r"^var has_live_frame\b", r"^var _frame_texture: ImageTexture",
    r"^var _ref_luma\b", r"^var _pending_dyaw\b", r"^var _pending_dpitch\b", r"^const MAX_FEED_DIM\b",
)
require(
    "scripts/game_arena.gd",
    r"^func _open_pause_menu\(\) -> void:", r"^func _close_pause_menu\(\) -> void:", r"^var _is_paused\b",
    r"^@onready var camera_controller\b", r"^@onready var camera_feed_rect: TextureRect = \$BackdropLayer/CameraFeedRect",
)
require("scenes/game_arena.tscn", r'^\[node name="CameraFeedController" type="Node" parent="\."\]')
require("scenes/settings_screen.tscn", r'^\[node name="ButtonGrid" .*parent="UI/Margin/Scroll/CenterBox/Card/RootVBox/BodyMargin/VBox"\]')
for scene in ("title_screen", "game_over", "settings_screen", "guide_screen", "licenses_screen"):
    require(f"scenes/{scene}.tscn", r"^\[gd_scene")

# Storage: our version has to provide all functions of the current Pillowfort version
signature = re.compile(r"^func ([a-z]\w*\(.*\) -> \w+):", re.M)
missing = set(signature.findall(read("pillowfort/storage.gd"))) - set(
    signature.findall((HERE / "port/storage.gd").read_text(encoding="utf-8")))
problems += [f"local/android/port/storage.gd lacks: {name}" for name in sorted(missing)]

# Other code that only works in the browser
known = {"scripts/camera_feed_controller.gd", "scripts/game_arena.gd", "scripts/guide_screen.gd",
         "scripts/licenses_screen.gd", "pillowfort/gamepad.gd", "pillowfort/storage.gd"}
for file in sorted([*PROJECT.glob("scripts/*.gd"), *PROJECT.glob("pillowfort/*.gd")]):
    name = str(file.relative_to(PROJECT))
    if "JavaScriptBridge" in file.read_text(encoding="utf-8") and name not in known:
        print(f"  Please check: {name} is new code for the browser, it may need an Android version")

# Camera: use our class in the scene
scene = read("scenes/game_arena.tscn")
scene, count = re.subn(rf'^(\[ext_resource type="Script") (?:uid="[^"]*" )?path="res://{CAMERA}"',
                       r'\1 path="res://android_port/android_camera.gd"', scene, flags=re.M)
if count != 1:
    problems.append(f"scenes/game_arena.tscn: {count} references to {CAMERA} instead of 1")

if problems:
    print("The Android version doesn't fit this Pillowfort version yet:")
    print("\n".join(f"  {p}" for p in problems))
    sys.exit("Adapt local/android/port and local/android/prepare.py, see local/ANDROID.md.")

write("scenes/game_arena.tscn", scene)
port = PROJECT / "android_port"
shutil.copytree(HERE / "port", port)
shutil.move(port / "storage.gd", PROJECT / "pillowfort/storage.gd")
shutil.copytree(HERE / "icons", port / "icons")

settings = read("project.godot")
for section, key, value in (
    ("application", "config/quit_on_go_back", "false"),
    ("application", "config/icon", '"res://android_port/icons/icon_192.png"'),
    ("autoload", "AndroidApp", '"*res://android_port/android_app.gd"'),
    ("display", "window/handheld/orientation", "6"),  # All directions, unless the user locked the rotation
    ("rendering", "renderer/rendering_method.mobile", '"gl_compatibility"'),  # Same renderer as in the browser
    ("rendering", "textures/vram_compression/import_etc2_astc", "true"),
):
    settings = set_setting(settings, section, key, value)
write("project.godot", settings)

version = (HERE / "version.txt").read_text(encoding="utf-8").strip()
if not re.fullmatch(r"\d+\.\d{1,2}\.\d{1,2}", version):
    sys.exit("local/android/version.txt has to look like 1.0.0, with at most 2 digits for the last two numbers")
major, minor, patch = map(int, version.split("."))
presets = read("export_presets.cfg")
preset = (HERE / "export_preset.cfg").read_text(encoding="utf-8")
for name, value in {
    "INDEX": len(re.findall(r"^\[preset\.\d+\]", presets, re.M)),
    "NAME": "Android",
    "FORMAT": 1 if FORMAT == "aab" else 0,
    "VERSION": version,
    "VERSION_CODE": major * 10000 + minor * 100 + patch,
}.items():
    preset = preset.replace(f"@{name}@", str(value))
write("export_presets.cfg", presets.rstrip("\n") + "\n" + preset)
print(f"Prepared version {version} (version code {major * 10000 + minor * 100 + patch})")
