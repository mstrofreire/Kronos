# D2-2 · Optimizar el rendimiento de la base de datos

> **Dominio 2** · Módulo de Learn: [Optimize database performance](https://learn.microsoft.com/en-us/training/modules/optimize-database-performance/) · Lab: [06 – Optimize database performance](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/06-optimize-database-performance.html)

Objetivos oficiales:

- Recomendar configuraciones de base de datos.
- Garantizar la integridad con **niveles de aislamiento** y control de concurrencia.
- Evaluar el rendimiento con **planes de ejecución, DMV, Query Store y Query Performance Insight**.
- Identificar y resolver **bloqueos e interbloqueos**.

---

## 1. Recomendar configuraciones (Azure SQL Database)

### Modelos de compra y niveles

| | **General Purpose** | **Business Critical** | **Hyperscale** |
|---|---|---|---|
| Almacenamiento | Remoto (Azure Premium Storage) | **SSD local**, latencia de E/S **< 2 ms** | Arquitectura distribuida (*page servers*) |
| Tamaño máximo | 4 TB | 4 TB | **128 TB** |
| Alta disponibilidad | Réplica de cómputo sin estado | Clúster de 4 réplicas (Always On) | Réplicas HA + **réplicas con nombre** |
| Réplica de lectura | — | **1 gratis** (`ApplicationIntent=ReadOnly`) | Réplicas HA y con nombre |
| In-Memory OLTP | ❌ | ✅ | ❌ |
| Serverless | ✅ | ❌ | ✅ (con auto-pausa desde Ignite 2026) |
| Uso | La mayoría de cargas, precio predecible | OLTP crítico, baja latencia, informes en la réplica | Bases de datos muy grandes, escalado rápido, backups instantáneos |

- **vCore** (recomendado: eliges vCores, memoria y almacenamiento por separado, y admite Azure Hybrid Benefit) frente a **DTU** (paquetes Basic, Standard y Premium, más simple).
- **Cómputo aprovisionado** (coste fijo) frente a **serverless** (escala automáticamente entre un mínimo y un máximo de vCores, se factura por segundo y se pausa por inactividad). El primer acceso tras una pausa tiene latencia.
- **Elastic pools:** muchas bases de datos con picos que no coinciden (por ejemplo, SaaS con una base de datos por tenant) comparten recursos.
- *Knowledge check*: E/S < 2 ms + réplica de lectura gratis → **Business Critical**.

### Configuraciones a nivel de base de datos

```sql
-- Paralelismo (por defecto 8 en Azure SQL Database para bases de datos nuevas)
ALTER DATABASE SCOPED CONFIGURATION SET MAXDOP = 4;

-- Nivel de compatibilidad: activa las funciones del optimizador (IQP) y nuevas sintaxis (170 = SQL Server 2025)
ALTER DATABASE CURRENT SET COMPATIBILITY_LEVEL = 170;

-- Reducir la ocupación de la caché de planes por consultas ad hoc de un solo uso
ALTER DATABASE SCOPED CONFIGURATION SET OPTIMIZE_FOR_AD_HOC_WORKLOADS = ON;

-- Ajuste automático: FORCE_LAST_GOOD_PLAN (activo por defecto); CREATE_INDEX / DROP_INDEX opcionales
ALTER DATABASE CURRENT SET AUTOMATIC_TUNING (FORCE_LAST_GOOD_PLAN = ON, CREATE_INDEX = ON, DROP_INDEX = OFF);
```

- **Accelerated Database Recovery (ADR):** **siempre activo** en Azure SQL Database y no se puede desactivar. Usa un almacén de versiones persistente (PVS) para que los *rollbacks* y la recuperación sean casi instantáneos y el log no crezca por transacciones largas.
- **Intelligent Query Processing (IQP),** según el nivel de compatibilidad:
  - *Memory grant feedback*, *adaptive joins*, *batch mode on rowstore*.
  - **PSP optimization** (planes por rango de parámetro, 160 o superior).
  - *DOP feedback* y *CE feedback*.
  - **Optional Parameter Plan Optimization** (OPPO, 170).

---

## 2. Niveles de aislamiento y concurrencia

| Nivel | Lecturas sucias | No repetibles | Fantasmas | Mecanismo |
|---|---|---|---|---|
| READ UNCOMMITTED (`NOLOCK`) | ✅ sí | ✅ | ✅ | Sin bloqueos compartidos |
| **READ COMMITTED** (por defecto en SQL Server) | ❌ | ✅ | ✅ | Bloqueos compartidos breves |
| **READ COMMITTED SNAPSHOT (RCSI)** (**por defecto en Azure SQL Database**) | ❌ | ✅ | ✅ | **Versiones de fila** por sentencia: los lectores no bloquean a los escritores ni al revés |
| REPEATABLE READ | ❌ | ❌ | ✅ | Bloqueos compartidos hasta el final de la transacción |
| **SNAPSHOT** | ❌ | ❌ | ❌ | Versiones de fila **por transacción**. Puede dar **conflicto de actualización** (error **3960**) |
| SERIALIZABLE | ❌ | ❌ | ❌ | Bloqueos de **rango de claves**. Es el que más bloquea |

```sql
-- SNAPSHOT debe permitirse a nivel de base de datos antes de usarlo en una sesión
ALTER DATABASE CURRENT SET ALLOW_SNAPSHOT_ISOLATION ON;
SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
BEGIN TRAN;
    SELECT Stock FROM Inventario.Producto WHERE ProductoId = 42;   -- lee la versión del inicio de la transacción
    UPDATE Inventario.Producto SET Stock -= 1 WHERE ProductoId = 42;  -- si otro la cambió y confirmó → error 3960
COMMIT;

-- RCSI (en SQL Server hay que activarlo; en Azure SQL Database ya viene activo)
ALTER DATABASE CURRENT SET READ_COMMITTED_SNAPSHOT ON;
```

- **Conflicto en SNAPSHOT:** dos transacciones leen la misma fila y ambas la actualizan. La **primera en confirmar gana** y la segunda falla con un error de conflicto de actualización (no se bloquea ni es un interbloqueo). Hay que **reintentar**.
- **Patrón leer y luego actualizar** (por ejemplo, comprobar stock y descontarlo): con RCSI se puede producir una *lost update*. Soluciones:
  - `UPDATE ... SET Stock = Stock - 1 WHERE ProductoId = @id AND Stock >= 1` (una sola sentencia atómica).
  - `SELECT ... WITH (UPDLOCK, HOLDLOCK)`.
  - SNAPSHOT con reintentos.
  - Concurrencia optimista con una columna `rowversion`.
- **Optimized locking** (siempre activo en Azure SQL Database, junto con RCSI):
  - **TID locking:** en lugar de mantener un bloqueo por cada fila modificada, la transacción mantiene un único bloqueo sobre su **ID de transacción**. Se reduce la memoria de bloqueos y la escalada de bloqueos.
  - **Lock after qualification (LAQ):** evalúa el predicado sobre la última versión confirmada **sin bloquear** y solo bloquea las filas que cumplen la condición. Se reduce el bloqueo entre actualizaciones concurrentes.
- Evita `NOLOCK` como "solución" de rendimiento: lee datos sucios, duplicados o filas que faltan. *Knowledge check*: RCSI es el nivel por defecto en Azure SQL Database.

---

## 3. Evaluar el rendimiento de las consultas

### 3.1 Planes de ejecución

- **Estimado** (sin ejecutar) frente a **real** (con filas reales, *warnings* y memoria). **Live Query Statistics** muestra el progreso en tiempo real.
- Se lee **de derecha a izquierda**. Busca los operadores con mayor coste y las **diferencias entre filas estimadas y reales**, que indican estadísticas obsoletas o *parameter sniffing*.

| Señal en el plan | Causa probable | Solución |
|---|---|---|
| **Key Lookup / RID Lookup** con coste alto | El índice no cubre las columnas del SELECT | **Añadir columnas `INCLUDE`** al índice nonclustered |
| **Table/Index Scan** sobre una tabla grande con filtro selectivo | Falta índice o predicado **no *sargable*** (`WHERE YEAR(Fecha) = 2026`, `WHERE LEFT(col,3)=...`, conversiones implícitas) | Crear índice o reescribir: `WHERE Fecha >= '2026-01-01' AND Fecha < '2027-01-01'` |
| **Conversión implícita** (aviso amarillo) | Tipos distintos entre columna y parámetro (por ejemplo, `nvarchar` frente a `varchar`) | Alinear los tipos |
| **Sort** o **Hash Match** con *spill* a tempdb | Concesión de memoria insuficiente | Índices que den el orden, estadísticas, *memory grant feedback* |
| Estimadas ≪ reales | Estadísticas obsoletas, variables de tabla, MSTVF | `UPDATE STATISTICS`, `#temp`, inline TVF |
| Paralelismo excesivo (`CXPACKET`/`CXCONSUMER`) | MAXDOP o umbral de coste | Ajustar MAXDOP o *cost threshold* |

### 3.2 DMV (vistas de administración dinámica)

```sql
-- Las consultas que más CPU consumen (desde la caché de planes)
SELECT TOP (10)
    qs.total_worker_time / qs.execution_count AS cpu_medio_us,
    qs.execution_count,
    SUBSTRING(st.text, qs.statement_start_offset/2 + 1,
        (CASE qs.statement_end_offset WHEN -1 THEN DATALENGTH(st.text) ELSE qs.statement_end_offset END
         - qs.statement_start_offset)/2 + 1) AS sentencia,
    qp.query_plan
FROM sys.dm_exec_query_stats AS qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) AS st
CROSS APPLY sys.dm_exec_query_plan(qs.plan_handle) AS qp
ORDER BY qs.total_worker_time DESC;

-- Lo que se está ejecutando ahora
SELECT r.session_id, r.status, r.wait_type, r.wait_time, r.blocking_session_id, r.cpu_time, t.text
FROM sys.dm_exec_requests AS r
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) AS t
WHERE r.session_id <> @@SPID;

-- Índices que faltan (sugerencias, que hay que valorar antes de crearlas)
SELECT d.statement, d.equality_columns, d.inequality_columns, d.included_columns,
       s.user_seeks, s.avg_user_impact
FROM sys.dm_db_missing_index_details d
JOIN sys.dm_db_missing_index_groups g ON g.index_handle = d.index_handle
JOIN sys.dm_db_missing_index_group_stats s ON s.group_handle = g.index_group_handle
ORDER BY s.user_seeks * s.avg_user_impact DESC;

-- Uso de recursos de la base de datos (Azure SQL Database, cada 15 s, última hora)
SELECT TOP (20) end_time, avg_cpu_percent, avg_data_io_percent, avg_log_write_percent, avg_memory_usage_percent
FROM sys.dm_db_resource_stats ORDER BY end_time DESC;
```

Otras DMV útiles:

- `sys.dm_os_wait_stats` (esperas a nivel de instancia) y **`sys.dm_db_wait_stats`** (Azure SQL Database).
- `sys.dm_exec_sessions` y `sys.dm_tran_locks`.
- `sys.dm_db_index_usage_stats` (índices no usados) y `sys.dm_db_index_physical_stats` (fragmentación).
- `sys.dm_exec_query_profiles` (progreso).

### 3.3 Query Store

La "caja negra" de la base de datos: guarda el **texto de las consultas, los planes y las estadísticas de ejecución y de esperas a lo largo del tiempo**. Está activo por defecto en Azure SQL Database y en SQL Server 2022 o posterior para bases de datos nuevas.

- **Vistas de catálogo:**
  - `sys.query_store_query`, `sys.query_store_query_text` y `sys.query_store_plan`.
  - `sys.query_store_runtime_stats` y `sys.query_store_wait_stats`.
- **Informes de SSMS:** *Regressed Queries*, *Top Resource Consuming Queries*, *Queries With Forced Plans*, *Queries With High Variation* y *Query Wait Statistics*.

```sql
-- Forzar el plan bueno tras una regresión (sin tocar el código de la aplicación)
EXEC sys.sp_query_store_force_plan @query_id = 48, @plan_id = 49;
EXEC sys.sp_query_store_unforce_plan @query_id = 48, @plan_id = 49;

-- Query Store hints: aplicar una pista a una consulta sin cambiar su texto (por ejemplo, una app de terceros)
EXEC sys.sp_query_store_set_hints @query_id = 48, @query_hints = N'OPTION (RECOMPILE)';
EXEC sys.sp_query_store_set_hints @query_id = 52, @query_hints = N'OPTION (MAXDOP 1, USE HINT(''DISALLOW_BATCH_MODE''))';
EXEC sys.sp_query_store_clear_hints @query_id = 48;

-- Consultas con más de un plan y gran diferencia de duración (posible regresión)
SELECT q.query_id, qt.query_sql_text, p.plan_id, rs.avg_duration, rs.last_execution_time
FROM sys.query_store_query q
JOIN sys.query_store_query_text qt ON qt.query_text_id = q.query_text_id
JOIN sys.query_store_plan p ON p.query_id = q.query_id
JOIN sys.query_store_runtime_stats rs ON rs.plan_id = p.plan_id
ORDER BY q.query_id, rs.avg_duration DESC;
```

- *Knowledge check*: restaurar el rendimiento tras una regresión de plan **sin cambiar el código** → **plan forcing**. Hacerlo automáticamente → **ajuste automático `FORCE_LAST_GOOD_PLAN`**.
- **Buenas prácticas:**
  - Modo de captura `AUTO` (no `ALL`) y tamaño máximo suficiente.
  - Que no pase a `READ_ONLY` por falta de espacio.
  - Revisar los planes forzados después de cambios de esquema.

### 3.4 Query Performance Insight (portal de Azure)

- Vista gráfica construida sobre **Query Store** para Azure SQL Database: principales consultas por CPU, duración, ejecuciones o E/S, con el texto y la evolución en el tiempo, y recomendaciones de rendimiento.
- Requiere Query Store activo.
- Complementos:
  - **Database watcher** (monitorización centralizada en Azure Data Explorer o Fabric Real-Time Intelligence).
  - **Azure Monitor** (métricas y *diagnostic settings* hacia Log Analytics).
  - **Intelligent Insights**.

---

## 4. Bloqueos (*blocking*) e interbloqueos (*deadlocks*)

### 4.1 Bloqueos

Un bloqueo es **normal y temporal**: una sesión espera a que otra libere un bloqueo incompatible. Es un problema cuando dura mucho, normalmente por transacciones largas, falta de índices (escaneos que bloquean muchas filas), interacción del usuario dentro de una transacción o **transacciones abiertas sin confirmar**.

```sql
-- Cadena de bloqueo y bloqueador cabeza (head blocker)
SELECT r.session_id, r.blocking_session_id, r.wait_type, r.wait_time, r.wait_resource, t.text
FROM sys.dm_exec_requests r
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.blocking_session_id <> 0;

-- El head blocker: bloquea a otros pero él no está bloqueado (blocking_session_id = 0 o sin petición activa)
SELECT s.session_id, s.status, s.login_name, s.host_name, s.program_name, s.open_transaction_count
FROM sys.dm_exec_sessions s
WHERE s.session_id IN (SELECT blocking_session_id FROM sys.dm_exec_requests WHERE blocking_session_id <> 0)
  AND s.session_id NOT IN (SELECT session_id FROM sys.dm_exec_requests WHERE blocking_session_id <> 0);
```

- *Knowledge check*: el bloqueador cabeza es la sesión con **`blocking_session_id = 0`** que aparece como `blocking_session_id` de otras.
- Una sesión en estado `sleeping` con `open_transaction_count > 0` es una transacción olvidada por la aplicación (falta un COMMIT o un ROLLBACK).
- **Resolver ahora:** `KILL <spid>`, tras valorar el *rollback* (que puede tardar; con ADR es rápido).
- **Prevenir:**
  - Transacciones **cortas**.
  - Índices adecuados.
  - RCSI.
  - Procesar en lotes (`TOP (5000)` en bucle).
  - Evitar la **escalada de bloqueos** (más de 5000 bloqueos pasa a bloqueo de tabla).
  - `SET LOCK_TIMEOUT`.

### 4.2 Interbloqueos

Dos o más sesiones se bloquean **mutuamente** en ciclo. El *deadlock monitor* elige una **víctima** (la de menor coste de *rollback*, o según `SET DEADLOCK_PRIORITY`) y la termina con el **error 1205**.

- **Capturar:**
  - Sesión de Extended Events **`system_health`**, evento `xml_deadlock_report`, en SQL Server y MI.
  - En Azure SQL Database, una sesión de **Extended Events** propia con destino `ring_buffer` o `event_file`, o Azure Monitor / *diagnostic settings* (categoría *Deadlocks*).
  - El **grafo de interbloqueo** (XML o `.xdl`) muestra los procesos, recursos y sentencias.
- **Prevenir:**
  1. Acceder a los objetos **siempre en el mismo orden**.
  2. Transacciones cortas, sin interacción del usuario.
  3. Índices que reduzcan las filas tocadas (y que eviten *key lookups* en las actualizaciones).
  4. Versionado de filas (RCSI o SNAPSHOT) para eliminar los interbloqueos entre lector y escritor.
  5. Un nivel de aislamiento más bajo si el negocio lo permite.
- **Gestionar en la aplicación:** capturar el **error 1205** y **reintentar** con espera exponencial (es un error transitorio).

```sql
-- Reintento en T-SQL (patrón)
DECLARE @intento INT = 1;
WHILE @intento <= 3
BEGIN
    BEGIN TRY
        BEGIN TRAN;
            -- ... trabajo ...
        COMMIT;
        BREAK;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        IF ERROR_NUMBER() IN (1205, 3960) AND @intento < 3
        BEGIN
            SET @intento += 1;
            WAITFOR DELAY '00:00:00.200';
        END
        ELSE THROW;
    END CATCH
END;
```

---

## Trampas típicas del examen

1. Business Critical = < 2 ms + réplica de lectura gratis. Hyperscale = 128 TB y réplicas con nombre. Serverless = cargas intermitentes con auto-pausa.
2. Azure SQL Database usa **RCSI** por defecto. SQL Server *on-premises* usa READ COMMITTED con bloqueos.
3. SNAPSHOT: la primera transacción en confirmar gana y la segunda recibe un **conflicto de actualización** (3960), no un interbloqueo.
4. **Key Lookup** se resuelve con **`INCLUDE`**, no reconstruyendo índices ni con `NOLOCK`.
5. Regresión de plan sin cambiar el código: **plan forcing** (o `FORCE_LAST_GOOD_PLAN`). Pista sin tocar el código: **Query Store hints**.
6. Head blocker: `blocking_session_id = 0` y aparece como bloqueador de otros.
7. Deadlock = error **1205**, se reintenta. Se previene con el mismo orden de acceso y transacciones cortas.
8. ADR siempre está activo en Azure SQL Database. Optimized locking (TID + LAQ) también, junto con RCSI.
9. Query Performance Insight depende de Query Store.

## Documentación

- [Niveles de servicio vCore](https://learn.microsoft.com/en-us/azure/azure-sql/database/service-tiers-sql-database-vcore) · [Serverless](https://learn.microsoft.com/en-us/azure/azure-sql/database/serverless-tier-overview) · [Hyperscale](https://learn.microsoft.com/en-us/azure/azure-sql/database/service-tier-hyperscale)
- [Niveles de aislamiento](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-transaction-isolation-level-transact-sql) · [Optimized locking](https://learn.microsoft.com/en-us/sql/relational-databases/performance/optimized-locking) · [Guía de bloqueos y versionado](https://learn.microsoft.com/en-us/sql/relational-databases/sql-server-transaction-locking-and-row-versioning-guide)
- [Query Store](https://learn.microsoft.com/en-us/sql/relational-databases/performance/monitoring-performance-by-using-the-query-store) · [Query Store hints](https://learn.microsoft.com/en-us/sql/relational-databases/performance/query-store-hints) · [Ajuste automático](https://learn.microsoft.com/en-us/sql/relational-databases/automatic-tuning/automatic-tuning)
- [Query Performance Insight](https://learn.microsoft.com/en-us/azure/azure-sql/database/query-performance-insight-use) · [Database watcher](https://learn.microsoft.com/en-us/azure/azure-sql/database-watcher-overview)
- [Entender y resolver bloqueos](https://learn.microsoft.com/en-us/troubleshoot/sql/database-engine/performance/understand-resolve-blocking) · [Guía de interbloqueos](https://learn.microsoft.com/en-us/sql/relational-databases/sql-server-deadlocks-guide)
