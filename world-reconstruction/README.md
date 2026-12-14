# Portal Market 2.4.0 · Total World Reconstruction

The previous editable Godot project was retained. Open
`PortalMarket/project.godot` from the full editable ZIP with Godot 4.7.2,
Compatibility. The GitHub folder is the changed source and test harnesses, not
a standalone copy of the large imported asset archive.

## Runtime architecture

- World 4 remains the workshop, not a destination. The actual ten IDs are
  1, 2, 3, 5, 6, 7, 8, 9, 10 and 11. Neither the shop nor the title backdrop
  instantiates the world add-ons.
- Every add-on belongs to the current level and is freed with it. Common
  scripts are loaded lazily; each world owns its landscape and mechanic
  in an individual file. The published Web engine and prior texture libraries
  stay identical; the new world files are appended through small verified
  supplements on each previously lazy world, not fetched with the menu.
- Optional world activities use the same desktop ray, tap interaction,
  bag capacity, warehouse and trade. Rewards are existing sellable resources.
  One reward per solved contract, a two-day cooldown in game time, and
  no effect on access, customer logic, prices or compulsory progression.
- Old saves without the new namespaced dictionary initialize lazily.
  Survey still keeps disposable in-memory slots. The ordinary save path
  and version stay unchanged.

## Verification

The full project can be tested using Godot 4.7.2 compatibility with existing
world flags or `-- --portal-survey`. Suggested checks after updating a single
world: solve its contract, test a full bag, leave through the existing portal,
unload the sample and verify the actual SKU on the shelf. Keep the two save modes
separate. Trace and renderer tests are provided, but are not measurements of
Safari, iPad or a physical GPU.

GitHub rollback branch: `rollback-before-world-reconstruction`, pointing at
`693572624458a302aae12d5ca2cc16a3d507643a` (2.3.0).
