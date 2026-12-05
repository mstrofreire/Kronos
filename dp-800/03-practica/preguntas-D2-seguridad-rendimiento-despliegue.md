# Banco de preguntas · Dominio 2: Proteger, optimizar y desplegar (35–40 %)

> 40 preguntas **originales** (no son del examen real), con su explicación.

---

## Seguridad (D2-1)

### 1.
Una empresa guarda los números de documento de identidad en Azure SQL Database. La aplicación debe buscar por igualdad sobre esa columna y **los DBA no deben ver** los valores en claro. ¿Qué recomiendas?
- A. TDE con clave gestionada por el cliente
- B. Always Encrypted **determinista**
- C. Always Encrypted aleatorio
- D. Dynamic Data Masking

<details><summary>Respuesta</summary>

**B.** El cifrado aleatorio no permite la igualdad sin enclaves. TDE no protege frente a usuarios con permisos y DDM no cifra.
</details>

### 2.
Necesitas consultas por **rango** (`BETWEEN`) sobre una columna cifrada con Always Encrypted, sin exponer los datos al servidor. ¿Qué necesitas?
- A. Cifrado determinista
- B. Always Encrypted **con enclaves seguros**
- C. Cifrado por columna con `ENCRYPTBYKEY`
- D. DDM con `random()`

<details><summary>Respuesta</summary>

**B.**
</details>

### 3.
El personal de soporte debe ver solo los **últimos 4 dígitos** del teléfono. El dato completo debe seguir almacenado y facturación debe verlo entero. ¿Qué dos acciones realizas? (Elige dos.)
- A. `ADD MASKED WITH (FUNCTION = 'partial(0,"XXX-XXX-",4)')`
- B. `GRANT UNMASK TO RolFacturacion`
- C. Crear una política RLS
- D. Cifrar la columna con Always Encrypted
- E. `DENY SELECT ON Telefono TO RolSoporte`

<details><summary>Respuesta</summary>

**A y B.**
</details>

### 4.
¿Cuál es una **limitación** conocida de Dynamic Data Masking?
- A. Requiere cambiar la aplicación
- B. Un usuario con SELECT puede inferir valores con predicados en el `WHERE`
- C. Cifra los backups
- D. No se puede aplicar a columnas de texto

<details><summary>Respuesta</summary>

**B.** DDM no es una frontera de seguridad.
</details>

### 5.
SaaS multi-tenant: todas las tablas tienen `TenantId`. Los usuarios pueden escribir SQL *ad hoc* y solo deben ver **y poder insertar** filas de su tenant. La aplicación usa un *pool* de conexiones con una única identidad. ¿Qué implementas?
- A. Una vista por tenant
- B. Directiva de seguridad con un **predicado de filtro y predicados de bloqueo** basados en `SESSION_CONTEXT('TenantId')`
- C. DDM en `TenantId`
- D. `DENY SELECT` por fila

<details><summary>Respuesta</summary>

**B.** El predicado de filtro solo filtra las lecturas. Los de bloqueo impiden insertar filas de otro tenant. `SESSION_CONTEXT` lleva la identidad lógica a través del *pool* de conexiones.
</details>

### 6.
¿Qué característica debe tener la función que se usa como predicado de RLS?
- A. Función escalar que devuelve `bit`
- B. Función **inline con valores de tabla** con `SCHEMABINDING`
- C. Procedimiento almacenado
- D. Función multi-statement

<details><summary>Respuesta</summary>

**B.**
</details>

### 7.
Un usuario es miembro de `RolLectura` (con `GRANT SELECT ON SCHEMA::Ventas`) y de `RolRestringido` (con `DENY SELECT ON Ventas.Nomina`). ¿Puede leer `Ventas.Nomina`?
- A. Sí, porque el GRANT es a nivel de esquema
- B. No, porque **DENY gana** sobre GRANT
- C. Depende del orden en que se añadió a los roles
- D. Solo si es `db_datareader`

<details><summary>Respuesta</summary>

**B.**
</details>

### 8.
Una aplicación en Azure App Service debe conectarse a Azure SQL **sin almacenar ninguna credencial**. ¿Qué tres pasos realizas? (Elige tres.)
- A. Habilitar la identidad administrada asignada por el sistema en App Service
- B. `CREATE USER [nombre-app] FROM EXTERNAL PROVIDER` y asignarle roles mínimos
- C. Usar `Authentication=Active Directory Managed Identity` (o `Active Directory Default`) en la cadena de conexión
- D. Crear un *service principal* con un secreto de cliente guardado en la configuración de la aplicación
- E. Crear un login SQL con contraseña compleja

<details><summary>Respuesta</summary>

**A, B y C.** D sigue almacenando un secreto.
</details>

### 9.
Auditoría de Azure SQL Database con retención de **7 años**, que los administradores **no puedan borrar**. ¿Qué destino configuras?
- A. Log Analytics con 2 años de retención
- B. Blob Storage con **directiva de inmutabilidad** (WORM)
- C. Event Hubs
- D. Una tabla de la propia base de datos

<details><summary>Respuesta</summary>

**B.**
</details>

### 10.
La base de datos llama a Azure OpenAI con `AI_GENERATE_EMBEDDINGS`. Seguridad exige **no usar claves de API**. ¿Qué configuras? (Elige dos.)
- A. `CREATE DATABASE SCOPED CREDENTIAL [https://<recurso>.openai.azure.com/] WITH IDENTITY = 'Managed Identity', SECRET = '{"resourceid":"https://cognitiveservices.azure.com"}'`
- B. Asignar a la identidad del servidor SQL el rol **Cognitive Services OpenAI User** sobre el recurso
- C. `WITH IDENTITY = 'HTTPEndpointHeaders', SECRET = '{"api-key":"..."}'`
- D. Habilitar el acceso público anónimo en Azure OpenAI
- E. Guardar la clave en una tabla cifrada

<details><summary>Respuesta</summary>

**A y B.**
</details>

### 11.
Un usuario recibe un error al ejecutar `sp_invoke_external_rest_endpoint`. Tiene `EXECUTE` en el procedimiento que lo envuelve, pero el propietario es distinto. ¿Qué permiso falta a nivel de base de datos?
- A. `CONTROL SERVER`
- B. `EXECUTE ANY EXTERNAL ENDPOINT`
- C. `ALTER ANY EXTERNAL DATA SOURCE`
- D. `VIEW SERVER STATE`

<details><summary>Respuesta</summary>

**B.**
</details>

### 12.
Expones la base de datos con Data API builder en producción. ¿Qué configuración de GraphQL es la recomendada?
- A. `"allow-introspection": true` y `host.mode = development`
- B. `"allow-introspection": false`, `host.mode = production` y proveedor de autenticación `EntraID` (o `AppService`)
- C. Proveedor `Simulator`
- D. Desactivar la autenticación y depender del firewall

<details><summary>Respuesta</summary>

**B.**
</details>

## Rendimiento (D2-2)

### 13.
Un equipo necesita latencia de E/S **inferior a 2 ms** y una réplica de solo lectura **sin coste adicional** para informes. ¿Qué nivel eliges?
- A. General Purpose
- B. Business Critical
- C. Hyperscale
- D. Basic (DTU)

<details><summary>Respuesta</summary>

**B.**
</details>

### 14.
Una base de datos de desarrollo se usa unas pocas horas al día de forma impredecible. Quieres minimizar el coste de cómputo. ¿Qué eliges?
- A. Business Critical aprovisionado
- B. General Purpose **serverless** con auto-pausa
- C. Hyperscale con 4 réplicas con nombre
- D. Elastic pool Premium

<details><summary>Respuesta</summary>

**B.**
</details>

### 15.
¿Cuál es el nivel de aislamiento **por defecto** de Azure SQL Database?
- A. READ COMMITTED con bloqueos compartidos
- B. READ COMMITTED SNAPSHOT (RCSI)
- C. SNAPSHOT
- D. SERIALIZABLE

<details><summary>Respuesta</summary>

**B.**
</details>

### 16.
Dos transacciones en SNAPSHOT leen la misma fila y la actualizan. La primera confirma. ¿Qué le ocurre a la segunda?
- A. Se bloquea hasta que la primera termine y después sobrescribe
- B. Falla con un **error de conflicto de actualización** (3960)
- C. Se elige como víctima de un interbloqueo (1205)
- D. Ambas se confirman

<details><summary>Respuesta</summary>

**B.**
</details>

### 17.
Tras una actualización automática de estadísticas, una consulta crítica pasa de 200 ms a 15 s. Query Store muestra dos planes. Necesitas restaurar el rendimiento **ya**, sin cambiar el código. ¿Qué haces?
- A. `sp_query_store_force_plan` con el plan antiguo
- B. Reiniciar la base de datos
- C. `DBCC FREEPROCCACHE` en bucle
- D. Reescribir la consulta

<details><summary>Respuesta</summary>

**A.** De forma automática y a futuro, se puede activar `FORCE_LAST_GOOD_PLAN`.
</details>

### 18.
Una aplicación de terceros (no puedes modificar su código) envía una consulta que se beneficiaría de `OPTION (RECOMPILE)`. ¿Qué usas?
- A. Una *plan guide* manual
- B. **Query Store hints** con `sp_query_store_set_hints`
- C. Cambiar el nivel de compatibilidad
- D. `ALTER DATABASE SCOPED CONFIGURATION SET MAXDOP = 1`

<details><summary>Respuesta</summary>

**B.**
</details>

### 19.
`WHERE YEAR(FechaPedido) = 2026` hace un escaneo completo aunque existe un índice sobre `FechaPedido`. ¿Cómo se corrige?
- A. Añadir `INCLUDE (FechaPedido)`
- B. Reescribirlo como `WHERE FechaPedido >= '2026-01-01' AND FechaPedido < '2027-01-01'`
- C. Usar `WITH (FORCESEEK)` siempre
- D. Crear un índice columnstore

<details><summary>Respuesta</summary>

**B.** Al aplicar una función a la columna, el predicado deja de ser *sargable*.
</details>

### 20.
¿Cómo identificas el **head blocker** de una cadena de bloqueos?
- A. La sesión con mayor `wait_time`
- B. La sesión que aparece como `blocking_session_id` de otras y que, a su vez, **no está bloqueada** (`blocking_session_id = 0`)
- C. La sesión con más bloqueos exclusivos en `sys.dm_tran_locks`
- D. Cualquier sesión con estado `running`

<details><summary>Respuesta</summary>

**B.**
</details>

### 21.
Dos procedimientos actualizan `Pedido` y `Cliente` en **orden inverso** y sufren interbloqueos frecuentes. ¿Cuál es la mejor medida preventiva?
- A. Aumentar `LOCK_TIMEOUT`
- B. Acceder a las tablas **en el mismo orden** en ambos procedimientos y mantener las transacciones cortas
- C. Usar `NOLOCK`
- D. Desactivar el *deadlock monitor*

<details><summary>Respuesta</summary>

**B.** Además, la aplicación debe reintentar al recibir el error 1205.
</details>

### 22.
¿Qué afirmación sobre *optimized locking* en Azure SQL Database es correcta?
- A. Hay que activarlo manualmente en cada sesión
- B. Usa bloqueos de ID de transacción (TID) y *lock after qualification* para reducir la memoria de bloqueos y los bloqueos entre actualizaciones
- C. Sustituye a RCSI
- D. Solo funciona en Hyperscale

<details><summary>Respuesta</summary>

**B.**
</details>

## CI/CD (D2-3)

### 23.
Un DBA creó un índice directamente en producción para resolver una incidencia. El índice no está en el SQL Database Project. ¿Cómo se llama esta situación y cómo se detecta?
- A. Conflicto de *merge*, con Git
- B. **Deriva del esquema** (*schema drift*), con **Schema Compare** (o SqlPackage DeployReport/DriftReport)
- C. Error de build, con `dotnet build`
- D. Regresión de plan, con Query Store

<details><summary>Respuesta</summary>

**B.**
</details>

### 24.
¿Qué comando genera el `.dacpac` de un proyecto SDK-style en un *runner* Linux?
- A. `msbuild /t:Publish`
- B. `dotnet build Ventas.sqlproj`
- C. `sqlpackage /Action:Extract`
- D. `sqlcmd -i *.sql`

<details><summary>Respuesta</summary>

**B.**
</details>

### 25.
Quieres revisar, **antes** de aplicarlo, el T-SQL exacto que ejecutaría un despliegue contra producción. ¿Qué acción de SqlPackage usas?
- A. `/Action:Publish`
- B. `/Action:Script`
- C. `/Action:Extract`
- D. `/Action:Import`

<details><summary>Respuesta</summary>

**B.** `DeployReport` da un resumen en XML. `Script` genera el T-SQL.
</details>

### 26.
Los datos de la tabla `EstadoPedido` (valores fijos) deben estar versionados y aplicarse en cada despliegue sin duplicarse. ¿Dónde y cómo?
- A. En un script de **PostDeploy** con un `MERGE` idempotente
- B. En un script de PreDeploy con `INSERT` simple
- C. En un trigger
- D. Fuera del proyecto, a mano

<details><summary>Respuesta</summary>

**A.**
</details>

### 27.
Un proyecto necesita cargar varios ficheros de datos de referencia, pero solo admite **un** script de post-despliegue. ¿Qué haces?
- A. Crear varios scripts PostDeploy
- B. Usar `:r .\Datos\Fichero.sql` (SQLCMD) dentro del script PostDeploy
- C. Concatenar los ficheros a mano en cada versión
- D. Convertirlos en procedimientos

<details><summary>Respuesta</summary>

**B.**
</details>

### 28.
¿Qué acción de GitHub despliega un `.dacpac` en Azure SQL Database y añade temporalmente una regla de firewall para la IP del *runner*?
- A. `azure/webapps-deploy`
- B. `azure/sql-action`
- C. `actions/upload-artifact`
- D. `azure/arm-deploy`

<details><summary>Respuesta</summary>

**B.** Junto con `azure/login`.
</details>

### 29.
El pipeline no debe guardar **ningún secreto de cliente** para autenticarse en Azure. ¿Qué usas?
- A. Un *service principal* con secreto en GitHub Secrets
- B. **OIDC** (credencial federada) con `azure/login` y `permissions: id-token: write`
- C. El usuario personal del administrador
- D. Una cadena de conexión SQL con usuario y contraseña en el YAML

<details><summary>Respuesta</summary>

**B.**
</details>

### 30.
El despliegue a producción debe requerir la **aprobación** de dos miembros del equipo de DBA y solo poder ejecutarse desde `main`. ¿Qué configuras en GitHub?
- A. CODEOWNERS
- B. Un **environment** `production` con *required reviewers* y *deployment branches* limitado a `main`
- C. Un *workflow_dispatch* manual
- D. Una regla de firewall

<details><summary>Respuesta</summary>

**B.** CODEOWNERS asigna los revisores de las PR, no las aprobaciones de despliegue.
</details>

### 31.
Escribes una prueba unitaria SSDT para comprobar que un procedimiento **lanza un error** cuando un parámetro es NULL. ¿Qué atributo usas?
- A. `[ExpectedException]`
- B. `[ExpectedSqlException]`
- C. `[TestMethod]` sin más
- D. `[Ignore]`

<details><summary>Respuesta</summary>

**B.**
</details>

## Integración (D2-4)

### 32.
En `dab-config.json`, ¿cómo se referencia la cadena de conexión de forma segura?
- A. En claro en `connection-string`
- B. `"connection-string": "@env('SQL_CONNECTION_STRING')"`
- C. Codificada en Base64
- D. En un fichero `credentials.json` importado

<details><summary>Respuesta</summary>

**B.** Mejor aún: con una cadena de conexión con identidad administrada no hay ningún secreto.
</details>

### 33.
Expones la vista `Ventas.vw_Resumen` con DAB y el arranque falla con un error de clave. ¿Qué falta?
- A. `"key-fields": [...]` en el `source` de la entidad
- B. `"set-session-context": true`
- C. `"operation": "mutation"`
- D. Un índice en la vista

<details><summary>Respuesta</summary>

**A.**
</details>

### 34.
Un procedimiento que **inserta** pedidos debe aparecer en GraphQL como mutación. ¿Qué configuración necesitas?
- A. `"graphql": { "operation": "mutation" }` y permisos con la acción `execute`
- B. `"type": "table"`
- C. `"rest": { "methods": ["get"] }`
- D. `"cache": { "enabled": true }`

<details><summary>Respuesta</summary>

**A.**
</details>

### 35.
Un cliente REST debe obtener los productos con precio mayor que 100, de 10 en 10. ¿Qué URL es correcta?
- A. `/api/Producto?filter=precio>100&page=1`
- B. `/api/Producto?$filter=precio gt 100&$first=10`
- C. `/api/Producto?where=precio>100&limit=10`
- D. `/graphql/Producto?gt=100`

<details><summary>Respuesta</summary>

**B.** La siguiente página se pide con `$after=<cursor>`.
</details>

### 36.
Producción de DAB: identidad administrada hacia Azure SQL y **escalado automático** según las peticiones. ¿Dónde lo despliegas?
- A. Azure Container Apps
- B. Una VM con autoescalado
- C. Static Web Apps *database connections*
- D. Azure Batch

<details><summary>Respuesta</summary>

**A.**
</details>

### 37.
Quieres una alerta cuando el **percentil 95** del tiempo de respuesta de la API supere 2 s. ¿Qué usas?
- A. Una métrica de Azure Monitor sobre la **media** de la respuesta
- B. Application Insights con una consulta KQL `requests | summarize percentile(duration, 95) by bin(timestamp, 1m)` y una alerta de búsqueda de logs
- C. Una sonda de salud con *timeout* de 2 s
- D. Las métricas de CPU del contenedor

<details><summary>Respuesta</summary>

**B.**
</details>

### 38.
Varios microservicios deben recibir cada cambio de la tabla `Pedido` en **tiempo casi real**, **sin sondear** la base de datos, a través de Azure Event Hubs. ¿Qué usas?
- A. Change Tracking
- B. **Change Event Streaming (CES)**
- C. Un trigger que llame a una API
- D. Logic Apps con disparador de sondeo

<details><summary>Respuesta</summary>

**B.**
</details>

### 39.
Un proceso ETL necesita los **valores anteriores y posteriores** de cada actualización para cargar un almacén de datos. ¿Qué mecanismo usas?
- A. Change Tracking
- B. **CDC**
- C. Query Store
- D. Auditoría

<details><summary>Respuesta</summary>

**B.**
</details>

### 40.
Configuras una Azure Function con **SQL trigger binding** sobre `Ventas.Producto`, pero no se dispara. ¿Qué requisito falta seguramente?
- A. CDC en la tabla
- B. **Change Tracking** habilitado en la base de datos y en la tabla
- C. Un índice columnstore
- D. RLS

<details><summary>Respuesta</summary>

**B.**
</details>
