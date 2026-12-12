# NIS GameJam — physics on the pages of a textbook

A Godot 4 physics puzzle game: each level is one experiment from a textbook, with 5 parameters to tune; the hero throws from a stack of books, and a win lowers the ruler gate.

- `godot/` — the game (open `godot/project.godot` in **Godot 4.8**; the editor binary is not in the repo, put it in `tools/godot/`)
- `godot/levels/` — level JSON files (texts in English), see `godot/levels/README.md`
- `art/` — pixel art sources (pixelcore pages); baked PNGs live in `godot/art/`
- `PLAN.md`, `JAM.md`, `ART.md` — plan, jam rules, art notes
- `builds/` — dated snapshots

Checks (from the project root):
```
tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path godot --script res://tools/test_levels.gd
tools/godot/Godot_v4.8-stable_win64_console.exe --path godot --script res://tools/playtest.gd
```

Third-party: Pixelify Sans (OFL, `godot/fonts/`), pixelcore skill (MIT), awesome-gamedev-agent-skills (Apache-2.0, submodule in `vendor/`). See `.claude/skills/SOURCES.md`.
