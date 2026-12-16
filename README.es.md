<img src="assets/Trailward-logo-dorado.png" alt="Brújula oscura con una flecha dorada y una gema rosa, logo de Trailward" width="104">

# Trailward

[Read in English](README.md)

Planifica rutas de misiones, sigue el próximo objetivo con una flecha o brújula y abre tu mochila por categorías con **B**.

**World of Warcraft Forever 1.60.1 · Interfaz en todos los idiomas del juego**

[Descargar la última versión](https://github.com/IHanfoxI/Trailward/releases/latest) · [Ficha en CurseForge](https://www.curseforge.com/wow/addons/trailward)

## Instalación

1. En [Releases](https://github.com/IHanfoxI/Trailward/releases/latest), descarga el archivo `Trailward-<versión>.zip` que aparece en **Assets**.
2. Extrae la carpeta `MovimientoPorClic` en `World of Warcraft/_forever_/Interface/AddOns/`. El archivo `MovimientoPorClic.toc` debe quedar directamente dentro de esa carpeta.
3. Cierra WoW por completo, vuelve a abrirlo y escribe `/trailward`.

## Primeros pasos

| Quiero… | Dónde hacerlo |
| --- | --- |
| Crear una ruta de misiones | Abre el mapa, pulsa **Ruta**, elige las misiones de tu zona y pulsa **Iniciar ruta**. También puedes usar `/trailward ruta`. |
| Mover o redimensionar la flecha y la brújula | En `/trailward`, abre **Navegación**. Usa los botones **-** y **+** de tamaño o pulsa **Previsualizar y mover** para cambiar sus posiciones. |
| Abrir la mochila por categorías | Escribe `/trailward mochila`. Para usar **B**, activa **Abrir la mochila por categorías con B** en la sección **Mochila**. |
| Ver tus objetos favoritos | Marca un objeto con **Alt + clic izquierdo** y activa **Solo favoritos** en la mochila de Trailward. |
| Cambiar el idioma | Abajo a la izquierda en la ventana de `/trailward`, elige un idioma y pulsa **Aplicar y recargar interfaz**. **Idioma del juego** sigue el de tu cliente. No aparecen los idiomas cuyas letras tu cliente no puede mostrar. |

## Funciones

### Navegación

- Ordena y numera las paradas de misión de tu zona en el mapa. La flecha muestra el progreso y avanza al completar el objetivo o entregar la misión, según el tipo de parada.
- Elige la flecha clásica o uno de los diez diseños, uno por raza.
- Usa una flecha ajustable, una brújula horizontal y una marca en el mundo cuando WoW proporciona un punto de seguimiento.
- Consulta distancias en metros y kilómetros, con opción de usar yardas y millas.

### Mochila

- Agrupa equipamiento, consumibles, objetos de misión, materiales, recetas y otros objetos. Filtra por nombre o categoría y guarda favoritos.
- Activa el orden nativo de WoW al abrir la mochila o terminar de recoger botín. También puedes recibir un aviso cuando queden tres espacios libres o menos en las bolsas generales.

### Movimiento y combate

- Activa el movimiento con clic derecho y el botín automático desde las opciones de Trailward.
- Acepta y entrega misiones automáticamente al hablar con un personaje. Las entregas con costo y las elecciones de recompensa se resuelven manualmente. Mantén **Mayús** al iniciar el diálogo para gestionarlo tú.
- Muestra tu vida y recurso como arcos a los lados del personaje, una barra sobre él o una barra fija abajo.
- Muestra las barras de compañeros y enemigos sobre ellos o en una lista que puedes mover, por separado. Cada una puede mostrar número, porcentaje, ambos o ningún texto.
- Mueve tus barras con el ratón en el modo edición: ábrelo en **Personaje propio** o escribe `/trailward editar`.
- Activa o desactiva cada efecto: destello en la punta, brillo, movimiento suave, estela al perder vida y pulso con poca vida.

## Pruebas internas

Desde la raíz del repositorio, ejecuta `lua tests/run.lua` con Lua 5.1. Las pruebas simulan la API de WoW.

## Licencia

Puedes descargar, instalar y usar Trailward gratis en WoW. **Diego Calderón Carvajal** se reserva los demás derechos. [Consulta la licencia](LICENSE).
