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
