# Simulacro de examen DP-800 (50 preguntas)

> **Instrucciones**
>
> - Reserva **100 minutos** sin interrupciones. El examen real dura 120 e incluye más tipos de interacción.
> - No consultes los apuntes. Anota tus respuestas en una hoja y corrige con el **solucionario** del final.
> - Reparto: Dominio 1 ≈ 19, Dominio 2 ≈ 19, Dominio 3 ≈ 12 (incluido un **caso práctico** de 6 preguntas).
> - **Referencia orientativa:** ≥ 80 % (40/50) indica que estás preparado. Entre 70 y 80 %, repasa los fallos. Por debajo del 70 %, vuelve a los apuntes. La puntuación real es escalada (700/1000) y no equivale exactamente a un porcentaje.
> - Preguntas **originales**, no extraídas del examen.

---

## Parte 1 · Preguntas independientes

**1.** Necesitas almacenar el historial de cambios de precios para responder "¿qué precio tenía el artículo X el 3 de marzo?", con el mínimo código. ¿Qué usas?
A) Trigger de auditoría · B) Tabla temporal *system-versioned* · C) CDC · D) Ledger *append-only*

**2.** Tienes `CREATE PARTITION FUNCTION pf(date) AS RANGE RIGHT FOR VALUES ('2026-01-01','2026-07-01')`. ¿Cuántas particiones hay y en cuál cae `'2026-07-01'`?
A) 2 particiones; la 2 · B) 3 particiones; la 3 · C) 3 particiones; la 2 · D) 4 particiones; la 3

**3.** Una FK `Pedido.ClienteId → Cliente.ClienteId` hace lentos los borrados de clientes. ¿Qué falta casi seguro?
A) `ON DELETE CASCADE` · B) Un índice sobre `Pedido.ClienteId` · C) Un trigger INSTEAD OF · D) Una restricción CHECK

**4.** ¿Qué tipo de índice se recomienda para una tabla OLTP que además necesita informes analíticos en tiempo real sobre los mismos datos?
A) Clustered columnstore · B) Nonclustered columnstore sobre la tabla rowstore · C) Índice hash · D) Índice filtrado

**5.** Elige la sentencia que crea una tabla de grafo de aristas que solo puede conectar `Cliente` con `Producto`.
A) `CREATE TABLE Compro (CONSTRAINT ec CONNECTION (Cliente TO Producto)) AS EDGE`
B) `CREATE TABLE Compro (FOREIGN KEY ...) AS NODE`
C) `CREATE EDGE Compro FROM Cliente TO Producto`
D) `CREATE TABLE Compro AS GRAPH (Cliente, Producto)`

**6.** Una consulta debe devolver, por cada categoría, el producto más caro (sin empates). ¿Qué patrón es correcto?
A) `GROUP BY Categoria` + `MAX(Precio)` + `SELECT Nombre`
B) CTE con `ROW_NUMBER() OVER (PARTITION BY Categoria ORDER BY Precio DESC)` y filtro `rn = 1`
C) `RANK()` en el `WHERE`
D) `DISTINCT TOP 1`

**7.** ¿Qué devuelve `REGEXP_COUNT('a1b22c333', '[0-9]+')`?
A) 6 · B) 3 · C) 1 · D) 9

**8.** ¿Qué función extrae el **dominio** de un email usando un grupo de captura?
A) `REGEXP_LIKE` · B) `REGEXP_SUBSTR(email, '@(.+)$', 1, 1, 'i', 1)` · C) `REGEXP_COUNT` · D) `STRING_SPLIT`

**9.** `JSON_VALUE(@j, '$.items')` devuelve NULL aunque `items` existe y es un array. ¿Por qué?
A) Hace falta el modo `strict` · B) `JSON_VALUE` solo devuelve escalares; para arrays se usa `JSON_QUERY` · C) El array está vacío · D) Falta `ISJSON`

**10.** Quieres obtener `[{"id":1,"lineas":[...]}]` agregando las líneas de cada pedido en una sola consulta con `GROUP BY` (SQL Server 2025). ¿Qué función agrega las filas en un array?
A) `STRING_AGG` · B) `JSON_ARRAYAGG` · C) `OPENJSON` · D) `JSON_MODIFY`

**11.** ¿Qué valor devuelve `EDIT_DISTANCE('gato', 'pato')`?
A) 0 · B) 1 · C) 75 · D) 0,25

**12.** Un procedimiento con `SET XACT_ABORT ON` y `TRY...CATCH` falla dentro de una transacción. En el CATCH, ¿qué comprobación garantiza que se puede hacer ROLLBACK?
A) `IF @@ERROR <> 0` · B) `IF XACT_STATE() <> 0` · C) `IF @@ROWCOUNT = 0` · D) `IF ERROR_SEVERITY() > 10`

**13.** Tras `THROW 50001, 'Saldo insuficiente', 1;` la sentencia anterior no termina en `;`. ¿Qué ocurre?
A) Nada · B) Error de sintaxis o interpretación incorrecta: la sentencia anterior a `THROW` debe terminar en `;` · C) Se convierte en RAISERROR · D) Se ignora el THROW

**14.** ¿Cuál es la principal ventaja de una inline TVF frente a una multi-statement TVF?
A) Admite varias sentencias · B) El optimizador la expande y usa estadísticas reales · C) Permite modificar datos · D) Se compila de forma nativa

**15.** ¿Qué objeto usarías para **impedir** que se ejecute `DROP TABLE` en una base de datos y registrar quién lo intentó?
A) Trigger DML AFTER DELETE · B) Trigger DDL `ON DATABASE FOR DROP_TABLE` · C) RLS · D) Auditoría a Blob

**16.** ¿Dónde debe estar el fichero que define los servidores MCP de un *workspace* de VS Code para todo el equipo?
A) `.github/mcp.json` · B) `.vscode/mcp.json` · C) `mcp.config` en la raíz · D) `settings.json` del usuario

**17.** Quieres que Copilot genere SIEMPRE los procedimientos con `SET NOCOUNT ON`, `TRY...CATCH` y el prefijo `usp_`, para todos los desarrolladores del repositorio. ¿Qué creas?
A) `.github/copilot-instructions.md` · B) Un prompt manual en cada sesión · C) `.vscode/mcp.json` · D) Un fichero CODEOWNERS

**18.** ¿Qué afirmación sobre la seguridad de MCP es **correcta**?
A) Conviene dar `db_owner` al servidor MCP para que tenga más contexto
B) Usa cuentas de **mínimo privilegio** (por ejemplo, solo lectura del esquema) y entornos de desarrollo o test
C) Las credenciales deben ir en `copilot-instructions.md`
D) MCP cifra los datos de extremo a extremo y por eso da igual el entorno

**19.** ¿Qué ocurre si insertas un JSON mal formado en una columna de tipo `json`?
A) Se guarda como texto · B) Se produce un error porque el tipo valida el documento · C) Se guarda NULL · D) Se convierte en un array vacío

**20.** ¿Qué control **no** impide que un DBA con `db_owner` vea los salarios en claro?
A) Always Encrypted · B) Always Encrypted con enclaves · C) **Dynamic Data Masking** · D) Cifrado en el cliente por la aplicación

**21.** ¿Qué dos elementos componen RLS? (Elige dos.)
A) Función inline con valores de tabla · B) `CREATE SECURITY POLICY` · C) `ADD MASKED WITH` · D) `GRANT UNMASK` · E) Certificado

**22.** Una función de Azure (identidad administrada asignada por el usuario `id-ingesta`) debe insertar en `Staging.Eventos` y nada más. ¿Qué haces en la base de datos?
A) `CREATE LOGIN` con contraseña · B) `CREATE USER [id-ingesta] FROM EXTERNAL PROVIDER; GRANT INSERT ON Staging.Eventos TO [id-ingesta];` · C) `ALTER ROLE db_owner ADD MEMBER [id-ingesta]` · D) Añadirla como administrador de Entra del servidor

**23.** ¿Qué combinación permite analizar la auditoría de Azure SQL con KQL y alertas casi en tiempo real?
A) Blob Storage · B) **Log Analytics** · C) Event Hubs sin consumidor · D) Fichero local

**24.** Una base de datos en Azure SQL tiene picos de CPU impredecibles y periodos largos inactivos. ¿Qué configuración de cómputo es más rentable?
A) Aprovisionado con el máximo de vCores · B) Serverless con mínimo y máximo de vCores y auto-pausa · C) Business Critical · D) DTU Premium

**25.** ¿Cuál de estos fenómenos **sí** puede ocurrir en READ COMMITTED SNAPSHOT?
A) Lecturas sucias · B) Lecturas no repetibles dentro de la misma transacción · C) Que un lector bloquee a un escritor · D) Ninguno

**26.** El informe *Regressed Queries* de Query Store muestra una consulta con un plan nuevo mucho peor. ¿Qué opción **automática** evita estas regresiones en el futuro?
A) `AUTOMATIC_TUNING (FORCE_LAST_GOOD_PLAN = ON)` · B) `OPTIMIZE_FOR_AD_HOC_WORKLOADS` · C) `MAXDOP = 1` · D) `READ_COMMITTED_SNAPSHOT OFF`

**27.** ¿Qué DMV muestra el consumo de CPU, E/S de datos y log de una base de datos de Azure SQL cada 15 segundos?
A) `sys.dm_os_wait_stats` · B) `sys.dm_db_resource_stats` · C) `sys.dm_exec_sessions` · D) `sys.query_store_plan`

**28.** El plan real muestra "Estimated Rows: 1, Actual Rows: 480.000" en una tabla variable. ¿Qué mejora es más probable?
A) Cambiar a una tabla temporal `#temp` (que tiene estadísticas) · B) Añadir `NOLOCK` · C) Reducir MAXDOP · D) Reconstruir el índice clustered

**29.** Se produce un interbloqueo entre dos sesiones. ¿Qué recibe la víctima y qué debe hacer la aplicación?
A) Error 3960; ignorarlo · B) Error **1205**; reintentar la transacción · C) Error 18456; cambiar la contraseña · D) Timeout; aumentar `@timeout`

**30.** Antes de desplegar en producción quieres ver un **resumen XML** de las operaciones (incluidas posibles pérdidas de datos). ¿Qué acción usas?
A) `/Action:DeployReport` · B) `/Action:Extract` · C) `/Action:Export` · D) `/Action:Publish`

**31.** Un proyecto SDK-style incluye automáticamente todos los `.sql`. ¿Cómo excluyes del modelo un script de datos que solo se incluye con `:r`?
A) Borrándolo · B) `<Build Remove="Scripts\Datos\*.sql" />` (y `<None Include=...>`) en el `.sqlproj` · C) Renombrándolo a `.txt` · D) Con `.gitignore`

**32.** ¿Qué fichero hace que los cambios en `/Ventas/Seguridad/` requieran la revisión del equipo de seguridad en las PR?
A) `.github/CODEOWNERS` · B) `copilot-instructions.md` · C) `dab-config.json` · D) `.gitattributes`

**33.** Un despliegue con SqlPackage se detiene con "*The schema update is terminating because data loss might occur*". ¿Qué propiedad lo provoca?
A) `DropObjectsNotInSource` · B) `BlockOnPossibleDataLoss=True` · C) `GenerateSmartDefaults` · D) `IncludeTransactionalScripts`

**34.** En Azure DevOps, ¿qué impide que un pipeline lanzado desde una rama `feature/*` use la *service connection* de producción?
A) Un *branch control check* en la *service connection* · B) CODEOWNERS · C) Un trigger `pr:` · D) Una variable secreta

**35.** En DAB quieres que los *claims* del usuario lleguen a `SESSION_CONTEXT` para aplicar RLS. ¿Qué opción activas?
A) `"set-session-context": true` en `data-source.options` · B) `"allow-introspection": true` · C) `"mode": "development"` · D) `"cache": { "enabled": true }`

**36.** Quieres reducir la carga de la base de datos para un catálogo que cambia una vez al día y se consulta miles de veces por minuto mediante DAB. ¿Qué configuras?
A) `"cache": { "enabled": true, "ttl-seconds": 300 }` en la entidad · B) `depth-limit` · C) `request-body-strict` · D) `key-fields`

**37.** En GraphQL (DAB), los clientes deben consultar pedidos con su cliente en una sola petición. ¿Qué defines?
A) Una relación `"cardinality": "one"` de `Pedido` a `Cliente` en `relationships` · B) Una vista con un JOIN obligatoriamente · C) Un procedimiento con dos conjuntos de resultados · D) CORS

**38.** ¿Qué mecanismo de captura de cambios registra **qué filas** cambiaron sin guardar los valores, con mínimo coste?
A) CDC · B) **Change Tracking** · C) CES · D) Ledger

---

## Parte 2 · Caso práctico: *Contoso Outdoor*

> **Contexto.** Contoso Outdoor vende material de montaña online en España, Portugal y Francia.
>
> **Entorno actual**
> - Azure SQL Database (General Purpose, 8 vCores, compatibilidad 170) con las tablas `Producto` (45.000 filas), `Resena` (1,2 millones), `Pedido` y `Cliente`.
> - Las descripciones y las reseñas están en **español, portugués y francés**.
> - Una aplicación web .NET en Azure App Service se conecta hoy con un **login SQL** cuya contraseña está en `appsettings.json`.
>
> **Requisitos**
> 1. **Buscador:** los clientes escriben consultas como "mochila ligera para travesías de varios días con lluvia" o referencias exactas como "XT-450". El buscador debe encontrar productos relevantes en cualquier idioma y también por referencia exacta.
> 2. **Asistente:** un chat responde preguntas sobre productos usando **solo** el catálogo y las reseñas de Contoso, citando el id del producto.
> 3. **Seguridad:** eliminar las contraseñas de la aplicación. La base de datos llamará a Azure OpenAI **sin claves de API**.
> 4. **Frescura:** cuando cambia la descripción de un producto, su embedding debe actualizarse en segundos **sin afectar a la latencia** de las escrituras de la aplicación.
> 5. **Rendimiento:** la búsqueda sobre las reseñas (1,2 millones de chunks) debe responder en menos de 300 ms.
> 6. **Costes:** minimizar las llamadas a Azure OpenAI.

**39.** ¿Qué característica del modelo de embeddings es imprescindible para el requisito 1?
A) Multimodal · B) **Multilingüe** · C) Salida estructurada · D) 3072 dimensiones

**40.** ¿Qué estrategia de búsqueda cumple mejor el requisito 1?
A) Solo vectorial · B) Solo full-text · C) **Híbrida** (full-text + vectorial) con **RRF** · D) `LIKE` con comodines

**41.** Para el requisito 5, ¿qué haces sobre la tabla de chunks de reseñas?
A) Búsqueda exacta con `VECTOR_DISTANCE` · B) `CREATE VECTOR INDEX ... WITH (METRIC = 'cosine', TYPE = 'DiskANN')` y consultas con `VECTOR_SEARCH` · C) Índice columnstore · D) Particionar la tabla por idioma y usar `VECTOR_DISTANCE`

**42.** Para el requisito 3 (parte de la base de datos), ¿qué credencial creas?
A) `WITH IDENTITY = 'HTTPEndpointHeaders', SECRET = '{"api-key":"..."}'`
B) `WITH IDENTITY = 'Managed Identity', SECRET = '{"resourceid":"https://cognitiveservices.azure.com"}'` + rol *Cognitive Services OpenAI User*
C) `WITH IDENTITY = 'sa'`
D) No hace falta credencial

**43.** Para el requisito 4, ¿qué propones?
A) Trigger AFTER UPDATE que llame a `AI_GENERATE_EMBEDDINGS` en la misma transacción
B) **Azure Functions con SQL trigger binding** (con Change Tracking activado) que regenere el embedding cuando cambien las columnas relevantes
C) Un job nocturno
D) CES hacia Event Hubs sin consumidor

**44.** Para el requisito 2, el procedimiento del asistente construye el contexto y llama al modelo. ¿Qué secuencia es correcta?
A) `FOR JSON PATH` con el top-k de la búsqueda → `JSON_OBJECT` con los mensajes `system`/`user` → `sp_invoke_external_rest_endpoint` → `JSON_VALUE(@r, '$.result.choices[0].message.content')`
B) `OPENJSON` del catálogo completo → `AI_GENERATE_EMBEDDINGS` → `JSON_QUERY(@r, '$.response')`
C) Enviar toda la tabla `Producto` al modelo en cada pregunta
D) `sp_executesql` con la pregunta del usuario concatenada en el SQL

---

## Parte 3 · Más preguntas independientes

**45.** ¿Qué función de vectores convierte un vector a longitud unitaria?
A) `VECTOR_NORM` · B) `VECTOR_NORMALIZE` · C) `VECTORPROPERTY` · D) `VECTOR_DISTANCE`

**46.** ¿Cuánto ocupa aproximadamente un `vector(768)` en float32?
A) 768 bytes · B) ~3 KB · C) ~6 KB · D) ~12 KB

**47.** Un índice vectorial creado con una versión anterior aplica el `WHERE` **después** del top-k y a veces devuelve menos filas de las pedidas. ¿Cómo se llama este comportamiento y cómo se resuelve?
A) Filtrado iterativo; añadir `MAXDOP` · B) **Post-filtrado**; migrar a un índice de la versión actual (filtrado iterativo) o aumentar el número de candidatos · C) Deriva; Schema Compare · D) *Parameter sniffing*; `RECOMPILE`

**48.** En la lista de RRF, un producto solo aparece en la lista vectorial (posición 2, k = 60). ¿Qué puntuación obtiene si usas `FULL OUTER JOIN` y `COALESCE(..., 0)`?
A) 0 · B) 1/62 ≈ 0,0161 · C) 2/60 · D) No aparece en el resultado

**49.** ¿Qué valor devuelve `sp_invoke_external_rest_endpoint` cuando la llamada HTTP termina con éxito (2xx)?
A) 1 · B) 200 · C) **0** · D) NULL

**50.** ¿Qué permiso necesita un usuario para usar `AI_GENERATE_EMBEDDINGS` con el modelo `dbo.Emb`?
A) `CONTROL` en la base de datos · B) `EXECUTE ON EXTERNAL MODEL::dbo.Emb` · C) `ALTER ANY EXTERNAL MODEL` · D) `db_owner`

---

## Solucionario

| # | Resp. | Explicación breve | Apuntes |
|---|---|---|---|
| 1 | B | Tabla temporal + `FOR SYSTEM_TIME AS OF` | D1-1 |
| 2 | B | 2 límites = 3 particiones. Con `RANGE RIGHT`, el límite `'2026-07-01'` empieza la partición 3 | D1-1 |
| 3 | B | La FK no crea índice. Sin él, cada borrado escanea `Pedido` | D1-1 |
| 4 | B | NCCI sobre rowstore = HTAP | D1-1 |
| 5 | A | Restricción de arista `CONNECTION (A TO B)` | D1-1 |
| 6 | B | Top-N por grupo con `ROW_NUMBER` | D1-3 |
| 7 | B | Coincidencias: "1", "22", "333" | D1-3 |
| 8 | B | `REGEXP_SUBSTR` con el parámetro de grupo de captura | D1-3 |
| 9 | B | Los arrays y objetos se extraen con `JSON_QUERY` | D1-3 |
| 10 | B | `JSON_ARRAYAGG` (con `JSON_OBJECT`) | D1-3 |
| 11 | B | Una sustitución (g → p) | D1-3 |
| 12 | B | `XACT_STATE()` ≠ 0 indica que hay transacción (1 confirmable, −1 condenada) | D1-3 |
| 13 | B | La sentencia previa a `THROW` debe terminar en `;` | D1-3 |
| 14 | B | La inline se expande y la MSTVF es una caja negra | D1-2 |
| 15 | B | Trigger DDL con `EVENTDATA()` y `ROLLBACK` | D1-2 |
| 16 | B | `.vscode/mcp.json` | D1-4 |
| 17 | A | Instrucciones de repositorio | D1-4 |
| 18 | B | Mínimo privilegio y entornos que no sean de producción | D1-4 |
| 19 | B | El tipo `json` valida el documento | D1-1 |
| 20 | C | DDM no protege frente a administradores ni cifra | D2-1 |
| 21 | A, B | Predicado (inline TVF) + directiva de seguridad | D2-1 |
| 22 | B | Usuario de Entra + permiso mínimo | D2-1 |
| 23 | B | Log Analytics (KQL y alertas) | D2-1 |
| 24 | B | Serverless con auto-pausa | D2-2 |
| 25 | B | RCSI es por sentencia: dos lecturas en la misma transacción pueden diferir | D2-2 |
| 26 | A | Ajuste automático `FORCE_LAST_GOOD_PLAN` | D2-2 |
| 27 | B | `sys.dm_db_resource_stats` | D2-2 |
| 28 | A | Las variables de tabla dan estimaciones bajas. `#temp` tiene estadísticas (también ayuda la compilación diferida en compatibilidad 150 o superior) | D2-2 |
| 29 | B | 1205 y reintento | D2-2 |
| 30 | A | DeployReport = XML. Script = T-SQL | D2-3 |
| 31 | B | `Build Remove` + `None Include` | D2-3 |
| 32 | A | CODEOWNERS | D2-3 |
| 33 | B | `BlockOnPossibleDataLoss` (por defecto True) | D2-3 |
| 34 | A | *Branch control check* | D2-3 |
| 35 | A | `set-session-context` | D2-4 |
| 36 | A | Caché por entidad con TTL | D2-4 |
| 37 | A | Relaciones de GraphQL | D2-4 |
| 38 | B | Change Tracking | D2-4 |
| 39 | B | Contenido y consultas en 3 idiomas | D3-1 |
| 40 | C | Semántica + referencias exactas = híbrida + RRF | D3-2 |
| 41 | B | 1,2 millones de filas y < 300 ms = ANN con DiskANN | D3-2 |
| 42 | B | Identidad administrada sin claves | D2-1 / D3-1 |
| 43 | B | Fuera de la transacción, casi en tiempo real, con reintentos | D3-1 |
| 44 | A | Patrón RAG completo | D3-3 |
| 45 | B | `VECTOR_NORMALIZE` | D3-2 |
| 46 | B | 768 × 4 bytes ≈ 3 KB | D3-2 |
| 47 | B | Post-filtrado de los índices heredados | D3-2 |
| 48 | B | 0 + 1/(60+2) | D3-2 |
| 49 | C | 0 = 2xx. Si no, el código HTTP | D3-3 |
| 50 | B | `EXECUTE ON EXTERNAL MODEL` | D3-1 |

> **Requisito 6 del caso** (costes): cachear los embeddings de las consultas frecuentes, regenerar los embeddings solo cuando cambian las columnas relevantes, usar un top-k pequeño, `max_tokens` limitado y un modelo pequeño para las tareas sencillas.
