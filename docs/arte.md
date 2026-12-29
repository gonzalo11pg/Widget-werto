# Arte

## Estilo
Pixel art cozy: formas redondeadas, colores cálidos y contornos marrón oscuro en vez de negro. El huerto debe apetecer incluso lloviendo. Diseños propios, sin copiar los de otros juegos.

## Reglas
- Cuadrícula de 16×16 por parcela; plantas altas, 16×24.
- Escalar solo por números enteros y con `FilterQuality.none`.
- PNG con transparencia y luz desde arriba a la izquierda.
- La noche es un tinte azulado sobre la misma escena.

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
| Crema para textos y paneles | `#FFF3D9` |

## Sprites de la v1
- Tierra: seca y mojada
- Tres cultivos con cuatro fases cada uno: 12
- Fondos: soleado, nublado, lluvia y nieve
- Efectos: gotas, copos y planta dormida
- Objetos: plástico, invernadero, regadera y moneda
- Iconos: sed, listo para cosechar y helada

Los primeros sprites pueden ser provisionales, dibujados por código desde matrices de píxeles. Los nombres de archivo se mantienen para sustituirlos después, por ejemplo `tomato_2.png`.

## Animación
Solo dentro de la app: vaivén de las plantas, lluvia y monedas. El widget es una imagen fija.
