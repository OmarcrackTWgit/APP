# TuTV (app Android, Flutter)

- Animación inicial del logo, luego **En vivo** (HLS).
- Deslizando a la izquierda: **Programas recientes** (RSS del canal de YouTube) y una sección por cada **lista de reproducción**, de la más recientemente modificada a la más antigua.

## Compilar con GitHub
1. Crea un repo y sube todo este contenido (incluida la carpeta `.github`).
2. Pestaña **Actions → Compilar APK de TuTV → Run workflow** (también corre en cada push).
3. Al terminar, descarga el APK en **Artifacts → TuTV-apk**.
   Si subes un tag `v1.0.0`, el APK también se publica en **Releases**.

## Ajustes
Todo está en `lib/config.dart`: URL del m3u8 (`kLiveUrl`) y canal de YouTube (`kChannelId`).
