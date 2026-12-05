# D1-1 · Diseñar e implementar objetos de base de datos

> **Dominio 1** (35–40 %) · Módulo de Learn: [Design and implement database objects](https://learn.microsoft.com/en-us/training/modules/design-implement-database-objects/) · Lab: [01 – Create database objects](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/01-create-database-objects.html)

Objetivos oficiales que cubre:

- Tablas: tipos de datos, tamaño, columnas, índices y columnstore.
- Tablas especiales: In-Memory, temporales, externas, ledger y de grafo.
- Columnas e índices JSON.
- Restricciones PRIMARY KEY, FOREIGN KEY, UNIQUE, CHECK y DEFAULT.
- Secuencias.
- Particionado de tablas e índices.

---

## 1. Plataformas en las que aplica el temario

| Plataforma | Notas para el examen |
|---|---|
| **SQL Server 2025 (17.x)** | Aquí aparecen `vector`, `json`, `REGEXP_*`, `AI_GENERATE_*` y `CREATE EXTERNAL MODEL`. Algunas funciones necesitan `ALTER DATABASE SCOPED CONFIGURATION SET PREVIEW_FEATURES = ON` (por ejemplo, los índices vectoriales siguen en preview en SQL Server 2025). |
| **Azure SQL Database** | PaaS *evergreen*, el primero en recibir novedades. Niveles **General Purpose**, **Business Critical** (réplica de lectura gratis, latencia de E/S < 2 ms, **In-Memory OLTP**) e **Hyperscale** (hasta 128 TB, réplicas con nombre, serverless). Las particiones van siempre al filegroup `PRIMARY`. |
| **Azure SQL Managed Instance** | Compatibilidad casi total con SQL Server. Con la *update policy* **Always-up-to-date** recibe las novedades de Azure SQL Database (por ejemplo, DiskANN GA). |
| **SQL database in Microsoft Fabric** | Basada en el motor de Azure SQL Database. Replica automáticamente a OneLake en formato Delta. Su seguridad se gestiona con roles de área de trabajo e item permissions, además de los permisos de SQL. |

---

## 2. Tablas: tipos de datos, tamaño y columnas

**Regla de oro:** el tipo más pequeño que represente bien el dato. Las filas más estrechas caben más por página de 8 KB, lo que supone menos E/S, menos memoria y índices más pequeños.

| Necesidad | Tipo recomendado | Evitar |
|---|---|---|
| Enteros | `tinyint` (0–255), `smallint`, `int`, `bigint` | `bigint` para todo |
| Dinero o importes exactos | `decimal(p,s)` / `numeric` | `float` o `real` (aproximados) |
| Fechas | `date`, `time(n)`, `datetime2(n)`, `datetimeoffset(n)` (con zona horaria) | `datetime` (menor precisión y rango) |
| Texto Unicode | `nvarchar(n)`, o `varchar(n)` con collation `_UTF8` | `nvarchar(max)` sin motivo (LOB, no indexable como clave) |
| GUID | `uniqueidentifier` (con `NEWSEQUENTIALID()` como default si es clave agrupada) | `NEWID()` en clave agrupada (fragmentación) |
| Documentos JSON | **`json`** nativo (SQL Server 2025, Azure SQL) | `nvarchar(max)` sin `ISJSON` |
| Embeddings | **`vector(n)`** (float32, máximo 1998 dimensiones) | `varbinary` o JSON |
| Binarios | `varbinary(n)` / `varbinary(max)` | `image` (obsoleto) |

- **Tamaño de fila:** máximo 8.060 bytes *in-row*. Los tipos `(max)` y las columnas de longitud variable que no caben pasan a páginas *row-overflow* o LOB.
- **Columnas calculadas:** `Total AS (Cantidad * Precio) PERSISTED`. Se pueden indexar si son deterministas y precisas.
- **Columnas dispersas** (`SPARSE`): ahorran espacio cuando la mayoría de los valores son NULL.
- **Collation:** decide si las comparaciones distinguen mayúsculas y acentos. Always Encrypted determinista exige una collation `BIN2` en las columnas de texto.

### Índices

| Tipo | Cuándo usarlo |
|---|---|
| **Clustered (rowstore)** | Uno por tabla, define el orden físico. Una buena clave es estrecha, única, estática y creciente (por ejemplo, un `int IDENTITY`). |
| **Nonclustered** | Para búsquedas y joins selectivos. Con `INCLUDE (...)` se convierte en índice **cubriente** y elimina los *Key Lookup*. |
| **Filtrado** (`WHERE Estado = 'Activo'`) | Para subconjuntos pequeños y consultados a menudo. Ocupa menos y se mantiene más barato. |
| **Unique** | Garantiza unicidad. Es lo que crea internamente una restricción `UNIQUE`. |
| **Clustered columnstore (CCI)** | Tablas grandes de hechos o analíticas: compresión de hasta 10x y procesamiento en *batch mode*. Desde SQL Server 2022 puede ser **ordenado** (`ORDER (col)`), lo que mejora la eliminación de segmentos. |
| **Nonclustered columnstore (NCCI)** | Análisis operativo en tiempo real (HTAP) sobre una tabla OLTP rowstore. |
| **JSON index** | `CREATE JSON INDEX`, solo sobre columnas `json` (ver §4). |
| **Vector index** | `CREATE VECTOR INDEX ... TYPE = 'DiskANN'` (ver [D3-2](D3-2-busqueda-inteligente.md)). |

```sql
-- Índice cubriente: elimina el Key Lookup de la consulta por ClienteId
CREATE NONCLUSTERED INDEX IX_Pedido_ClienteId
    ON dbo.Pedido (ClienteId, FechaPedido DESC)
    INCLUDE (Total, Estado);

-- Columnstore agrupado para una tabla de hechos
CREATE CLUSTERED COLUMNSTORE INDEX CCI_VentasHecho ON dbo.VentasHecho;
```

> **Trampa:** columnstore **no** es la respuesta para búsquedas puntuales por clave (OLTP). Rowstore + nonclustered **no** es la respuesta para agregaciones sobre cientos de millones de filas.

---

## 3. Tablas especializadas

### 3.1 In-Memory OLTP (tablas optimizadas para memoria)

- Los datos viven en RAM y se accede a ellos sin bloqueos ni *latches* (control de concurrencia optimista multiversión).
- **Casos de uso:** carritos de compra, sesiones, ingesta de alta frecuencia, tablas de *staging* y sustitución de tablas temporales (`#temp`) en procesos muy concurrentes.
- **Durabilidad:** `SCHEMA_AND_DATA` (por defecto, durable) o `SCHEMA_ONLY` (se pierde al reiniciar; útil para *staging* o caché).
- **Índices:** *hash* (`BUCKET_COUNT` de 1 a 2 veces el número de valores distintos, ideal para igualdad) o *nonclustered* (rangos).
- **Procedimientos compilados de forma nativa:** `WITH NATIVE_COMPILATION, SCHEMABINDING` + `BEGIN ATOMIC`.
- **Disponibilidad:** SQL Server, MI y Azure SQL Database en **Business Critical / Premium**. No existe en General Purpose ni en Hyperscale.
- **Limitaciones:** el tamaño está limitado por la memoria. Learn indica que no admite tipos LOB (`varchar(max)` y similares).

```sql
CREATE TABLE dbo.CarritoSesion (
    SesionId   UNIQUEIDENTIFIER NOT NULL
        PRIMARY KEY NONCLUSTERED HASH WITH (BUCKET_COUNT = 1000000),
    ProductoId INT NOT NULL,
    Cantidad   INT NOT NULL,
    CreadoEn   DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
) WITH (MEMORY_OPTIMIZED = ON, DURABILITY = SCHEMA_AND_DATA);
```

### 3.2 Tablas temporales (*system-versioned*)

Guardan automáticamente la historia de cada fila. Sirven para auditoría, consultas *point-in-time*, recuperación de borrados accidentales y dimensiones de cambio lento.

```sql
CREATE TABLE dbo.Producto (
    ProductoId INT PRIMARY KEY,
    Nombre     NVARCHAR(100) NOT NULL,
    Precio     DECIMAL(10,2) NOT NULL,
    ValidoDesde DATETIME2 GENERATED ALWAYS AS ROW START HIDDEN NOT NULL,
    ValidoHasta DATETIME2 GENERATED ALWAYS AS ROW END   HIDDEN NOT NULL,
    PERIOD FOR SYSTEM_TIME (ValidoDesde, ValidoHasta)
) WITH (SYSTEM_VERSIONING = ON (
        HISTORY_TABLE = dbo.ProductoHistoria,
        HISTORY_RETENTION_PERIOD = 6 MONTHS));

-- ¿Qué precio tenía el producto el 1 de enero?
SELECT * FROM dbo.Producto FOR SYSTEM_TIME AS OF '2026-01-01T00:00:00' WHERE ProductoId = 42;
-- Subcláusulas: AS OF | FROM..TO | BETWEEN..AND | CONTAINED IN (..,..) | ALL
```

- Las columnas del periodo son `datetime2` en **UTC**.
- Para cambiar el esquema o borrar la tabla hay que hacer antes `SET (SYSTEM_VERSIONING = OFF)`.
- La tabla de historia admite su propio índice (por defecto, un columnstore agrupado si se crea sin indicar).

### 3.3 Tablas externas (virtualización de datos)

Permiten consultar datos que están fuera de la base de datos (Parquet, CSV o Delta en Azure Blob o ADLS Gen2, otras bases de datos, S3 en SQL Server 2022+) sin moverlos.

```sql
CREATE DATABASE SCOPED CREDENTIAL CredLago WITH IDENTITY = 'Managed Identity';
CREATE EXTERNAL DATA SOURCE Lago
    WITH (LOCATION = 'abs://datos@milago.blob.core.windows.net', CREDENTIAL = CredLago);
CREATE EXTERNAL FILE FORMAT Parquet WITH (FORMAT_TYPE = PARQUET);
CREATE EXTERNAL TABLE ext.Ventas2025 (
    VentaId INT, Fecha DATE, Importe DECIMAL(12,2)
) WITH (LOCATION = '/ventas/2025/', DATA_SOURCE = Lago, FILE_FORMAT = Parquet);

-- Alternativa ad hoc, sin crear tabla
SELECT TOP 10 * FROM OPENROWSET(BULK '/ventas/2025/*.parquet',
    DATA_SOURCE = 'Lago', FORMAT = 'PARQUET') AS v;
```

Contras: latencia de red, sin índices propios y estadísticas limitadas.

### 3.4 Tablas ledger

Ofrecen **evidencia criptográfica de manipulación** (*tamper-evidence*) al estilo blockchain. Cada transacción se encadena con hashes SHA-256 y los *digests* se guardan fuera de la base de datos (Azure Confidential Ledger o almacenamiento inmutable).

| Tipo | Operaciones | Uso |
|---|---|---|
| **Actualizable** (*updatable*) | INSERT, UPDATE y DELETE, con tabla de historia automática | Registros de negocio que cambian pero deben ser auditables |
| **Solo anexar** (*append-only*) | Solo INSERT | Logs, eventos, transacciones contables, resultados de ensayos |

```sql
-- Actualizable (la tabla de historia se crea sola; también se puede nombrar)
CREATE TABLE dbo.Cuenta (CuentaId INT PRIMARY KEY, Saldo DECIMAL(18,2))
WITH (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.CuentaHistoria), LEDGER = ON);

-- Solo anexar: la sintaxis real es LEDGER = ON (APPEND_ONLY = ON)
CREATE TABLE dbo.Movimiento (MovId BIGINT, CuentaId INT, Importe DECIMAL(18,2))
WITH (LEDGER = ON (APPEND_ONLY = ON));

-- Verificación
EXECUTE sys.sp_generate_database_ledger_digest;
EXECUTE sys.sp_verify_database_ledger_from_digest_storage;
```

- Una tabla **no se puede convertir** en ledger ni dejar de serlo después de crearla: hay que crear una nueva y migrar los datos.
- Se puede crear una **base de datos ledger**, en la que todas las tablas lo son por defecto.
- Ledger detecta la manipulación pero no la impide, y no sustituye a la auditoría.

> **Ojo:** el módulo de Learn escribe `WITH (LEDGER = ON, APPEND_ONLY = ON)`. La documentación de `CREATE TABLE` usa `LEDGER = ON (APPEND_ONLY = ON)`. En el examen, quédate con la idea de que *append-only* solo admite INSERT.

### 3.5 Tablas de grafo (SQL Graph)

Las tablas de nodos y de aristas modelan relaciones muchos a muchos complejas: redes sociales, recomendaciones, jerarquías y rutas.

```sql
CREATE TABLE dbo.Persona (PersonaId INT PRIMARY KEY, Nombre NVARCHAR(100)) AS NODE;
CREATE TABLE dbo.Ciudad  (CiudadId INT PRIMARY KEY, Nombre NVARCHAR(100)) AS NODE;
CREATE TABLE dbo.Amigo   (Desde DATE) AS EDGE;
CREATE TABLE dbo.ViveEn  (CONSTRAINT EC_ViveEn CONNECTION (dbo.Persona TO dbo.Ciudad)) AS EDGE;

INSERT INTO dbo.Amigo ($from_id, $to_id, Desde)
SELECT p1.$node_id, p2.$node_id, '2024-05-01'
FROM dbo.Persona p1, dbo.Persona p2 WHERE p1.PersonaId = 1 AND p2.PersonaId = 2;
```

- Columnas implícitas: `$node_id` en los nodos y `$edge_id`, `$from_id` y `$to_id` en las aristas.
- Las **restricciones de arista** (`CONNECTION (A TO B)`) limitan qué tipos de nodos puede unir una arista.
- Las consultas con `MATCH` y `SHORTEST_PATH` están en [D1-3](D1-3-tsql-avanzado.md#6-consultas-de-grafo-con-match).

---

## 4. Columnas e índices JSON

### Tipo `json` nativo (SQL Server 2025, Azure SQL Database, MI y Fabric)

- Guarda el documento en un **formato binario ya analizado**: lecturas más rápidas, actualizaciones parciales con `.modify()` y validación automática (no admite JSON mal formado).
- Hasta 2 GB por valor.
- Para compatibilidad con versiones anteriores se usa `nvarchar(max)` con `CHECK (ISJSON(col) = 1)`.

```sql
CREATE TABLE dbo.Evento (
    EventoId INT IDENTITY PRIMARY KEY,
    Datos    JSON NOT NULL
);

-- Índice JSON sobre rutas concretas (solo columnas de tipo json)
CREATE JSON INDEX IX_Evento_Datos ON dbo.Evento (Datos)
    FOR ('$.cliente.id', '$.tipo');

-- Consultas que puede usar el índice: JSON_VALUE, JSON_PATH_EXISTS, JSON_CONTAINS
SELECT EventoId FROM dbo.Evento
WHERE JSON_VALUE(Datos, '$.tipo') = 'compra';

-- Actualización parcial in situ (método modify del tipo json)
UPDATE dbo.Evento SET Datos.modify('$.estado', 'procesado') WHERE EventoId = 1;
```

### Patrón clásico (cualquier versión): columna calculada + índice

```sql
ALTER TABLE dbo.Pedido ADD ClienteEmail AS JSON_VALUE(DatosJson, '$.cliente.email');
CREATE INDEX IX_Pedido_ClienteEmail ON dbo.Pedido (ClienteEmail);
```

**Cuándo usar JSON y cuándo columnas relacionales:** JSON encaja con atributos variables o dispersos, cargas de API y metadatos de documentos. Los campos que se filtran, se unen o tienen restricciones deben ser columnas relacionales.

---

## 5. Restricciones

| Restricción | Detalles clave |
|---|---|
| **PRIMARY KEY** | Única y no nula. Crea un índice **clustered** por defecto (salvo que se diga `NONCLUSTERED` o ya exista otro clustered). Solo una por tabla. |
| **FOREIGN KEY** | Integridad referencial. Acciones: `ON DELETE/UPDATE NO ACTION` (por defecto), `CASCADE`, `SET NULL` y `SET DEFAULT`. **No crea índice:** indexa tú la columna FK para que los joins y las comprobaciones de borrado sean rápidos. |
| **UNIQUE** | Varias por tabla. En SQL Server admite **un único NULL** (para permitir varios, usa un índice único filtrado `WHERE col IS NOT NULL`). |
| **CHECK** | Regla de dominio por fila: `CHECK (Precio >= 0)`. Puede usar `REGEXP_LIKE` (SQL Server 2025). Una condición que da NULL se considera **cumplida**. |
| **DEFAULT** | Valor cuando no se especifica: `DEFAULT SYSUTCDATETIME()`, `DEFAULT NEXT VALUE FOR seq`. |

```sql
CREATE TABLE dbo.Cliente (
    ClienteId INT IDENTITY(1,1) CONSTRAINT PK_Cliente PRIMARY KEY,
    Email     NVARCHAR(256) NOT NULL CONSTRAINT UQ_Cliente_Email UNIQUE,
    Telefono  VARCHAR(20) NULL
        CONSTRAINT CK_Cliente_Telefono CHECK (REGEXP_LIKE(Telefono, '^\+?[0-9 ]{9,15}$')),
    Pais      CHAR(2) NOT NULL CONSTRAINT DF_Cliente_Pais DEFAULT 'ES',
    AltaEn    DATETIME2 NOT NULL CONSTRAINT DF_Cliente_AltaEn DEFAULT SYSUTCDATETIME()
);

ALTER TABLE dbo.Pedido ADD CONSTRAINT FK_Pedido_Cliente
    FOREIGN KEY (ClienteId) REFERENCES dbo.Cliente (ClienteId) ON DELETE NO ACTION;
```

- `WITH NOCHECK` añade la restricción sin validar los datos existentes. Queda como **no confiable** (`is_not_trusted = 1`) y el optimizador no la usa para simplificar planes. Para volver a confiar en ella: `ALTER TABLE ... WITH CHECK CHECK CONSTRAINT ...`.
- Pon **nombre explícito** a las restricciones: los nombres generados por el sistema rompen las comparaciones de esquema y los despliegues con DACPAC.

---

## 6. Secuencias

```sql
CREATE SEQUENCE dbo.SeqFactura AS INT
    START WITH 1000 INCREMENT BY 1
    MINVALUE 1000 NO MAXVALUE
    CACHE 50;          -- mejor rendimiento; puede dejar huecos si el servicio se reinicia

SELECT NEXT VALUE FOR dbo.SeqFactura;
-- Como valor por defecto en varias tablas:
ALTER TABLE dbo.FacturaEspaña ADD CONSTRAINT DF_FacturaES_Num DEFAULT (NEXT VALUE FOR dbo.SeqFactura) FOR Numero;
-- Reservar un bloque de valores
DECLARE @primero SQL_VARIANT;
EXEC sys.sp_sequence_get_range @sequence_name = N'dbo.SeqFactura', @range_size = 100, @range_first_value = @primero OUTPUT;
```

| | `IDENTITY` | `SEQUENCE` |
|---|---|---|
| Ámbito | Una columna de una tabla | Objeto independiente que pueden compartir varias tablas |
| Valor antes del INSERT | No (se usa `SCOPE_IDENTITY()` después) | Sí (`NEXT VALUE FOR`) |
| Reinicio o ciclo | `DBCC CHECKIDENT` | `ALTER SEQUENCE ... RESTART`, `CYCLE` |
| Huecos | Sí (rollbacks, reinicios) | Sí (rollbacks, `CACHE`) |

> Ninguno de los dos garantiza números **sin huecos**. Si la ley exige numeración correlativa (por ejemplo, facturas), hace falta lógica transaccional propia.

---

## 7. Particionado de tablas e índices

Divide una tabla grande en particiones según una columna (normalmente una fecha).

**Ventajas:**

- Mantenimiento por partición: reconstruir índices o comprimir solo una partición.
- Carga y archivado casi instantáneos con `SWITCH`.
- Borrado rápido con `TRUNCATE ... WITH (PARTITIONS (n))`.
- Eliminación de particiones (*partition elimination*) en las consultas que filtran por la clave.

```sql
-- 1) Función: límites. RANGE RIGHT = cada límite pertenece a la partición de su derecha
CREATE PARTITION FUNCTION pfTrimestre (DATE)
    AS RANGE RIGHT FOR VALUES ('2026-01-01', '2026-04-01', '2026-07-01', '2026-10-01');
-- 4 límites = 5 particiones

-- 2) Esquema: dónde guardar cada partición (en Azure SQL Database, siempre PRIMARY)
CREATE PARTITION SCHEME psTrimestre AS PARTITION pfTrimestre ALL TO ([PRIMARY]);

-- 3) Tabla sobre el esquema; la clave de partición debe formar parte de los índices únicos
CREATE TABLE dbo.Pedido (
    PedidoId BIGINT NOT NULL, FechaPedido DATE NOT NULL, Total DECIMAL(12,2),
    CONSTRAINT PK_Pedido PRIMARY KEY CLUSTERED (FechaPedido, PedidoId)
) ON psTrimestre (FechaPedido);

-- ¿En qué partición cae una fecha?
SELECT $PARTITION.pfTrimestre('2026-05-10');   -- 3

-- Ventana deslizante: archivar la partición más antigua y añadir una nueva
ALTER TABLE dbo.Pedido SWITCH PARTITION 1 TO dbo.PedidoArchivo;   -- solo metadatos
ALTER PARTITION SCHEME psTrimestre NEXT USED [PRIMARY];
ALTER PARTITION FUNCTION pfTrimestre() SPLIT RANGE ('2027-01-01');
ALTER PARTITION FUNCTION pfTrimestre() MERGE RANGE ('2026-01-01');
```

- **Índices alineados:** usan la misma función y esquema que la tabla. Son obligatorios para hacer `SWITCH`.
- La tabla de destino de un `SWITCH` debe tener la misma estructura, los mismos índices y estar en el mismo filegroup. La partición de destino debe estar vacía.
- **RANGE LEFT y RANGE RIGHT:** con fechas casi siempre se usa `RIGHT`, para que el límite `'2026-04-01'` sea el primer día de su partición.
- **Particionar no acelera por sí solo** las consultas que no filtran por la clave de partición. Su ventaja principal es la manejabilidad.
- Los **índices vectoriales no admiten particionado**.

---

## Trampas típicas del examen

1. Una **FK no crea índice** automáticamente. Una PK sí (clustered por defecto).
2. `UNIQUE` admite un solo NULL. Para permitir varios NULL, usa un índice único filtrado.
3. Una tabla temporal necesita **dos columnas `datetime2`** (`ROW START` y `ROW END`) + `PERIOD FOR SYSTEM_TIME`.
4. **Ledger append-only** bloquea UPDATE y DELETE. La tabla no se puede convertir en ledger después de creada.
5. In-Memory OLTP en Azure SQL Database solo está en **Business Critical / Premium**.
6. `SEQUENCE` se comparte entre tablas y da el valor **antes** del INSERT. `IDENTITY` está ligado a una columna.
7. `SWITCH PARTITION` requiere índices **alineados** y una partición de destino vacía.
8. El tipo `json` admite `CREATE JSON INDEX`. Con `nvarchar(max)` se indexa mediante una columna calculada.
9. Las restricciones `WITH NOCHECK` quedan *not trusted* y el optimizador las ignora.

## Autoevaluación rápida

1. Necesitas saber qué precio tenía un producto el día que se hizo un pedido de hace 8 meses, sin cambiar la aplicación. ¿Qué tipo de tabla usas?
2. Los auditores exigen prueba criptográfica de que nadie ha modificado los apuntes contables, y estos nunca se modifican. ¿Qué configuración eliges?
3. ¿Cuántas particiones crea `RANGE RIGHT FOR VALUES (10, 20, 30)`? ¿En cuál cae el valor 20?
4. ¿Qué objeto usarías para numerar pedidos de tres tablas distintas con un único contador?

<details><summary>Respuestas</summary>

1. Tabla temporal *system-versioned* con `FOR SYSTEM_TIME AS OF`.
2. Tabla ledger **append-only** (`LEDGER = ON (APPEND_ONLY = ON)`), con digests en almacenamiento inmutable o Azure Confidential Ledger.
3. Crea 4 particiones. Con `RANGE RIGHT`, el 20 cae en la tercera (`[20, 30)`).
4. Una `SEQUENCE` con `NEXT VALUE FOR` como DEFAULT en las tres tablas.
</details>

## Documentación

- [CREATE TABLE](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-table-transact-sql) · [Índices: guía de diseño](https://learn.microsoft.com/en-us/sql/relational-databases/sql-server-index-design-guide) · [Columnstore](https://learn.microsoft.com/en-us/sql/relational-databases/indexes/columnstore-indexes-overview)
- [In-Memory OLTP](https://learn.microsoft.com/en-us/sql/relational-databases/in-memory-oltp/overview-and-usage-scenarios) · [Tablas temporales](https://learn.microsoft.com/en-us/sql/relational-databases/tables/temporal/overview) · [Ledger](https://learn.microsoft.com/en-us/sql/relational-databases/security/ledger/ledger-overview) · [SQL Graph](https://learn.microsoft.com/en-us/sql/relational-databases/graphs/sql-graph-overview)
- [Virtualización de datos](https://learn.microsoft.com/en-us/sql/relational-databases/polybase/overview) · [Tipo json](https://learn.microsoft.com/en-us/sql/t-sql/data-types/json-data-type) · [CREATE JSON INDEX](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-json-index-transact-sql)
- [Secuencias](https://learn.microsoft.com/en-us/sql/relational-databases/sequence-numbers/sequence-numbers) · [Tablas e índices particionados](https://learn.microsoft.com/en-us/sql/relational-databases/partitions/partitioned-tables-and-indexes)
