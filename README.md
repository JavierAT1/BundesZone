# BundesZone

BundesZone es una aplicación Flutter para consultar la Bundesliga desde Android. Reúne partidos, clasificación, detalles de encuentros y preferencias locales de aficionado.

## Objetivo y funcionalidades

- Consultar partidos reales y la clasificación de la Bundesliga mediante OpenLigaDB.
- Explorar encuentros con fecha, estado, marcador y escudos; abrir el detalle de cada partido.
- Buscar partidos localmente por nombre de equipo.
- Consultar la tabla de clasificación.
- Seleccionar varios equipos favoritos en una cuadrícula con escudos.
- Editar el nombre del usuario y tomar o elegir una fotografía de perfil.
- Programar notificaciones locales para partidos favoritos 30 minutos antes del inicio y avisar de resultados finales.
- Conservar localmente nombre, fotografía, favoritos y preferencia de notificaciones.
- Mostrar errores y permitir reintentar la consulta si falla la conexión.

Las notificaciones locales se actualizan cuando la aplicación se abre o reanuda y mientras permanece en primer plano. Android puede retrasarlas o limitar su entrega en segundo plano; la entrega con la aplicación cerrada todavía requiere pruebas físicas y no se garantiza periódicamente.

## Pantallas

La navegación incluye Inicio, Partidos, Clasificación y Favoritos/configuración. Desde Partidos se abre el detalle del encuentro.

### Capturas de pantalla

Las capturas actuales se tomaron de BundesZone en Android. Las rutas son relativas a la raíz del repositorio y GitHub las muestra directamente.

| Pantalla | Captura |
| --- | --- |
| Inicio | ![Inicio](docs/capturas/inicio.png) |
| Partidos | ![Partidos](docs/capturas/partidos.png) |
| Clasificación | ![Clasificación](docs/capturas/clasificacion.png) |
| Detalle del partido: resumen y datos | ![Detalle del partido](docs/capturas/detalle-partido.png) |
| Detalle del partido: parciales y goles | ![Resultados parciales y goles](docs/capturas/detalle-partido-resultados.png) |
| Favoritos y configuración: perfil y equipos | ![Favoritos, perfil y equipos](docs/capturas/favoritos-configuracion.png) |
| Favoritos y configuración: preferencias y restablecimiento | ![Preferencias y restablecimiento del perfil](docs/capturas/favoritos-configuracion-preferencias.png) |

Las dos capturas de Detalle del partido muestran el resumen del encuentro y, en la vista desplazada, los resultados parciales y goles. Los bocetos originales se conservaron en `docs/capturas/bocetos/`.

## API, tecnologías y bibliotecas

- **Framework y lenguaje:** Flutter y Dart.
- **Datos:** [OpenLigaDB](https://www.openligadb.de/), API pública sin clave.
- **Partidos:** `https://api.openligadb.de/getmatchdata/bl1/2026`
- **Clasificación y catálogo de escudos:** `https://api.openligadb.de/getbltable/bl1/2026`
- **HTTP:** `http`.
- **Escudos SVG:** `flutter_svg`.
- **Cámara y galería:** `image_picker` y `permission_handler`.
- **Foto local persistente:** `path_provider`.
- **Preferencias locales:** `shared_preferences`.
- **Notificaciones y zona horaria:** `flutter_local_notifications`, `flutter_timezone` y `timezone`.

La aplicación solicita permisos de cámara cuando se necesita tomar una fotografía y de notificaciones para mostrar avisos. Si se deniega el permiso de cámara, la app continúa disponible; los mensajes indican cómo habilitarlo desde los ajustes de Android cuando está bloqueado.

## Requisitos

- Flutter y Dart compatibles con las restricciones declaradas en `pubspec.yaml`.
- Android SDK configurado para compilar el proyecto.
- Para consultar partidos y clasificación, conexión a internet. La aplicación muestra un error y permite reintentar si la API o la conexión no están disponibles.

## Instalar dependencias y ejecutar

Desde la raíz del proyecto:

```sh
flutter pub get
flutter run
```

## Comprobaciones

```sh
flutter analyze
flutter test
```

## Generar APK

APK de depuración:

```sh
flutter build apk --debug
```

Salida: `build/app/outputs/flutter-apk/app-debug.apk`.

APK de versión release:

```sh
flutter build apk --release
```

Salida: `build/app/outputs/flutter-apk/app-release.apk`. La configuración actual de Gradle usa la firma de depuración para la variante release; este APK no está firmado con una clave de publicación para distribuir en una tienda.

## Video demostrativo

[Reproducir el video demostrativo de BundesZone en YouTube](https://youtube.com/shorts/oGs00X-RmDA?feature=share).

## Identidad Android y validación pendiente

El nombre visible configurado en Android es **BundesZone** (`android:label`). El recurso de ícono que referencia el manifiesto (`@mipmap/ic_launcher`) todavía contiene el ícono Flutter predeterminado y necesita reemplazarse por uno propio antes de considerar completa la identidad visual.

Las pruebas manuales registradas cubren la navegación de las cinco pantallas, consultas y recuperación tras modo avión, cámara/galería, permisos de cámara y persistencia de foto y favoritos. La entrega de notificaciones en un dispositivo Android, especialmente con la aplicación cerrada y bajo restricciones de batería, aún necesita validación física.
