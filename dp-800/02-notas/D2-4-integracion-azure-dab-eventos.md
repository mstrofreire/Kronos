# D2-4 · Integrar soluciones SQL con servicios de Azure

> **Dominio 2** · Módulo de Learn: [Integrate SQL solutions with Azure services](https://learn.microsoft.com/en-us/training/modules/integrate-sql-solutions-azure-services/) · Lab: [08 – Integrate SQL solutions with Azure services](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/08-integrate-sql-solutions-azure-services.html)

Objetivos oficiales:

- Ficheros de configuración de **Data API builder (DAB)**.
- Entidades REST y GraphQL: **caché, paginación, búsqueda y filtros**.
- Configurar endpoints REST o GraphQL.
- Exponer tablas, **procedimientos y vistas**, con **relaciones** en GraphQL.
- **Desplegar** DAB.
- Recomendar **Azure Monitor** (Application Insights y Log Analytics).
- Gestionar cambios con **CES, CDC, Change Tracking, Azure Functions (SQL trigger) o Logic Apps**.

---

## 1. Data API builder: qué es

- Motor **open source** y multiplataforma (.NET, contenedor) que genera endpoints **REST**, **GraphQL** y **MCP** sobre la base de datos **sin escribir código**, a partir de un único fichero JSON.
- **Orígenes de datos:** SQL Server, Azure SQL, SQL database in Fabric (`mssql`), PostgreSQL, MySQL y Cosmos DB (NoSQL, solo GraphQL).
- **Incluye:** autenticación (Entra ID, App Service, Static Web Apps), autorización por rol, caché, paginación, filtros OData, relaciones, telemetría OpenTelemetry y Application Insights, y comprobaciones de salud (`/health`).
- Es la base del **SQL MCP Server** ([D1-4](D1-4-herramientas-asistidas-por-ia.md)).

## 2. Fichero de configuración `dab-config.json`

Tiene cuatro secciones: **`$schema`**, **`data-source`**, **`runtime`** y **`entities`** (ejemplo completo en [04-laboratorios/scripts/dab-config.json](../04-laboratorios/scripts/dab-config.json)).

```json
{
  "$schema": "https://github.com/Azure/data-api-builder/releases/latest/download/dab.draft.schema.json",
  "data-source": {
    "database-type": "mssql",
    "connection-string": "@env('SQL_CONNECTION_STRING')",
    "options": { "set-session-context": true }
  },
  "runtime": {
    "rest":    { "enabled": true, "path": "/api", "request-body-strict": true },
    "graphql": { "enabled": true, "path": "/graphql", "allow-introspection": true },
    "mcp":     { "enabled": true, "path": "/mcp" },
    "host": {
      "mode": "development",
      "cors": { "origins": ["http://localhost:3000"], "allow-credentials": false },
      "authentication": { "provider": "StaticWebApps" }
    },
    "cache": { "enabled": true, "ttl-seconds": 5 },
    "pagination": { "default-page-size": 100, "max-page-size": 1000 }
  },
  "entities": { }
}
```

- **`@env('VAR')`** referencia variables de entorno. **Nunca** pongas la cadena de conexión en claro en el fichero. Con identidad administrada no hay secreto: `Server=...;Database=...;Authentication=Active Directory Managed Identity;` (o `Active Directory Default`). También existe `@akv('secreto')` para leer de Key Vault.
- **`set-session-context: true`:** DAB envía los *claims* del usuario autenticado a `SESSION_CONTEXT`, para usarlos con **RLS** y en los procedimientos.
- **`host.mode`:** `development` activa Swagger y Banana Cake Pop o Nitro (el IDE de GraphQL) y muestra errores detallados. En **`production`**, ni introspección ni errores detallados.
- **Varios entornos:** un fichero base `dab-config.json` y otros que lo sobrescriben (`dab-config.development.json`, `dab-config.production.json`). **DAB los fusiona**: `dab start --config dab-config.production.json`, o automáticamente según la variable `DAB_ENVIRONMENT`.

### CLI de DAB

```bash
dotnet tool install -g Microsoft.DataApiBuilder
dab init --database-type mssql --connection-string "@env('SQL_CONNECTION_STRING')" --host-mode development
dab add Producto --source Ventas.Producto --permissions "anonymous:read"
dab add Pedido   --source Ventas.Pedido   --permissions "authenticated:create,read,update"
dab update Producto --relationship categoria --target.entity Categoria --cardinality one \
    --relationship.fields "CategoriaId:CategoriaId"
dab add-telemetry --app-insights-enabled true --app-insights-conn-string "@env('APPLICATIONINSIGHTS_CONNECTION_STRING')"
dab validate        # valida la configuración contra la base de datos
dab start           # http://localhost:5000/api/Producto · /graphql · /swagger · /health
```

---

## 3. Entidades REST y GraphQL

```json
"Producto": {
  "source": { "object": "Ventas.Producto", "type": "table" },
  "mappings": { "ProductoId": "id", "NombreProducto": "nombre", "PrecioUnitario": "precio" },
  "rest":    { "enabled": true, "path": "/productos", "methods": ["get"] },
  "graphql": { "enabled": true, "type": { "singular": "producto", "plural": "productos" } },
  "cache":   { "enabled": true, "ttl-seconds": 60 },
  "permissions": [
    { "role": "anonymous",     "actions": ["read"] },
    { "role": "authenticated", "actions": [
        { "action": "read", "fields": { "include": ["*"], "exclude": ["Coste"] } } ] },
    { "role": "admin",         "actions": ["*"] }
  ],
  "relationships": {
    "categoria": { "cardinality": "one", "target.entity": "Categoria",
                   "source.fields": ["CategoriaId"], "target.fields": ["CategoriaId"] }
  }
}
```

| Función | REST | GraphQL |
|---|---|---|
| Ruta | `/api/<Entidad>` (o `rest.path`) | `/graphql`. Consulta `productos`, mutaciones `createProducto` y similares |
| Por clave | `GET /api/Producto/id/42` (clave primaria en la URL) | `producto_by_pk(id: 42)` |
| **Paginación** | `?$first=10` y luego `?$first=10&$after=<cursor>` (el cursor viene en `nextLink`) | `productos(first: 10, after: "<cursor>") { items {...} hasNextPage endCursor }` |
| **Filtro** | Estilo OData: `?$filter=precio gt 100 and stock gt 0` | `productos(filter: { precio: { gt: 100 } })`. Los textos admiten `contains`, `startsWith` y `endsWith` |
| Orden y proyección | `?$orderby=precio desc&$select=id,nombre` | `orderBy: { precio: DESC }` y selección de campos |
| **Caché** | Por URL completa (incluidos los parámetros) | Por la estructura de la consulta |

- **Caché:** global en `runtime.cache` y por entidad (`ttl-seconds`). Úsala para datos que cambian poco (catálogos). Es una caché en memoria por instancia, con opción de nivel 2 distribuido en las versiones recientes.
- **Búsqueda compleja** que no se puede expresar con filtros: crea una **vista o un procedimiento** (por ejemplo, búsqueda vectorial o híbrida) y exponlo como entidad.
- *Knowledge check*: una entidad que **solo permite leer** → permisos con **solo la acción `read`**. Ni "usar una vista" ni el rol `anonymous` lo garantizan por sí solos.

### Vistas, procedimientos y relaciones

```json
"ResumenVentas": {
  "source": { "object": "Ventas.vw_ResumenVentas", "type": "view", "key-fields": ["ProductoId"] },
  "permissions": [ { "role": "authenticated", "actions": ["read"] } ]
},
"BuscarProductos": {
  "source": {
    "object": "Api.usp_BuscarProductos", "type": "stored-procedure",
    "parameters": { "texto": "", "top": 10 }
  },
  "rest":    { "methods": ["get", "post"] },
  "graphql": { "operation": "query" },
  "permissions": [ { "role": "authenticated", "actions": ["execute"] } ]
},
"CrearPedido": {
  "source": { "object": "Api.usp_CrearPedido", "type": "stored-procedure" },
  "graphql": { "operation": "mutation" },
  "permissions": [ { "role": "authenticated", "actions": ["execute"] } ]
}
```

- **Vistas:** **`key-fields` es obligatorio**, porque DAB no puede deducir la clave. Son de solo lectura salvo que la vista sea actualizable.
- **Procedimientos:**
  - La acción es **`execute`**.
  - Solo se expone el **primer conjunto de resultados**.
  - `parameters` da valores por defecto.
  - `graphql.operation`: `query` (lectura) o **`mutation`** (modifica datos).
  - En REST se llaman con *query string* (GET) o con el cuerpo (POST).
  - El procedimiento se ejecuta con los permisos de la **conexión de DAB**: hay que validar dentro o usar `SESSION_CONTEXT`.
- **Relaciones (solo GraphQL):**
  - `cardinality` `one` o `many`, con `target.entity` y `source.fields` / `target.fields` (se pueden deducir de las FK).
  - Muchos a muchos con **`linking.object`** (la tabla puente) y `linking.source.fields` / `linking.target.fields`.
  - Permiten consultas anidadas (pedido → cliente → líneas → producto) en **una sola petición**.

```graphql
query {
  pedidos(filter: { estado: { eq: "Pendiente" } }, first: 20) {
    items { pedidoId fecha
            cliente { nombre email }
            lineas { items { cantidad producto { nombre precio } } } }
    hasNextPage endCursor
  }
}
```

---

## 4. Desplegar DAB

| Opción | Cuándo | Detalles |
|---|---|---|
| **Azure Container Apps** | **Recomendado** en producción: serverless, **escalado automático** según peticiones (incluso a cero) e **identidad administrada** | Imagen `mcr.microsoft.com/azure-databases/data-api-builder`. La configuración se monta como volumen (Azure Files) o se incluye en una imagen propia. Secretos de Key Vault como *secret references* |
| **Azure App Service** (Web App for Containers) | Equipos que ya usan App Service: *deployment slots*, dominios y monitorización | Configuración con **referencias a Key Vault**: `@Microsoft.KeyVault(SecretUri=...)` + identidad administrada |
| **Azure Static Web Apps — database connections** | Front-end estático + API sencilla | DAB integrado. Autenticación de SWA (`/.auth/`) y API en `/data-api/`. **Limitaciones** (por ejemplo, en procedimientos) |
| AKS, ACI o local | Casos especiales, desarrollo | `dab start`, contenedor |

```bash
# Container Apps con identidad administrada (resumen)
az containerapp create -n dab-ventas -g rg-ventas --environment cae-ventas \
  --image mcr.microsoft.com/azure-databases/data-api-builder:latest \
  --ingress external --target-port 5000 --system-assigned \
  --env-vars SQL_CONNECTION_STRING="Server=tcp:srv.database.windows.net;Database=Ventas;Authentication=Active Directory Managed Identity;Encrypt=True"
# Después, en la base de datos: CREATE USER [dab-ventas] FROM EXTERNAL PROVIDER; + roles mínimos
```

- *Knowledge check*: producción con **identidad administrada** y **escalado automático** según el volumen de peticiones → **Azure Container Apps con identidad asignada por el sistema**.
- **CI/CD:** construir la imagen o la configuración y desplegarla con GitHub Actions (`azure/container-apps-deploy-action`), con la configuración versionada y sin secretos.
- **Salud:** sondas de *liveness* y *readiness* (`/health` informa del estado de la base de datos y de los endpoints).

---

## 5. Azure Monitor: Application Insights y Log Analytics

| Componente | Qué aporta para DAB y SQL |
|---|---|
| **Application Insights** | Telemetría de **peticiones** REST y GraphQL (duración, código, tamaño), **dependencias** (cada consulta SQL con su duración y resultado), **excepciones**, trazas y **seguimiento distribuido** (encabezado `traceparent`). Se activa con `APPLICATIONINSIGHTS_CONNECTION_STRING` o `runtime.telemetry.application-insights` |
| **Log Analytics** | Repositorio central de logs: los de los contenedores (Container Apps), los *diagnostic settings* de Azure SQL (QueryStoreRuntimeStatistics, Errors, Blocks, Deadlocks, Timeouts) y la auditoría. Se consulta con **KQL** |
| **Métricas de Azure Monitor** | CPU, memoria y réplicas del contenedor; DTU, vCore, almacenamiento y sesiones de Azure SQL |
| **Alertas** | Alertas de métricas (umbral sobre una métrica) y **alertas de búsqueda de logs** (consulta KQL programada) |
| **Workbooks y dashboards** | Visualización combinada |

```kusto
// Salud de la API en las últimas 24 h
requests
| where timestamp > ago(24h)
| summarize Peticiones = count(), MediaMs = avg(duration),
            P95 = percentile(duration, 95),
            PctFallos = countif(success == false) * 100.0 / count()
  by bin(timestamp, 1h)

// Alerta: P95 > 2 s por minuto
requests
| summarize P95 = percentile(duration, 95) by bin(timestamp, 1m)
| where P95 > 2000

// Consultas SQL más lentas lanzadas por DAB
dependencies
| where type == "SQL"
| summarize Llamadas = count(), MediaMs = avg(duration), Fallos = countif(success == false) by target, name
| top 20 by MediaMs desc
```

- *Knowledge check*: alerta cuando el **percentil 95** supera 2 s → **Application Insights con una consulta KQL que usa `percentile()`** sobre la duración. Una alerta sobre la *media* no sirve.
- **Recomendaciones:**
  - Application Insights para la **aplicación o API** y Log Analytics para **centralizar** logs de infraestructura y base de datos.
  - Correlacionar por `operation_Id`.
  - Muestreo (*sampling*) para controlar costes.
  - Retención según la normativa.

---

## 6. Gestionar cambios: patrones orientados a eventos

| Mecanismo | Qué captura | Cómo se consume | Latencia | Cuándo usarlo |
|---|---|---|---|---|
| **Change Tracking (CT)** | **Qué filas** cambiaron (la clave + tipo de operación + versión), **sin valores** | *Pull*: `CHANGETABLE(CHANGES ...)` desde la última versión | Según la frecuencia de consulta | Sincronizar cachés o aplicaciones móviles. Es **requisito** del SQL trigger de Azure Functions. Ligero |
| **Change Data Capture (CDC)** | **Todos los valores** antes y después de cada INSERT, UPDATE o DELETE, leyendo el **log de transacciones** | *Pull*: funciones `cdc.fn_cdc_get_all_changes_<instancia>` y `..._net_changes_...` | Segundos (proceso de captura asíncrono) | ETL incremental, auditoría de valores, replicación a un *data lake* (también la usan Fabric Mirroring y ADF) |
| **Change Event Streaming (CES)** *(preview)* | Cada cambio de fila como **evento CloudEvents** (JSON o Avro) | ***Push*** directo a **Azure Event Hubs** (o Kafka) o a **Fabric Eventstream** | Casi tiempo real, **sin sondeo** | Arquitecturas de eventos y microservicios, alto volumen, varios consumidores |
| **Azure Functions + SQL trigger binding** | Cambios detectados mediante **Change Tracking** (sondeo) | Función que se ejecuta con el lote de cambios (`SqlChange<T>`) | Segundos (`Sql_Trigger_PollingIntervalMs`, 1 s por defecto) | Lógica de código por cambio: notificaciones, **regenerar embeddings**, llamar a APIs |
| **Azure Logic Apps** (conector SQL) | Disparadores *When an item is created / modified* (sondeo; requieren columna identidad o `rowversion`) | Flujo sin código | Según la frecuencia de sondeo | Integraciones sencillas sin código: correo, Teams, SharePoint, etc. |
| **Triggers DML** | Síncrono, en la misma transacción | Código T-SQL | Inmediata, pero **alarga la transacción** | Lógica que debe ser atómica con el cambio. **Evita** llamar a servicios externos desde ellos |

### Change Tracking

```sql
ALTER DATABASE CURRENT SET CHANGE_TRACKING = ON (CHANGE_RETENTION = 2 DAYS, AUTO_CLEANUP = ON);
ALTER TABLE Ventas.Producto ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);

DECLARE @ultima BIGINT = 0;   -- la que guardó el consumidor la vez anterior
SELECT ct.ProductoId, ct.SYS_CHANGE_OPERATION, ct.SYS_CHANGE_VERSION, p.Nombre, p.Precio
FROM CHANGETABLE(CHANGES Ventas.Producto, @ultima) AS ct
LEFT JOIN Ventas.Producto AS p ON p.ProductoId = ct.ProductoId;   -- valores actuales (no los antiguos)
SELECT CHANGE_TRACKING_CURRENT_VERSION();                          -- guardar para la próxima vez
```

### CDC

```sql
EXEC sys.sp_cdc_enable_db;
EXEC sys.sp_cdc_enable_table @source_schema = N'Ventas', @source_name = N'Pedido',
     @role_name = NULL, @supports_net_changes = 1;

DECLARE @desde BINARY(10) = sys.fn_cdc_get_min_lsn('Ventas_Pedido'),
        @hasta BINARY(10) = sys.fn_cdc_get_max_lsn();
SELECT * FROM cdc.fn_cdc_get_all_changes_Ventas_Pedido(@desde, @hasta, N'all update old');
-- __$operation: 1 = delete, 2 = insert, 3 = valor anterior al update, 4 = valor posterior al update
```

En Azure SQL Database, CDC requiere vCore o DTU S3 o superior, y el planificador de CDC sustituye al SQL Agent.

### Change Event Streaming (sintaxis real de la documentación)

```sql
-- (En SQL Server 2025 y mientras sea preview: ALTER DATABASE SCOPED CONFIGURATION SET PREVIEW_FEATURES = ON)
CREATE MASTER KEY ENCRYPTION BY PASSWORD = '<contraseña robusta>';
CREATE DATABASE SCOPED CREDENTIAL CredEventHubs WITH IDENTITY = 'Managed Identity';
-- (alternativa: IDENTITY = '<nombre de la directiva SAS>', SECRET = '<clave>')

EXEC sys.sp_enable_event_stream;

EXEC sys.sp_create_event_stream_group
     @stream_group_name      = N'GrupoPedidos',
     @destination_type       = N'AzureEventHubs',          -- o N'AzureEventHubsApacheKafka'
     @destination_location   = N'mi-ns.servicebus.windows.net:9093/pedidos',
     @destination_credential = CredEventHubs,
     @max_message_size_kb    = 1024,
     @partition_key_scheme   = N'None';                    -- None (round robin) | StreamGroup | Table | Column

EXEC sys.sp_add_object_to_event_stream_group N'GrupoPedidos', N'Ventas.Pedido';

-- Administración
EXEC sys.sp_help_change_feed_table @source_schema = N'Ventas', @source_name = N'Pedido';
EXEC sys.sp_remove_object_from_event_stream_group N'GrupoPedidos', N'Ventas.Pedido';
EXEC sys.sp_drop_event_stream_group N'GrupoPedidos';
EXEC sys.sp_disable_event_stream;
```

**Detalles de CES:**

- Está en **preview** en SQL Server 2025, Azure SQL Database, MI y SQL database in Fabric.
- Una tabla solo puede pertenecer a **un** grupo.
- Solo funciona desde la réplica **primaria** con escritura.
- No admite `SWITCH PARTITION` en tablas con CES ni emite eventos DDL.
- La identidad necesita el rol **Azure Event Hubs Data Sender**.
- El protocolo **AMQP** queda obsoleto a partir del 15/08/2026: usa Kafka (puerto **9093**).

> ⚠️ El módulo de Learn muestra una sintaxis simplificada (`CREATE EVENT STREAMING GROUP ...`) que **no existe** en T-SQL. La implementación real usa los procedimientos `sys.sp_*event_stream*` anteriores. Si el examen la muestra, reconoce el concepto (grupo de streaming → destino Event Hubs → tablas).

### Azure Functions con SQL trigger binding (C#, modelo aislado)

```csharp
[Function("ProductoCambiado")]
public static async Task Run(
    [SqlTrigger("[Ventas].[Producto]", "SqlConnectionString")] IReadOnlyList<SqlChange<Producto>> cambios,
    FunctionContext ctx)
{
    foreach (var c in cambios)
    {
        // c.Operation: Insert | Update | Delete ; c.Item: valores actuales de la fila
        // p. ej., recalcular el embedding del producto y guardarlo con un output binding [SqlOutput]
    }
}
```

**Requisitos y funcionamiento:**

- **Change Tracking** activado en la base de datos y en la tabla.
- La función crea tablas de *leases* en el esquema **`az_func`** para coordinar varias instancias.
- Se configura con `Sql_Trigger_PollingIntervalMs` y `Sql_Trigger_MaxBatchSize`.
- La identidad de la función necesita permisos sobre la tabla y la base de datos (`VIEW CHANGE TRACKING`, crear el esquema `az_func`, etc.).

### ¿Cuál elijo?

- "**Sin sondeo**, a Event Hubs, muchos consumidores, tiempo casi real" → **CES**.
- "**Valores anteriores y nuevos**, auditoría o ETL incremental" → **CDC**.
- "Solo saber **qué filas** cambiaron, ligero" → **Change Tracking**.
- "Ejecutar **código** (por ejemplo, regenerar embeddings) cuando cambie una fila" → **Azure Functions + SQL trigger** (que usa Change Tracking).
- "Flujo **sin código** que avise por correo o Teams" → **Logic Apps**.
- "Debe ocurrir **en la misma transacción**" → **trigger DML**.

---

## Trampas típicas del examen

1. La cadena de conexión en DAB va con `@env('...')`, nunca en claro ni en "Base64".
2. Solo lectura = permisos con **solo `read`**. Procedimientos = acción **`execute`**. Vistas = **`key-fields`** obligatorio.
3. Paginación REST: `$first` y `$after`. GraphQL: `first`, `after`, `hasNextPage` y `endCursor`. Filtros REST con OData `$filter=... gt ...`.
4. Procedimiento que modifica datos en GraphQL → `"operation": "mutation"`.
5. Las relaciones son solo de **GraphQL**. Muchos a muchos con `linking.object`.
6. Producción con identidad administrada y autoescalado → **Container Apps**.
7. P95 de latencia → **Application Insights + KQL `percentile()`**.
8. CES = *push* a Event Hubs o Fabric Eventstream (CloudEvents). CDC = valores antes y después desde el log. CT = solo claves y versión.
9. El SQL trigger de Azure Functions **requiere Change Tracking**.
10. Introspección de GraphQL desactivada en producción (`host.mode: production`).

## Documentación

- [Data API builder: visión general](https://learn.microsoft.com/en-us/azure/data-api-builder/overview) · [Configuración](https://learn.microsoft.com/en-us/azure/data-api-builder/configuration/) · [CLI](https://learn.microsoft.com/en-us/azure/data-api-builder/command-line/)
- [REST](https://learn.microsoft.com/en-us/azure/data-api-builder/concept/rest/overview) · [GraphQL](https://learn.microsoft.com/en-us/azure/data-api-builder/concept/graphql/overview) · [Relaciones](https://learn.microsoft.com/en-us/azure/data-api-builder/concept/graphql/relationships) · [Caché](https://learn.microsoft.com/en-us/azure/data-api-builder/concept/cache/level-1)
- [Desplegar en Container Apps](https://learn.microsoft.com/en-us/azure/data-api-builder/deployment/azure-container-apps) · [Static Web Apps database connections](https://learn.microsoft.com/en-us/azure/static-web-apps/database-overview)
- [Application Insights](https://learn.microsoft.com/en-us/azure/azure-monitor/app/app-insights-overview) · [Log Analytics](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/log-analytics-overview)
- [Change Event Streaming](https://learn.microsoft.com/en-us/sql/relational-databases/track-changes/change-event-streaming/overview) · [CDC](https://learn.microsoft.com/en-us/sql/relational-databases/track-changes/about-change-data-capture-sql-server) · [Change Tracking](https://learn.microsoft.com/en-us/sql/relational-databases/track-changes/about-change-tracking-sql-server)
- [Azure Functions SQL trigger](https://learn.microsoft.com/en-us/azure/azure-functions/functions-bindings-azure-sql-trigger) · [Conector SQL de Logic Apps](https://learn.microsoft.com/en-us/connectors/sql/)
