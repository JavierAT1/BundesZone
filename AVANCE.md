# Avance — Sesión 6: Explorador de datos

## Qué funciona

- Consulta por HTTP a OpenLigaDB para obtener partidos reales de la Bundesliga.
- Conversión de las respuestas JSON a modelos Dart.
- Lista que presenta al menos 20 partidos.
- Carga de escudos de los equipos y reemplazo con iniciales cuando una imagen no está disponible.
- Navegación a la pantalla de detalle del partido.
- Buscador por nombre de equipo, que filtra los partidos descargados.
- Indicador visual durante la carga.
- Manejo de errores de conexión y botón **Reintentar**.
- Recuperación de los datos al restablecer internet y volver a intentar.
- Conservación en pantalla de los partidos descargados si falla una actualización.

## Pruebas realizadas

- `flutter pub get`.
- `flutter analyze`, sin problemas reportados.
- 9 pruebas automáticas aprobadas.
- Compilación del APK debug.
- Ejecución y comprobación en un dispositivo Android 13.
- Prueba manual en modo avión: se muestra el error de conexión y **Reintentar**.
- Al restablecer internet y pulsar **Reintentar**, la consulta y la carga de partidos se recuperan correctamente.

## Qué falta

- Grabar el video de evidencia de la Sesión 6.
- Implementar la Sesión 7 (sensores y permisos).
- Integrar esa función en BundesZone.
