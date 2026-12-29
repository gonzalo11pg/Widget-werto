# Publicar en Google Play

## Pasos
1. **Cuenta de desarrollador** en [Play Console](https://play.google.com/console), de tipo personal. Google verifica la identidad y cobra un registro único. La ficha enseña el nombre legal, el país y un correo de contacto: conviene usar uno creado para esto.
2. **Crear la app**: Huertiempo, idioma español, juego, gratis.
3. **Rellenar los cuestionarios** con las respuestas de abajo.
4. **Subir el archivo `.aab`** a una prueba cerrada e invitar a los probadores por correo.
5. **Prueba cerrada**: las cuentas personales nuevas necesitan [12 personas apuntadas durante 14 días seguidos](https://support.google.com/googleplay/android-developer/answer/14151465). Mejor invitar a 15, por si alguien se va.
6. **Pedir el acceso a producción.** Google suele tardar hasta 7 días en contestar.

## Firma
La clave **nunca va al repositorio**, que es público. Se guarda en un sitio seguro, con copia. Para firmar, `android/key.properties`, que Git ignora:

```
storeFile=/ruta/a/la/clave.jks
storePassword=…
keyAlias=upload
keyPassword=…
```

```bash
flutter build appbundle --release
```

Sin ese archivo se firma con la clave de pruebas, que Google Play no acepta. Android no deja actualizar una app a otra firmada con otra clave: quien tenga una versión de pruebas tiene que desinstalarla y pierde la partida.

El identificador `com.gonzalo11pg.huerto` se ve en la dirección de la ficha y no se puede cambiar después de publicar. El nombre de la app sí.

## Ficha
- **Nombre:** Huertiempo
- **Categoría:** juego, simulación.
- **Descripción breve** (80 caracteres como máximo): El tiempo de tu ciudad y un huerto en pixel art que crece con él.
- **Imágenes:** `store/icon.png` y `store/feature_graphic.png`, más las capturas de `store/screenshots/`, en ese orden. Son de la app real con partidas y tiempo de ejemplo.
- **Política de privacidad:** `docs/privacidad.md` en la rama `main` de GitHub.

**Descripción completa:**

> Un widget del tiempo con un huerto dentro.
>
> Elige tu ciudad y planta. Si llueve de verdad, tu huerto se riega solo. Con la temperatura que le gusta a cada cultivo, crece más deprisa. Si hiela, las plantas duermen hasta que pase.
>
> • Mira el tiempo y tu huerto de un vistazo, en la pantalla de inicio
> • El widget se adapta al tamaño que quieras
> • Lechugas, tomates y calabazas, cada uno con su temperatura ideal
> • Consigue parcelas, plásticos y un invernadero
> • Previsión de las próximas 24 horas
>
> Sin prisas: ninguna planta muere nunca. Entra un minuto al día, o una vez por semana, y siempre habrá algo que recoger.
>
> Gratis. Sin anuncios, compras ni cuentas.
>
> Datos del tiempo de Open-Meteo.com (CC BY 4.0).

## Cuestionarios
- **Anuncios:** no.
- **Acceso a la app:** todo disponible, sin iniciar sesión.
- **Edad y clasificación:** sin violencia, apuestas, compras ni contacto entre jugadores. Público de 13 años o más, para no entrar en las normas de apps infantiles.
- **Seguridad de los datos:** sin cuentas, y lo que se envía va cifrado. Se manda a Open-Meteo la ciudad elegida a mano, no la ubicación del móvil. Antes de contestar, leer la definición de «ubicación aproximada» del formulario y, ante la duda, declararla como necesaria para que la app funcione.
