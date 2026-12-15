# Portal Market · журнал реконструкции миров

## Мир №4: Морозный Архив (ID 5)

- Целевая версия сборки: 2.9.0. База: 2.8.0, `aaa8fdc1b819166e0a011b621b7a2fa1c7d880f9`.
- Точка отката: `rollback-before-frozen-archive-2.9.0`.
- Рабочая ветка: `reconstruction/frozen-archive`. Контрольные исходники: `b8d19f8`, `673309d`.
- Этап: реализовано и независимо проверено. Веб-пакет и редактируемые исходники подготовлены, публикация сверяется по итоговым хешам.
- 12 ролей завершены: 1, 2, 4, 5, 6, 7 в первой волне; 3, 8, 9, 10, 11 во второй; 12 после интеграции. Шесть начальных незавершённых запусков были восстановлены повторным назначением.
- Обычный режим: 71 итоговая проверка точного пакета; осмотр с сенсорными действиями: 93; старые и новые сохранения: 14, все прошли. Индивидуальные результаты в отчёте Морозного Архива.
- Исправлено застревание старых внутриигровых позиций при миграции из 2.8.0. Прогресс, товары и деньги сохранены. Режим осмотра не пишет обычные сохранения.
- Другие девять миров не менялись. Их контрольные хеши и неизменность сетевых пакетов подтверждены.
- Осталось: реальные устройства и физический FPS; сверка GitHub Pages после изменения ветки.

## Очередь

1. №4 Морозный Архив, ID 5: сборка 2.9.0 готова.
2. №5 Медная Пустошь, ID 6: начнётся после проверки опубликованной 2.9.0.
3. №6 Затонувший Порт, ID 7: не начато.
4. №7 Грозовой Предел, ID 8: не начато.
5. №8 Янтарный Сад, ID 9: не начато.
6. №9 Тихая Орбита, ID 10: не начато.
7. №10 Астральный Рубеж, ID 11: не начато.

## World 5 of this itinerary numbering: Медная Пустошь (game ID 6)
- Live stable: 2.9.0 Морозный Архив, verified both Pages entry points and all changed assets at `12ab939dc7e3be1ac28a76e91c62b541307dffcd`. Completed 1 of 7 worlds; 2.8.0 rollback remains available.
- This world's correct target: **2.10.0**. Base/rollback: `rollback-before-copper-wasteland-2.10.0` at stable SHA above. Development: `reconstruction/copper-wasteland`.
- Binding original spec extracted verbatim, internal ID 6 verified; dedicated editor snapshot taken.
- Source audit: old flat slab, shape perimeter narrowing at the east cut, existing pressure washing, three timed nodes, vault and all historical deposit IDs located and recorded for preservation. Native before capture report running, archived independently of implementation.
- Wave 1 started: roles #1 terrain, #2 geology, #4 industry shell, #5 interiors, #6 rail, #7 Greater Forge. All six Astra 6.3 with persistent effort. No role yet marked complete. Integration, roles #3/#8/#9/#10/#11, independent #12, QA and release are uncompleted.
- Design: terracotta Great Canyon, cold graphite works, and warm process-only lights; coherent route from ore handling through the main Forge to cast products. Stable branch remains unchanged during implementation. Preserve existing legacy pressure washing, items and phase progress.
- Baseline audit verified in the real Godot renderer: entry, west, east, north, home and rail captures. Existing entry/drawing cost was 369 draw calls with ~333k rendered primitives on software rendering; not a physical FPS benchmark. East default view is obstructed by the old closed sidings. West visually uses an outdoor manifold, backdrop stratification shows repeated thin bands, foreground is planar.
- Baseline regression: 44/44 headless checks passed in survey, including 6-bar false positive on leaking line, legitimate pressure setup and claim, no duplicate, three-node gate and vault, stock, selection by an actual customer and checkout, saved progress isolation.
- Root integration exists: world-only lazy coordinator, original gate progress preserved while lower ravine cannot bypass it, legacy-safe one-time spawn relocation, new gate nodes/return bulkhead and sightline signposts; runtime 7/7 legacy and 15/15 test-terrain fixture checks. These are plumbing/checkpoints, not final asset acceptance.
- In fixture packs, 13/13 per Web texture profile: engine reads 2.10.0, production app pack does not yet carry either world’s lazy scripts, Copper and byte-identical Frost packs mount correctly. Exporter reads immutable 2.9.0 wrapper and app packs then appends World 6 only.
- First combined **preview**, not release: staged snapshots of terrain, geology, structures, interiors, viaduct and Forge. Root route + touch + existing pressure + return + actual sale and survey-save isolation: **63/63**. Local test fixture for new menu action dispatch: 7/7; no final metallurgy process exists yet.
- Role #1 delivered final terrain: 35,889/35,889 terrain checks, exact collision within 0.0000011 m, 47,858 visual triangles including far ridges in one draw. Integrated 4 verified files. Rechecked south silhouette and replaced artificial straight perimeter seam.
- Other first-wave specialists are refining their existing checked work; not yet accepted. Wave 2 and private final integration/checkpoint required before a public update.
- Wave 1 accepted and integrated: six completed Astra 6.3 persistent roles #1 (canyon terrain and underpass), #2 (erosion, strata, 19 rock formations), #4 (dispatch, repair, energy and working pressure line), #5 (four working interiors and four physical workstations), #6 (viaduct, vehicle, loading and unloading), #7 (Great Forge, observation deck, animated systems). Exact accepted SHA256 per runtime file stored in the Wave 1 inventory. World build stayed isolated.
- Ordinary and touch/survey runtime integration: 55/55 + 63/63 checks. Verified authentic traverse of central landing, workers' viaduct and casting alley with simulated user controller, original gating and pressure claim, old resource cooldown, warehouse and actual sale, return, and save isolation. Targeted native GL first-look screenshots reviewed. No claim that new production or final performance passed.
- Wave 2 started: roles #3 (microdetails), #8 (materials), #9 (atmosphere/weather), #10 (production, product/economy), #11 (motion/audio/performance). All five Astra 6.3 persistent, exact individual assignments preserved in separate workspaces. Independent #12 waits until these five are integrated.
- Waiting for final Copper alchemy-independent manufacturing mechanics, ambience, shader QA, economic checks, final before/after captures, release pack, and public verification. No changes to web-play yet.

### 2.10.0 candidate accepted
- All 12 individually assigned Astra 6.3 persistent roles have handed off. No parallel world development. Copper ready for release, pending public Pages confirmation; current last verified public baseline remains 2.9.0 until the new version is verified.
- Independent GO: 105/105 ordinary, 212/212 touch survey; 65 walked points and 263.44 m without teleportation; three controlled scene unloads clean. Genuine 2.9.0 saves migrated. Relevant Frost/shop/Harbor progression preserved.
- Exact editor source and World 6 package checked. Three Web delivery profiles mount successfully, 13/13 per profile. Staged Chromium entered the World 6 package and returned a controlled 3D frame with no errors, failed requests, or main-save writes. Its world data is identical to the final package. After this browser run only two Copper label fields changed; those six focused checks passed.
- Exact World 6 SHA256 be911d80d1045ae92683d5b44778a959c02484cdcf6b88b3a61cfeb2e5d4c03f. All other world payloads unchanged. The following queued task is Sunken Port (order #6, internal ID 7), only after Copper goes live.

## Затонувший Порт · 2.11.0 (world #6 of 10, internal ID 7)
- Медная Пустошь 2.10.0 опубликована и проверена в обоих режимах: web-play 688fbdfd2fa217a02763eda64fab7e3589163f5d, 19 changed files verified through GitHub Pages. Готово 2 из 7 последовательных реконструкций.
- Correct Sunken version: 2.11.0, because 2.10.0 is occupied. Source is an isolated complete editable snapshot of that exact released build (Godot 4.7.2 Compatibility). Verified persistent rollback branch rollback-before-sunken-port-2.11.0 and dev reconstruction/sunken-port, based on this commit.
- Full binding DOCX and unabridged text checked for this world; previous map, current keys and trade IDs examined. Native Q2 baseline: 7 angles, 824 draw calls at entry on this capture, not a device FPS measure. Current baseline has shallow-looking water, angular repeated coastline, faceted corallike crystals and an obvious low horizon behind home. Baseline capture process also logged two GL texture exit warnings (baseline only; test controlled release later).
- Existing 18-second period, 11-second legal low-tide readings, two gauge positions and map, three old gate nodes, vault, deposits and original x7_0..x7_3 rewards preserved in the integration contract. Fixed dry path for core progression and return at every tide. Plan uses graded bounded wading and optional salvage, not a mandatory swimming simulation.
- Six real Astra 6.3 persistent agents active in Wave 1: #1 coastline and terrain, #2 ocean/water, #3 architecture/drowned city, #4 docks and microdetails, #5 ships and wrecks, #7 Great Lighthouse. Actual working files and isolated checkpoints underway. Contracts fixed with fish/salvage/lighthouse anchors.
- Not yet checked/published. Wave 2 marine ecosystem, shaders, atmosphere, fishing/trade and optimization, independent QA, complete web package and public verification all remain.
- W1 early full composition preview (all six, not yet the accepted hash set): full native view and real gameplay placement. Headless 17/17 root fixture and 34/34 touch tide flow on both original and preview, including high-tide refusal, two legitimate measurements, original one-time pearl, store return and survey isolation. 8 targeted Frost/Copper and store regression checks passed. Individual specialists continue final scoped refinements.
- W1 early visual: real carved stone channel banks, harbor arches, articulated foaming animated ocean, dock rigging, grounded vessel and climbable lighthouse. Using the fixture camera on old terrain outside the new pier would frame planks from below; use the now-standable alternate and an additional matched wide lighthouse camera in the final album.
- Export plumbing prepared; three exact test-fixture app profiles each 13/13 including Godot reading 2.11.0, Port lazy absent before mounting, unchanged Copper package still mounts, new tide-notice text mapped to W7. These are fixture checks, not release acceptance.
- Library checkpoint A captures the source-derived spec, actual baseline and early editable work. Safe disk maintenance relocated only old published-world duplicate QA project fixtures to temporary storage; current W7 source and original published archives were untouched. No 2.11.0 publication.

### Wave 1 integrated; Wave 2 active
- All six role-specific handoffs complete at Astra 6.3 / persistent. 24 exact Harbor module files verified and locked in the immutable W1 editor snapshot. Final terrain and callbacks align with port/vault/gate and original resource positions.
- #1: Relief, shallow coast, grotto, cliff passes, reef shelves and offshore silhouettes; capsule routes and matching terrain/collision samples. #2: live ocean, crest/foam/rock/dock contacts and real ship wakes in Compatibility; no far clip from the tower. #3: lived-in merchant/court spaces and drowned arcades, 40/40 final gameplay checks and genuine images. #4: docks, accessible staff and functional salvage/fishing marker rig, 207/207. #5: grounded «Иволга», accessible hold, boats, broken wrecks and hoist, 684/684. #7: 15.27 m lighthouse, 70 real steps, room, optic and view, 1,246 checks.
- Root: original low-tide map works through actual ray and touch flow 34/34 in 2.10 and 34/34 after early W1 integration; 9/9 actual new gauge/tide propagation checks; genuine prior Frost/Copper and store 8/8. Preserves dry home pad, gated route, scoped save migration and modern lighthouse height.
- Wave 2 active: exact roles #6 habitat, #8 materials, #9 tide/weather/atmosphere, #10 actual fishing and coastal trade, #11 sound/motion/performance; all Astra 6.3 persistent. #12 remains unscheduled until all are integrated. No public release as of this checkpoint.

### Wave 2 checkpoint: catalogue
- #10's checked additive delta supplies 12 fish and four coastal trade goods, each with a distinct 3D model and shelf-compatible LOD. The root merged it into the integration copy without altering any of the 95 existing catalogue entries or introducing Port preloads into the store.
- All 16 passed actual customer entry/navigation/selection/checkout and save readback in ordinary and isolated survey paths (2,450 nominal receipts per run). Independent integration-copy catalogue proof also covers model bounds and identity, prior Port prices, bag, stock, displayed shelf, cash, sale ledger and survey save isolation. This is store-side proof only; the in-world fishing and salvage UI is still in development.
- Root validated all 12 fishing routes at three gear levels and four weather sets against the in-progress fishing state machine: 1,032/1,032; no claims yet about inputs or gameplay in the full app. Provisional W2 sandbox with #6/#8/#9/#11 mounts in complete Godot project; 17/17 placement and 9/9 actual legacy tide checks passed.
- A close-up review caught an anchor crossbar clipping through «Иволга»'s planks. Role #5 relocated only the anchor visual; 67/67 headless checks and 926 capsule steps at two tides. The exact mesh patch is in the main integration copy; the immutable Wave 1 source still holds the old hash.
- Host workaround: exact byte-for-byte deduplication of archived, already released QA fixtures recovered 2.59 GiB RAM. No active sources or prior downloadable releases were changed.
- #8's 8 material files (330,356 B) and #9's five weather files (379,362 B) are verified by handoff hashes and integrated. #8 preserved all 17 shared control declarations and compiled all five Compatibility shaders. #9 verified 39,476 assertions including multiple weather cycles, housing/exposure, baseline tide compatibility and world teardown.
- Provisional integrated scene, before the final fish actor: three actual Port/store cycles yielded zero surviving tracked nodes, stable store resource count 254 across all three returns and zero orphan nodes; texture bytes are not reported by the headless driver.

### Full Wave 2 integrated; independent review starts
- Checked and integrated #6 (four marine ecology files, 247/247 finalized; 2,304 capsule steps, 9,234 body ray probes, reef/grotto in actual Compatibility), #10 (five fishing and salvage files including focused touch/reflow fix; final full loop 62/62 ordinary touch and 56/56 survey mouse; 16 checked products), and #11 (six spatial sound/motion/performance files, deterministic original bank, native all quality tiers).
- Shade and architecture updates are in the same editor source as gameplay. An immutable candidate with a SHA-256 manifest for every changed asset is ready for #12; public Pages still 2.10.0. No GO yet.
- Separate provisional draft mounted full World 7 package in all three startup profile checks (27/27 each) and on a real WebGL Chromium controlled frame, with zero browser errors, failed requests or ordinary-save writes. This draft predates final #6/#10/#11 corrective files. Host contention invalidates comparative launch timing; final exact candidate must be verified separately.

### 2.11.0 exact candidate GO
- Role #12 issued independent artistic and native technical GO; 235 ordinary, 198 survey touch, 1,992 route checks with 7,689 physical steps and 365.84 m, 34 focused checks and 27 native angles. Minor observations are documented in the report. Source and world package fingerprints fixed, no compiler or scope errors.
- Root exact S3TC/ETC2/both packages each 27/27. Real Chromium entered Port in isolated survey and store in normal play; no critical console errors or failed fetches, no ordinary save writes in survey. Final 15 native player-camera captures and 5 validated before/after pages done.
- World 7 PCK SHA256 92a7d31cb6c979669ac2e1edd039b769ce87bdf5eacaa1791511cb73e597bd8a. Startup lazy boundary preserved. Ready for guarded production publication; previous verified stable commit remains 688fbdfd2fa217a02763eda64fab7e3589163f5d until live check.

## Грозовой Предел · 2.12.0 (world #7 of 10, internal ID 8)
- Затонувший Порт 2.11.0 действительно опубликован: web-play e886c7f24e3fe61c6cfbb5e7045131f186e86a30. На GitHub Pages обе страницы и все 24 связанных релизных файла проверены, всего 11 141 940 байт без index.html. Это третий из семи последовательных миров.
- Exact editable 2.11.0 source copied from the tested integration snapshot, kept read-only convention; a separate development directory and two GitHub branches `rollback-before-storm-frontier-2.12.0` and `reconstruction/storm-frontier` start from the precise release commit. No other world being developed. Next: read complete W07 task, inspect and capture prior storm world ID 8 before changes.
- Full 1,096-line Storm specification read. Actual old world mounted and photographed in Q2; entry camera 565 draws / 190,262 primitives (not FPS). Found repetitive blue-grey west basalt, partially obscured modest station silhouette, existing but visually disconnected east power spans, and flat ridge/horizon. Preserved distinct old node-vault and «Стекло из молнии» puzzles and their exact anchors. Shared-file ownership and geometry/marker contract established in INTERFACES.md. W1 starts with original roles #1, #2, #4, #5, #6 and #7; no deferred role claims.
- Wave 1 actually running at Astra 6.3 / persistent: #1 storm01 terrain, #2 storm02 geological formations/suspended rocks, #4 storm04 energy architecture, #5 storm05 heights/bridges, #6 storm06 collectors and cables, #7 storm07 station and interiors. W2 and independent QA not started. Root owns shared shell, return portal, version/save guard, loading.
- Root implemented fictional insulated home frame, scoped ID8 wrapper/version 2.12.0, dry spawn compatibility, retained old world fallback, and new phase-linked furniture for the old three switches. Root exact old 2.11 native ray→glass→shop→warehouse→save 31/31; adjusted 2.12 glue fallback + touch + real new home frame 32/32. Before terrain assets arrive, new terrain switch intentionally stays off. New frame rendered in actual Compatibility Main as a diagnostic view only, no claim of finished world.
- Verified previous World8 lazy PCK and three previous startup PCK headers against the 2.11 public release. The scoped 2.12 exporter is drafted; no new world package or public deployment yet.
