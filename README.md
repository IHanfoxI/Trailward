<img src="assets/Trailward-logo-dorado.png" alt="Trailward logo, a dark compass with a gold arrow" width="104">

# Trailward

[Leer en español](README.es.md)

Plan quest routes, follow your next objective with an arrow or compass, and open your categorized backpack with **B**.

**World of Warcraft Forever 1.60.1 · English and Spanish interface**

[Download the latest release](https://github.com/IHanfoxI/Trailward/releases/latest) · [CurseForge project](https://www.curseforge.com/wow/addons/trailward)

## Installation

1. On the [latest release page](https://github.com/IHanfoxI/Trailward/releases/latest), download `Trailward-<version>.zip` under **Assets**.
2. Extract the `MovimientoPorClic` folder into `World of Warcraft/_forever_/Interface/AddOns/`. The `MovimientoPorClic.toc` file should be directly inside that folder.
3. Close WoW completely, reopen it, and type `/trailward`.

## Quick start

| Task | Where to find it |
| --- | --- |
| Plan a quest route | Open the world map, click **Route**, select quests in your zone, and click **Start route**. You can also type `/trailward route`. |
| Move or resize the arrow and compass | Open `/trailward` and select **Navigation**. Use the size sliders or click **Preview and move** to reposition them. |
| Open the categorized backpack | Type `/trailward bags`. To use **B**, enable **Open the categorized backpack with B** under **Backpack**. |
| View favorites | **Alt + left-click** an item to favorite it and select **Favorites only** in Trailward's backpack. |
| Change the language | On the main `/trailward` screen, choose **Game language**, **Español**, or **English**, then click **Apply and reload UI**. Automatic selection uses Spanish for esES and esMX clients and English for other locales. |

## Features

### Navigation

- Trailward orders the quest stops in your zone and numbers them on the map. The arrow shows quest progress and advances when you finish the objective or turn in the quest, depending on the stop.
- Use a movable arrow, a horizontal compass, and a world marker when WoW provides a tracking point.
- Distances are shown in meters and kilometers by default, with yards and miles available in settings.

### Inventory

- Browse gear, consumables, quest items, materials, recipes, and more. Filter by item name or category and save favorites.
- Enable WoW's built-in bag sorting when you open the backpack or finish looting. An optional warning appears when your general bags have three or fewer free slots.

### Movement and combat

- Enable right-click movement and auto-loot from Trailward's settings.
- Optionally accept and turn in quests when talking to quest givers. Paid turn-ins and reward choices are handled manually. Hold **Shift** when starting a conversation to handle it yourself.
- Under **Health bars**, set when enemy bars appear and choose whether to show the current health number, percentage, or both. Enable health and resource bars for party or raid members and your own character independently.

## Internal tests

Run `lua tests/run.lua` from the repository root with Lua 5.1. The tests simulate the WoW API.

## License

You may download, install, and use Trailward free of charge in WoW. **Diego Calderón Carvajal** reserves all other rights. [Read the license](LICENSE).
