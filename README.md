# Escape de Bucaramanga

Aventura urbana en tercera persona inspirada en Bucaramanga, Santander (Colombia), hecha en **Godot 4.7**. Sebastián y sus tres amigos recorren la ciudad para aclarar un malentendido, y terminan destapando la red que está detrás de los robos del barrio, mientras la policía (ficticia) los busca.

> Estado: **versión 3.0.0, renovación visual** de la aventura en seis capítulos: cielo con nubes y cerros, ciudad con rejas, tejas, vegetación y pasto, personajes modelados con caras y mejor animación, lluvia con calles mojadas y relámpagos, cámara más suave y portada con la ciudad 3D. Detalle y capturas antes/después en [DOCUMENTACION/VERSION_3_0.md](DOCUMENTACION/VERSION_3_0.md).
>
> La aventura: **seis capítulos**: cuatro en la manzana de prueba, uno en Cabecera del Llano y uno en El Centro, con misiones secundarias en la manzana, Cabecera y el Centro, secretos y registro de misiones. El plan completo está en [DOCUMENTACION/PLAN_DE_DESARROLLO.md](DOCUMENTACION/PLAN_DE_DESARROLLO.md).
> La versión 2D original está completa y jugable en [`clasico-2d/`](clasico-2d/).

Los lugares están inspirados en Bucaramanga; no son reproducciones exactas. La policía y los nombres comerciales son ficticios.

**Jugar en el navegador:** https://sebastianjaimesr.github.io/Escape_Bucaramanga_2/

## La campaña

| # | Capítulo | Cuándo | De qué se trata |
|---|---|---|---|
| 1 | Las pruebas del malentendido | Atardecer | Escape room: pruebas, una caja con clave, un celular bloqueado y la reconstrucción |
| 2 | El robo de la plaza | Mañana | Testigo, pistas, identificar al ladrón y seguirlo sin que te vea |
| 3 | Sombras en el callejón | Noche | Infiltrarse en una bodega con vigilantes y cámaras |
| 4 | Persecución urbana | Noche con lluvia | Escapar de la policía con un disfraz y llegar al refugio |
| 5 | La gran huida | Madrugada | Terrazas de Cabecera, caja fuerte, drones, tirolesa y carrera al Puente de la Novena antes del amanecer |
| 6 | La Cigarra | Tarde | El Centro: Parque Santander, García Rovira, Carrera 27 y Parque de las Cigarras; tres señales, un casillero y misiones secundarias |

- **Progresión que se conserva:** 10 niveles, 6 habilidades, tienda, 22 logros, 19 postales escondidas con datos de Bucaramanga y estadísticas del jugador.
- **Búsqueda policial por niveles** (Tranquilo, Sospecha, Búsqueda, Persecución y Cerco) con refuerzos, **cámaras de seguridad**, **latas para distraer** y **disfraces**.
- **Moverse por la ciudad:** correr, saltar, trepar muros bajos, deslizarse, rodar al caer, colgarse de una tirolesa y esconderse en los matorrales.
- **Drones de vigilancia**, **cinemáticas cortas que se pueden saltar** y títulos al entrar a cada zona.
- **Corazones y puntos de control** desde el capítulo 2, y recompensas al terminar cada capítulo.
- **Misiones secundarias** con personajes que las entregan en el Centro, la manzana y Cabecera; eventos inesperados (¡Raponazo!, ¡Aguacero!), 5 cigarras pintadas escondidas y un **registro de misiones** (tecla J).
- 110 pruebas automáticas.

Diseño de la aventura: [DOCUMENTACION/AVENTURA_URBANA.md](DOCUMENTACION/AVENTURA_URBANA.md). Capítulo 5: [DOCUMENTACION/GRAN_HUIDA.md](DOCUMENTACION/GRAN_HUIDA.md). Versión 2.0: [DOCUMENTACION/VERSION_2_0.md](DOCUMENTACION/VERSION_2_0.md). Versión 2.2: [DOCUMENTACION/VERSION_2_2.md](DOCUMENTACION/VERSION_2_2.md).

![Antes y después: Parque Santander](DOCUMENTACION/capturas/v3.0/comparativa_santander.jpg)
![Antes y después: lluvia](DOCUMENTACION/capturas/v3.0/comparativa_lluvia.jpg)
![Los cinco personajes (3.0)](DOCUMENTACION/capturas/v3.0/p01_grupo.jpg)
![Noche en la manzana (3.0)](DOCUMENTACION/capturas/v3.0/c3_noche.jpg)

![Parque Santander y la Catedral](DOCUMENTACION/capturas/v2.0/santander_catedral.jpg)
![García Rovira y la Capilla](DOCUMENTACION/capturas/v2.0/garcia_rovira_capilla.jpg)
![Don Aníbal con una misión](DOCUMENTACION/capturas/v2.0/don_anibal_mision.jpg)
![Registro de misiones](DOCUMENTACION/capturas/v2.0/registro_misiones.jpg)

![Parque de las Palmas](DOCUMENTACION/capturas/v0.6/parque_palmas.jpg)
![Terrazas de Cabecera](DOCUMENTACION/capturas/v0.6/terrazas.jpg)
![Tirolesa](DOCUMENTACION/capturas/v0.6/tirolesa.jpg)
![Puente de la Novena al amanecer](DOCUMENTACION/capturas/v0.6/puente_amanecer.jpg)

![Portada con la campaña](DOCUMENTACION/capturas/v0.5/portada_campana.jpg)
![Selección de capítulo](DOCUMENTACION/capturas/v0.5/capitulos.jpg)
![Capítulo 2: siguiendo al ladrón](DOCUMENTACION/capturas/v0.5/cap2_seguimiento.jpg)
![Capítulo 3: la bodega de noche](DOCUMENTACION/capturas/v0.5/cap3_bodega.jpg)
![Capítulo 4: bajo la lluvia](DOCUMENTACION/capturas/v0.5/cap4_lluvia.jpg)
![Recompensas](DOCUMENTACION/capturas/v0.5/recompensas.jpg)

## Capítulo 1: «Las pruebas del malentendido»

Son las 17:42 y alguien roba en la manzana. La foto muestra a alguien con gorra roja, y la camiseta de Sebastián también es roja: la policía cree que fue él. Hay que reunir las pruebas, abrir lo que está cerrado y reconstruir con Buitrago, Diaz y Gordo lo que de verdad pasó, sin dejarse atrapar.

- **7 objetivos y 3 acertijos:** una caja de grabación con clave, el patrón del celular de Diaz y la reconstrucción final. Todas las respuestas salen de las pruebas o de lo que dicen los amigos.
- **Inventario** (Tab) con cada prueba para examinar, **pistas por niveles** (H), **modo Explorador o Contrarreloj de 15 min**, guardado automático y «Continuar».
- **Policía ficticia** que patrulla, ve, oye, avisa por radio y te busca. Escóndete agachado en los matorrales.
- **Audio** sintetizado para el juego (música, ambiente y efectos) con volúmenes por separado.
- **Teclado y ratón, mando o pantalla táctil.** La interfaz se adapta a celulares en horizontal y en vertical.
Diseño, auditoría y arquitectura del capítulo 1: [DOCUMENTACION/REDISENO_ESCAPE_ROOM.md](DOCUMENTACION/REDISENO_ESCAPE_ROOM.md).

![Portada](DOCUMENTACION/capturas/v0.4/portada.jpg)
![HUD con una prueba nueva](DOCUMENTACION/capturas/v0.4/hud_descubrimiento.jpg)
![Patrón del celular de Diaz](DOCUMENTACION/capturas/v0.4/patron_celular.jpg)
![Controles táctiles](DOCUMENTACION/capturas/v0.4/movil_horizontal_tactil.jpg)

## Ejecutar

Requiere Godot **4.7** (versión estándar). Ver [DOCUMENTACION/INSTALACION.md](DOCUMENTACION/INSTALACION.md).

```bash
godot --path .            # jugar
godot -e --path .         # abrir el editor
```

## Pruebas

```bash
godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn
# Capturas de la interfaz (necesita ventana)
godot --path . --rendering-method gl_compatibility --resolution 1280x720 res://tests/ui_screenshots.tscn -- <carpeta> [touch]
godot --path . --rendering-method gl_compatibility --resolution 1280x720 res://tests/adventure_screenshots.tscn -- <carpeta>
godot --path . --rendering-method gl_compatibility --resolution 1280x720 res://tests/v06_screenshots.tscn -- <carpeta> [bajo|medio|alto]
godot --path . --resolution 1280x720 res://tests/v30_screenshots.tscn -- <carpeta> [bajo|medio|alto] [personajes|ciudad|todo]
godot --path . --resolution 1280x720 res://tests/v30_perf.tscn     # fps por perfil
```

Detalle y resultados en [DOCUMENTACION/PRUEBAS.md](DOCUMENTACION/PRUEBAS.md).

## Documentación

| Documento | Contenido |
|---|---|
| [VERSION_3_0.md](DOCUMENTACION/VERSION_3_0.md) | Renovación visual: auditoría, dirección artística, perfiles, rendimiento y antes/después (3.0) |
| [VERSION_2_2.md](DOCUMENTACION/VERSION_2_2.md) | Misiones secundarias en la manzana y Cabecera, evento «¡Aguacero!» (2.2) |
| [VERSION_2_0.md](DOCUMENTACION/VERSION_2_0.md) | El Centro, capítulo 6, misiones secundarias, secretos y registro (2.0) |
| [GRAN_HUIDA.md](DOCUMENTACION/GRAN_HUIDA.md) | Capítulo 5, Cabecera, parkour, drones y cinemáticas (0.6) |
| [AVENTURA_URBANA.md](DOCUMENTACION/AVENTURA_URBANA.md) | Campaña, sistemas nuevos y progresión (0.5) |
| [AUDITORIA_INICIAL.md](DOCUMENTACION/AUDITORIA_INICIAL.md) | Auditoría del juego 2D y elección del motor |
| [ARQUITECTURA.md](DOCUMENTACION/ARQUITECTURA.md) | Sistemas, carpetas, guardado, calidad gráfica, recursos |
| [PLAN_DE_DESARROLLO.md](DOCUMENTACION/PLAN_DE_DESARROLLO.md) | Las 12 fases y la campaña |
| [CONTROLES.md](DOCUMENTACION/CONTROLES.md) | Teclado, ratón, mando y reasignación |
| [INSTALACION.md](DOCUMENTACION/INSTALACION.md) | Preparar el entorno |
| [EXPORTACION_PC.md](DOCUMENTACION/EXPORTACION_PC.md) | Generar el `.exe` de Windows |
| [EXPORTACION_WEB.md](DOCUMENTACION/EXPORTACION_WEB.md) | Versión web y GitHub Pages |
| [PRUEBAS.md](DOCUMENTACION/PRUEBAS.md) | Pruebas y mediciones |
| [CHANGELOG.md](CHANGELOG.md) | Cambios por versión |

## Versión web

```bash
godot --headless --path . --export-release "Web" build/web/index.html
python -m http.server 8060 --directory build/web   # y abre http://localhost:8060
```

Publicación en GitHub Pages: ver [DOCUMENTACION/EXPORTACION_WEB.md](DOCUMENTACION/EXPORTACION_WEB.md).

## Créditos de recursos

- Tipografías Cinzel y Outfit, SIL Open Font License 1.1 (licencias en `assets/fonts/`).
- Música, ambiente, lluvia y efectos generados con `tools/generate_audio.py` (síntesis propia, sin muestras de terceros).
- Geometría, texturas, cielo, vegetación, personajes e íconos generados en código. No hay imágenes ni modelos de terceros.
