# Portal Market 2.5.0 — Lumoria
Editable changes for the first world of Portal Market, based on Git commit
`334ef2f2626f36a644783b6ed8ae7b637b9a6608` (2.4.0), Godot 4.7.2 Compatibility.

The full editable project archive contains the previous project with these
changes integrated. For a manual merge, copy the files from this directory
into the corresponding directories in the 2.4.0 editor project. Do not copy
them over an unrelated or older version. Open `project.godot` in Godot 4.7.2
and let the editor import the existing models and textures. The `scripts/lum_*`
modules are only mounted in world 1, plus its existing project-wide UI and
commerce. The compact precomputed `.bin` resources are read by FileAccess;
for a fresh Godot export, add them to the non-resource export include filter.

The published Web build reuses the 2.4.0 Godot WASM, texture variants, shared
original-world pack and all nine other world packs. World 1 has a standalone
new PCK. Its only original textures outside the shared pack are the two
GPU copies of the original Ground037 color texture and their import record.
The broad startup package uses the original texture chunks and new app/index
chunks; neither launch route needs to fetch the Lumoria pack before entry.

## Art sources
New trees, roots, trail vegetation, ravine, masonry, water, sky, authored
mesh data and procedural sound for 2.5.0 were made for Portal Market. No
assets from the reference games were copied. The editable archive retains
the original licenses and attribution for reused game resources, including
the pre-existing ambientCG Ground037 and Rock030 samples. Existing collectible
catalogue and city assets are preserved. The field shaders apply to Lumoria
only; store display, inventory IDs, prices and progression are unchanged.

## Recovery
`rollback-before-lumoria-2.5.0` is pinned to 2.4.0. Resume 2.5.0 saves from
the normal menu; the temporary survey mode does not write normal saves.
If rolling Game Code back, back up your saves first: older versions need not
display new optional observatory progress.
