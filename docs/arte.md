# Arte

## Estilo
Pixel art cozy: formas redondeadas, colores cálidos y contornos marrón oscuro en vez de negro. El huerto debe apetecer incluso lloviendo. Diseños propios, sin copiar los de otros juegos.

## Reglas
- Cuadrícula de 16×16 por parcela; plantas altas, 16×24.
- Escalar solo por números enteros y con `FilterQuality.none`.
- Los tomates de las fases 2 y 3 son los únicos altos. Los cultivos se nombran por fase, de `_0` (semilla) a `_3` (madura).
- PNG con transparencia y luz desde arriba a la izquierda.
- Títulos, botones y números en la fuente Jersey 15 (licencia libre OFL), porque sus cifras se distinguen bien de las letras. El resto, en la del sistema.
- La noche es la misma escena teñida de azul, en archivos aparte (`_night`), con luna y estrellas si está despejado.

## Paleta inicial
| Uso | Color |
|---|---|
| Contorno | `#4A2F27` |
| Tierra seca | `#B07A4F` |
| Tierra mojada | `#7A4E38` |
| Hierba | `#8DB255` |
| Hoja oscura | `#4F7F3F` |
| Tomate | `#D9513C` |
| Calabaza | `#E8923A` |
| Cielo soleado | `#A9DCE8` |
| Cielo nublado | `#B8C4C9` |
| Nieve en el suelo | `#DFE9EE` |
| Crema para textos y paneles | `#FFF3D9` |

## Sprites de la v1
- Tierra: seca y mojada
- Tres cultivos con cuatro fases cada uno: 12
- Fondos: soleado, nublado, lluvia y nieve, de día y de noche, sin sol ni nubes
- Sol, luna y dos formas de nube, en los colores de cada fondo
- Iconos del tiempo: despejado, nubes y claros, nublado, niebla, lluvia, nieve y tormenta
- Efectos: gotas, copos y planta dormida
- Objetos: plástico, invernadero, regadera y moneda
- Iconos: sed, listo para cosechar y helada
- Cesta de la cosecha

Los dibuja `tool/generate_sprites.dart` desde matrices de píxeles, y los paisajes `tool/landscape.dart` con formas simples. Los fondos miden 216×160 y se recortan por los lados. Para cambiar uno por otro dibujado a mano basta con mantener el nombre de archivo, por ejemplo `tomato_2.png`, y quitarlo del generador.

## Icono de la app
Un brote que sale de la tierra con el sol detrás: el huerto y el tiempo. Lo dibuja `tool/app_icon.dart` para Android, iOS y las tiendas (`store/`), junto con la imagen de cabecera de Google Play. Android puede recortar los bordes, así que lo importante está en el centro.

Los dibujos de la portada de GitHub (`docs/img/`) los hace `tool/readme_images.py` con los mismos sprites.

## Animación
Solo dentro de la app, a 15 pasos por segundo: vaivén de las plantas, nubes, lluvia y nieve. Al plantar, regar y cosechar hay un efecto breve, y las monedas se cuentan una a una. Todo se para si el móvil pide menos movimiento o la pantalla no se ve. El widget es una imagen fija.

## Sonido
Cuatro sonidos cortos y suaves, hechos con `tool/generate_sounds.dart`: plantar, regar, cosechar y monedas. Se mezclan con la música del jugador, respetan el modo silencio y se apagan en Ajustes. Sin música de fondo.
