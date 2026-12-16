<img src="assets/Trailward-logo-dorado.png" alt="Trailward logo, a dark compass with a gold arrow and a pink gem" width="104">

# Trailward

[Leer en español](README.es.md)

Plan quest routes, follow your next objective with an arrow or compass, and open your categorized backpack with **B**.

**World of Warcraft Forever 1.60.1 · Interface in every game language**

[Download the latest release](https://github.com/IHanfoxI/Trailward/releases/latest) · [CurseForge project](https://www.curseforge.com/wow/addons/trailward)

## Installation

1. On the [latest release page](https://github.com/IHanfoxI/Trailward/releases/latest), download `Trailward-<version>.zip` under **Assets**.
2. Extract the `MovimientoPorClic` folder into `World of Warcraft/_forever_/Interface/AddOns/`. The `MovimientoPorClic.toc` file should be directly inside that folder.
3. Close WoW completely, reopen it, and type `/trailward`.

## Quick start

| Task | Where to find it |
| --- | --- |
| Plan a quest route | Open the world map, click **Route**, select quests in your zone, and click **Start route**. You can also type `/trailward route`. |
| Move or resize the arrow and compass | Open `/trailward` and select **Navigation**. Use the **-** and **+** size buttons or click **Preview and move** to reposition them. |
| Open the categorized backpack | Type `/trailward bags`. To use **B**, enable **Open the categorized backpack with B** under **Backpack**. |
| View favorites | **Alt + left-click** an item to favorite it and select **Favorites only** in Trailward's backpack. |
| Change the language | At the bottom left of the `/trailward` window, choose a language and click **Apply and reload UI**. **Game language** follows your client. Languages whose letters your client cannot draw are not listed. |

## Features

### Navigation

- Trailward orders the quest stops in your zone and numbers them on the map. The arrow shows quest progress and advances when you finish the objective or turn in the quest, depending on the stop.
- Choose the classic arrow or one of ten designs, one for each race.
- Use a movable arrow, a horizontal compass, and a world marker when WoW provides a tracking point.
- Distances are shown in meters and kilometers by default, with yards and miles available in settings.

### Inventory

- Browse gear, consumables, quest items, materials, recipes, and more. Filter by item name or category and save favorites.
- Enable WoW's built-in bag sorting when you open the backpack or finish looting. An optional warning appears when your general bags have three or fewer free slots.

### Movement and combat

- Enable right-click movement and auto-loot from Trailward's settings.
- Optionally accept and turn in quests when talking to quest givers. Paid turn-ins and reward choices are handled manually. Hold **Shift** when starting a conversation to handle it yourself.
- Show your own health and resource as arcs beside your character, a bar above it, or a fixed bar at the bottom.
- Show the bars of teammates and enemies above them or in a movable list, set independently. Each can display the number, percentage, both, or no text.
- Move your own bars with the mouse in edit mode: open it from **Your character** or type `/trailward edit`.
- Turn each bar effect on or off: tip flare, glow, smooth movement, health loss trail, and low-health pulse.

## Internal tests

Run `lua tests/run.lua` from the repository root with Lua 5.1. The tests simulate the WoW API.

## License

You may download, install, and use Trailward free of charge in WoW. **Diego Calderón Carvajal** reserves all other rights. [Read the license](LICENSE).
