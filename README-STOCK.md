# The game on official stock Godot 4.8

This is a copy of `code/` that runs on the official Godot 4.8 stable build (not the WebGPU fork), using three GDExtensions.

## What was added

- `addons/html_ui/`: HTML and CSS UI (`HtmlView`). Editor, debug and release libraries for Linux and Windows, plus web.
- `addons/fork_features/`: the fork features the game uses (`ForkNode2D`, `ForkSprite2D`, `ForkFeatures`, `PlayerSettings`).
- `addons/braced_gdscript/`: braced GDScript (`.gdb`). Editor only: each `.gdb` has a generated `.gd` twin beside it,
  which is what the game runs. Edit the `.gdb`, never the `.gd`.
- A few script and scene edits so the game uses the classes above (node types changed to `Fork...`, fork methods called
  through `ForkFeatures`, two times given in milliseconds).
- `export_presets.cfg`: `Linux` and `Windows` presets, and Extensions Support turned on for `Web`.
- `project.godot`: the `html_ui` plugin enabled; autoloads point at the `.gd` twins.

There are no macOS libraries. Web exports draw each HTML effect once while loading, so it does not freeze the first
time it is used; the project setting `html_ui/web/warm_up_shaders` turns that off.

## Run it

1. Open `project.godot` in the official Godot 4.8 stable editor and press Play (F5).
2. After editing a `.gdb` file, save it in the editor, or rebuild all the twins from a terminal:
   `godot --headless --editor --path . -- --braced-gdscript-build`
3. Export with `Project > Export` and pick `Linux`, `Windows` or `Web`. The official 4.8 export templates are needed.
   Keep the extension libraries the export writes next to the game beside it when you share it.
   The presets export to `../build-stock/`, so the fork build in `../build/` is left alone.

## Known

- The first debug export prints one shader compiler error about `custom_samplers`. The fork does too.

## Testing

The test harness that plays the whole game is not in this folder. It is in
`/mnt/109313D2109313D2/godot-editors/godot-fork-features-gdextension/examples/godot-wild-jam-100/` (see its README).
