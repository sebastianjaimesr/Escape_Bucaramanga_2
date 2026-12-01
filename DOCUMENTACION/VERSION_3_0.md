# Versión 3.0 — Renovación visual

Fecha: 30 de noviembre de 2026. Motor: Godot 4.7.2 (Forward+ en PC, Compatibilidad / WebGL 2 en la web).

La 3.0 no cambia la historia, los capítulos, las misiones, los controles, el guardado ni la persecución. Cambia cómo se ve todo: cielo, luz, materiales, edificios, vegetación, personajes, animación, clima, cámara, portada y HUD. Todo sigue generándose en código: **no se descargó ni se usa ningún modelo, textura o sonido de terceros**.

![Portada antes y después](capturas/v3.0/comparativa_portada.jpg)

## 1. Auditoría (fase 1)

Revisión del proyecto 2.2 con capturas en Forward+ (perfil Alto) y en Compatibilidad (perfil Bajo).

| Área | Qué había | Qué parecía prototipo |
|---|---|---|
| Personajes | `HumanoidBody`: cajas, cápsulas y esferas; ojos de un punto | Torso cilíndrico, brazos-tubo, zapatos-caja, sin manos ni cuello creíble |
| Animación | Balanceo de piernas y brazos, agacharse, aterrizar, colgarse, rodar | Cadera y torso rígidos, pies que no acompañan el paso, una sola pose en el aire |
| Edificios | Cajas con ventanas planas, franjas, balcones y locales | Fachadas planas; **error**: todas las franjas entre pisos usaban el ancho del primer edificio (los lotes instanciados comparten malla) |
| Vegetación | Copas hechas de esferas lisas; pasto de color plano | "Bolas" verdes; palmas con hojas de caja |
| Cielo | `ProceduralSkyMaterial` | Degradado sin nubes, sin horizonte de montañas |
| Lluvia | Partículas de 0,55 m sin desvanecer | Rayas gigantes cuando una gota pasaba cerca de la cámara; el suelo no se mojaba |
| Noche | Faroles con luz puntual | Vitrinas como paneles blancos saturados; todas las ventanas con la misma luz |
| Cámara | `SpringArm3D` con seguimiento suave | Al despejarse una pared la cámara "saltaba" de vuelta |
| HUD | Estilo coherente (Cinzel + Outfit) | El título de zona se montaba sobre la fila de corazones y alerta |
| Portada | Fondo animado por shader | Correcta, pero sin mostrar el juego |
| Perfiles | Bajo / Medio / Alto ya existían | Medio sin oclusión ambiental; lluvia igual en todos los perfiles |

## 2. Dirección artística (fase 2)

- **Ciudad colombiana creíble, no fotorrealista**: formas simples pero con volumen, bordes y sombra. Se gana realismo con detalle que se lee (rejas, aires acondicionados, bajantes, persianas, tejas) más que con texturas de alta resolución.
- **Identidad de Bucaramanga**: rejas de seguridad en los primeros pisos, techos de teja de barro en las casas bajas, tanques y ropa colgada en las azoteas, guayacanes amarillos y ocobos rosados, palmas en Cabecera, y la meseta rodeada de cerros (más altos hacia el oriente) con lucecitas de los barrios de noche.
- **Luz**: AgX con poca saturación extra (1,06), sol con sombras suaves según el perfil, cielo con nubes que también da la luz ambiente y los reflejos.
- **Color**: paleta de fachadas existente (cal, ocre, terracota, colonial); el contraste lo ponen las pilastras, cornisas y dinteles claros.
- **Personajes**: proporciones reales, caras legibles a la distancia de juego y siluetas separadas del fondo con un borde iluminado suave.

## 3. Lo que cambió

### Iluminación, cielo y materiales (fase 3)
- `src/world/sky/city_sky.gdshader` + `city_sky.gd`: cielo propio con degradado (horizonte → azul pálido → cenit, sin el tono lavanda de mezclar azul y durazno), disco y halo del sol, nubes FBM, estrellas, bruma, **cerros en el horizonte** con luces de noche y destello de relámpago. No usa `TIME`, así la radiancia solo se recalcula cuando cambia la hora. La radiancia se calcula a 64/128/256 px según el perfil.
- `TimeOfDay`: cada hora trae nubes, estrellas y brillo de ventanas y locales. Funciona con cualquier nodo que tenga `environment`, `sun` y `points` (el juego y la portada).
- Faroles: luz con energía en niebla volumétrica, **cono de luz** aditivo en Medio/Alto (`StreetLightCone`), sombras de los faroles cercanos en Alto (se apagan con la distancia).
- `MaterialLibrary`: texturas nuevas de **teja de barro**, **pasto**, **concreto**, **madera**, **estantes de local** y máscara de **charcos**; ventanas encendidas cálidas, frías (tubo) y de televisor.
- **Ciudad mojada**: `MaterialLibrary.set_wetness()` oscurece y abrillanta el suelo y forma charcos; con SSR (Alto) reflejan de verdad.

### Ciudad y escenarios (fase 4)
- En `PrototypeBlockBuilder._building()` (lo usan la manzana, Cabecera y el Centro): pilastras en las esquinas, dintel y división del vidrio en cada ventana, **rejas** en el primer piso, aires acondicionados, bajante, contador de luz, persiana enrollable sobre la vitrina, antepecho de terraza, cuarto de escaleras, antenas parabólicas, ropa colgada y **techos de teja a dos aguas** en casas de hasta 3 pisos.
- Todo el detalle nuevo usa un generador aleatorio aparte (`_deco`), así **la distribución de edificios, locales y rutas no cambia** y las terrazas jugables (`height` fija) no reciben obstáculos.
- Corregido: las franjas entre pisos usan ahora mallas unitarias escaladas (`add_scaled`).
- `FoliageKit`: copas con relieve y material de follaje (racimos, sombra interna, borde iluminado, viento); los setos usan el mismo material. **Pasto** instanciado por bloques de 16 m que no crece sobre senderos ni losas. Palmas con hojas arqueadas y foliolos recortados.
- Carros con carrocería redondeada, cabina de vidrio, techo y rines (misma colisión).

### Personajes y animación (fase 5)
- `BodyMeshKit` genera mallas por perfiles (anillos superelípticos): torso con pecho, cintura y hombros; camiseta por fuera del pantalón; muslos y pantorrillas; manos con pulgar; zapatos con suela; cabeza con mandíbula; pelo con línea de frente; gorra con visera curva; morral redondeado con correas.
- Cara: esclerótica, iris, párpado, cejas, nariz con puente y punta, labios y orejas.
- Animación: torso y cadera giran en contra con cada paso, balanceo lateral, tobillos que mantienen el pie plano y empujan al despegar, inclinación hacia adentro en las curvas, pose distinta al **subir** y al **caer**, cambio de peso en reposo. Mismas articulaciones y la misma API (`animate`, `pose`, `land_impact`, `look_around`).
- Piel con dispersión subsuperficial en Forward+.

### Clima y efectos (fase 6)
- `RainFx`: gotas finas con degradado que **desaparecen a menos de 2,6 m de la cámara**, salpicaduras redondas, ciudad mojada (inmediata si el capítulo empieza lloviendo, gradual en «¡Aguacero!») que se seca al escampar, y **tormenta con relámpagos** y trueno cuando ya está oscuro.
- `AmbientDust`: motas de polvo que flotan alrededor del jugador (Medio/Alto, sin lluvia).
- Persecución: viñeta que alterna **rojo y azul** como la barra de luces (más lenta con «Reducir movimiento»).

### Cámara, portada y HUD (fase 7)
- Cámara: se acerca de inmediato ante una pared y **vuelve con suavidad**; se aleja un poco al correr y se acerca al agacharse; la altura sigue más suave que el plano (saltos y escalones). Profundidad de campo lejana muy leve en Alto.
- **Portada con la ciudad 3D real** (Medio/Alto en PC): el Parque Santander y la catedral al anochecer, faroles encendidos y un travelling lento; una capa oscurece la izquierda para leer el texto y aparece con un fundido. En Bajo y en la web queda el fondo por shader.
- HUD: viñeta cinematográfica suave permanente; el título de zona baja para no taparse con la fila de corazones y alerta.

## 4. Perfiles gráficos (fase 8)

| Ajuste | Bajo (web) | Medio | Alto |
|---|---|---|---|
| Escala de render | 0,75 | 1,0 | 1,0 |
| Antialiasing | FXAA (MSAA 2× en Compatibilidad) | MSAA 2× | MSAA 4× |
| Sombras del sol | 1.024 px, 30 m, duras | 2.048 px, 60 m, suaves (0,4) | 4.096 px, 4 cascadas, 100 m, suaves (0,8) |
| Distancia de dibujo | 150 m | 300 m | 500 m |
| SSAO | No | Sí (solo Forward+) | Sí |
| SSR / SSIL / niebla volumétrica | No | No | Sí |
| Iluminación global SDFGI | No | No | Sí |
| Radiancia del cielo | 64 | 128 | 256 |
| Detalle de fachada visible hasta | 55 m | 100 m | 170 m |
| Pasto | No | 45 % | 100 % |
| Lluvia | 30 % de las gotas | 60 % | 100 % |
| Conos de luz de faroles | No | Sí | Sí, y sombras de faroles cercanos |
| Polvo ambiental | No | Sí | Sí |
| Profundidad de campo lejana | No | No | Sí |
| Portada 3D | No (shader) | Sí | Sí |

Optimización:
- Todo el detalle nuevo de fachadas va en **MultiMesh**, partido en bloques de 24 m con `visibility_range_end` por perfil (grupo `quality_decor`), sin sombras.
- Pasto en bloques de 16 m que desaparecen a 38 m con fundido.
- Mallas de personajes, copas y carros en caché: los peatones con las mismas proporciones comparten malla.
- Los efectos que solo existen en Forward+ (SSAO, SSR, SSIL, SDFGI, niebla volumétrica, profundidad de campo, dispersión subsuperficial) se activan solo en Forward+.
- Los shaders nuevos (cielo, follaje, pasto, cono de luz, capa de la portada) compilan en Compatibilidad: se probaron con `--rendering-method gl_compatibility` en Bajo y Medio sin errores.

## 5. Rendimiento medido

`tests/v30_perf.tscn`, ventana 1280 × 720, sin sincronía vertical, Forward+, este PC de desarrollo. Promedio de 300 cuadros girando la cámara.

| Perfil | Capítulo | 2.2 fps | 3.0 fps | 3.0 cuadro medio |
|---|---|---|---|---|
| Bajo | Callejón (noche) | 483 | 449 | 2,2 ms |
| Bajo | Persecución (lluvia) | 345 | 338 | 3,0 ms |
| Bajo | Gran huida | 456 | 462 | 2,2 ms |
| Bajo | Centro | 361 | 338 | 3,0 ms |
| Medio | Callejón | 336 | 307 | 3,3 ms |
| Medio | Persecución | 305 | 250 | 4,0 ms |
| Medio | Gran huida | 359 | 291 | 3,4 ms |
| Medio | Centro | 330 | 293 | 3,4 ms |
| Alto | Callejón | 233 | 126 | 7,9 ms |
| Alto | Persecución | 213 | 111 | 9,0 ms |
| Alto | Gran huida | 248 | 148 | 6,8 ms |
| Alto | Centro | 233 | 147 | 6,8 ms |

- El cielo se dibuja en cada píxel visible: las nubes usan 3, 4 o 5 octavas de ruido según el perfil. Con eso Bajo queda prácticamente igual que en la 2.2.
- Alto cuesta casi el doble por SDFGI, las sombras de los faroles y el pasto completo; sigue muy por encima de 60 fps aquí. Si en un equipo más modesto Alto no llega a 60, Medio queda cerca del costo de la 2.2.
- Carga de un capítulo: unos 0,3 s con ventana (antes unos 0,16 s). La primera carga de la sesión suma unos 0,15 s más para generar las texturas, copas y mallas de personajes (después quedan en caché).
- **Falta medir** en un equipo modesto y en el navegador.

## 6. Pruebas (fase 9)

- `godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn`: **110 pruebas OK**, dos ejecuciones seguidas. En una ejecución intermedia `test_security_camera_raises_alarm` falló una vez y pasó en las siguientes; depende de tiempos y no toca nada gráfico.
- Capturas con los guiones existentes (`v06`, `v20`, `adventure`) en Alto y Bajo, y el nuevo `tests/v30_screenshots.tscn` (personajes de cerca, poses y una vista de cada distrito), en Forward+ y en Compatibilidad.

```bash
godot --path . --resolution 1280x720 res://tests/v30_screenshots.tscn -- <carpeta> [bajo|medio|alto] [personajes|ciudad|todo]
godot --path . --rendering-method gl_compatibility --resolution 1280x720 res://tests/v30_screenshots.tscn -- <carpeta> medio
godot --path . --resolution 1280x720 res://tests/v30_perf.tscn
```

## 7. Antes y después

![Parque Santander](capturas/v3.0/comparativa_santander.jpg)
![Personajes](capturas/v3.0/comparativa_lucia_personajes.jpg)
![Carrera 27](capturas/v3.0/comparativa_carrera27.jpg)
![Lluvia](capturas/v3.0/comparativa_lluvia.jpg)
![Noche en la bodega](capturas/v3.0/comparativa_noche_bodega.jpg)
![Parque de las Palmas](capturas/v3.0/comparativa_parque_palmas.jpg)
![Avenida de noche](capturas/v3.0/comparativa_avenida_noche.jpg)
![Puente al amanecer](capturas/v3.0/comparativa_puente_amanecer.jpg)
![Web (Bajo, Compatibilidad)](capturas/v3.0/comparativa_web_bajo_carrera27.jpg)

Solo 3.0:

![Los cinco personajes](capturas/v3.0/p01_grupo.jpg)
![Cara de Sebastián](capturas/v3.0/p02_cara_sebastian.jpg)
![Poses: caminar, correr, subir y caer](capturas/v3.0/p04_poses.jpg)
![Manzana al atardecer](capturas/v3.0/c1_manzana_atardecer.jpg)
![Noche](capturas/v3.0/c3_noche.jpg)
![Lluvia con charcos](capturas/v3.0/c4_lluvia.jpg)
![Cabecera](capturas/v3.0/c5_cabecera.jpg)
![El Centro](capturas/v3.0/c6_centro.jpg)

## 8. Lo que no se hizo y por qué

- **Modelos con esqueleto y AnimationTree** (MPFB, Quaternius): el plan de arquitectura los prevé, pero exigen descargar recursos y verificar sus licencias, y cambiar el sistema de personajes. Esta versión mejora el cuerpo procedural sin cambiar su API; el reemplazo sigue pendiente.
- **Texturas PBR CC0** (Poly Haven, ambientCG): no se descargaron. Las texturas siguen siendo procedurales de 256 px.
- **Exportación web probada en navegador**: no hay plantillas de exportación en este equipo; se verificó el renderizador de Compatibilidad en escritorio, no la página web.
- **Oclusión por portales (occlusion culling)**: la ciudad se arma en código y cabe en 120–140 m; se usa distancia de visibilidad por bloques en su lugar.
