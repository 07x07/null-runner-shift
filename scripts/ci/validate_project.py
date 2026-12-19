#!/usr/bin/env python3
"""Offline & CI static validator for GRAVITY SHIFT: ESCAPE THE NULL."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
REQUIRED_FILES = [
    "project.godot",
    "export_presets.cfg",
    "icon.svg",
    "scenes/main.tscn",
    "scripts/main.gd",
    "scripts/core/game_constants.gd",
    "scripts/core/gravity_system.gd",
    "scripts/player/player_controller.gd",
    "scripts/camera/camera_controller.gd",
    "scripts/enemy/the_null_ai.gd",
    "scripts/world/biome_manager.gd",
    "scripts/world/obstacle_system.gd",
    "scripts/world/collectible_system.gd",
    "scripts/world/level_generator.gd",
    "scripts/systems/scoring_system.gd",
    "scripts/systems/save_system.gd",
    "scripts/systems/audio_manager.gd",
    "scripts/systems/game_manager.gd",
    "scripts/ui/hud_controller.gd",
    "scripts/ui/menu_controller.gd",
    "shaders/null_void.gdshader",
    "shaders/neon_surface.gdshader",
    "shaders/energy_core.gdshader",
    "tests/test_suite.gd",
    ".github/workflows/android_build.yml",
    "README.md",
]

def main() -> int:
    errors = []
    # 1. Structure check
    for rel in REQUIRED_FILES:
        if not (ROOT / rel).exists():
            errors.append(f"Missing required file: {rel}")

    # 2. Check res:// references inside .gd, .tscn, and project.godot
    res_pattern = re.compile(r"res://([A-Za-z0-9_./\-]+)")
    for ext in ("*.gd", "*.tscn", "project.godot"):
        for path in ROOT.rglob(ext):
            text = path.read_text(encoding="utf-8", errors="replace")
            text = re.sub(r"#.*", "", text)
            for match in res_pattern.findall(text):
                # Ignore dynamic format strings like audio/%s.ogg
                if "%" in match:
                    continue
                if not (ROOT / match).exists():
                    errors.append(f"Broken res:// reference in {path.relative_to(ROOT)}: res://{match}")

    # 3. Basic GDScript syntax balance check (parens, brackets, braces)
    for gd in ROOT.rglob("*.gd"):
        text = gd.read_text(encoding="utf-8")
        # Strip line comments and strings coarsely
        cleaned = re.sub(r"#.*", "", text)
        cleaned = re.sub(r'"(?:\\.|[^"\\])*"', '""', cleaned)
        for open_c, close_c in (("(", ")"), ("[", "]"), ("{", "}")):
            if cleaned.count(open_c) != cleaned.count(close_c):
                errors.append(f"Unbalanced {open_c}{close_c} in {gd.relative_to(ROOT)}")

    # 4. Ensure no obvious secrets/keystores committed
    for p in ROOT.rglob("*"):
        if p.suffix in {".keystore", ".jks"}:
            errors.append(f"Forbidden signing key file in repo: {p.relative_to(ROOT)}")

    if errors:
        print("VALIDATION FAILED:")
        for e in errors:
            print("  -", e)
        return 1

    print(f"VALIDATION PASSED: {len(REQUIRED_FILES)} core files verified, all res:// paths & GDScript brackets balanced.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
