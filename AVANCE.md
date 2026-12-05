# Avance del proyecto BundesZone

## Sesión 6 — Explorador de datos

### Implementado

- Consulta HTTP de partidos reales a OpenLigaDB mediante `https://api.openligadb.de/getmatchdata/bl1/2026` y conversión del JSON a modelos Dart.
- Lista de partidos, escudos con iniciales de respaldo, buscador local por equipo y navegación al detalle.
- Carga asíncrona, manejo de errores y tiempos de espera, botón **Reintentar** y conservación de la lista en memoria si falla una actualización.
- Clasificación consultada desde `https://api.openligadb.de/getbltable/bl1/2026`, con estado vacío o mensaje de error si la API no entrega datos.

### Pruebas manuales completadas

- La lista muestra partidos obtenidos desde OpenLigaDB.
- La navegación desde un partido abre su detalle.
- El buscador filtra los partidos por equipo.
- La pantalla de clasificación consulta y muestra la tabla.
- En modo avión, la aplicación permanece abierta y muestra un mensaje de error entendible.
- Tras restablecer internet, **Reintentar** recupera la consulta y los partidos.

### Verificación automatizada registrada

- `flutter pub get` completado.
- `flutter analyze` sin problemas.
- 9 pruebas automáticas aprobadas.
- APK debug compilado y aplicación probada en Android 13.

## Sesión 7B — Integración de cámara en BundesZone

### Implementado

- Fotografía de perfil desde cámara o galería, con vista previa y opción para cambiarla.
- Explicación y solicitud del permiso de cámara en tiempo de ejecución. Los estados aceptado, denegado y denegado permanentemente tienen mensajes; la denegación no cierra la aplicación y la denegación permanente ofrece acceso a Ajustes.
- La fotografía se copia al almacenamiento privado persistente de la aplicación. SharedPreferences guarda su ruta y el perfil recupera la imagen al abrirse.
- Los equipos favoritos se guardan localmente.
- Las cinco pantallas de la propuesta son navegables: Inicio, Partidos, Clasificación, Detalle de partido y Favoritos/configuración.

### Pruebas manuales completadas

- Se navegaron las cinco pantallas.
- Se tomó una fotografía con la cámara y se seleccionó una imagen de la galería.
- Se probaron permisos aceptados y denegados; la aplicación permaneció abierta al denegar el permiso.
- La fotografía de perfil siguió disponible tras cerrar y volver a abrir la aplicación.
- Los equipos favoritos permanecieron guardados después de reiniciar la aplicación.

### Verificación automatizada

- `flutter pub get` completado.
- `flutter analyze` sin problemas.
- 13 pruebas automáticas aprobadas.
- `flutter build apk --debug` completado.
- Las pruebas automatizadas verifican navegación, respuesta ante permiso denegado, copia de la foto al almacenamiento persistente y lectura de la ruta guardada.

## Pendientes para la entrega final

- Implementar y probar las notificaciones locales de partidos; todavía no están implementadas.
- Grabar el video de evidencia solicitado para la Sesión 6.
- Preparar y revisar las evidencias finales de las sesiones y la versión de entrega de la aplicación.
