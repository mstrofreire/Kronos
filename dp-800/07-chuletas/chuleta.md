# Chuleta DP-800 · repaso del último día

> Lo imprescindible en una página larga. Para el detalle, ver [02-notas](../02-notas/). Sintaxis comprobada con la documentación de diciembre de 2026.

## 0. El examen en 6 líneas

- **700/1000** para aprobar · **120 min** · unas 50 preguntas (no oficial) + **caso práctico** · en español · se renueva gratis cada año.
- Pesos: **D1** Diseñar y desarrollar 35–40 % · **D2** Seguridad, rendimiento y despliegue 35–40 % · **D3** IA 25–30 %.
- Learn está disponible durante el examen, pero el tiempo cuenta: úsalo solo para dudas puntuales de sintaxis.
- Lee **el último párrafo** del enunciado primero (qué te piden), luego los requisitos: *minimizar coste*, *sin cambios de código*, *mínimo privilegio*, *menor esfuerzo administrativo*.
- En las preguntas de "¿cumple el objetivo? Sí/No" no se puede volver atrás.
- Ver la [ficha del examen](../00-examen/ficha-del-examen.md) y las [trampas](../03-practica/trampas-y-tecnica-de-examen.md).

---

## D1 · Diseñar y desarrollar

### Tablas e índices: ¿qué uso cuando...?

| Necesidad | Solución |
|---|---|
| Historial automático de cambios y "¿cómo estaba el 1 de marzo?" | **Tabla temporal**: `PERIOD FOR SYSTEM_TIME (ValidFrom, ValidTo)` + `WITH (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.XHist))` → `FOR SYSTEM_TIME AS OF '2026-03-01'` |
| Demostrar que nadie ha manipulado los datos | **Ledger**: `WITH (LEDGER = ON)` (actualizable) o `WITH (LEDGER = ON (APPEND_ONLY = ON))` (solo inserciones) |
| Muchas inserciones con poca latencia | **In-Memory OLTP** (`MEMORY_OPTIMIZED = ON`) + procedimientos compilados de forma nativa |
| Analítica sobre millones de filas | Índice **columnstore** (agrupado o no agrupado) |
| Consultas sobre un subconjunto (`WHERE Estado = 'Activo'`) | Índice **filtrado** |
| Evitar *Key Lookup* | Índice con `INCLUDE (...)` (cubriente) |
| Relaciones muchos a muchos o rutas | **Tablas de grafo** `AS NODE` / `AS EDGE` + `MATCH(a-(e)->b)`, `SHORTEST_PATH` |
| Datos semiestructurados | Tipo **`json`** + `CREATE JSON INDEX ix ON t(col) FOR ('$.ruta')` |
| Embeddings | Tipo **`vector(n)`** (máx. 1998 dimensiones, float32) |
| Números consecutivos compartidos entre tablas | `SEQUENCE` (`IDENTITY` es por tabla) |
| Tablas enormes con archivado por fechas | **Particionado**: función + esquema de partición, `SWITCH` |

### Programación

- **Vista indexada:** `WITH SCHEMABINDING` + índice clúster único. **Vista actualizable:** una sola tabla base afectada.
- **Funciones:** escalar (cuidado con el rendimiento; *inlining*), **TVF inline** (la mejor), TVF multisentencia (estimaciones pobres).
- **Procedimiento tipo:** `SET NOCOUNT ON; SET XACT_ABORT ON;` + `BEGIN TRY ... BEGIN TRAN ... COMMIT ... END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH`.
- `THROW` relanza el error original (sin paréntesis ni parámetros dentro de `CATCH`). `RAISERROR` es el antiguo.
- **Triggers:** `AFTER` (tablas `inserted` y `deleted`) o `INSTEAD OF` (vistas). `UPDATE(col)` es TRUE en todas las columnas al insertar.

### T-SQL avanzado

```sql
-- Ventanas
SUM(Importe) OVER (PARTITION BY ClienteId ORDER BY Fecha ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
LAG(Importe, 1, 0) OVER (ORDER BY Fecha)          -- anterior; LEAD = siguiente
ROW_NUMBER() / RANK() (con huecos) / DENSE_RANK() (sin huecos) / NTILE(4)

-- JSON (2025)
JSON_OBJECT('id': Id, 'nombre': Nombre)           -- objeto
JSON_ARRAY(1, 'a', NULL ABSENT ON NULL)
JSON_ARRAYAGG(Nombre ORDER BY Nombre)             -- agrega filas en un array
JSON_OBJECTAGG(Clave: Valor)
JSON_CONTAINS(@j, 'dd', '$.c.ce[*]')              -- 1/0/NULL
JSON_VALUE(@j, '$.a')  -- escalar · JSON_QUERY(@j, '$.b') -- objeto o array
OPENJSON(@j) WITH (Id int '$.id', Tags nvarchar(max) '$.tags' AS JSON)
FOR JSON PATH, WITHOUT_ARRAY_WRAPPER               -- sin corchetes

-- Regex (RE2, compatibilidad 170)
WHERE REGEXP_LIKE(Email, '^[^@]+@[^@]+\.[a-z]{2,}$', 'i')   -- booleano, sin "= 1"
REGEXP_REPLACE(Tel, '[^0-9]', '') · REGEXP_SUBSTR · REGEXP_INSTR · REGEXP_COUNT
REGEXP_MATCHES(...) / REGEXP_SPLIT_TO_TABLE(...)   -- funciones de tabla

-- Fuzzy (GA)
EDIT_DISTANCE('Smith','Smyth')            -- 1 (Damerau-Levenshtein; 0 = iguales)
EDIT_DISTANCE_SIMILARITY(a, b)            -- 0–100
JARO_WINKLER_SIMILARITY(a, b)             -- 0–100, ideal para nombres cortos
JARO_WINKLER_DISTANCE(a, b)               -- distancia (0 = iguales, según la doc)
```

### Herramientas de IA

- **GitHub Copilot** en VS Code (extensión MSSQL) y en **SSMS 22** (carga de trabajo *AI Assistance*). **Copilot en Fabric** para SQL database.
- **Instrucciones del repo:** `.github/copilot-instructions.md`. **Prompts reutilizables:** `.github/prompts/*.prompt.md`.
- **MCP:** `.vscode/mcp.json` → `{"servers": {"x": {"type": "http", "url": "https://.../mcp"}}}`. Secretos con `inputs` (`promptString`, `password: true`).
- **SQL MCP Server** = Data API builder con el endpoint `/mcp`. **Data agent de Fabric** publicado como servidor MCP.
- **Seguridad:** mínimo privilegio para la conexión del agente, revisar siempre el SQL generado y no poner secretos en el fichero.

---

## D2 · Seguridad, rendimiento y despliegue

### Seguridad: requisito → control

| Requisito | Control |
|---|---|
| Ni el DBA puede ver el dato; la app sí | **Always Encrypted** (CMK en Key Vault + CEK). **Determinista** = igualdad, JOIN y GROUP BY (intercalación BIN2). **Aleatorio** = más seguro, sin búsquedas (salvo con *enclaves*) |
| Cifrado en reposo de todo | **TDE** (por defecto en Azure SQL) |
| Ocultar parte del dato a ciertos usuarios | **DDM**: `ALTER COLUMN Email ADD MASKED WITH (FUNCTION = 'email()')`, `partial(0,"XXX-",4)`, `default()`, `random(1,100)`. Excepción: `GRANT UNMASK`. DDM **no** es cifrado |
| Cada cliente ve solo sus filas | **RLS**: función inline con `SCHEMABINDING` + `CREATE SECURITY POLICY ... ADD FILTER PREDICATE ... ADD BLOCK PREDICATE ... AFTER INSERT` + `sp_set_session_context @key=N'TenantId', @value=42, @read_only=1` |
| Sin contraseñas | **Identidad administrada** + `CREATE USER [app] FROM EXTERNAL PROVIDER` + `Authentication=Active Directory Managed Identity` |
| Credencial para modelos externos | `CREATE DATABASE SCOPED CREDENTIAL [https://x.openai.azure.com/] WITH IDENTITY = 'Managed Identity', SECRET = '{"resourceid":"https://cognitiveservices.azure.com"}'` + rol **Cognitive Services OpenAI User** |
| Auditoría que no se pueda borrar | Auditoría a **Blob inmutable**. Para consultar con KQL: Log Analytics |
| Permisos | Por **rol** y **esquema**. **DENY gana** a GRANT. `EXECUTE` en procedimientos en lugar de permisos sobre tablas |
| Endpoints REST, GraphQL y MCP | Autenticación de Entra ID, permisos por rol en DAB, `fields.exclude`, políticas, límite de profundidad de GraphQL |

### Rendimiento

- **Niveles:** General Purpose (coste), **Business Critical** (< 2 ms, réplica de lectura gratis), **Hyperscale** (hasta 128 TB, escala rápida, *serverless* con auto-pause en preview).
- **RCSI** activado por defecto en Azure SQL DB: los lectores no bloquean a los escritores. **SNAPSHOT** → conflicto de actualización **3960**.
- **Bloqueos:** `sys.dm_exec_requests` (`blocking_session_id`). El *head blocker* tiene `blocking_session_id = 0` pero bloquea a otros. **Deadlock** = error **1205** → reintentar. Diagnóstico con el evento extendido `xml_deadlock_report`.
- **Query Store:** detectar regresiones y **forzar un plan** (`sp_query_store_force_plan`) sin tocar el código.
- **Planes:** *Key Lookup* → `INCLUDE`. *Scan* con predicado no sargable → reescribir. Estimaciones malas → estadísticas. *Parameter sniffing* → `OPTION (RECOMPILE)`, `OPTIMIZE FOR` o PSP.
- **DMV útiles:** `sys.dm_exec_query_stats`, `sys.dm_db_missing_index_details`, `sys.dm_os_wait_stats`, `sys.dm_db_index_physical_stats`.

### CI/CD con SQL Database Projects

```text
.sqlproj SDK-style (<Project Sdk="Microsoft.Build.Sql">) ─dotnet build─▶ .dacpac ─SqlPackage /Action:Publish─▶ BD
```

- **SqlPackage:** `Publish` (despliega), `Script` (genera el script), `DeployReport` (qué cambiará), `DriftReport` (cambios hechos fuera del proyecto), `Extract` (BD → dacpac).
- **Un** PreDeploy y **un** PostDeploy. Los datos de referencia van en PostDeploy con `MERGE` idempotente e includes `:r`.
- **Deriva** (hotfix aplicado en producción) → **Schema Compare** / `DriftReport`.
- **GitHub Actions:** `azure/login@v2` (OIDC, sin secretos) → `azure/sql-action@v2.3` (dacpac, sqlproj o sql; crea una regla de firewall temporal). **Entornos** con revisores obligatorios + protección de ramas + CODEOWNERS. Secretos en **Key Vault** o en secretos del entorno.
- **Pruebas unitarias SSDT:** condiciones Row Count / Scalar Value / Expected Schema. Pruebas negativas con `[ExpectedSqlException]`.
- ⚠️ El **índice vectorial no se despliega con DACPAC**: créalo en un script posterior al despliegue.

### Integración: Data API builder y eventos

```bash
dab init --database-type mssql --connection-string "@env('SQL_CONN')" --host-mode development
dab add Producto --source dbo.Producto --permissions "anonymous:read"
dab add VistaVentas --source dbo.vw_Ventas --source.type view --source.key-fields "Id" --permissions "authenticated:read"
dab add Buscar --source Api.usp_Buscar --source.type stored-procedure --permissions "authenticated:execute"
dab start
```

- REST en `/api`, GraphQL en `/graphql`, MCP en `/mcp`. Paginación `$first`/`$after`, filtros `$filter=Precio gt 100`, claves `/api/Producto/Id/5`.
- **Vista** → `key-fields` obligatorio. **Procedimiento** → acción `execute`. **Solo lectura** → solo la acción `read`. Secretos con `@env()` o Key Vault.
- **Despliegue:** Azure Container Apps (imagen `mcr.microsoft.com/azure-databases/data-api-builder`) con identidad administrada. Monitorización con Application Insights (`APPLICATIONINSIGHTS_CONNECTION_STRING`) y KQL (`percentile(duration, 95)`).
- DAB 2.0: `autoentities` y `DAB_CONNSTRING`.

| Patrón de cambios | Cuándo |
|---|---|
| **Change Tracking** | Saber **qué filas** cambiaron (sin valores) y sincronizar. Lo necesita el **trigger SQL de Azure Functions** |
| **CDC** | Historial completo de cambios con valores anteriores y posteriores (ETL) |
| **CES** (Change Event Streaming) | Emitir cada cambio como evento (CloudEvents) a **Event Hubs / Kafka** casi en tiempo real: `sp_enable_event_stream` → `sp_create_event_stream_group` → `sp_add_object_to_event_stream_group` |
| **Trigger** | Lógica síncrona en la misma transacción (cuidado con las llamadas lentas) |

---

## D3 · IA en la base de datos

### Modelos y embeddings

```sql
CREATE EXTERNAL MODEL IA.ModeloEmb WITH (
    LOCATION = 'https://x.cognitiveservices.azure.com/openai/deployments/emb/embeddings?api-version=2024-02-01',
    API_FORMAT = 'Azure OpenAI',      -- 'OpenAI' | 'Ollama' | 'ONNX Runtime'
    MODEL_TYPE = EMBEDDINGS,
    MODEL = 'text-embedding-3-small',
    CREDENTIAL = [https://x.cognitiveservices.azure.com/],
    PARAMETERS = '{"dimensions":1536}');
GRANT EXECUTE ON EXTERNAL MODEL::IA.ModeloEmb TO RolApp;

UPDATE p SET Embedding = AI_GENERATE_EMBEDDINGS(p.Texto USE MODEL IA.ModeloEmb) FROM dbo.Producto p;

SELECT c.chunk, c.chunk_order
FROM dbo.Doc d
CROSS APPLY AI_GENERATE_CHUNKS(SOURCE = d.Texto, CHUNK_TYPE = FIXED, CHUNK_SIZE = 500, OVERLAP = 10) c;  -- OVERLAP en %
```

- Solo **HTTPS**. Permisos `CREATE EXTERNAL MODEL` / `ALTER ANY EXTERNAL MODEL`. `sp_configure 'external rest endpoint enabled', 1` (ya activo en Azure SQL y Fabric).
- **Mismo modelo y dimensiones** para los documentos y la pregunta. Si cambias de modelo, **regenera todos** los embeddings (y el índice).
- Vectoriza el texto con significado (nombre, descripción); no el precio, el stock ni datos personales.
- **Mantener embeddings:** trigger, Change Tracking + Azure Functions, CES, CDC, Logic Apps o un trabajo por lotes con una columna `NecesitaEmbedding`.

### Búsqueda

| Tipo | Sintaxis | Cuándo |
|---|---|---|
| Palabras clave | Full-text: `CONTAINS(col, 'FORMSOF(INFLECTIONAL, correr)')`, `FREETEXT`, `CONTAINSTABLE` / `FREETEXTTABLE` (con `RANK`) | Términos exactos, códigos, nombres propios |
| **Exacta (ENN)** | `ORDER BY VECTOR_DISTANCE('cosine', Embedding, @qv)` | Tablas pequeñas, resultado exacto |
| **Aproximada (ANN)** | `CREATE VECTOR INDEX ix ON t(Embedding) WITH (METRIC = 'cosine', TYPE = 'DiskANN');` + `SELECT TOP (10) WITH APPROXIMATE ... FROM VECTOR_SEARCH(TABLE = t AS a, COLUMN = Embedding, SIMILAR_TO = @qv, METRIC = 'cosine') AS s ORDER BY s.distance` | Muchas filas (p. ej., 500 000) |
| **Híbrida** | Full-text + vectorial combinados con **RRF**: `Σ 1/(k + rank)`, **k = 60** | Lo mejor de ambas. RRF combina **posiciones**, sin normalizar puntuaciones |

- **Métricas:** coseno (0–2, 0 = idénticos), euclídea (0–∞), `dot` (producto escalar negativo). Normaliza con `VECTOR_NORMALIZE(v, 'norm2')`.
- Índice vectorial: **≥ 100 filas** con vector (si no, Msg 42266), sin particionar, solo orden ascendente por distancia. **GA** en Azure SQL, MI y Fabric; **preview** en SQL Server 2025 (`PREVIEW_FEATURES = ON`). `TOP_N` está obsoleto (Msg 42274).
- **Evaluar:** precisión, *recall* y **MRR** con un conjunto de preguntas de referencia.

### RAG en T-SQL

1. **Vectorizar la pregunta** (`AI_GENERATE_EMBEDDINGS`).
2. **Recuperar** los top-k (vectorial o híbrida), con filtros y RLS.
3. **Construir el contexto** en JSON (`FOR JSON PATH`) y el prompt (instrucciones del sistema + contexto + pregunta, y pedir que cite la fuente o diga "no lo sé").
4. **Llamar al modelo:**

```sql
EXEC sp_invoke_external_rest_endpoint
     @url = N'https://x.openai.azure.com/openai/deployments/gpt/chat/completions?api-version=2024-10-21',
     @method = 'POST', @credential = [https://x.openai.azure.com/],
     @payload = @payload, @response = @resp OUTPUT;
SELECT JSON_VALUE(@resp, '$.result.choices[0].message.content');
```

5. **Devolver** la respuesta con citas y guardar el historial. Permiso necesario: `EXECUTE ANY EXTERNAL ENDPOINT`. Reintentos ante 429 (*throttling*).

---

## Números y códigos que conviene recordar

| Valor | Significado |
|---|---|
| 700 | Nota de aprobado (de 1000) |
| 1998 | Dimensiones máximas de `vector` |
| 1536 | Dimensiones de `text-embedding-3-small` (por defecto) |
| 0–2 | Rango de la distancia coseno |
| 60 | k habitual en RRF |
| 100 | Filas mínimas para crear un índice vectorial |
| 0–50 | Rango de `OVERLAP` (%) en `AI_GENERATE_CHUNKS` |
| 170 | Nivel de compatibilidad de SQL Server 2025 (regex, chunks) |
| 1205 | Deadlock |
| 3960 | Conflicto de actualización con SNAPSHOT |
| 42266 / 42274 | Índice vectorial con pocas filas / `TOP_N` con un índice de la versión actual |
| 9093 | Puerto Kafka de Event Hubs (CES) |
