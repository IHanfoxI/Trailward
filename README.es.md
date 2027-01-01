<div align="center">

<img src="assets/Trailward-logo-dorado.png" alt="Medallón de brújula de bronce con una flecha roja y un rubí, logo de Trailward" width="120">

# 🧭 Trailward

**Planifica rutas de misiones, sigue el próximo objetivo con una flecha o brújula, pon a las barras de vida un marco al estilo del juego y abre tu mochila por categorías con B.**

[![WoW Forever](https://img.shields.io/badge/WoW_Forever-1.60.1-E8B923?style=for-the-badge&labelColor=1a1a1f)](https://github.com/IHanfoxI/Trailward/releases/latest)
[![Idiomas](https://img.shields.io/badge/Idiomas-9-E0457B?style=for-the-badge&labelColor=1a1a1f)](MovimientoPorClic/Idiomas)
[![Lua](https://img.shields.io/badge/Lua-5.1-3B82F6?style=for-the-badge&logo=lua&logoColor=white&labelColor=1a1a1f)](tests/run.lua)
[![Licencia](https://img.shields.io/badge/Licencia-Uso_gratuito-22C55E?style=for-the-badge&labelColor=1a1a1f)](LICENSE)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md)

### [⬇️ Descargar la última versión](https://github.com/IHanfoxI/Trailward/releases/latest) &nbsp;·&nbsp; [🔥 Ficha en CurseForge](https://www.curseforge.com/wow/addons/trailward)

<img src="assets/capturas/ajustes.png" alt="Ventana de ajustes de Trailward" width="560">

</div>

---

## 📸 Capturas

<div align="center">
<table>
<tr>
<td align="center"><img src="assets/capturas/barras-arcos.png" alt="Arcos de vida y recurso junto al personaje" width="420"><br><b>🟢🔵 Arcos de vida y recurso</b></td>
<td align="center"><img src="assets/capturas/flecha-mision.png" alt="Flecha de misión con distancia y progreso" width="230"><br><b>🏹 Flecha de misión</b></td>
</tr>
<tr>
<td align="center" colspan="2"><img src="assets/capturas/barra-enemigo.png" alt="Barra de vida de un enemigo con marco de bronce y medallón de nivel" width="293"><br><b>❤️ Barra de vida sobre cada enemigo</b></td>
</tr>
<tr>
<td align="center" colspan="2"><img src="assets/capturas/barra-xp.png" alt="Barra de experiencia con un tramo dorado fuerte y otro tenue" width="760"><br><b>✨ Experiencia de tus misiones en la barra de XP</b><br><b>Dorado fuerte:</b> lo que ganarás al entregar las misiones ya completadas.<br><b>Dorado tenue:</b> lo que darán las misiones que aún no terminas.</td>
</tr>
</table>
</div>

---

## 💾 Instalación

1. En [Releases](https://github.com/IHanfoxI/Trailward/releases/latest), descarga el archivo `Trailward-<versión>.zip` que aparece en **Assets**.
2. Extrae la carpeta `MovimientoPorClic` en `World of Warcraft/_forever_/Interface/AddOns/`. El archivo `MovimientoPorClic.toc` debe quedar directamente dentro de esa carpeta.
3. Cierra WoW por completo, vuelve a abrirlo y escribe `/trailward`.

> [!TIP]
> La carpeta conserva su nombre original, `MovimientoPorClic`, para que no se pierdan tus ajustes.

## 🚀 Primeros pasos

| 🎯 Quiero… | 📍 Dónde hacerlo |
| --- | --- |
| 🗺️ Crear una ruta de misiones | Abre el mapa, pulsa **Ruta**, elige las misiones de tu zona y pulsa **Iniciar ruta**. También puedes usar `/trailward ruta`. |
| 🏹 Mover o redimensionar la flecha y la brújula | En `/trailward`, abre **Navegación**. Usa los botones **-** y **+** de tamaño o pulsa **Previsualizar y mover** para cambiar sus posiciones. |
| 🎒 Abrir la mochila por categorías | Escribe `/trailward mochila`. Para usar **B**, activa **Abrir la mochila por categorías con B** en la sección **Mochila**. |
| ⭐ Ver tus objetos favoritos | Marca un objeto con **Alt + clic izquierdo** y activa **Solo favoritos** en la mochila de Trailward. |
| 🖼️ Cambiar el marco de las barras | En `/trailward`, abre **Efectos de las barras** y elige un **Estilo del marco**. |
| 🌍 Cambiar el idioma | Abajo a la izquierda en la ventana de `/trailward`, elige un idioma y pulsa **Aplicar y recargar interfaz**. **Idioma del juego** sigue el de tu cliente. No aparecen los idiomas cuyas letras tu cliente no puede mostrar. |

## ✨ Funciones

### 🧭 Navegación

- 🔢 Ordena y numera las paradas de misión de tu zona en el mapa. La flecha muestra el progreso y avanza al completar el objetivo o entregar la misión, según el tipo de parada.
- 🎨 Elige la flecha clásica o uno de los diez diseños, uno por raza.
- 🧲 Usa una flecha ajustable, una brújula horizontal y una marca en el mundo cuando WoW proporciona un punto de seguimiento.
- 📍 De cerca o dentro del área de una misión las flechas se apartan, y la barra de experiencia de WoW marca en dorado lo que darán tus misiones completadas y, más tenue, lo que darán las que te faltan. Se puede apagar en **Navegación**.
- 🎯 Con **Poner la flecha en el mundo automáticamente**, Trailward sigue la misión más cercana y la marca sin que tengas que elegirla. Si eliges otra, respeta tu elección mientras la tengas en el registro. Viene apagado. En la sección **Flecha en el mundo** cambias su tamaño y le das un diseño distinto al de la flecha de arriba.
- 🪦 Al morir, una flecha te lleva de vuelta a tu cuerpo, aunque tengas apagada la flecha de misiones. Viene activada; se apaga en Navegación.
- 📏 Consulta distancias en metros y kilómetros, con opción de usar yardas y millas.
- 🧳 La ruta se guarda por personaje: sigue ahí después de recargar, desconectarte o cambiar de idioma. El orden de las paradas evita dejar una lejana para el final.
- 🪄 Si la misión que sigues tiene un objeto usable, aparece un botón para usarlo. Muévelo con **Mayús + arrastrar**; durante el combate conserva el objeto que tenía.

### 🎒 Mochila

- 🗂️ Agrupa equipamiento, consumibles, objetos de misión, materiales, recetas y otros objetos. Filtra por nombre o categoría y guarda favoritos.
- 🧹 Activa el orden nativo de WoW al abrir la mochila o terminar de recoger botín. También puedes recibir un aviso cuando queden tres espacios libres o menos en las bolsas generales.
- 🔢 Muestra el nivel de objeto sobre las armas y armaduras.
- 💰 Al hablar con un vendedor puede vender los objetos grises y reparar. Ambas opciones vienen apagadas, los favoritos nunca se venden y **Mayús** las salta.

### ⚔️ Movimiento y misiones

- 🖱️ Activa el movimiento con clic derecho y el botín automático desde las opciones de Trailward.
- 📜 Acepta y entrega misiones automáticamente al hablar con un personaje. Las entregas con costo y las elecciones de recompensa se resuelven manualmente. Mantén **Mayús** al iniciar el diálogo para gestionarlo tú.

### ❤️ Barras de vida

- ❤️ Muestra tu vida y recurso como arcos a los lados del personaje, una barra sobre él o una barra fija abajo.
- 👥 Muestra las barras de compañeros y enemigos sobre ellos o en una lista que puedes mover, por separado. Cada una puede mostrar número, porcentaje, ambos o ningún texto.
- 🖼️ Elige el marco de las barras en **Efectos de las barras**: bronce clásico con medallón de nivel, acero, minimalista o sin marco. Los élites llevan un medallón dorado con puntas y los raros uno plateado. Los arcos toman un borde fino del mismo color, y la mochila y los ajustes comparten el estilo de bronce.
- 🎯 En la barra de tu objetivo, una franja dorada marca la vida que quita en un lanzamiento la habilidad de remate de tu clase (Eviscerar, Sentencia, Ejecutar, Explosión de fuego…). Se ilumina cuando ese lanzamiento lo mata, y unas marcas finas cuentan los lanzamientos que faltan. Los remates con puntos de combo siguen tus puntos actuales, Ejecutar suma tu ira extra y se limita al 20 %, y hasta que la clase aprende su remate se usa un ataque básico (Golpe heroico, Bola de Fuego, Descarga de las Sombras, Descarga de relámpagos, Castigo, Cólera). El daño parte de la descripción de la habilidad (la media de su rango; Sentencia lee tu sello activo: Rectitud, Orden o Furia). Tras cada combate se corrige con lo que tus lanzamientos hicieron de verdad, según el medidor de daño del juego. Un botón en Enemigos olvida lo aprendido, para cuando cambies de equipo.
- 🧪 Tus propios efectos sobre el objetivo (Corrupción, Desgarrar, Hacer trizas, Picadura de serpiente…) aparecen como hasta cuatro iconos con su tiempo restante y acumulaciones. En grupo, un enemigo que te ataca se rodea de rojo, y de naranja cuando estás por quitarle la amenaza al tanque. Ambos se pueden apagar en **Enemigos**. WoW puede ocultar tus efectos en combate; mientras lo haga, sus iconos no aparecen.
- ✋ Mueve tus barras con el ratón en el modo edición: ábrelo en **Personaje propio** o escribe `/trailward editar`.
- 💫 Activa o desactiva cada efecto: destello en la punta, brillo, movimiento suave, estela al perder vida y pulso con poca vida.
- ⏳ Las barras de lanzamiento de WoW, la tuya y las de los enemigos, llevan el marco elegido.
- 💊 En grupo, un compañero con un efecto que puedes disipar se rodea del color del efecto (magia, maldición, enfermedad o veneno). Mientras WoW oculte los efectos en combate, el aviso no aparece.

## 🧪 Pruebas internas

Desde la raíz del repositorio, ejecuta `lua tests/run.lua` con Lua 5.1. Las pruebas simulan la API de WoW.

## 📄 Licencia

Puedes descargar, instalar y usar Trailward gratis en WoW. **Diego Calderón Carvajal** se reserva los demás derechos. [Consulta la licencia](LICENSE).
