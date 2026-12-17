#!/usr/bin/env python3
"""+1 Fling Power - UI spec generator (roblox-ui skill, ui_kit.py).

    python design/ui/gen_ui_spec.py            # writes design/ui/specs/*.json

Six ScreenGuis, each one spec, each spec one resolved tree from which ui_build.py
emits the PNG, the .model.json and the Luau builder. Nothing here is a picture;
build_ui.py runs the pipeline.

REFERENCE 1920x1080, mapped by ONE UIScale (see design/ui_contract.json "scaling").
Every tappable thing is >= TOUCH px: 44pt on the 640x360 floor device is
44 / (360/1080) = 132px at this reference. Every readable label is designed at
>= 33px (11pt floor x 3). Those two numbers are why this UI is chunky.

ZONES kept clear on the HUD (verify_ui checks the buttons; the rest is by design):
  top-left (Roblox menu), top-right x>0.79 y<0.31 (player list / core GUI),
  bottom-left (thumbstick), bottom-right (jump), and the bottom-centre, which
  touch players use as the whole-screen HOLD button.

BINDINGS. An element a controller must write or listen to carries "_bind": a
short statement of what it shows or does. ui_build/verify_ui ignore the key;
build_ui.py resolves each one to its full path in the emitted .model.json and
writes design/ui_contract.json. A dynamic label ships the sentinel "<unbound>"
(no formatter in this game can emit angle brackets) and lists "samples", the
longest strings the live code writes, which verify_ui's text_fit measures.

PREVIEW variants (suffix _preview) substitute the first sample for each sentinel
and clone the row/tile templates with real catalogue content. They exist only as
PNGs for sign-off; the shipped tree is the non-preview spec.
"""

from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

SKILL = Path.home() / ".claude" / "skills" / "roblox-ui" / "scripts"
sys.path.insert(0, str(SKILL))
from ui_kit import ON_DARK, INK, INK_SOFT, frame, label, row_layout, grid_layout  # noqa: E402

HERE = Path(__file__).resolve().parent
SPECS = HERE / "specs"
THEME = "../theme_fling.json"          # relative to the spec folder
REF = (1920, 1080)
TOUCH = 132
SENT = "<unbound>"
STUDS = {"name": "studs", "colour": "#FFFFFF", "opacity": 0.3, "tile": 32}  # Stud UI kit plate texture

# Catalogue mirrored from src/shared/Config/GameConfig.luau - used ONLY by the
# preview variants. The shipped tree carries one template; the controller clones
# it from GameConfig at runtime.
ROPES = [("basic", "Basic Rope", 0), ("jungle", "Jungle Vine", 40),
         ("gold", "Gold Chain", 400), ("neon", "Neon Cable", 3000)]
TRAILS = [("none", "No Trail", 0), ("cloud", "Cloud Puff", 75),
          ("flame", "Flame Streak", 800), ("star", "Star Dust", 6000)]
PASSES = [("Power2x", "2x Power", 49), ("Power4x", "4x Power", 129),
          ("Wins2x", "2x Wins", 99), ("VIP", "VIP", 199),
          ("AutoSwing", "Auto-Swing", 149), ("RainbowRope", "Rainbow Rope", 79)]
PRODUCTS = [("PowerBoost", "Power Boost (3x, 15 min)", 29), ("ZoneSkip", "Zone Skip", 49)]


# ----------------------------------------------------------------- helpers

def I(name):
    """Icon names carry the upload file stem, so IconName == the bank key."""
    return f"icon_{name}"


def icon(icon_name, size, name, **kw):
    """ui_kit.icon with an explicit instance name (its first positional is the icon)."""
    return {"type": "icon", "icon": icon_name, "size": size, "name": name, **kw}


def dyn(name, samples, size, colour=INK, bind="", **kw):
    """A label the controller writes. Ships the sentinel, measured on samples."""
    node = label(SENT, size, colour, **kw)
    node.update(name=name, samples=list(samples), _bind=bind)
    return node


def static(name, text, size, colour=INK, **kw):
    node = label(text, size, colour, **kw)
    node["name"] = name
    return node


def panel(name, colour, size, children=None, **kw):
    return {"type": "panel", "name": name, "colour": colour, "size": size,
            "children": children or [], **kw}


def btn(name, colour, size, children=None, **kw):
    return {"type": "button", "name": name, "colour": colour, "size": size,
            "children": children or [], **kw}


def menu_button(name, icon_name, caption, colour, opens, bind):
    return btn(name, colour, [0, 172, 0, 140], pattern=STUDS, children=[
        icon(I(icon_name), [0, 76, 0, 76], pos=[0.5, 0, 0, 8], anchor=[0.5, 0], name="Icon"),
        static("Caption", caption, [1, -4, 0, 40], ON_DARK, pos=[0.5, 0, 1, -8],
               anchor=[0.5, 1], scale=0.9, textStroke=5),
    ], opens=opens, _bind=bind)


def window(title, w, h, accent, body):
    """One modal frame per page (ui_kit.window, with this game's names)."""
    return panel("Window", "panel", [0, w, 0, h], [
        panel("Header", accent, [1, -28, 0, 104], pattern=STUDS, children=[
            static("Title", title, [1, 0, 1, 0], ON_DARK, scale=0.62, textStroke=6)],
            pos=[0.5, 0, 0, 14], anchor=[0.5, 0]),
        *body,
        btn("CloseButton", "magenta", [0, TOUCH, 0, TOUCH],
            [icon(I("Close"), [1, 0, 1, 0], name="Icon")],
            pos=[1, 30, 0, -30], anchor=[1, 0], padding=22, z=3,
            overhang=True, closes=True,
            _bind="Closes this screen (ClosesPage=true): set the ScreenGui's Enabled=false."),
    ], pos=[0.5, 0, 0.5, 0], anchor=[0.5, 0.5], corner=0.06, modal=True)


def screen(name, children, kind, display=None, enabled=None):
    spec = {"name": name, "theme": THEME, "resolution": list(REF), "kind": kind,
            "ignoreGuiInset": True, "children": children}
    if display is not None:
        spec["displayOrder"] = display
    if enabled is not None:
        spec["enabled"] = enabled
    return spec


def wins_price_button(name, price_samples, w, bind):
    """Green, with the currency on it (ui_kit.price_button, this game's sizes)."""
    return btn(name, "green", [1, 0, 0, TOUCH], [
        icon(I("WinsIcon"), [0, 80, 0, 80], name="Currency"),
        dyn("PriceLabel", price_samples, [0, w, 0, 80], ON_DARK, textStroke=5, scale=0.85,
            bind="Item price in Wins, FlingMath.short(item.price)"),
    ], pos=[0, 0, 1, 0], anchor=[0, 1], padding=10,
        layout=row_layout(10, align="center"), _bind=bind)


# ----------------------------------------------------------------- 1 HUD

def hud():
    progress = panel("ZoneProgressBar", "panel", [0, 820, 0, 156], [
        dyn("FromLabel", ["Lobby", "Zone 20"], [0, 180, 0, 56], INK, align="left",
            scale=0.85, bind="Zone the player is in: 'Lobby' when zone 0, else 'Zone N'"),
        {"type": "frame", "name": "Track", "colour": "slot", "corner": 0.5,
         "size": [0, 380, 0, 44], "pos": [0.5, 0, 0, 46], "anchor": [0.5, 0.5],
         "children": [{"type": "frame", "name": "Fill", "colour": "yellow", "corner": 0.5,
                       "outline": False, "size": [0.35, -16, 1, -16],
                       "pos": [0, 8, 0.5, 0], "anchor": [0, 0.5],
                       "_bind": "Progress to the next gate: Size = UDim2.new(frac, -16, 1, -16), "
                                "frac 0..1 (design value 0.35)"}]},
        dyn("ToLabel", ["Far Side", "Zone 20"], [0, 180, 0, 56], INK, align="right",
            pos=[1, -22, 0, 18], anchor=[1, 0],
            bind="Next zone: 'Zone N+1', or 'Far Side' past the last gate"),
        dyn("DistanceLabel", ["12.3Qa studs   best 12.3Qa", "1.23K studs   best 4.56K"],
            [0, 770, 0, 48], INK_SOFT, pos=[0.5, 0, 0, 88], anchor=[0.5, 0], scale=0.82,
            bind="'{short(x - LaunchEdgeX)} studs   best {short(BestDistance)}'"),
    ], pos=[0.5, 0, 0, 24], anchor=[0.5, 0])
    progress["children"][0]["pos"] = [0, 22, 0, 18]

    power = panel("PowerPanel", "green", [0, 540, 0, 200], pattern=STUDS, children=[
        icon(I("PowerIcon"), [0, 140, 0, 140], pos=[0, 18, 0.5, 0], anchor=[0, 0.5],
             name="PowerIcon"),
        static("PowerCaption", "FLING POWER", [0, 340, 0, 40], ON_DARK, align="left",
               pos=[0, 176, 0, 12], scale=0.85),
        dyn("PowerLabel", ["12.3Qa", "1.23Qi", "999Qa"], [0, 340, 0, 72], ON_DARK,
            align="left", pos=[0, 176, 0, 60], scale=0.95, textStroke=5,
            bind="Fling Power: short(Power attribute)"),
        dyn("RateLabel", ["+12.3Qa/s  x126.00", "+7.5/s  x1.5"], [0, 340, 0, 42], ON_DARK,
            align="left", pos=[0, 176, 0, 142], scale=0.88,
            bind="'+{short(PowerRate)}/s  x{multiplier}' - gain per second and the current multiplier"),
    ], pos=[0, 40, 0, 168])

    wins = panel("WinsPill", "yellow", [0, 316, 0, 100], pattern=STUDS, children=[
        icon(I("WinsIcon"), [0, 76, 0, 76], pos=[0, 14, 0.5, 0], anchor=[0, 0.5], name="WinsIcon"),
        dyn("WinsLabel", ["12.3Qa", "999Qa"], [0, 200, 0, 64], ON_DARK, align="left",
            pos=[0, 102, 0.5, 0], anchor=[0, 0.5], scale=0.9, textStroke=5,
            bind="Wins: short(Wins attribute)"),
    ], pos=[0, 40, 0, 384])

    rebirths = panel("RebirthsPill", "purple", [0, 212, 0, 100], pattern=STUDS, children=[
        icon(I("RebirthIcon"), [0, 76, 0, 76], pos=[0, 14, 0.5, 0], anchor=[0, 0.5],
             name="RebirthsIcon"),
        dyn("RebirthsLabel", ["999"], [0, 96, 0, 64], ON_DARK, align="left",
            pos=[0, 102, 0.5, 0], anchor=[0, 0.5], scale=0.9, textStroke=5,
            bind="Rebirth count: tostring(Rebirths attribute)"),
    ], pos=[0, 368, 0, 384])

    menu = frame("Menu", [0, 540, 0, 140], pos=[0, 40, 0, 500],
                 layout=row_layout(12, "x"), children=[
        menu_button("ShopButton", "ShopIcon", "SHOP", "yellow", "ShopScreen",
                    "Toggles ShopScreen (OpensPage attribute); also fire TutorialFlag 'shop'"),
        menu_button("RebirthButton", "RebirthIcon", "REBIRTH", "purple", "RebirthScreen",
                    "Toggles RebirthScreen (OpensPage attribute)"),
        menu_button("StoreButton", "StoreIcon", "STORE", "magenta", "StoreScreen",
                    "Toggles StoreScreen (OpensPage attribute)"),
    ])
    return screen("HUD", [progress, power, wins, rebirths, menu], "hud")


# ----------------------------------------------------------------- 2 HoldHint

def hold_hint():
    prompts = frame("Prompts", [1, 0, 0, 120], layout=row_layout(24, "x", align="center"),
                    children=[
        dict(static("HoldPrompt", "HOLD", [0, 300, 0, 120], "yellow", scale=0.85,
                    textStroke=6),
             _bind="Shown while the player should hold; the controller pulses it (UIScale)"),
        dict(icon(I("ArrowRight"), [0, 110, 0, 110], name="Arrow"),
             _bind="Points from HOLD to RELEASE; may be rotated toward the next ring"),
        dict(static("ReleasePrompt", "RELEASE", [0, 470, 0, 120], ON_DARK, scale=0.85,
                    textStroke=6),
             _bind="Highlighted when the swing angle is past the release point"),
    ])
    hint = dyn("HintLabel",
               ["Your power grows every second - stand on a training pad!",
                "HOLD click or Space to grab the ring", "Walk to the edge ->"],
               [1, 0, 0, 104], ON_DARK, pos=[0, 0, 0, 140], scale=0.42, textStroke=5,
               wrap=True, bind="Tutorial / input hint text (device-specific wording, "
                               "e.g. 'HOLD the screen'); Visible=false when empty")
    root = frame("Hint", [0, 1000, 0, 250], pos=[0.5, 0, 0, 680], anchor=[0.5, 0],
                 children=[prompts, hint])
    return screen("HoldHint", [root], "overlay", display=5)


# ----------------------------------------------------------------- 3 ZoneToast

def zone_toast():
    toast = panel("Toast", "yellow", [0, 800, 0, 190], [
        icon(I("WinsIcon"), [0, 150, 0, 150], pos=[0, -50, 0.5, 0], anchor=[0, 0.5],
             name="ToastIcon", overhang=True),
        dyn("ZoneTitle", ["ZONE 20 REACHED!", "THE FAR SIDE!", "Bought Flame Streak!"],
            [0, 620, 0, 90], ON_DARK, pos=[0, 130, 0, 14], scale=0.8, textStroke=6,
            bind="Headline: 'ZONE N REACHED!' / 'THE FAR SIDE!' (also carries Toast remote text)"),
        dyn("WinsGained", ["+12.3Qa Wins", "+120 Wins"], [0, 620, 0, 64], INK,
            pos=[0, 130, 0, 112], scale=0.85,
            bind="'+{short(winsForGate)} Wins'; Visible=false for a plain message toast"),
    ], pos=[0.5, 0, 0, 220], anchor=[0.5, 0])
    # 20, above the pages (10): a purchase toast fires while the Shop or Store is open and
    # was drawn underneath it at 6 (measured in play 2026-12-15).
    return screen("ZoneToast", [toast], "overlay", display=20)


# ----------------------------------------------------------------- 4 ShopScreen

def item_tile(name="ItemTemplate", icon_name="RopeIcon_basic", state=None, visible=False):
    tile = panel(name, "panelAlt", [0, 320, 0, 460], [
        {"type": "frame", "name": "Well", "colour": "slot", "corner": 0.15,
         "size": [1, 0, 0, 210], "children": [
             dict(icon(I(icon_name), [1, -24, 1, -24], pos=[0.5, 0, 0.5, 0],
                       anchor=[0.5, 0.5], name="Icon"),
                  _bind="Item art: IconName = 'icon_RopeIcon_<id>' or 'icon_TrailIcon_<id>'")]},
        dyn("NameLabel", ["Flame Streak", "Jungle Vine"], [1, 0, 0, 52], INK,
            pos=[0, 0, 0, 222], scale=0.8, bind="item.name"),
        btn("EquipButton", "sky", [1, 0, 0, TOUCH], [], text="EQUIP", textScale=0.45,
            textStroke=5, pos=[0, 0, 1, 0], anchor=[0, 1], overhang=True, visible=False,
            _bind="Owned, not equipped: fire ShopEquip(kind, id). Visible only in that state"),
        panel("EquippedTag", "grey", [1, 0, 0, TOUCH], [
            static("Label", "EQUIPPED", [1, -16, 1, 0], ON_DARK, pos=[0.5, 0, 0.5, 0],
                   anchor=[0.5, 0.5], scale=0.45, textStroke=5)],
            pos=[0, 0, 1, 0], anchor=[0, 1], overhang=True, visible=False,
            _bind="Equipped item marker. Visible only in that state"),
        wins_price_button("BuyButton", ["6K", "800", "3K"], 150,
                          "Not owned: fire ShopBuy(kind, id). Visible only in that state; "
                          "the controller may dim it when Wins < price"),
    ], padding=14, aspect=round(320 / 460, 4),
        _bind="Template, Visible=false. Clone per GameConfig.Ropes/Trails item into ItemGrid, "
              "set LayoutOrder and Visible=true")
    if not visible:
        tile["visible"] = False
    if state:
        keep = {"buy": "BuyButton", "equip": "EquipButton", "equipped": "EquippedTag"}[state]
        kids = []
        for k in tile["children"]:
            if k["name"] in ("BuyButton", "EquipButton", "EquippedTag") and k["name"] != keep:
                continue
            k = dict(k)
            k.pop("visible", None)
            kids.append(k)
        tile["children"] = kids
    return tile


def shop_screen(preview=False):
    tabs = frame("Tabs", [0, 640, 0, TOUCH], pos=[0, 40, 0, 138], layout=row_layout(16, "x"),
                 children=[
        btn("TabRopes", "yellow", [0, 300, 0, TOUCH], text="ROPES", textScale=0.45,
            textStroke=5, selfFace=True, paintable=True,
            _bind="Selects the Ropes list. Active tab BackgroundColor3 = yellow #FFD43B, "
                  "inactive = panelAlt #EAF6FF"),
        btn("TabTrails", "panelAlt", [0, 300, 0, TOUCH], text="TRAILS", textScale=0.45,
            textStroke=5, selfFace=True, paintable=True,
            _bind="Selects the Trails list (same colours as TabRopes)"),
    ])
    balance = panel("Balance", "slot", [0, 360, 0, 104], [
        icon(I("WinsIcon"), [0, 76, 0, 76], pos=[0, 14, 0.5, 0], anchor=[0, 0.5], name="WinsIcon"),
        dyn("BalanceLabel", ["12.3Qa"], [0, 240, 0, 64], "gold", align="left",
            pos=[0, 104, 0.5, 0], anchor=[0, 0.5], scale=0.9, textStroke=5,
            bind="Wins the player can spend: short(Wins)"),
    ], pos=[1, -40, 0, 152], anchor=[1, 0])
    if preview:
        states = ["equipped", "equip", "buy", "buy"]
        tiles = [item_tile(f"Item{i + 1}", f"RopeIcon_{rid}", states[i], visible=True)
                 for i, (rid, _, _) in enumerate(ROPES)]
        for t, (_, nm, price) in zip(tiles, ROPES):
            fill_samples(t, {"NameLabel": nm, "PriceLabel": short(price)})
    else:
        tiles = [item_tile()]
    grid = frame("ItemGrid", [0, 1352, 0, 470], pos=[0.5, 0, 0, 300], anchor=[0.5, 0],
                 layout=grid_layout((320, 460), cols=4, gap=24), children=tiles,
                 _bind="Container (UIGridLayout, 4 columns). Clone ItemTemplate into it")
    win = window("SHOP", 1440, 800, "sky", [tabs, balance, grid])
    return screen("ShopScreen", [win], "page")


# ----------------------------------------------------------------- 5 RebirthScreen

def rebirth_screen():
    def card(name, caption, colour, value, text_colour, bind, **kw):
        return panel(name, colour, [0, 330, 0, 210], [
            static(f"{name.replace('Card', '')}Caption", caption, [1, -24, 0, 44],
                   INK_SOFT if colour != "yellow" else INK, pos=[0.5, 0, 0, 16],
                   anchor=[0.5, 0], scale=0.8),
            dyn(value, ["x192K", "x2.25"], [1, -24, 0, 110], text_colour, pos=[0.5, 0, 0, 72],
                anchor=[0.5, 0], scale=0.8, textStroke=5, bind=bind),
        ], **kw)

    compare = frame("Compare", [0, 880, 0, 210], pos=[0.5, 0, 0, 146], anchor=[0.5, 0], children=[
        card("CurrentCard", "NOW", "panelAlt", "CurrentMultiplier", "purple",
             "Power-gain multiplier now: 'x' .. short(1.5 ^ Rebirths)"),
        icon(I("ArrowRight"), [0, 120, 0, 120], pos=[0.5, 0, 0.5, 0], anchor=[0.5, 0.5],
             name="Arrow"),
        card("NextCard", "AFTER", "yellow", "NextMultiplier", ON_DARK,
             "Multiplier after this rebirth: 'x' .. short(1.5 ^ (Rebirths + 1))",
             pos=[1, 0, 0, 0], anchor=[1, 0]),
    ])
    pad = dyn("NextPadUnlock", ["Unlocks the x100 training pad!"], [0, 900, 0, 60], "inkGood",
              pos=[0.5, 0, 0, 378], anchor=[0.5, 0], scale=0.75,
              bind="'Unlocks the x{TrainingPadMultipliers[i]} training pad!' when the next "
                   "rebirth unlocks one; Visible=false otherwise")
    note = static("ResetNote", "Resets your Fling Power to 0", [0, 900, 0, 48], INK_SOFT,
                  pos=[0.5, 0, 0, 446], anchor=[0.5, 0], scale=0.75)
    cost = panel("CostPill", "slot", [0, 420, 0, 116], [
        icon(I("WinsIcon"), [0, 80, 0, 80], pos=[0, 16, 0.5, 0], anchor=[0, 0.5], name="WinsIcon"),
        dyn("CostLabel", ["12.3Qa", "1.2K"], [0, 290, 0, 72], "gold", align="left",
            pos=[0, 110, 0.5, 0], anchor=[0, 0.5], scale=0.85, textStroke=5,
            bind="Rebirth cost in Wins: short(FlingMath.rebirthCost(cfg, Rebirths))"),
    ], pos=[0, 60, 0, 528])
    confirm = btn("ConfirmButton", "green", [0, 420, 0, TOUCH], [], text="REBIRTH!",
                  textScale=0.45, textStroke=5, selfFace=True, paintable=True,
                  pos=[1, -60, 0, 520], anchor=[1, 0],
                  _bind="Fire Rebirth when Wins >= cost. When not affordable: BackgroundColor3 = "
                        "grey #B7C3D0 and Label.Text = 'NEED WINS'")
    win = window("REBIRTH", 1100, 700, "purple", [compare, pad, note, cost, confirm])
    return screen("RebirthScreen", [win], "page")


# ----------------------------------------------------------------- 6 StoreScreen

def store_row(name, icon_name, owned_tag, visible=False, bind=""):
    kids = [
        dict(icon(I(icon_name), [0, 110, 0, 110], pos=[0, 18, 0.5, 0], anchor=[0, 0.5],
                  name="Icon"),
             _bind="IconName = 'icon_Pass_<key>' / 'icon_Product_<key>'"),
        dyn("NameLabel", ["Power Boost (3x, 15 min)", "Rainbow Rope", "Auto-Swing"],
            [0, 270, 0, 112], INK, align="left", pos=[0, 142, 0.5, 0], anchor=[0, 0.5],
            scale=0.40, wrap=True, bind="pass.name / product.name"),
    ]
    if owned_tag:
        kids.append(panel("OwnedTag", "grey", [0, 216, 0, 124], [
            static("Label", "OWNED", [1, -16, 1, 0], ON_DARK, pos=[0.5, 0, 0.5, 0],
                   anchor=[0.5, 0.5], scale=0.5, textStroke=5)],
            pos=[1, -16, 0.5, 0], anchor=[1, 0.5], overhang=True, visible=False,
            _bind="Shown instead of BuyButton when the Pass<key> attribute is true"))
    kids.append(btn("BuyButton", "green", [0, 216, 0, TOUCH], [
        icon(I("Robux"), [0, 72, 0, 72], name="Currency"),
        dyn("PriceLabel", ["199", "1.2K"], [0, 116, 0, 72], ON_DARK, textStroke=5, scale=0.85,
            bind="Robux price: tostring(pass.robux / product.robux)"),
    ], pos=[1, -16, 0.5, 0], anchor=[1, 0.5], padding=10,
        layout=row_layout(8, align="center"),
        _bind="Fire BuyPass(key) / BuyProduct(key) (prompts the Robux purchase)"))
    row = panel(name, "panelAlt", [0, 664, 0, 152], kids, aspect=round(664 / 152, 4), _bind=bind)
    if not visible:
        row["visible"] = False
    return row


def store_screen(preview=False):
    if preview:
        passes = []
        for k, nm, rbx in PASSES:
            r = store_row(f"Pass{k}", f"Pass_{k}", owned_tag=(k == "VIP"), visible=True)
            if k == "VIP":   # one owned row in the preview
                r["children"] = [c for c in r["children"] if c["name"] != "BuyButton"]
                for c in r["children"]:
                    c.pop("visible", None)
            fill_samples(r, {"NameLabel": nm, "PriceLabel": str(rbx)})
            passes.append(r)
        products = []
        for k, nm, rbx in PRODUCTS:
            r = store_row(f"Product{k}", f"Product_{k}", owned_tag=False, visible=True)
            fill_samples(r, {"NameLabel": nm, "PriceLabel": str(rbx)})
            products.append(r)
    else:
        passes = [store_row("PassTemplate", "Pass_Power2x", True,
                            bind="Template, Visible=false. Clone per GameConfig.Passes into "
                                 "PassList, set LayoutOrder and Visible=true")]
        products = [store_row("ProductTemplate", "Product_PowerBoost", False,
                              bind="Template, Visible=false. Clone per GameConfig.Products into "
                                   "ProductList, set LayoutOrder and Visible=true")]
    body = [
        static("PassCaption", "GAME PASSES", [0, 600, 0, 48], INK, align="left",
               pos=[0, 48, 0, 134], scale=0.85),
        frame("PassList", [0, 1344, 0, 488], pos=[0.5, 0, 0, 190], anchor=[0.5, 0],
              layout=grid_layout((664, 152), cols=2, gap=16), children=passes,
              _bind="Container (UIGridLayout, 2 columns, 3 rows for 6 passes)"),
        static("ProductCaption", "BOOSTS", [0, 600, 0, 48], INK, align="left",
               pos=[0, 48, 0, 696], scale=0.85),
        frame("ProductList", [0, 1344, 0, 152], pos=[0.5, 0, 0, 752], anchor=[0.5, 0],
              layout=grid_layout((664, 152), cols=2, gap=16), children=products,
              _bind="Container (UIGridLayout, 2 columns, 1 row for 2 products)"),
    ]
    win = window("STORE", 1440, 940, "gold", body)
    return screen("StoreScreen", [win], "page")


# ----------------------------------------------------------------- preview helpers

def short(n):
    """Python twin of FlingMath.short, for preview text only."""
    suf = ["", "K", "M", "B", "T", "Qa", "Qi"]
    v, i = abs(n), 0
    while v >= 1000 and i < len(suf) - 1:
        v /= 1000
        i += 1
    if i == 0:
        return str(int(v)) if v == int(v) or v >= 100 else f"{v:.3g}"
    return (f"{int(v)}" if v >= 100 else f"{v:.3g}") + suf[i]


def fill_samples(node, values=None):
    """Preview only: replace the sentinel with a real value (given, or samples[0])."""
    values = values or {}
    if node.get("text") == SENT:
        node["text"] = values.get(node.get("name"), (node.get("samples") or [SENT])[0])
    for c in node.get("children") or []:
        fill_samples(c, values)
    return node


def preview_of(spec):
    p = copy.deepcopy(spec)
    p["name"] = spec["name"] + "_preview"
    for c in p["children"]:
        fill_samples(c)
    return p


BUILDERS = {"HUD": hud, "HoldHint": hold_hint, "ZoneToast": zone_toast,
            "ShopScreen": shop_screen, "RebirthScreen": rebirth_screen,
            "StoreScreen": store_screen}


def main() -> int:
    SPECS.mkdir(parents=True, exist_ok=True)
    written = []
    for name, fn in BUILDERS.items():
        spec = fn()
        if name in ("ShopScreen", "StoreScreen"):
            prev = preview_of(fn(preview=True))
        else:
            prev = preview_of(spec)
        for s in (spec, prev):
            path = SPECS / f"{s['name']}.json"
            path.write_bytes((json.dumps(s, indent=1) + "\n").encode("utf-8"))
            written.append(path)
    print(f"{len(written)} specs -> {SPECS}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
