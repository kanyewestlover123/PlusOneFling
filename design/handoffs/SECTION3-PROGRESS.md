# Section 3 (world and visuals) - IN PROGRESS, not closed (2026-12-14)

Read this with HANDOFF.md (section 2) before resuming section 3.

- Ledger stages started: map, 3d-meshes, ui (not ended).
- UI: DONE by worker. src/gui/*.model.json (6 ScreenGuis), StarterGui -> src/gui in default.project.json,
  contract design/ui_contract.json (49 bindings, placeholders "<unbound>"), mockups design/ui_mockups/,
  rebuild: design/ui/build_ui.py. verify_ui 12 specs 0 fail. 25 icons in assets/upload/icon_*.png (drawn,
  skill script roblox-ui/scripts/draw_icons.py). TODO: rewire HUDController to the tree (dead-label gate red
  until then), implement UIScale (CanvasFrame 1920x1080, Scale = min(w/1920, h/1080)), lists do not scroll.
- Map: worker hit its turn limit WITHOUT a report. Check design/map_spec.json, design/gen_map_spec.py,
  design/map_prove.txt, assets/map/World.rbxmx, ~/.claude/skills/roblox-map/profiles/plusonefling.json for
  what exists, then finish: prover PASS, plan PNGs, emit World.rbxmx with mesh ids.
- Meshes: worker STOPPED (usage limit) mid-run. Check assets/upload/*.glb, FlingPalette.png,
  assets/meshes/manifest.json, design/mesh_build.json, roblox-3d-model/scripts/procedural_props.py.
  15 assets planned (10 in meshes.json + FloatingIsland_<Biome> x5).
- UPLOAD BLOCKER: open_cloud_invoke refuses assets/upload as "not approved". The user must add
  C:\Users\lenovo\Projects\Roblox-Games\PlusOneFling\assets\upload under Studio Assistant Settings ->
  MCP Permissions (not the MCP Servers page) with asset read/write. Fallback: Studio Import 3D.
  Creator userId for uploads: StudioService:GetUserId().
- Plan for wiring: Workspace.World <- assets/map/World.rbxmx (static decks + dressing);
  runtime Blockout keeps building pads/altar/stall/rings/gates from mesh templates (ServerStorage.Props);
  SwingController landing raycast must include World.Solid.
- Repo: https://github.com/kanyewestlover123/PlusOneFling (public). Reference images in design/refs are gitignored.
