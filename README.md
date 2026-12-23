# TuTV (app Android, Flutter): modo fácil con tutv.com.ve

Señal en vivo + programas de YouTube (recientes y una sección por lista de reproducción).
**No hay que crear secretos ni variables, ni usar GitHub Pages.** Solo se edita `tutv.config`
y se suben dos archivos a tutv.com.ve (una sola vez).

## Primera vez
1. Crea un repositorio en GitHub (puede ser **privado**) y sube todo el contenido (incluida `.github`).
2. Abre `tutv.config`, escribe tu correo en `CONTACT_EMAIL=` y guarda (Commit).
3. Entra a **Actions > Compilar app Android**, abre la última ejecución (tarda unos 10 minutos) y descarga:
   - `TuTV-sitio`: contiene `feed.php` y `privacy.html`, ya listos.
   - `TuTV-aab`: el archivo para Google Play Console.
   - `TuTV-apk`: para probar en tu teléfono.
4. Sube `feed.php` y `privacy.html` a la **raíz de tutv.com.ve** (administrador de archivos del hosting o FTP).
   Comprueba que abran:
   - https://tutv.com.ve/feed.php (debe mostrar texto JSON con los videos)
   - https://tutv.com.ve/privacy.html (la dirección que pide Google Play)

## Cada actualización de la app
1. Sube los archivos nuevos al repositorio.
2. Espera unos 10 minutos y descarga `TuTV-aab` desde Actions. El número de versión sube solo.
`feed.php` y `privacy.html` solo se vuelven a subir si cambian (casi nunca).

## Cómo funciona
- **feed.php** (en tu sitio) consulta YouTube y guarda el resultado 30 minutos. La app descarga ese archivo,
  así que los usuarios no gastan cuota de YouTube, sean los que sean. Si no está disponible, la app lee
  YouTube directamente como respaldo. Necesita PHP 7.2 o superior (lo trae cualquier hosting con cPanel)
  y que la carpeta permita escribir (si no, usa la carpeta temporal del servidor).
- Sin configurar nada usa los RSS públicos de YouTube. Es menos estable que la API oficial porque depende de la
  página de listas de YouTube. Si algún día quieres la versión estable, pega una clave de YouTube Data API v3
  en `YT_API_KEY` al inicio de `feed.php`: ese archivo se ejecuta en el servidor y nadie puede leer la clave.
- Si el sitio recibe mucho tráfico, puedes poner Cloudflare (plan gratis) delante: `feed.php` ya indica que se
  puede guardar 5 minutos en caché.
- **Llave de firma:** la primera compilación crea la llave de subida y la guarda en la carpeta `android-signing/`
  del repositorio. Haz una copia de esa carpeta. Conviene que el repositorio sea privado.

## Ajustes de código
- ID de la app: `APP_ID` en `.github/workflows/build-android.yml` (permanente una vez publicada).
- Señal en vivo: `lib/config.dart`. Canal de YouTube: `lib/config.dart` y `CHANNEL_ID` en `servidor/feed.php`.
