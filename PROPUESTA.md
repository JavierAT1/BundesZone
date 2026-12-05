# Propuesta del proyecto final: BundesZone

## 1. Nombre de la aplicación y problema que resuelve

**BundesZone** es una aplicación móvil enfocada en la Bundesliga, la primera división del fútbol alemán. Su objetivo es reunir en un solo lugar la consulta de partidos, resultados y tabla de clasificación. Está pensada para facilitar el seguimiento de la competición sin tener que consultar diferentes páginas o aplicaciones. También permitirá guardar equipos favoritos y configurar preferencias de notificaciones.

## 2. Usuario objetivo

La aplicación está dirigida a aficionados al fútbol alemán y seguidores de los equipos que participan en la Bundesliga, interesados en consultar partidos, resultados y posiciones de la competición desde un dispositivo móvil.

## 3. Pantallas principales

La aplicación contará con las siguientes cinco pantallas:

1. **Inicio:** mostrará un resumen de la jornada, próximos encuentros y resultados recientes.
2. **Partidos:** presentará una lista de encuentros de la Bundesliga con fecha, equipos, escudos y marcador.
3. **Clasificación:** mostrará la tabla general con posición, equipo, puntos, partidos jugados, victorias, empates, derrotas y diferencia de goles.
4. **Detalle del partido:** mostrará información del encuentro seleccionado, incluyendo equipos, fecha, resultado y estadísticas disponibles.
5. **Favoritos y configuración:** permitirá seleccionar equipos favoritos y administrar las preferencias de la aplicación y las notificaciones locales.

### Boceto de las pantallas

Los bocetos de las cinco pantallas están disponibles en `docs/capturas/` como evidencia visual:

- [Inicio](docs/capturas/inicio.png)
- [Partidos](docs/capturas/partidos.png)
- [Clasificación](docs/capturas/clasificacion.png)
- [Detalle del partido](docs/capturas/detalle-partido.png)
- [Favoritos y configuración](docs/capturas/favoritos-configuracion.png)

## 4. API pública y almacenamiento local

**API seleccionada:** [OpenLigaDB](https://www.openligadb.de/).

Se utilizará para consultar información de la Bundesliga sin necesidad de una clave de acceso. Los endpoints principales serán:

- Partidos: `https://api.openligadb.de/getmatchdata/bl1/2026`
- Clasificación: `https://api.openligadb.de/getbltable/bl1/2026`

La información recibida en formato JSON se convertirá en objetos mediante modelos de Dart para mostrarla en las pantallas de la aplicación.

**Almacenamiento local:** se utilizará `shared_preferences` para conservar los equipos favoritos y las preferencias del usuario, incluso después de cerrar y volver a abrir la aplicación.

## 5. Permiso del dispositivo

Se utilizarán **notificaciones locales** para permitir que la aplicación programe avisos relacionados con los partidos.

La aplicación solicitará el permiso correspondiente al usuario y explicará para qué se utiliza. Si el usuario lo rechaza, podrá seguir utilizando las demás funciones de BundesZone sin que la aplicación se cierre.
