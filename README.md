<div align="center">

<img src="docs/img/banner.gif" alt="Huertiempo: un huerto en pixel art que crece mientras pasan el sol, la lluvia, la noche y la nieve" width="100%">

### El tiempo de tu ciudad, con un huerto dentro

Un widget del tiempo para Android en el que vive un huerto de pixel art.<br>
Si llueve en tu ciudad, tu huerto se riega solo.

**Gratis · Sin anuncios · Sin cuentas · Ninguna planta muere nunca**

</div>

<br>

<div align="center">
<img src="store/screenshots/1_widget.png" alt="El widget en la pantalla de inicio, con 22 grados y sol en Sevilla" width="24%">
<img src="store/screenshots/2_sol.png" alt="El huerto un día de sol" width="24%">
<img src="store/screenshots/3_lluvia.png" alt="El invernadero un día de lluvia" width="24%">
<img src="store/screenshots/4_nieve.png" alt="El huerto una noche de nieve, con plantas dormidas" width="24%">
</div>

## Cómo funciona

Elige una ciudad y planta. A partir de ahí manda el tiempo de verdad:

| | Si en tu ciudad… | …en tu huerto |
|:-:|---|---|
| <img src="docs/img/weather_rain.png" width="48" alt=""> | llueve | se riega gratis |
| <img src="docs/img/weather_clear.png" width="48" alt=""> | hace la temperatura ideal | las plantas crecen a tope |
| <img src="docs/img/thirsty.png" width="48" alt=""> | no cae una gota | pasan sed: toca regar |
| <img src="docs/img/sleeping.png" width="48" alt=""> | hiela | se duermen hasta que pase el frío |

Cosecha, vende y mejora el huerto con más parcelas, plásticos y un invernadero. Sin prisas: las plantas maduras te esperan.

## Qué se planta

| | Cultivo | Tarda | Le gusta | Semilla | Se vende por |
|:-:|---|---|---|--:|--:|
| <img src="docs/img/lettuce_3.png" width="48" alt=""> | **Lechuga** | 1 día | de 5 a 22 °C | 5 | 20 |
| <img src="docs/img/tomato_3.png" width="48" alt=""> | **Tomate** | 3 días | de 15 a 32 °C | 15 | 55 |
| <img src="docs/img/pumpkin_3.png" width="48" alt=""> | **Calabaza** | 5 días | de 15 a 30 °C | 30 | 90 |

## Estado

La versión 1.0.0 para Android está terminada y se está preparando para Google Play. Lo siguiente está en la [hoja de ruta](docs/roadmap.md).

## Para desarrollar

Hecho con [Flutter](https://docs.flutter.dev/get-started/install), con el widget en Kotlin. Para generar la app hace falta también el SDK de Android.

```bash
flutter pub get
```

```bash
flutter analyze
```

```bash
flutter test
```

```bash
flutter run
```

| Documento | Qué cuenta |
|---|---|
| [Diseño](docs/diseno.md) | Las reglas del juego y sus números |
| [Arquitectura](docs/arquitectura.md) | Cómo está hecho por dentro |
| [Arte](docs/arte.md) | El estilo y los dibujos, generados con código |
| [Publicar](docs/publicar.md) | Los pasos para Google Play |
| [Privacidad](docs/privacidad.md) | Qué datos usa la app |

## Créditos

Idea, dirección y pruebas: [gonzalo11pg](https://github.com/gonzalo11pg). Programación y dibujos: [Claude](https://claude.com/claude-code).

Datos del tiempo de [Open-Meteo.com](https://open-meteo.com/) ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). Letra [Jersey 15](assets/fonts/OFL.txt), con licencia OFL.
