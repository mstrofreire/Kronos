# Novedades y cambios posteriores al temario (actualizado a diciembre de 2026)

> El *skills measured* vigente es del **12/03/2026** y el curso de Learn se escribió con las funciones en preview de esa época. Desde entonces varias cosas han cambiado. Esta página resume lo que puede cambiar la respuesta correcta y cómo actuar en el examen.
>
> **Regla general en el examen:** si una opción usa la sintaxis del curso de Learn y otra la de la documentación actual, y solo una puede ser correcta, la pregunta suele estar escrita con la que **cumple el enunciado**: fíjate en el producto (SQL Server 2025, Azure SQL o Fabric) y en las palabras clave (*distance* o *similarity*, *approximate* o *exact*). Microsoft actualiza las preguntas poco a poco; los cambios de temario se anuncian en el study guide con al menos 30 días de margen.

## 1. Cambios que afectan a las respuestas

| # | Tema | Antes (curso de Learn / preview) | Ahora (documentación vigente) | Qué hacer en el examen | Fuente |
|---|---|---|---|---|---|
| 1 | **Índices DiskANN y `VECTOR_SEARCH`** | Preview: la tabla queda en **solo lectura** tras crear el índice, post-filtrado, `ALLOW_STALE_VECTOR_INDEX` | **GA el 29/09/2026** en Azure SQL Database, Azure SQL MI (política *Always-up-to-date*) y SQL database in Fabric: **DML completo** con mantenimiento asíncrono, **filtrado iterativo** y el optimizador elige entre búsqueda exacta y aproximada. En **SQL Server 2025 sigue en preview** (`PREVIEW_FEATURES = ON`) | Si el escenario es SQL Server 2025, recuerda los requisitos de preview. Si es Azure SQL o Fabric, no asumas que la tabla se bloquea | [Blog DiskANN GA](https://devblogs.microsoft.com/azure-sql/diskann-vector-index-search-are-now-generally-available-in-azure-sql/) · [CREATE VECTOR INDEX](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-vector-index-transact-sql) |
| 2 | **Sintaxis ANN** | `VECTOR_SEARCH(TABLE=..., COLUMN=..., SIMILAR_TO=..., METRIC=..., TOP_N=10)` | `SELECT TOP (10) WITH APPROXIMATE ... FROM VECTOR_SEARCH(TABLE=..., COLUMN=..., SIMILAR_TO=..., METRIC=...) AS s ORDER BY s.distance`. `TOP_N` está **obsoleto** y con un índice de la versión actual da el error **Msg 42274** | Reconoce las dos. Si aparece `WITH APPROXIMATE`, es la forma actual. Comprueba la versión del índice con `JSON_VALUE(build_parameters, '$.Version')` en `sys.vector_indexes` | [VECTOR_SEARCH](https://learn.microsoft.com/en-us/sql/t-sql/functions/vector-search-transact-sql) |
| 3 | **Change Event Streaming (CES)** | El módulo de Learn muestra una pseudo-sintaxis (`CREATE EVENT STREAMING GROUP ...`) | Procedimientos del sistema: `sys.sp_enable_event_stream` → `sys.sp_create_event_stream_group` (`@destination_type = N'AzureEventHubs'` o `N'AzureEventHubsApacheKafka'`, `@destination_location = N'host:9093/hub'`, `@partition_key_scheme`) → `sys.sp_add_object_to_event_stream_group`. Sigue en **preview** | Si te dan a elegir entre DDL y procedimientos, elige los procedimientos | [Configurar CES](https://learn.microsoft.com/en-us/sql/relational-databases/track-changes/change-event-streaming/configure) |
| 4 | **CES sobre AMQP** | Destino Event Hubs con AMQP | AMQP **obsoleto desde el 15/08/2026**: usa el protocolo **Kafka** (puerto 9093) | Prefiere la opción Kafka | Documentación de CES |
| 5 | **`JARO_WINKLER_DISTANCE`** | El módulo la trata como puntuación en la que **1 = idénticas** | Según la documentación es una **distancia** (0 = idénticas). La similitud 0–100 es `JARO_WINKLER_SIMILARITY` | Lee si la pregunta dice *distance* o *similarity* y razona con la definición de la documentación | [JARO_WINKLER_DISTANCE](https://learn.microsoft.com/en-us/sql/t-sql/functions/jaro-winkler-distance-transact-sql) |
| 6 | **Fuzzy matching** (`EDIT_DISTANCE`, `EDIT_DISTANCE_SIMILARITY`, `JARO_WINKLER_*`) | Preview | **GA** (SQL Server 2025 CU11 y anunciado en Ignite 2026 para Azure SQL) | Ya no hace falta activar funciones en preview | [Resumen de Ignite 2026](https://devblogs.microsoft.com/azure-sql/whats-new-across-microsoft-sql-at-microsoft-ignite-2026/) |
| 7 | **`REGEXP_LIKE`** | Algunos ejemplos usan `REGEXP_LIKE(...) = 1` | Devuelve un **booleano** y se usa como predicado: `WHERE REGEXP_LIKE(col, patrón)`. Requiere nivel de compatibilidad **170** | La forma correcta es el predicado | [REGEXP_LIKE](https://learn.microsoft.com/en-us/sql/t-sql/functions/regexp-like-transact-sql) |
| 8 | **Ledger *append-only*** | `LEDGER = ON, APPEND_ONLY = ON` | `WITH (LEDGER = ON (APPEND_ONLY = ON))` | Elige la forma anidada | [CREATE TABLE](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-table-transact-sql) |

## 2. Novedades de producto que conviene conocer

### Septiembre a noviembre de 2026

- **DiskANN GA** (ver fila 1). En el mismo anuncio: búsqueda sobre mil millones de vectores en Hyperscale (episodio de Data Exposed).
- **Microsoft Ignite 2026** (17–20/11, San Francisco). Resumen oficial de Anna Hoffman: [What's new across Microsoft SQL at Microsoft Ignite 2026](https://devblogs.microsoft.com/azure-sql/whats-new-across-microsoft-sql-at-microsoft-ignite-2026/)
  - **Seguridad:** **DDM basado en expresiones regulares (GA)**, claves AES para TDE con claves administradas por el cliente (GA), pausa y reanudación del escaneo de TDE (preview) e **identidad administrada a nivel de base de datos** en Azure SQL Database (preview): cada base de datos accede a recursos externos con su propia identidad, sin contraseñas.
  - **Búsqueda:** **fuzzy string matching (GA)**.
  - **Hyperscale:** consultas entre bases de datos del mismo grupo elástico (preview). El **auto-pause de serverless** (escala a cero) ya se había anunciado en preview unos meses antes.
  - **Desarrollo:** contenedor local de Azure SQL Database (preview), asistente *Local-to-Cloud* en la extensión MSSQL de VS Code, **Query Performance Dashboard** (Query Store dentro de VS Code, preview), **SqlPackage 170.5** y **SQL Projects SDK 2.3** (GA), con versionado de despliegues, scripts *pre-plan* y una opción de exportación que fuerza la compatibilidad con Azure.
  - **GitHub Copilot en SSMS:** *Bring Your Own Model* (incluidos modelos de Foundry Local).
  - **DAB:** aplicar cambios de configuración redesplegando y ejecutarlo en local con la CLI, sin Docker.
  - **Fabric:** Database Hub (GA) con Copilot (preview) y agentes de base de datos.

### Junio de 2026

- **Data API builder 2.0 y SQL MCP Server 2.0.** Añade la configuración automática con **`autoentities`** (patrones comodín que exponen tablas por esquema o nombre). La imagen `mcr.microsoft.com/azure-databases/data-api-builder` ya incluye una configuración básica. La variable de entorno **`DAB_CONNSTRING`** sustituye la cadena de conexión de cualquier configuración. El endpoint MCP queda en `/mcp`. [Blog](https://devblogs.microsoft.com/azure-sql/sql-mcp-server-hidden-feature-default-configuration/) · [Vídeo: What's New in SQL MCP Server 2.0](https://www.youtube.com/watch?v=NFQwTIDPenw) · [Vídeo: DAB 2.0](https://www.youtube.com/watch?v=8b_4ftQP1IY)

### Mayo de 2026

- **GA de la certificación** y serie de Reactor *Get Certified: SQL AI Developer (DP-800)*.

## 3. Lo que **no** ha cambiado (y sigue entrando)

- La **búsqueda exacta** con `VECTOR_DISTANCE` (ENN) sigue siendo correcta en tablas pequeñas o cuando se pide el resultado exacto.
- Requisitos del índice vectorial: **al menos 100 filas** con vector no nulo (Msg 42266), no se puede particionar, no se despliega con DACPAC (créalo en un script posterior al despliegue), y el orden por distancia es ascendente.
- `AI_GENERATE_EMBEDDINGS`, `AI_GENERATE_CHUNKS` (`OVERLAP` en **porcentaje** de 0 a 50, nivel de compatibilidad 170) y `CREATE EXTERNAL MODEL`.
- RRF con **k = 60** como valor de referencia.
- RCSI activado por defecto en Azure SQL Database.

## 4. Cómo mantener esta página al día

1. Revisa el **change log** del [study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/dp-800) (al principio de la página aparece la fecha del *skills measured*).
2. Sigue el [blog de Azure SQL](https://devblogs.microsoft.com/azure-sql/) y [What's new in Azure SQL Database](https://learn.microsoft.com/en-us/azure/azure-sql/database/doc-changes-updates-release-notes-whats-new).
3. Revisa [What's new in SQL Server 2025](https://learn.microsoft.com/en-us/sql/sql-server/what-s-new-in-sql-server-2025) y las actualizaciones acumulativas (CU).
4. Cambios de DAB: [notas de versión de Data API builder](https://github.com/Azure/data-api-builder/releases).
