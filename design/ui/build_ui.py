#!/usr/bin/env python3
"""+1 Fling Power - build every UI output from the specs, then check them.

    python design/ui/build_ui.py [--no-rojo]

  1. gen_ui_spec.py                -> design/ui/specs/*.json
  2. ui_build.py per screen        -> design/ui/build/<Screen>.{png,model.json,lua}
       .model.json copied to src/gui/<Screen>.model.json (the Rojo tree)
       .lua stays in design/ui/build (paste into execute_luau)
       .png copied to design/ui_mockups/<Screen>_1920x1080.png
  3. phone mockup <Screen>_844x390.png: the 1920x1080 render mapped exactly as the
     runtime UIScale maps it (scale min(844/1920, 390/1080) = 0.361, page centred).
     Not a second render - the same pixels, scaled - so it cannot drift either.
  4. *_preview specs -> PNG only (templates cloned with real catalogue content).
  5. design/ui_contract.json, resolved from the EMITTED .model.json, so every path
     is the path that ships (Face / Cell wrappers included).
  6. rojo build (proves the .model.json files are well formed) and verify_ui.

Files are copied one by one, never by replacing a folder (SKILL.md bite 7).
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
SKILL = Path.home() / ".claude" / "skills" / "roblox-ui" / "scripts"
SPECS = HERE / "specs"
BUILD = HERE / "build"
GUI = ROOT / "src" / "gui"
MOCK = ROOT / "design" / "ui_mockups"
ICONS = ROOT / "assets" / "upload"
CONTRACT = ROOT / "design" / "ui_contract.json"
SENT = "<unbound>"
PHONE = (844, 390)

sys.path.insert(0, str(HERE))
import gen_ui_spec  # noqa: E402

SCREENS = list(gen_ui_spec.BUILDERS)


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stdout, r.stderr)
        raise SystemExit(f"FAILED: {' '.join(map(str, cmd))}")
    return r.stdout


def phone_mockup(src: Path, dest: Path, theme: dict):
    page = Image.open(src).convert("RGB")
    s = min(PHONE[0] / page.width, PHONE[1] / page.height)
    w, h = round(page.width * s), round(page.height * s)
    top, bottom = (gen_hex(c) for c in theme["backdrop"])
    bg = Image.new("RGB", PHONE)
    for y in range(PHONE[1]):
        t = y / (PHONE[1] - 1)
        col = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        bg.paste(col, (0, y, PHONE[0], y + 1))
    bg.paste(page.resize((w, h), Image.LANCZOS), ((PHONE[0] - w) // 2, (PHONE[1] - h) // 2))
    bg.save(dest)


def gen_hex(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# ----------------------------------------------------------------- contract

def spec_bindings(spec):
    """(name chain, spec node, template name) for every bound or sentinel node."""
    out = []

    def walk(n, chain, template):
        name = n.get("name")
        chain = chain + [name] if name else chain
        bind = n.get("_bind")
        if bind and str(bind).startswith("Template"):
            template = name
        if bind or n.get("text") == SENT:
            out.append((chain, n, template))
        for c in n.get("children") or []:
            walk(c, chain, template)

    for c in spec["children"]:
        walk(c, [], None)
    return out


def model_paths(node, prefix):
    here = prefix + [node.get("name", "?")]
    yield here, node
    for c in node.get("children") or []:
        yield from model_paths(c, here)


def is_subsequence(chain, path):
    it = iter(path)
    return all(any(p == c for p in it) for c in chain)


def describe_placeholder(spec_node, model_node):
    cls = model_node["className"]
    props = model_node.get("properties") or {}
    attrs = model_node.get("attributes") or {}
    if spec_node.get("text") == SENT:
        return SENT
    if cls == "ImageLabel":
        return f"IconName attribute '{attrs.get('IconName')}' (template default; image applied from UiIcons)"
    if cls == "TextLabel":
        return f"static text '{props.get('Text')}'"
    return None


def build_contract(theme):
    screens = {}
    sentinel_names = set()
    for name in SCREENS:
        spec = json.loads((SPECS / f"{name}.json").read_text(encoding="utf-8"))
        model = json.loads((GUI / f"{name}.model.json").read_text(encoding="utf-8"))
        model["name"] = name
        paths = list(model_paths(model, []))
        entries = []
        for chain, sn, template in spec_bindings(spec):
            hits = [(p, m) for p, m in paths if p[-1] == chain[-1] and is_subsequence(chain, p)]
            if len(hits) != 1:
                raise SystemExit(f"[contract] {name}: {'/'.join(chain)} resolves to {len(hits)} "
                                 f"nodes in the emitted tree; names must be unique")
            path, mn = hits[0]
            e = {"name": chain[-1], "path": "/".join(path), "class": mn["className"],
                 "does": sn.get("_bind") or "", "placeholder": describe_placeholder(sn, mn)}
            if template:
                ti = path.index(template)
                e["template"] = template
                e["pathInTemplate"] = "/".join(path[ti:])
            if sn.get("samples"):
                e["samples"] = sn["samples"]
            attrs = {k: v for k, v in (mn.get("attributes") or {}).items()
                     if k in ("OpensPage", "ClosesPage", "IconName")}
            if attrs:
                e["attributes"] = attrs
            if sn.get("visible") is False:
                e["shipsVisible"] = False
            if sn.get("text") == SENT:
                sentinel_names.add(chain[-1])
            entries.append(e)
        screens[name] = {
            "file": f"src/gui/{name}.model.json",
            "kind": spec["kind"],
            "enabledAtStart": name == "HUD",
            "displayOrder": (model.get("properties") or {}).get("DisplayOrder"),
            "ignoreGuiInset": True,
            "bindings": entries,
        }
    pal = theme["palette"]
    return {
        "_generated": "by design/ui/build_ui.py from design/ui/specs + the emitted src/gui/*.model.json; do not edit",
        "sentinel": SENT,
        "sentinelRule": "Every TextLabel shipping '<unbound>' must be written by a controller. "
                        "Gate: python ~/.claude/skills/roblox-ui/scripts/verify_labels.py "
                        "--ui src/gui --client src/client",
        "sentinelLabels": sorted(sentinel_names),
        "openClose": {
            "convention": "ScreenGui.Enabled. HUD starts Enabled=true; HoldHint, ZoneToast, ShopScreen, "
                          "RebirthScreen and StoreScreen ship Enabled=false. Opening a page = "
                          "Enabled=true, closing = Enabled=false. One page open at a time.",
            "attributes": "HUD menu buttons carry OpensPage='<ScreenGui name>'; every CloseButton "
                          "carries ClosesPage=true; ScreenGuis carry UIKind ('hud'|'overlay'|'page') "
                          "and OpenStyle/OpenFrom/OpenTime. The skill's "
                          "references/UIController.client.lua drives exactly these attributes "
                          "(toggle, close, Esc, hover/press motion) with no page names in code; "
                          "a game controller may do the same by hand.",
            "displayOrder": "HUD 1, HoldHint 5, pages 10, ZoneToast 20. The touch hold button "
                            "(SwingController) must sit BELOW the HUD so the menu buttons win taps.",
        },
        "scaling": {
            "reference": [1920, 1080],
            "rule": "Each ScreenGui has CanvasFrame (attributes RefWidth/RefHeight) holding a UIScale "
                    "named 'Scale'. On start and on AbsoluteSize change: "
                    "s = min(gui.AbsoluteSize.X / 1920, gui.AbsoluteSize.Y / 1080); "
                    "CanvasFrame.Size = UDim2.fromOffset(1920, 1080); Scale.Scale = s. CanvasFrame is "
                    "anchored (0.5,0.5) at the centre, so the page letterboxes - exactly what "
                    "verify_ui and the 844x390 mockups model. IgnoreGuiInset=true on every screen; "
                    "the layout keeps the top corners clear itself.",
        },
        "icons": {
            "folder": "assets/upload (icon_<Name>.png, 256x256 RGBA, drawn by "
                      "~/.claude/skills/roblox-ui/scripts/draw_icons.py)",
            "rule": "Every ImageLabel ships Image empty and an IconName attribute equal to its "
                    "file stem. After upload_icons.py + gen_icon_bank.py, a controller sets "
                    "img.Image = UiIcons[img:GetAttribute('IconName')]; for cloned template "
                    "rows set the attribute first: 'icon_RopeIcon_'..id, 'icon_TrailIcon_'..id, "
                    "'icon_Pass_'..key, 'icon_Product_'..key.",
        },
        "paint": {
            "TabActive": pal["yellow"], "TabInactive": pal["panelAlt"],
            "ConfirmReady": pal["green"], "ConfirmBlocked": pal["grey"],
            "note": "TabRopes, TabTrails and ConfirmButton are selfFace+paintable: the NAMED "
                    "TextButton is the visible face, so writing its BackgroundColor3 recolours "
                    "it (neutral white->grey gradient on top keeps the top-light).",
        },
        "screens": screens,
    }


# ----------------------------------------------------------------- main

def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-rojo", action="store_true")
    args = ap.parse_args()

    gen_ui_spec.main()
    theme = json.loads((HERE / "theme_fling.json").read_text(encoding="utf-8"))
    for d in (BUILD, GUI, MOCK):
        d.mkdir(parents=True, exist_ok=True)

    ui_build = str(SKILL / "ui_build.py")
    for name in SCREENS:
        run([sys.executable, ui_build, str(SPECS / f"{name}.json"), "--out", str(BUILD),
             "--icons", str(ICONS)])
        shutil.copyfile(BUILD / f"{name}.model.json", GUI / f"{name}.model.json")
        big = MOCK / f"{name}_1920x1080.png"
        shutil.copyfile(BUILD / f"{name}.png", big)
        phone_mockup(big, MOCK / f"{name}_844x390.png", theme)

        prev = f"{name}_preview"
        run([sys.executable, ui_build, str(SPECS / f"{prev}.json"), "--out", str(BUILD),
             "--icons", str(ICONS), "--png"])
        pbig = MOCK / f"{prev}_1920x1080.png"
        shutil.copyfile(BUILD / f"{prev}.png", pbig)
        phone_mockup(pbig, MOCK / f"{prev}_844x390.png", theme)
        print(f"[built] {name}")

    contract = build_contract(theme)
    CONTRACT.write_bytes((json.dumps(contract, indent=2) + "\n").encode("utf-8"))
    n = sum(len(s["bindings"]) for s in contract["screens"].values())
    print(f"[contract] {n} bindings, {len(contract['sentinelLabels'])} sentinel labels -> {CONTRACT}")

    ok = True
    if not args.no_rojo:
        out = Path(tempfile.gettempdir()) / "plusonefling_ui_check.rbxl"
        r = subprocess.run(["rojo", "build", str(ROOT / "default.project.json"), "-o", str(out)],
                           capture_output=True, text=True)
        print(f"[rojo] {'PASS' if r.returncode == 0 else 'FAIL'} {r.stdout.strip()} {r.stderr.strip()}")
        ok &= r.returncode == 0

    specs = sorted(str(p) for p in SPECS.glob("*.json"))
    r = subprocess.run([sys.executable, str(SKILL / "verify_ui.py"), *specs, "--icons", str(ICONS)],
                       capture_output=True, text=True)
    print("[verify_ui]")
    print("\n".join(l for l in r.stdout.splitlines() if l.strip() and "[info" not in l))
    ok &= r.returncode == 0
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
