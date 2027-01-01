<div align="center">

<img src="assets/Trailward-logo-dorado.png" alt="Trailward logo, a bronze compass medallion with a red arrow and a ruby" width="120">

# 🧭 Trailward

**Plan quest routes, follow your next objective with an arrow or compass, give health bars a frame in the game's style, and open your categorized backpack with B.**

[![WoW Forever](https://img.shields.io/badge/WoW_Forever-1.60.1-E8B923?style=for-the-badge&labelColor=1a1a1f)](https://github.com/IHanfoxI/Trailward/releases/latest)
[![Languages](https://img.shields.io/badge/Languages-9-E0457B?style=for-the-badge&labelColor=1a1a1f)](MovimientoPorClic/Idiomas)
[![Lua](https://img.shields.io/badge/Lua-5.1-3B82F6?style=for-the-badge&logo=lua&logoColor=white&labelColor=1a1a1f)](tests/run.lua)
[![License](https://img.shields.io/badge/License-Free_to_use-22C55E?style=for-the-badge&labelColor=1a1a1f)](LICENSE)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md)

### [⬇️ Download the latest release](https://github.com/IHanfoxI/Trailward/releases/latest) &nbsp;·&nbsp; [🔥 CurseForge project](https://www.curseforge.com/wow/addons/trailward)

<img src="assets/capturas/ajustes.png" alt="Trailward settings window" width="560">

</div>

---

## 📸 Screenshots

<div align="center">
<table>
<tr>
<td align="center"><img src="assets/capturas/barras-arcos.png" alt="Health and resource arcs beside the character" width="420"><br><b>🟢🔵 Health and resource arcs</b></td>
<td align="center"><img src="assets/capturas/flecha-mision.png" alt="Quest arrow with distance and progress" width="230"><br><b>🏹 Quest arrow</b></td>
</tr>
<tr>
<td align="center" colspan="2"><img src="assets/capturas/barra-enemigo.png" alt="Enemy health bar with a bronze frame and level medallion" width="293"><br><b>❤️ Health bar above each enemy</b></td>
</tr>
<tr>
<td align="center" colspan="2"><img src="assets/capturas/barra-xp.png" alt="Experience bar with a solid gold stretch and a fainter one" width="760"><br><b>✨ Quest experience on the XP bar</b><br><b>Solid gold:</b> what you get by handing in the quests you have completed.<br><b>Faint gold:</b> what the quests you have not finished yet will give.</td>
</tr>
</table>
</div>

---

## 💾 Installation

1. On the [latest release page](https://github.com/IHanfoxI/Trailward/releases/latest), download `Trailward-<version>.zip` under **Assets**.
2. Extract the `MovimientoPorClic` folder into `World of Warcraft/_forever_/Interface/AddOns/`. The `MovimientoPorClic.toc` file should be directly inside that folder.
3. Close WoW completely, reopen it, and type `/trailward`.

> [!TIP]
> The folder keeps its original name, `MovimientoPorClic`, so existing settings are preserved.

## 🚀 Quick start

| 🎯 Task | 📍 Where to find it |
| --- | --- |
| 🗺️ Plan a quest route | Open the world map, click **Route**, select quests in your zone, and click **Start route**. You can also type `/trailward route`. |
| 🏹 Move or resize the arrow and compass | Open `/trailward` and select **Navigation**. Use the **-** and **+** size buttons or click **Preview and move** to reposition them. |
| 🎒 Open the categorized backpack | Type `/trailward bags`. To use **B**, enable **Open the categorized backpack with B** under **Backpack**. |
| ⭐ View favorites | **Alt + left-click** an item to favorite it and select **Favorites only** in Trailward's backpack. |
| 🖼️ Change the frame of the bars | Open `/trailward`, select **Bar effects**, and choose a **Frame style**. |
| 🌍 Change the language | At the bottom left of the `/trailward` window, choose a language and click **Apply and reload UI**. **Game language** follows your client. Languages whose letters your client cannot draw are not listed. |

## ✨ Features

### 🧭 Navigation

- 🔢 Trailward orders the quest stops in your zone and numbers them on the map. The arrow shows quest progress and advances when you finish the objective or turn in the quest, depending on the stop.
- 🎨 Choose the classic arrow or one of ten designs, one for each race.
- 🧲 Use a movable arrow, a horizontal compass, and a world marker when WoW provides a tracking point.
- 📍 Up close or inside a quest area the arrows step aside, and WoW's experience bar marks in gold what your completed quests will give, and more faintly what the unfinished ones will. You can turn it off under **Navigation**.
- 🎯 With **Set the world arrow automatically**, Trailward tracks the nearest quest and marks it without you choosing it. If you pick another one, your choice is kept while it is in your log. Off by default. Under **World arrow** you change its size and give it a design different from the top arrow.
- 🪦 When you die, an arrow leads you back to your body, even with the quest arrow off. On by default; turn it off under Navigation.
- 📏 Distances are shown in meters and kilometers by default, with yards and miles available in settings.
- 🧳 The route is saved per character: it is still there after a reload, a logout or a language change. The order of the stops avoids leaving a far one for last.
- 🪄 When the quest you follow has a usable item, a button appears to use it. Move it with **Shift-drag**; during combat it keeps the item it had.

### 🎒 Inventory

- 🗂️ Browse gear, consumables, quest items, materials, recipes, and more. Filter by item name or category and save favorites.
- 🧹 Enable WoW's built-in bag sorting when you open the backpack or finish looting. An optional warning appears when your general bags have three or fewer free slots.
- 🔢 Item level is shown on weapons and armor.
- 💰 At a merchant it can sell grey items and repair. Both are off by default, favorites are never sold, and **Shift** skips them.

### ⚔️ Movement and quests

- 🖱️ Enable right-click movement and auto-loot from Trailward's settings.
- 📜 Optionally accept and turn in quests when talking to quest givers. Paid turn-ins and reward choices are handled manually. Hold **Shift** when starting a conversation to handle it yourself.

### ❤️ Health bars

- ❤️ Show your own health and resource as arcs beside your character, a bar above it, or a fixed bar at the bottom.
- 👥 Show the bars of teammates and enemies above them or in a movable list, set independently. Each can display the number, percentage, both, or no text.
- 🖼️ Choose the frame of the bars under **Bar effects**: classic bronze with a level medallion, steel, minimal, or no frame. Elites get a gold medallion with points and rares a silver one. The arcs take a thin edge in the same color, and the backpack and settings windows share the bronze look.
- 🎯 On your target's bar, a gold band marks the health your class's finishing ability takes in one cast (Eviscerate, Judgement, Execute, Fire Blast…). It lights up when that cast kills, and thin marks count the casts still needed. Combo-point finishers follow your current points, Execute adds your extra rage and stops at 20%, and until a class learns its finisher a basic attack is used (Heroic Strike, Fireball, Shadow Bolt, Lightning Bolt, Smite, Wrath). The damage starts from the ability's tooltip (the middle of its range; Judgement reads your active seal: Righteousness, Command or Fury). After each fight it is corrected with what your casts really did, read from the game's damage meter. A button under Enemies forgets what was learned, for when you change gear.
- 🧪 Your own effects on the target (Corruption, Rend, Sunder Armor, Serpent Sting…) appear as up to four icons with their time left and stacks. In a group, an enemy that attacks you gets a red frame, and an orange one when you are about to pull it. Both can be turned off under **Enemies**. WoW can hide your effects in combat; while it does, their icons are not shown.
- ✋ Move your own bars with the mouse in edit mode: open it from **Your character** or type `/trailward edit`.
- 💫 Turn each bar effect on or off: tip flare, glow, smooth movement, health loss trail, and low-health pulse.
- ⏳ WoW's cast bars, yours and the enemies', take the chosen frame.
- 💊 In a group, a teammate with an effect you can dispel is outlined in its color (magic, curse, disease or poison). While WoW hides effects in combat, the outline does not show.

## 🧪 Internal tests

Run `lua tests/run.lua` from the repository root with Lua 5.1. The tests simulate the WoW API.

## 📄 License

You may download, install, and use Trailward free of charge in WoW. **Diego Calderón Carvajal** reserves all other rights. [Read the license](LICENSE).
