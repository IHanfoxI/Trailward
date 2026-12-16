local _, addon = ...

local spanish = {
    ["  •  Here"] = "  •  Aquí",
    ["%d of %d slots free"] = "%d de %d espacios libres",
    ["2/5 items collected"] = "2/5 objetos recogidos",
    ["Above nearby enemy names."] = "Sobre el nombre de los enemigos cercanos.",
    ["Above the name, only while fighting that enemy."] = "Sobre el nombre, solo en combate con ese enemigo.",
    ["Accept quests when talking to the quest giver"] = "Aceptar misiones al hablar con el personaje",
    ["Addon language"] = "Idioma del addon",
    ["Always visible"] = "Siempre visibles",
    ["Ammo"] = "Munición",
    ["Apply and reload UI"] = "Aplicar y recargar interfaz",
    ["Arrow and compass position"] = "Posición de la flecha y la brújula",
    ["Arrow size"] = "Tamaño de la flecha",
    ["Arrow, compass, world marker, and routes"] = "Flecha, brújula, marca en el mundo y rutas",
    ["Auto-loot items"] = "Recoger botín automáticamente",
    ["B shortcut, auto-sort, and bag space alert"] = "Vista con B, orden automático y aviso de espacio",
    ["Backpack"] = "Mochila",
    ["Categorized backpack"] = "Mochila por categorías",
    ["Compass size"] = "Tamaño de la brújula",
    ["Consumables"] = "Consumibles",
    ["Disabled"] = "Desactivadas",
    ["Disabled."] = "Desactivado.",
    ["Disabled. WoW's bars are used."] = "Desactivadas. Se usan las barras de WoW.",
    ["Done"] = "Listo",
    ["Drag the indicators and click Done."] = "Arrastra los indicadores y pulsa Listo.",
    ["Empty slots"] = "Espacios libres",
    ["Enabled."] = "Activado.",
    ["Enabled. Right-click the ground to move."] = "Activado. Haz clic derecho en el suelo para moverte.",
    ["End route"] = "Terminar ruta",
    ["Enemies · Health text"] = "Enemigos · Texto de vida",
    ["Enemies · Visibility above the name"] = "Enemigos · Visibilidad sobre el nombre",
    ["Enemies, teammates, and your character"] = "Enemigos, compañeros y personaje propio",
    ["Enemy nameplates will be updated when combat ends."] = "El ajuste de placas enemigas se volverá a aplicar al salir de combate.",
    ["Equipment"] = "Equipamiento",
    ["Favorites"] = "Favoritos",
    ["Favorites only"] = "Solo favoritos",
    ["Game language"] = "Idioma del juego",
    ["Health bars"] = "Barras de vida",
    ["Hold Shift when starting a conversation to handle it manually."] = "Mantén Mayús al iniciar un diálogo para hacerlo manualmente.",
    ["Home"] = "Inicio",
    ["In Trailward's backpack, Alt-left-click to change a favorite."] = "En la mochila de Trailward, usa Alt + clic izquierdo para cambiar un favorito.",
    ["Inventory"] = "Inventario",
    ["Junk"] = "Chatarra",
    ["Keys"] = "Llaves",
    ["Map pin"] = "Marca del mapa",
    ["Materials"] = "Materiales",
    ["Move with right-click"] = "Moverme con clic derecho",
    ["Movement and loot"] = "Movimiento y botín",
    ["Movement and quests"] = "Movimiento y misiones",
    ["NW"] = "NO",
    ["Navigation"] = "Navegación",
    ["Nearby quest"] = "Misión cercana",
    ["No matching items."] = "No hay objetos que coincidan.",
    ["No quests in the log"] = "Sin misiones en el registro",
    ["No quests with destinations in this zone"] = "Sin misiones con destino en esta zona",
    ["No text"] = "Sin texto",
    ["Number"] = "Número",
    ["Number and percentage"] = "Número y porcentaje",
    ["On-screen navigation"] = "Indicadores en pantalla",
    ["Only in combat with you"] = "Solo en combate contigo",
    ["Open route menu"] = "Abrir menú de rutas",
    ["Open the categorized backpack with B"] = "Abrir la mochila por categorías con B",
    ["Other"] = "Otros",
    ["Party or raid members"] = "Compañeros de grupo o banda",
    ["Percentage"] = "Porcentaje",
    ["Preview and move"] = "Previsualizar y mover",
    ["Quest dialogue"] = "Diálogos de misión",
    ["Quest items"] = "Objetos de misión",
    ["Quest route"] = "Ruta de misiones",
    ["Quest route finished."] = "Ruta de misiones finalizada.",
    ["Quest routes"] = "Rutas de misiones",
    ["Quests"] = "Misiones",
    ["Quests in your zone"] = "Misiones de tu zona",
    ["Ready to turn in"] = "Lista para entregar",
    ["Recipes"] = "Recetas",
    ["Reset"] = "Restablecer",
    ["Reset positions"] = "Restablecer posiciones",
    ["Return to the zone to start the route."] = "Vuelve a la zona para iniciar la ruta.",
    ["Right-click movement, loot, and quest dialogue"] = "Clic derecho, botín y diálogo con personajes",
    ["Route"] = "Ruta",
    ["Route %d/%d • %s"] = "Ruta %d/%d • %s",
    ["SW"] = "SO",
    ["Select at least one quest with a destination in this zone."] = "Selecciona al menos una misión con destino en la zona.",
    ["Show my health bar at the bottom center"] = "Mostrar mi barra de vida en el centro inferior",
    ["Show the horizontal compass"] = "Mostrar la brújula horizontal",
    ["Show the mana, energy, or other resource bar"] = "Incluir barra de maná, energía u otro recurso",
    ["Show the quest arrow"] = "Mostrar la flecha de misiones",
    ["Show the world marker and announce arrival"] = "Mostrar la marca en el mundo y avisar al llegar",
    ["Show their health bars on the left"] = "Mostrar sus barras de vida a la izquierda",
    ["Skip this stop"] = "Saltar esta parada",
    ["Sort bags when opening the backpack or looting"] = "Ordenar las bolsas al abrir la mochila y al recoger botín",
    ["Sort now"] = "Ordenar ahora",
    ["Start route"] = "Iniciar ruta",
    ["The Burning Blade medallion  •  320 m"] = "El medallón del Filo Ardiente  •  320 m",
    ["The click-to-move setting is unavailable."] = "El ajuste de movimiento por clic no está disponible.",
    ["There are no favorite items in your backpack."] = "No tienes objetos favoritos en la mochila.",
    ["Track quest"] = "Seguir misión",
    ["Tracked quest"] = "Misión seguida",
    ["Trailward • General bag slots free: %d"] = "Trailward • Espacios libres en bolsas generales: %d",
    ["Trailward • You reached the quest location"] = "Trailward • Llegaste al punto de misión",
    ["Turn in quests with no reward choice"] = "Entregar misiones sin elección de recompensa",
    ["Use /trailward bars always, /trailward bars combat, or /trailward bars off."] = "Usa /trailward barras siempre, /trailward barras combate o /trailward barras off.",
    ["Use /trailward bars to configure enemy bars."] = "Usa /moverclic barras para configurar las barras enemigas.",
    ["Use /trailward on or /trailward off."] = "Usa /moverclic on o /moverclic off.",
    ["Use /trailward to open settings or /trailward status to check click-to-move."] = "Usa /trailward para abrir las opciones o /trailward estado para ver el movimiento.",
    ["Use yards and miles"] = "Usar yardas y millas",
    ["View categories"] = "Ver por categorías",
    ["View categories with Trailward"] = "Ver por categorías con Trailward",
    ["W"] = "O",
    ["Warn when three or fewer general bag slots are free"] = "Avisar cuando queden tres espacios libres o menos",
    ["WoW could not apply the change. Try again out of combat."] = "WoW no aplicó el cambio. Vuelve a intentarlo fuera de combate.",
    ["WoW could not change the auto-loot setting."] = "WoW no pudo cambiar el ajuste de botín automático.",
    ["You can also open Route from the world map."] = "También puedes abrir Ruta desde el mapa del mundo.",
    ["Your character"] = "Personaje propio",
}

local language

function addon.InitializeLanguage()
    local db = MovimientoPorClicDB
    local preference = type(db) == "table" and db.language
    if preference == "es" or preference == "en" then
        language = preference
    else
        local locale = GetLocale()
        language = (locale == "esES" or locale == "esMX") and "es" or "en"
    end
end

function addon.GetLanguagePreference()
    local preference = MovimientoPorClicDB.language
    if preference == "es" or preference == "en" then return preference end
    return "auto"
end

function addon.GetLanguage()
    return language
end

function addon.L(text)
    if language == "es" then return spanish[text] or text end
    return text
end
