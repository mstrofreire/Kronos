# D1-3 · Escribir código T-SQL avanzado

> **Dominio 1** · Módulo de Learn: [Write advanced SQL code](https://learn.microsoft.com/en-us/training/modules/write-advanced-sql-code/) · Lab: [03 – Write advanced T-SQL code](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/03-write-advanced-tsql-code.html)

Objetivos oficiales:

- CTE y funciones de ventana.
- Funciones JSON: `JSON_OBJECT`, `JSON_ARRAY`, `JSON_ARRAYAGG`, `JSON_CONTAINS`, `OPENJSON` y `JSON_VALUE`.
- Expresiones regulares: `REGEXP_LIKE`, `REGEXP_REPLACE`, `REGEXP_SUBSTR`, `REGEXP_INSTR`, `REGEXP_COUNT`, `REGEXP_MATCHES` y `REGEXP_SPLIT_TO_TABLE`.
- Coincidencia aproximada de cadenas: `EDIT_DISTANCE`, `EDIT_DISTANCE_SIMILARITY` y `JARO_WINKLER_DISTANCE`.
- Consultas de grafo con `MATCH`.
- Subconsultas correlacionadas.
- Control de errores.

---

## 1. Expresiones de tabla comunes (CTE)

```sql
-- CTE simple: legibilidad, y se puede referenciar varias veces en la misma sentencia
WITH VentasCliente AS (
    SELECT ClienteId, SUM(Total) AS Total
    FROM Ventas.Pedido
    WHERE FechaPedido >= '2026-01-01'
    GROUP BY ClienteId
)
SELECT c.Nombre, v.Total
FROM VentasCliente AS v JOIN Ventas.Cliente AS c ON c.ClienteId = v.ClienteId
WHERE v.Total > 10000;

-- CTE recursiva: jerarquía de profundidad variable (todos los subordinados de un jefe)
WITH Organigrama AS (
    SELECT EmpleadoId, Nombre, JefeId, 0 AS Nivel            -- miembro ancla
    FROM RRHH.Empleado WHERE EmpleadoId = 1
    UNION ALL
    SELECT e.EmpleadoId, e.Nombre, e.JefeId, o.Nivel + 1      -- miembro recursivo
    FROM RRHH.Empleado AS e
    JOIN Organigrama   AS o ON e.JefeId = o.EmpleadoId
)
SELECT * FROM Organigrama
OPTION (MAXRECURSION 200);   -- por defecto 100; 0 = sin límite
```

- Una CTE vive **solo durante la sentencia siguiente**. No se materializa: si se referencia dos veces, se evalúa dos veces.
- La recursiva necesita `UNION ALL` entre el miembro ancla y el recursivo. Si supera `MAXRECURSION`, da error.
- La sentencia previa a `WITH` debe terminar en `;`.
- **CTE frente a tabla temporal:** si el resultado intermedio se reutiliza en varias sentencias o necesita índices, una `#temp` es mejor.

---

## 2. Funciones de ventana

`función() OVER ( [PARTITION BY ...] [ORDER BY ...] [ROWS | RANGE marco] )`. Calculan **sin colapsar** las filas, al contrario que `GROUP BY`.

| Familia | Funciones |
|---|---|
| Ranking | `ROW_NUMBER()` (1,2,3,4), `RANK()` (1,2,2,4), `DENSE_RANK()` (1,2,2,3), `NTILE(n)` |
| Agregado | `SUM`, `AVG`, `COUNT`, `MIN` y `MAX` con `OVER` |
| Desplazamiento | `LAG(col, n, def)`, `LEAD(...)`, `FIRST_VALUE`, `LAST_VALUE` |
| Distribución | `PERCENT_RANK`, `CUME_DIST`, `PERCENTILE_CONT`, `PERCENTILE_DISC` |

```sql
SELECT PedidoId, ClienteId, FechaPedido, Total,
    -- Total acumulado por cliente (running total)
    SUM(Total) OVER (PARTITION BY ClienteId ORDER BY FechaPedido
                     ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS Acumulado,
    -- Media móvil de 3 pedidos
    AVG(Total) OVER (PARTITION BY ClienteId ORDER BY FechaPedido
                     ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS MediaMovil3,
    -- Diferencia con el pedido anterior
    Total - LAG(Total, 1, 0) OVER (PARTITION BY ClienteId ORDER BY FechaPedido) AS DifAnterior,
    -- Porcentaje sobre el total del cliente
    100.0 * Total / SUM(Total) OVER (PARTITION BY ClienteId) AS PctCliente
FROM Ventas.Pedido;

-- Top N por grupo: el pedido más reciente de cada cliente
WITH Ordenados AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY ClienteId ORDER BY FechaPedido DESC) AS rn
    FROM Ventas.Pedido
)
SELECT * FROM Ordenados WHERE rn = 1;

-- Cláusula WINDOW (SQL Server 2022+): reutilizar la definición
SELECT PedidoId, SUM(Total) OVER w AS Acum, COUNT(*) OVER w AS Num
FROM Ventas.Pedido
WINDOW w AS (PARTITION BY ClienteId ORDER BY FechaPedido);
```

- Con `ORDER BY` y sin marco explícito, el marco por defecto es `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`. Con fechas duplicadas suma las filas "empatadas" y además es más lento (usa una *spool* en disco). Para totales acumulados, especifica **`ROWS`**.
- `LAST_VALUE` con el marco por defecto devuelve la fila actual. Para obtener el último real necesitas `ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING`.
- Las funciones de ventana no se pueden usar en `WHERE` (se evalúan después). Se envuelven en una CTE o una subconsulta.
- El *knowledge check* oficial pregunta por esto: un total acumulado se resuelve con un agregado y `OVER (ORDER BY)`, no con subconsultas correlacionadas ni *self-joins*.

---

## 3. Funciones JSON

| Función | Qué hace | Disponible desde |
|---|---|---|
| `ISJSON(x [, tipo])` | Valida (1/0) | 2016 (con tipo, 2022) |
| `JSON_VALUE(j, ruta)` | Extrae un **escalar** (`nvarchar(4000)`) | 2016 |
| `JSON_QUERY(j, ruta)` | Extrae un **objeto o array** | 2016 |
| `JSON_MODIFY(j, ruta, valor)` | Devuelve el JSON modificado | 2016 |
| `OPENJSON(j [, ruta]) [WITH (...)]` | JSON → filas y columnas | 2016 |
| `FOR JSON PATH / AUTO` | Filas → JSON | 2016 |
| `JSON_PATH_EXISTS(j, ruta)` | 1 o 0 según exista la ruta | 2022 |
| `JSON_OBJECT('k':v, ...)` | Construye un objeto | 2022 |
| `JSON_ARRAY(v1, v2, ...)` | Construye un array | 2022 |
| `JSON_ARRAYAGG(expr [ORDER BY ...])` | **Agregado:** filas → array | 2025 / Azure SQL |
| `JSON_OBJECTAGG(k : v)` | **Agregado:** filas → objeto | 2025 / Azure SQL |
| `JSON_CONTAINS(j, valor [, ruta] [, modo])` | ¿Contiene el valor? (1, 0 o NULL) | 2025 / Azure SQL |

```sql
-- Relacional → JSON anidado: cliente con su array de pedidos
SELECT JSON_OBJECT(
         'clienteId': c.ClienteId,
         'nombre':    c.Nombre,
         'pedidos':   JSON_ARRAYAGG(
                         JSON_OBJECT('id': p.PedidoId, 'total': p.Total)
                         ORDER BY p.FechaPedido DESC)
         ABSENT ON NULL)                    -- omite claves con NULL (por defecto NULL ON NULL)
FROM Ventas.Cliente AS c
JOIN Ventas.Pedido  AS p ON p.ClienteId = c.ClienteId
GROUP BY c.ClienteId, c.Nombre;

-- Alternativa clásica con FOR JSON
SELECT c.ClienteId, c.Nombre,
       (SELECT p.PedidoId AS id, p.Total AS total FROM Ventas.Pedido p
        WHERE p.ClienteId = c.ClienteId FOR JSON PATH) AS pedidos
FROM Ventas.Cliente c
FOR JSON PATH, ROOT('clientes');            -- WITHOUT_ARRAY_WRAPPER quita los [ ]

-- JSON → filas
DECLARE @j NVARCHAR(MAX) = N'{"pedido":{"id":7,"lineas":[{"sku":"A1","cant":2},{"sku":"B2","cant":1}]}}';
SELECT l.sku, l.cant
FROM OPENJSON(@j, '$.pedido.lineas')
     WITH (sku VARCHAR(10) '$.sku', cant INT '$.cant') AS l;

-- Extraer y filtrar
SELECT JSON_VALUE(@j, '$.pedido.id')                AS PedidoId,   -- '7' (texto)
       JSON_QUERY(@j, '$.pedido.lineas')            AS Lineas,     -- array JSON
       JSON_PATH_EXISTS(@j, '$.pedido.cliente')     AS TieneCliente; -- 0

-- JSON_CONTAINS: el valor de búsqueda es un escalar SQL; el tipo SQL importa
DECLARE @d JSON = '{"tags":["sql","ai"],"nivel":3}';
SELECT JSON_CONTAINS(@d, 'sql', '$.tags[*]') AS TieneSql,   -- 1
       JSON_CONTAINS(@d, 3, '$.nivel')       AS Nivel3,     -- 1 (comparación numérica)
       JSON_CONTAINS(@d, 's%', '$.tags[*]', 1) AS ConLike;  -- modo 1 = semántica LIKE
```

- **Modo de ruta `lax` (por defecto) o `strict`:** en `lax`, una ruta que no existe devuelve NULL. En `strict` da **error**.
- `JSON_VALUE` devuelve **texto**: para comparar números hay que hacer `CAST`. `JSON_CONTAINS` compara usando el **tipo SQL** del valor buscado.
- `JSON_VALUE` sobre un objeto devuelve NULL en modo `lax`. Para objetos y arrays se usa `JSON_QUERY`.
- `RETURNING json` en `JSON_OBJECT`, `JSON_ARRAY` y `JSON_ARRAYAGG` devuelve el tipo `json` nativo en lugar de `nvarchar(max)`.
- Para el RAG, `FOR JSON PATH` o `JSON_ARRAYAGG` convierten los resultados en el contexto que se envía al modelo (ver [D3-3](D3-3-rag.md)).

---

## 4. Expresiones regulares (SQL Server 2025, Azure SQL Database, MI *Always-up-to-date* y Fabric)

Basadas en la sintaxis de la librería **RE2**. Los *flags* son `c` (distingue mayúsculas, **por defecto**), `i` (no distingue), `m` (multilínea: `^` y `$` por línea) y `s` (el `.` también coincide con `\n`).

| Función | Devuelve | Ejemplo |
|---|---|---|
| `REGEXP_LIKE(s, patrón [, flags])` | **Booleano**: se usa como predicado en `WHERE`, `CHECK` o `CASE WHEN` | `WHERE REGEXP_LIKE(Email, '^[^@\s]+@[^@\s]+\.[a-z]{2,}$', 'i')` |
| `REGEXP_REPLACE(s, patrón [, reemplazo [, inicio [, ocurrencia [, flags]]]])` | Cadena (ocurrencia 0 = todas) | Enmascarar o normalizar teléfonos |
| `REGEXP_SUBSTR(s, patrón [, inicio [, ocurrencia [, flags [, grupo]]]])` | La subcadena que coincide (o un grupo de captura) | Extraer el dominio de un email |
| `REGEXP_INSTR(s, patrón [, inicio [, ocurrencia [, opción_retorno [, flags [, grupo]]]]])` | Posición (0 si no hay coincidencia) | Opción 0 = inicio, 1 = posición siguiente al final |
| `REGEXP_COUNT(s, patrón [, inicio [, flags]])` | Número de coincidencias | Contar hashtags |
| `REGEXP_MATCHES(s, patrón [, flags])` | **Tabla**: `match_id`, `start_position`, `end_position`, `match_value`, `substring_matches` (JSON) | Todas las coincidencias con sus grupos |
| `REGEXP_SPLIT_TO_TABLE(s, patrón [, flags])` | **Tabla**: `value`, `ordinal` | Partir por varios separadores |

```sql
-- Validación en una restricción
ALTER TABLE Ventas.Cliente ADD CONSTRAINT CK_Cliente_CP CHECK (REGEXP_LIKE(CodigoPostal, '^[0-9]{5}$'));

-- Normalizar: dejar solo dígitos
SELECT REGEXP_REPLACE('+34 (91) 555-12-34', '[^0-9]', '') AS Telefono;   -- 34915551234

-- Extraer el dominio (grupo de captura 1)
SELECT REGEXP_SUBSTR('ana@contoso.com', '@([a-z0-9.-]+)$', 1, 1, 'i', 1) AS Dominio;  -- contoso.com

-- Enmascarar los 12 primeros dígitos de una tarjeta
SELECT REGEXP_REPLACE('4111 1111 1111 1234', '^(\d{4} ){3}', '**** **** **** ');

-- Todas las coincidencias
SELECT * FROM REGEXP_MATCHES('Aprendiendo #AzureSQL y #DP800', '#[A-Za-z0-9_]+');

-- Partir por coma, punto y coma o barra vertical
SELECT value, ordinal FROM REGEXP_SPLIT_TO_TABLE('sql;ia|vectores,rag', '[;|,]');
```

- **Compatibilidad:** `REGEXP_LIKE`, `REGEXP_MATCHES` y `REGEXP_SPLIT_TO_TABLE` requieren **nivel de compatibilidad 170**. Las dos funciones de tabla se pueden habilitar en niveles inferiores con `ALLOW_BUILTIN_TVF_IN_ALL_COMPAT_LEVELS`. El resto de funciones escalares funcionan en cualquier nivel.
- Las expresiones regulares no usan índices (`REGEXP_LIKE` en `WHERE` recorre la tabla). Conviene prefiltrar con predicados *sargables*.
- **LIKE frente a regex:** `LIKE` solo admite `%`, `_` y `[ ]`. Las expresiones regulares añaden cuantificadores, alternancias, grupos y anclas.
- Learn escribe a veces `REGEXP_LIKE(...) = 1`. En la documentación, `REGEXP_LIKE` devuelve un booleano y se usa directamente como predicado.

---

## 5. Coincidencia aproximada de cadenas (*fuzzy matching*)

GA desde SQL Server 2025 CU11 (antes en preview con `PREVIEW_FEATURES = ON`). Disponible en Azure SQL Database y Fabric.

| Función | Devuelve | Interpretación | Ideal para |
|---|---|---|---|
| `EDIT_DISTANCE(s1, s2 [, max])` | `int` | Nº de inserciones, borrados, sustituciones y transposiciones (**Damerau-Levenshtein**, OSA). **0 = idénticas.** Si la distancia supera `max`, devuelve `max + 1` | Erratas, códigos |
| `EDIT_DISTANCE_SIMILARITY(s1, s2)` | `int` 0–100 | `(1 − distancia / longitud_mayor) × 100`. **100 = idénticas** | Umbrales "≥ 80 % parecido" |
| `JARO_WINKLER_DISTANCE(s1, s2)` | `float` 0–1 | Distancia que da más peso al **prefijo común**. Según la documentación, **0 = idénticas** (Colour/Color = 0,033) | Nombres de persona cortos |
| `JARO_WINKLER_SIMILARITY(s1, s2)` | `int` 0–100 | Similitud Jaro-Winkler. **100 = idénticas** (Colour/Color = 97) | Nombres, con umbral en porcentaje |

```sql
-- Posibles duplicados de clientes por nombre (con un prefiltro barato)
SELECT a.ClienteId, b.ClienteId, a.Nombre, b.Nombre,
       JARO_WINKLER_SIMILARITY(a.Nombre, b.Nombre) AS SimNombre,
       EDIT_DISTANCE(a.Email, b.Email, 3)          AS DistEmail
FROM Ventas.Cliente a
JOIN Ventas.Cliente b
  ON a.ClienteId < b.ClienteId
 AND LEFT(a.Apellido, 1) = LEFT(b.Apellido, 1)          -- bloqueo o prefiltro
 AND a.CodigoPostal = b.CodigoPostal
WHERE JARO_WINKLER_SIMILARITY(a.Nombre, b.Nombre) >= 90;
```

> ⚠️ **Discrepancia Learn y documentación:** el módulo de Learn trata `JARO_WINKLER_DISTANCE` como una *puntuación* en la que 1 significa idénticas (MARTHA/MARHTA ≈ 0,96). La [documentación oficial](https://learn.microsoft.com/en-us/sql/t-sql/functions/jaro-winkler-distance-transact-sql) indica que es una **distancia** (Colour/Color = 0,033, cerca de 0 = parecidas) y que la similitud es `JARO_WINKLER_SIMILARITY` (0–100). En el examen, fíjate en si la pregunta habla de *distance* o de *similarity*.

- Son **costosas**: comparan carácter a carácter y no usan índices. Antes hay que reducir los candidatos con filtros exactos (código postal, primera letra, longitud parecida).
- **Jaro-Winkler** para nombres cortos y **edit distance** para cadenas más largas, como direcciones o descripciones. En el *knowledge check*, para encontrar "Jon Smyth" buscando "John Smith" la respuesta es Jaro-Winkler, no `LIKE`, `SOUNDEX` ni regex.
- Para similitud **semántica** (sinónimos, otros idiomas) no sirven: se usan embeddings y vectores ([D3-2](D3-2-busqueda-inteligente.md)).

---

## 6. Consultas de grafo con MATCH

```sql
-- Amigos de Ana
SELECT p2.Nombre
FROM dbo.Persona p1, dbo.Amigo a, dbo.Persona p2
WHERE MATCH(p1-(a)->p2) AND p1.Nombre = 'Ana';

-- Amigos de amigos que viven en Madrid (patrón encadenado)
SELECT DISTINCT p3.Nombre
FROM dbo.Persona p1, dbo.Amigo a1, dbo.Persona p2, dbo.Amigo a2, dbo.Persona p3,
     dbo.ViveEn v, dbo.Ciudad c
WHERE MATCH(p1-(a1)->p2-(a2)->p3 AND p3-(v)->c)
  AND p1.Nombre = 'Ana' AND c.Nombre = 'Madrid' AND p3.PersonaId <> p1.PersonaId;

-- Camino más corto (SQL Server 2019+): cuántos saltos hay entre Ana y el resto
SELECT p1.Nombre AS Origen,
       STRING_AGG(p2.Nombre, ' -> ') WITHIN GROUP (GRAPH PATH) AS Ruta,
       LAST_VALUE(p2.Nombre) WITHIN GROUP (GRAPH PATH) AS Destino,
       COUNT(p2.PersonaId) WITHIN GROUP (GRAPH PATH) AS Saltos
FROM dbo.Persona p1, dbo.Amigo FOR PATH a, dbo.Persona FOR PATH p2
WHERE MATCH(SHORTEST_PATH(p1(-(a)->p2)+)) AND p1.Nombre = 'Ana';
```

- Sintaxis: `nodo-(arista)->nodo`. La flecha indica la dirección. Para ambas direcciones se combinan dos `MATCH` con `OR` (o se usa `<-`).
- Las tablas se listan en el `FROM` separadas por comas, sin `JOIN`. `MATCH` va en el `WHERE`.
- `SHORTEST_PATH` usa `FOR PATH` y las funciones de agregado `WITHIN GROUP (GRAPH PATH)`. `+` significa uno o más saltos y `{1,3}` entre 1 y 3.
- **¿Grafo o CTE recursiva?** El grafo es más legible para relaciones muchos a muchos y patrones de varios tipos de nodo. Para una jerarquía simple padre-hijo basta una CTE recursiva (o `hierarchyid`).

---

## 7. Subconsultas correlacionadas

Una subconsulta que **referencia columnas de la consulta externa**. Conceptualmente se evalúa una vez por fila exterior, aunque el optimizador suele convertirla en un *join* o un *semi-join*.

```sql
-- Pedidos por encima de la media de SU cliente
SELECT p.PedidoId, p.ClienteId, p.Total
FROM Ventas.Pedido AS p
WHERE p.Total > (SELECT AVG(p2.Total) FROM Ventas.Pedido AS p2 WHERE p2.ClienteId = p.ClienteId);

-- EXISTS / NOT EXISTS: semi-join y anti-semi-join
SELECT c.ClienteId, c.Nombre
FROM Ventas.Cliente AS c
WHERE NOT EXISTS (SELECT 1 FROM Ventas.Pedido AS p WHERE p.ClienteId = c.ClienteId);  -- clientes sin pedidos

-- APPLY: correlación que devuelve varias columnas o filas (los 3 últimos pedidos por cliente)
SELECT c.Nombre, u.PedidoId, u.FechaPedido
FROM Ventas.Cliente AS c
CROSS APPLY (SELECT TOP (3) PedidoId, FechaPedido FROM Ventas.Pedido p
             WHERE p.ClienteId = c.ClienteId ORDER BY FechaPedido DESC) AS u;
```

- Usa `EXISTS` en lugar de `COUNT(*) > 0`, porque se detiene en la primera coincidencia.
- **`NOT IN` con NULL:** si la subconsulta devuelve algún NULL, `NOT IN` devuelve **cero filas**. `NOT EXISTS` no tiene ese problema.
- Una subconsulta escalar correlacionada en el `SELECT` que se repite por cada fila puede ser lenta. Se puede reescribir como *join* con agregación, función de ventana o `APPLY`.

---

## 8. Control de errores

```sql
CREATE OR ALTER PROCEDURE Ventas.usp_Transferir @Origen INT, @Destino INT, @Importe DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @Importe <= 0
            THROW 50001, N'El importe debe ser positivo.', 1;     -- error de negocio (≥ 50000)

        BEGIN TRANSACTION;
            UPDATE Banca.Cuenta SET Saldo -= @Importe WHERE CuentaId = @Origen;
            IF @@ROWCOUNT = 0 THROW 50002, N'Cuenta origen inexistente.', 1;
            UPDATE Banca.Cuenta SET Saldo += @Importe WHERE CuentaId = @Destino;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;   -- -1 = transacción no confirmable, 1 = confirmable

        INSERT INTO dbo.LogErrores (Numero, Severidad, Estado, Procedimiento, Linea, Mensaje, Fecha)
        VALUES (ERROR_NUMBER(), ERROR_SEVERITY(), ERROR_STATE(), ERROR_PROCEDURE(),
                ERROR_LINE(), ERROR_MESSAGE(), SYSUTCDATETIME());

        THROW;   -- relanza el error original (conserva número y línea)
    END CATCH
END;
```

| | `THROW` | `RAISERROR` |
|---|---|---|
| Recomendado | ✅ Sí (2012+) | Heredado |
| Relanzar el error original | `THROW;` sin parámetros dentro del `CATCH` | No puede |
| Severidad | Siempre 16 | Configurable (0–25). Con 0–10 es informativo y no salta al `CATCH` |
| Números | ≥ 50000, no requiere `sys.messages` | Puede usar mensajes de `sys.messages` |
| `;` previo | **Obligatorio** en la sentencia anterior | No |

- **`TRY...CATCH` no captura:** errores de compilación o de resolución de nombres diferida en el mismo ámbito, errores de severidad ≤ 10 (avisos) ni errores de severidad ≥ 20 que cortan la conexión.
- **`XACT_ABORT ON`:** casi cualquier error de ejecución revierte toda la transacción. Se combina con `TRY...CATCH` para registrar y relanzar el error. Es el patrón del *knowledge check*.
- **`@@TRANCOUNT` frente a `XACT_STATE()`:** `XACT_STATE() = -1` significa que la transacción está condenada y solo se puede hacer `ROLLBACK`.
- **Transacciones anidadas:** un `ROLLBACK` interno deshace **todo** hasta la transacción más externa. Para deshacer solo una parte se usa `SAVE TRANSACTION nombre` + `ROLLBACK TRANSACTION nombre`.
- Los **reintentos** de errores transitorios (1205 interbloqueo, 40613 base de datos no disponible, 40501 servicio ocupado) se gestionan en la aplicación o con un bucle `WHILE` y `WAITFOR DELAY`.

---

## Otras funciones modernas que conviene reconocer

- `STRING_AGG(col, ',') WITHIN GROUP (ORDER BY ...)`, `STRING_SPLIT(s, ',', 1)` (con ordinal desde 2022), `TRIM`, `CONCAT_WS`.
- `GREATEST` y `LEAST`, `DATE_BUCKET`, `GENERATE_SERIES`, `DATETRUNC` y `IS [NOT] DISTINCT FROM` (2022).
- Novedades de SQL Server 2025: `UNISTR`, `SUBSTRING` con longitud opcional, `PRODUCT()`, `BASE64_ENCODE` y `BASE64_DECODE`, `CURRENT_DATE` y el operador `||` de concatenación.

## Trampas típicas del examen

1. Total acumulado: agregado + `OVER (ORDER BY ... ROWS ...)`. Ni subconsulta ni *self-join*.
2. Un array JSON por grupo se obtiene con `JSON_ARRAYAGG` (+ `JSON_OBJECT`). `OPENJSON` hace lo contrario.
3. `JSON_VALUE` devuelve escalares y `JSON_QUERY` objetos o arrays. Con `strict`, una ruta inexistente da error.
4. `REGEXP_LIKE` requiere compatibilidad 170 y es un predicado booleano. El flag por defecto es `c` (distingue mayúsculas).
5. `EDIT_DISTANCE` es una distancia (0 = igual). Las funciones `*_SIMILARITY` dan 0–100 (100 = igual).
6. `NOT IN` con NULL devuelve vacío. Usa `NOT EXISTS`.
7. Patrón transaccional: `TRY...CATCH` + `IF @@TRANCOUNT > 0 ROLLBACK` + `THROW`.
8. Jerarquía de profundidad variable: **CTE recursiva**. `MAXRECURSION` por defecto vale 100.
9. `MATCH` solo funciona con tablas `AS NODE` y `AS EDGE`, en el `WHERE` y con el `FROM` separado por comas.

## Documentación

- [WITH (CTE)](https://learn.microsoft.com/en-us/sql/t-sql/queries/with-common-table-expression-transact-sql) · [OVER](https://learn.microsoft.com/en-us/sql/t-sql/queries/select-over-clause-transact-sql)
- [Funciones JSON](https://learn.microsoft.com/en-us/sql/t-sql/functions/json-functions-transact-sql) · [JSON_ARRAYAGG](https://learn.microsoft.com/en-us/sql/t-sql/functions/json-arrayagg-transact-sql) · [JSON_CONTAINS](https://learn.microsoft.com/en-us/sql/t-sql/functions/json-contains-transact-sql)
- [Expresiones regulares](https://learn.microsoft.com/en-us/sql/relational-databases/regular-expressions/overview) · [REGEXP_LIKE](https://learn.microsoft.com/en-us/sql/t-sql/functions/regexp-like-transact-sql)
- [Fuzzy string matching](https://learn.microsoft.com/en-us/sql/t-sql/functions/edit-distance-transact-sql) · [JARO_WINKLER_DISTANCE](https://learn.microsoft.com/en-us/sql/t-sql/functions/jaro-winkler-distance-transact-sql)
- [MATCH](https://learn.microsoft.com/en-us/sql/t-sql/queries/match-sql-graph) · [SHORTEST_PATH](https://learn.microsoft.com/en-us/sql/relational-databases/graphs/sql-graph-shortest-path)
- [TRY...CATCH](https://learn.microsoft.com/en-us/sql/t-sql/language-elements/try-catch-transact-sql) · [THROW](https://learn.microsoft.com/en-us/sql/t-sql/language-elements/throw-transact-sql) · [XACT_ABORT](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-xact-abort-transact-sql)
