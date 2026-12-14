# Portal Market 2.3.0 · Premium Launch

The editable project remains Godot 4.7.2 Compatibility. Open
`PortalMarket/project.godot` from the full editable ZIP. This folder contains
the launch source diff and rebuild recipe; it is not a stand-alone game.

* Game: https://remakeai-site.github.io/PortalMarket-Resources/
* All-world survey: https://remakeai-site.github.io/PortalMarket-Resources/?mode=survey
* Prior stable release: `rollback-before-premium-launch` at
  `994df5f5b491a958169a3ac37b586cf83def1bd3`

The Web export retains the existing non-threaded Godot binary and gameplay data.
The base asset pack is filtered without re-encoding imported textures. A
WebGL capability test selects the existing S3TC or ETC2 texture variant, with
both variants retained as a fallback. The original Lumoria tree resources
are loaded with its expedition rather than in the shop. The other world packs
and the WASM files keep their original URLs and content. Browser asset caching
does not use or clear the Godot save database; survey slots remain isolated.

## Rebuilding the web delta

1. Check out the prior Pages tree into `baseline/web`. Place the previous
   editable archive in the project working tree and apply `overlay/scripts`.
2. Run `python prepare.py` and `python root/version.py` (with the project at `integrated/`) from parent build root to verify and reconstruct
   the exact previously deployed PCK as `baseline/index.pck`.
3. Build the baseline-preserving code overlay:
   `python root/pack_overlay.py baseline/index.pck overlay launch.pck`.
4. Run `python root/merge_shell.py shell.html` to inline the reviewed loader UI;
   then `python w06/make_launch.py launch.pck baseline/web delta --html shell.html --proof proof`.
   Use `--universal` if intentionally forcing dual-format images on all browsers.
5. Copy `delta/` over the baseline web files, retaining the original
   hashed WASM/world chunks. Test both modes before updating GitHub Pages.

The local lab uses headless Chromium and SwiftShader. That is not a benchmark
of a real iPad or of the player's graphics card.
