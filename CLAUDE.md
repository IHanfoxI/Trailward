# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Trailward is a World of Warcraft Forever addon (client 1.60.1, `## Interface: 16001`) in plain Lua 5.1, with no libraries and no build step. The addon folder is `MovimientoPorClic/`. "Trailward" is only the display name: the folder, `.toc`, texture paths and `MovimientoPorClicDB` keep the original name, and renaming them would break existing installs and lose users' settings.

## Commands

Run the tests from the repository root with Lua 5.1 (paths are relative, and 5.1 is the version WoW uses):

```
lua tests/run.lua
```

There is no way to select a single test. The file is one linear script of `assert`s in which later sections reuse state from earlier ones; it prints a line as each section passes and stops at the first failure. There is no linter.

To try changes in the game, `MovimientoPorClic/` must be in `World of Warcraft/_forever_/Interface/AddOns/`, then use `/reload` (restart the client if you add files).

Releases ship `Trailward-<version>.zip` containing the `MovimientoPorClic` folder; the version is in `MovimientoPorClic.toc`.

## Architecture

Every file starts with `local _, addon = ...`. The shared `addon` table is the only channel between modules: a module exposes functions on it and keeps the rest local. The load order in the `.toc` matters, for example `Rutas.lua` reads `addon.IsMapCoordinate` from `Misiones.lua` while loading. Calls in the other direction happen at runtime, so `Misiones.lua` checks that route functions exist before calling them.

**Startup.** Files create frames and register events as they load, before saved variables exist. `MovimientoPorClic.lua` handles `ADDON_LOADED`: it creates the DB, sets the language, then registers the settings entry. Other handlers can run earlier, so they guard against a nil `MovimientoPorClicDB`.

**Localization (`Idioma.lua`, `Idiomas/`).** The English string is the key: `L("Quest route")` falls back to English without warning. Each new text needs an entry in all nine files in `Idiomas/`; the tests fail if one is missing. `L` returns English until `InitializeLanguage` runs, so text on frames created at load time is set later, through `ApplyCompassLanguage` or `ApplyNavigationLanguage`. Pass font templates through `addon.Font(...)`, which swaps the font file when the chosen language needs letters the client lacks. Changing language requires a UI reload.

**Navigation.** `Misiones.lua` picks a destination (active route stop, then a map pin, the tracked quest, or the nearest quest) and draws the arrow and world marker; it passes bearings to `addon.DrawCompass` in `Brujula.lua`. `Rutas.lua` orders stops by nearest neighbour and drives WoW's super-tracking. A route remembers what was tracked before and restores it when it ends, and it stops if the player tracks something else. Call `addon.StopRoute(false, true)` before changing the tracked target from code. `Misiones.lua` also handles automatic quest accept and turn-in, which must never act on paid turn-ins or reward choices, or while Shift is held.

The active route is saved in `MovimientoPorClicCharDB` (per character) and resumed once the quest log confirms one of its stops.

**Quest item button (`ObjetoMision.lua`).** A secure button: it only changes out of combat and must never be parented or anchored to the arrow, which would lock the arrow in combat.

**Merchant (`Vendedor.lua`).** Sells grey items, never favorites, and repairs. Both are off by default and Shift skips them.

**Health bars (`BarrasEnemigas.lua`, `Medidores.lua`).** `BarrasEnemigas.lua` decides which units get bars and where: the player (arcs or a row), and teammates and enemies (over nameplates or in a movable list). Over nameplates, the native bar is hidden with alpha 0 so its layout anchors survive, and its original alpha is restored afterwards. `plateSettings` turns on the nameplate CVars a mode needs and records it, so the addon only turns off what it turned on.

`Medidores.lua` draws every bar through `CreateMeter`/`PaintMeter`/`SetMeter`, including the optional effects. Values can be protected, so whatever follows the fill is anchored to the fill texture, and the arc flare and low-health pulse use WoW curves (`C_CurveUtil`) instead of arithmetic. The arc geometry is repeated in `assets/generar_texturas.py`; change both together.

**Frames (`Marcos.lua`).** Draws the chosen frame (`barFrame`) around the flat bars; the arcs only take a thin edge in its colour. `AddRim` puts the classic frame on the backpack and settings windows. `UpdateFrame` restyles a bar the next time it is updated, so changing the setting only needs `RefreshBars`. Over nameplates, a framed bar stands on the bottom of WoW's health bar, so it never covers the cast bar below, and WoW's name and level are hidden like its health bar, because the frame shows both. Padding and slice margins are repeated in `frames()` in `assets/generar_texturas.py`; change both together.

`addon.FrameCastBar` frames WoW's own cast bars; the addon never reads casts. `addon.DispelColor` (`Efectos.lua`) relies on WoW's `HARMFUL|RAID` filter.

**Settings (`Opciones.lua`).** A standalone window built on first use by `addon.OpenOptions`; WoW's own settings only list a button that opens it. Every control adds a function to its page's `sync` list, and `Sync()` runs them all on open, page change and every edit. Don't rely on `OnShow` for this: WoW doesn't fire it for a frame that is already shown, which once made active options look disabled.

**Edit mode (`Edicion.lua`).** Moves the player's bars with the mouse. A drag is saved as an offset from the place that the distance and height settings give (`PlayerPieceHome`), so both ways of moving them work together. Hiding the toolbar always ends it, whether by Done, Escape or combat.

**Backpack (`Mochila.lua`).** A separate window built from Blizzard item button templates, covering carried bags and the keyring but never the bank. Layout refreshes are skipped while the cursor holds an item, so the slot under it doesn't move.

## WoW constraints

- The nameplate CVar, key bindings, route super-tracking, bag sorting and the language reload check `InCombatLockdown()` first. Work that can't be dropped is retried on `PLAYER_REGEN_ENABLED`.
- Unit values can be "secret". Pass them through `Public()` (or `PublicNumber()` in `Misiones.lua`) before comparing or calculating; status bar widgets accept them directly.
- Registering an event the client does not know raises an error and stops the rest of the file from loading.
- CVar writes use `pcall` and are then read back to confirm they applied.

## Conventions

- File names and commit messages are mostly in Spanish; code identifiers and comments are in English.
- Some saved values are Spanish and must stay that way: `barras` is `off`/`siempre`/`combate`, and the `*HealthText` keys are `off`/`numero`/`porcentaje`/`ambos`. Slash commands accept both Spanish and English forms (`/trailward`, `/moverclic`).
- Tests run against a hand-written mock of the WoW API at the top of `tests/run.lua`. Using a new frame method or global in the addon usually means adding it there.
- `python assets/generar_texturas.py` (Pillow and NumPy) regenerates every texture except `Brujula`. Run it from the repository root. The arrows are painted images: it only resizes the sources in `assets/flechas/`.
- `README.md` and `README.es.md` are translations of each other; update both.
