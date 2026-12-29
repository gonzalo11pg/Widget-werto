# Diseño del juego

Los números son un punto de partida, sin probar. Se ajustan jugando.

## La idea
El widget es, ante todo, un widget del tiempo con un huerto dentro. Miras el tiempo, como harías igualmente, y de paso ves cómo va tu huerto. Enseña solo el tiempo de ahora; la previsión del día está en la app. Entras un minuto, riegas, recoges, vendes, plantas y sales.

**Bucle:** plantar → crece con el clima real → cosechar → vender → comprar semillas y mejoras.

## Principios
1. Nada muere. Con mal tiempo la planta crece más despacio o se duerme.
2. El mal tiempo también trae algo bueno: la lluvia riega gratis.
3. Volver tras una semana sin entrar siempre es agradable: hay cosas que recoger.
4. Todo se entiende mirando el dibujo.

## Parcelas
Se empieza con 4 parcelas y 20 monedas. Cada parcela guarda cultivo, crecimiento, humedad (0 a 100) y si tiene plástico. La humedad inicial es 50.

## Cultivos de la v1
| Cultivo | Horas para madurar | Semilla | Venta | Temperatura ideal |
|---|---|---|---|---|
| Lechuga | 24 | 5 | 20 | 5 a 22 °C |
| Tomate | 72 | 15 | 55 | 15 a 32 °C |
| Calabaza | 120 | 30 | 90 | 15 a 30 °C |

Los cultivos cortos ganan más por hora, para que entrar a diario merezca la pena; los largos son cómodos para quien entra poco.

Las horas son con crecimiento al 100 %. Una planta madura espera sin estropearse. Tampoco pide agua ni duerme. Fases visuales: semilla, brote (desde un tercio del crecimiento), media (desde dos tercios) y madura (completo).

Si el jugador no puede pagar una semilla de lechuga y no tiene semillas, ni plantas, ni cosecha, recibe una de lechuga gratis. Nunca se queda atascado.

## Clima
Se simula hora a hora, en este orden:

1. **Temperatura de la parcela** = temperatura real + 5 °C con plástico, u 8 °C con invernadero (no se suman). La cubierta solo cuenta cuando ayuda: si con ella la planta crecería menos que al aire libre, se usa la temperatura real.
2. **Humedad**: baja 1 punto por hora, más 0,1 por cada grado por encima de 10 °C de temperatura real, para que cubrir no reseque. Sube 10 puntos por cada mm de lluvia. Siempre entre 0 y 100. La lluvia también riega bajo el plástico y el invernadero: es una licencia para que cubrir nunca perjudique.
3. **Crecimiento de esa hora** = factor de temperatura × factor de humedad.

| Situación | Factor |
|---|---|
| Temperatura ideal | 1 |
| Fuera del rango ideal | 0,5 |
| Parcela a 0 °C o menos | 0 (la planta duerme) |
| Humedad de 20 o más | 1 |
| Humedad por debajo de 20 | 0,25 |

Los dos factores se multiplican. Regar pone la humedad a 100 y es gratis.

## Escenas
`soleado`, `nublado`, `lluvia` y `nieve`, cada una de día y de noche. Niebla cuenta como nublado y tormenta como lluvia. «Mayormente despejado» es soleado y «parcialmente nublado» es nublado. El widget y el panel del tiempo sí distinguen nubes y claros, niebla y tormenta, pero al juego no le afecta.

## En el huerto
Tocar una parcela hace lo que toca: plantar si está vacía, cosechar si está madura y regar si está creciendo. Al regar se dice la humedad que tenía y cuánto falta para que esté lista. El cálculo usa la previsión, supone que los días siguientes serán como el último conocido y que no le faltará agua. Si el frío no la deja crecer, se dice que duerme.

La cesta se ve en el huerto cuando hay algo que vender, y se puede vender desde ahí, todo de una vez o de uno en uno.

Si no hay nada plantado, una pista dice qué hacer: tocar una parcela o, si no llega para semillas, vender la cosecha.

## Tienda de la v1
| Mejora | Precio | Efecto |
|---|---|---|
| Plástico (por parcela) | 40 | +5 °C, permanente |
| Parcela nueva | 100, y se duplica cada vez | Hasta 9 parcelas |
| Invernadero | 600 | +8 °C en todo el huerto |

El plástico se compra en la tienda y la parcela se elige tocándola en el huerto. Se puede cancelar sin pagar.

Con invernadero el plástico no serviría de nada, así que deja de venderse.

## Sin conexión
Se puede jugar con normalidad. El huerto se pone al día cuando vuelve la conexión, y cada planta crece solo con las horas posteriores a plantarla.

## Aviso de helada
Si en las próximas 24 horas se espera una helada en la que el plástico sirva, y hay plantas creciendo sin proteger, el widget enseña un copo. El plástico sirve entre 0 y −5 °C, sin llegar a −5: con más frío la planta duerme igual, así que no se recomienda gastar en él. Las maduras no cuentan, porque el frío ya no les quita nada.

La notificación es opcional y viene desactivada. Llega una vez por tarde, desde las 18:00 del móvil, si se espera una helada así en las 15 horas siguientes. Tono amable: «Esta noche hiela. Tus tomates agradecerían un plástico».

## Fuera de la v1
Más cultivos, riego automático, decoración, animales, temporadas, logros, cuentas, multijugador, anuncios y compras.
