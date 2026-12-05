# D3-2 · Diseñar e implementar búsqueda inteligente

> **Dominio 3** · Módulo de Learn: [Design and implement intelligent search with SQL](https://learn.microsoft.com/en-us/training/modules/design-implement-intelligent-search-with-sql/) · Lab: [10 – Implement intelligent search](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/10-implement-intelligent-search.html)

Objetivos oficiales:

- Elegir entre búsqueda **full-text, vectorial semántica e híbrida**.
- Implementar full-text.
- Diseñar para datos vectoriales: **tipo, índices y tamaño**.
- Cuándo usar `VECTOR_NORMALIZE`, `VECTOR_DISTANCE`, `VECTORPROPERTY` y `VECTOR_SEARCH`.
- Elegir entre **ANN y ENN**.
- Evaluar **tipos de índice y métricas**.
- Implementar búsqueda vectorial e **híbrida**.
- Implementar **RRF**.
- **Evaluar el rendimiento** de la búsqueda vectorial e híbrida.

---

## 1. Qué tipo de búsqueda elegir

| Tipo | Encuentra | Falla con | Ejemplo |
|---|---|---|---|
| **`LIKE` / igualdad** | Coincidencia literal | Variaciones, sinónimos. `LIKE '%x%'` no usa índices | Código de producto exacto |
| **Full-text** | **Palabras clave** y sus **formas** (*run, running, ran*), sinónimos por tesauro, proximidad, prefijos y ranking | Conceptos expresados con otras palabras | "error 0x80070005", nombres propios, SKU dentro de un texto |
| **Vectorial (semántica)** | **Significado**: "portátil para viajar" encuentra "ultrabook ligero". Funciona entre idiomas con modelos multilingües | Términos exactos, códigos y siglas raras, nombres poco frecuentes | Preguntas en lenguaje natural, recomendaciones de "parecidos" |
| **Híbrida** (full-text + vector, fusionadas con **RRF**) | Lo mejor de ambas: precisión de palabra clave y comprensión semántica | Más compleja y costosa | Buscador de catálogo o de documentación, recuperación para RAG |

> En el examen: si la consulta mezcla **términos exactos** (códigos, nombres) con **intención semántica**, o si se pide mejorar el *recall*, la respuesta es **híbrida + RRF**.

---

## 2. Full-text search

```sql
-- 1) Catálogo + índice full-text (necesita un índice único de una sola columna como KEY INDEX)
CREATE FULLTEXT CATALOG ftCatalogo AS DEFAULT;
CREATE FULLTEXT INDEX ON Ventas.Producto (Nombre LANGUAGE 3082, Descripcion LANGUAGE 3082)   -- 3082 = español
    KEY INDEX PK_Producto
    WITH (CHANGE_TRACKING = AUTO, STOPLIST = SYSTEM);

-- 2) Predicados (WHERE; sin ranking)
SELECT ProductoId, Nombre FROM Ventas.Producto
WHERE CONTAINS(Descripcion, N'FORMSOF(INFLECTIONAL, "correr")');         -- corre, corriendo, corrió...
SELECT ProductoId FROM Ventas.Producto WHERE CONTAINS(Descripcion, N'"impermea*"');   -- prefijo
SELECT ProductoId FROM Ventas.Producto WHERE CONTAINS(Descripcion, N'NEAR((ligera, aluminio), 5)');  -- proximidad
SELECT ProductoId FROM Ventas.Producto WHERE CONTAINS(Descripcion, N'"trail" AND NOT "asfalto"');
SELECT ProductoId FROM Ventas.Producto WHERE FREETEXT(Descripcion, N'zapatillas para correr por montaña');  -- lenguaje natural

-- 3) Funciones de tabla con RANK (para ordenar y para la búsqueda híbrida)
SELECT p.ProductoId, p.Nombre, ft.[RANK]
FROM CONTAINSTABLE(Ventas.Producto, (Nombre, Descripcion), N'ISABOUT(trail WEIGHT(0.8), impermeable WEIGHT(0.4))') AS ft
JOIN Ventas.Producto AS p ON p.ProductoId = ft.[KEY]
ORDER BY ft.[RANK] DESC;

SELECT TOP (50) [KEY], [RANK] FROM FREETEXTTABLE(Ventas.Producto, Descripcion, N'zapatillas montaña lluvia');
```

| | `CONTAINS` / `CONTAINSTABLE` | `FREETEXT` / `FREETEXTTABLE` |
|---|---|---|
| Consulta | Sintaxis precisa: frases, `AND`, `OR`, `NOT`, prefijos `*`, `NEAR`, `FORMSOF`, `ISABOUT` con pesos | Texto libre |
| Formas flexivas y tesauro | Explícitas con `FORMSOF(INFLECTIONAL / THESAURUS, ...)` | **Automáticas** (también hace *stemming* y aplica el tesauro) |
| Uso | Control fino | Búsqueda "tipo Google" |

- *Knowledge check*: ¿qué encuentra formas flexivas ("running" al buscar "run")? → **Ambos**: `CONTAINS` con `FORMSOF(INFLECTIONAL)` **y** `FREETEXT`.
- **Stoplists:** las palabras vacías ("el", "de") se ignoran. Se pueden crear stoplists propias para el ruido del dominio.
- **Tesauro:** ficheros XML de sinónimos por idioma.
- **Búsqueda semántica estadística** (`SEMANTICKEYPHRASETABLE`): función heredada de SQL Server, distinta de la búsqueda vectorial.
- **Disponibilidad:** SQL Server, Azure SQL Database y MI. En SQL database in Fabric, consulta la documentación (las capacidades pueden diferir).

---

## 3. Datos vectoriales: tipo, tamaño e índices

### Tipo `vector`

```sql
CREATE TABLE Ventas.ProductoVector (
    ProductoId INT NOT NULL PRIMARY KEY,
    Embedding  VECTOR(1536) NOT NULL       -- float32 por defecto; máximo 1998 dimensiones
    -- VECTOR(1536, float16)  → half precision (preview), la mitad de espacio
);

INSERT INTO Ventas.ProductoVector VALUES (1, '[0.0123, -0.0456, ...]');    -- desde un array JSON
SELECT CAST(Embedding AS NVARCHAR(MAX)) FROM Ventas.ProductoVector;        -- de vuelta a un array JSON
```

- **Almacenamiento:** formato binario optimizado. Cada dimensión float32 ocupa **4 bytes**, así que `vector(1536)` ≈ **6 KB** por fila (más una pequeña cabecera). Un millón de filas son unos 6 GB solo de vectores.
- **Reducir tamaño:**
  - Menos dimensiones (`text-embedding-3-small` con `dimensions: 768` o 512).
  - `float16` (preview).
  - Guardar los vectores en una **tabla aparte** 1:1 para no inflar la tabla principal.
- **Restricciones:** no admite comparaciones `=`, `<` ni `>`, ni ser clave de índice B-tree. Los clientes antiguos lo reciben como `varchar(max)` (JSON).

### Funciones vectoriales

| Función | Para qué | Ejemplo |
|---|---|---|
| **`VECTOR_DISTANCE(métrica, v1, v2)`** | Distancia **exacta** entre dos vectores. Es la base de la búsqueda **ENN (kNN exacta)** | `ORDER BY VECTOR_DISTANCE('cosine', Embedding, @q)` |
| **`VECTOR_SEARCH(TABLE=..., COLUMN=..., SIMILAR_TO=..., METRIC=...)`** | Búsqueda **aproximada (ANN)** usando un **índice vectorial** | Tablas grandes en las que importa la velocidad |
| **`VECTOR_NORMALIZE(v, 'norm2' / 'norm1' / 'norminf')`** | Escalar el vector a longitud 1 (norma L2), para que *dot* equivalga a coseno | Antes de guardar, si el modelo no normaliza |
| **`VECTOR_NORM(v, 'norm2')`** | Calcular la norma (comprobar si ya está normalizado: ≈ 1) | Validación de datos |
| **`VECTORPROPERTY(v, 'Dimensions' / 'BaseType')`** | Metadatos del vector | Validar que todas las filas tienen las dimensiones esperadas |

### Métricas

| Métrica | Rango de `VECTOR_DISTANCE` | Interpretación | Cuándo |
|---|---|---|---|
| **`cosine`** | **0 a 2** (0 = misma dirección, 1 = ortogonales, 2 = opuestos) | Ángulo entre vectores, sin depender de su longitud | **Por defecto para embeddings de texto** (los de OpenAI) |
| **`euclidean`** (L2) | 0 a ∞ | Distancia geométrica | Cuando la magnitud importa (algunos embeddings de imagen) |
| **`dot`** (producto escalar negativo) | −∞ a +∞ (más negativo = más similar) | Con vectores **normalizados** equivale al coseno y es más barato de calcular | Vectores ya normalizados |

> *Knowledge check*: el rango de la **distancia coseno** es **0 a 2**. La *similitud* coseno va de −1 a 1, y distancia = 1 − similitud. En todas las métricas, **menor distancia = más parecido**: se ordena **ascendente**.

### ENN frente a ANN

| | **ENN / kNN exacta** | **ANN (aproximada)** |
|---|---|---|
| Cómo | `VECTOR_DISTANCE` + `ORDER BY` + `TOP`, recorriendo **todas** las filas candidatas | **Índice vectorial DiskANN** (grafo) + `VECTOR_SEARCH` |
| Resultado | **Exacto** (*recall* 100 %) | Aproximado (*recall* típico del 95–99 %) |
| Coste | Lineal en el número de filas | Sublineal: escala a millones de filas |
| Cuándo | Tablas pequeñas (en torno a **< 50.000** vectores), o filtros previos que reducen mucho los candidatos, o cuando la precisión es crítica | Tablas grandes (cientos de miles o millones de filas) en las que importa la **latencia** |

*Knowledge check*: tabla de **500.000 filas** y la prioridad es la velocidad → **`VECTOR_SEARCH`** (ANN con índice).

### Índices vectoriales (DiskANN)

```sql
-- SQL Server 2025: mientras sea preview
-- ALTER DATABASE SCOPED CONFIGURATION SET PREVIEW_FEATURES = ON;

CREATE VECTOR INDEX vix_ProductoVector_Embedding
ON Ventas.ProductoVector (Embedding)
WITH (METRIC = 'cosine', TYPE = 'DiskANN', MAXDOP = 8);

-- Versión y estado
SELECT i.name, v.vector_index_type, v.distance_metric,
       JSON_VALUE(v.build_parameters, '$.Version') AS version
FROM sys.vector_indexes AS v JOIN sys.indexes AS i ON i.object_id = v.object_id AND i.index_id = v.index_id;
-- sys.dm_db_vector_indexes: estado y uso
```

- **DiskANN:** algoritmo de grafo de Microsoft Research pensado para trabajar con **disco y poca memoria**. Es el **único tipo** disponible (`TYPE = 'DiskANN'`).
- **La métrica del índice** debe coincidir con la de la consulta.
- **Estado (diciembre de 2026):**
  - **GA** en Azure SQL Database, Azure SQL Managed Instance (*Always-up-to-date*) y SQL database in Fabric desde el **29/09/2026**.
  - En SQL Server 2025 sigue en **preview** (requiere `PREVIEW_FEATURES = ON`).
- **Versión actual (v3):** admite **DML completo** (la tabla sigue siendo escribible y el índice se mantiene), **filtrado iterativo** en el `WHERE` (los filtros se aplican durante la búsqueda, no después) y el optimizador decide entre ANN y kNN exacta. La pista `FORCE_ANN_ONLY` obliga a usar el índice.
- **Requisitos y limitaciones:**
  - Al menos **100 filas** con vector no nulo para crear el índice (si no, error **Msg 42266**).
  - Una columna vectorial por índice.
  - **No admite particionado**, bloquea `TRUNCATE` y **no se puede desplegar con DACPAC** (créalo con un script posterior).
  - No se puede usar `VECTOR_SEARCH` en el cuerpo de una **vista**.
  - Solo se ordena por distancia **ascendente**.
- **Índices de la versión anterior** (los creados antes de la v3): **post-filtrado** (el `WHERE` se aplica después del top-k, así que puede devolver menos filas), tabla en **solo lectura** mientras existe el índice (salvo con `ALLOW_STALE_VECTOR_INDEX`), PK agrupada de una sola columna entera y sintaxis con `TOP_N`. **Recomendado: migrar** (borrar y volver a crear) a la v3.

---

## 4. Implementar búsqueda vectorial

```sql
DECLARE @q VECTOR(1536) = AI_GENERATE_EMBEDDINGS(N'zapatillas cómodas para trail con lluvia' USE MODEL Ventas.ModeloEmbeddings);

-- A) ENN (exacta): pocas filas o candidatos ya filtrados
SELECT TOP (10) p.ProductoId, p.Nombre,
       VECTOR_DISTANCE('cosine', v.Embedding, @q) AS distancia
FROM Ventas.ProductoVector AS v
JOIN Ventas.Producto AS p ON p.ProductoId = v.ProductoId
WHERE p.Categoria = N'Calzado' AND p.Stock > 0           -- filtro previo con índices normales
ORDER BY distancia;                                       -- ASC: menor distancia = más parecido

-- B) ANN con índice de la VERSIÓN ACTUAL (v3): TOP (N) WITH APPROXIMATE
SELECT TOP (10) WITH APPROXIMATE
       p.ProductoId, p.Nombre, s.distance
FROM VECTOR_SEARCH(
        TABLE      = Ventas.ProductoVector AS v,
        COLUMN     = Embedding,
        SIMILAR_TO = @q,
        METRIC     = 'cosine'
     ) AS s
JOIN Ventas.Producto AS p ON p.ProductoId = v.ProductoId
WHERE p.Categoria = N'Calzado'                            -- filtrado iterativo durante la búsqueda
ORDER BY s.distance;

-- C) ANN con índice de VERSIÓN ANTERIOR (sintaxis TOP_N, obsoleta)
SELECT p.ProductoId, p.Nombre, s.distance
FROM VECTOR_SEARCH(TABLE = Ventas.ProductoVector AS v, COLUMN = Embedding,
                   SIMILAR_TO = @q, METRIC = 'cosine', TOP_N = 10) AS s
JOIN Ventas.Producto AS p ON p.ProductoId = v.ProductoId
ORDER BY s.distance;
-- Usar TOP_N contra un índice v3 → error Msg 42274
```

> **Para el examen:** el curso de Learn y muchas preguntas se escribieron con la sintaxis **`TOP_N`**. La documentación actual exige **`SELECT TOP (N) WITH APPROXIMATE ... ORDER BY distance`** con los índices de la versión actual. Reconoce **ambas**: lo esencial es `VECTOR_SEARCH` (ANN) con `TABLE`, `COLUMN`, `SIMILAR_TO` y `METRIC`, la columna **`distance`** y el orden ascendente.

- **Patrones de consulta:**
  - "Productos parecidos a este": usa el vector de un producto como `SIMILAR_TO`.
  - **Umbral de distancia** (`WHERE distancia < 0.3`) para descartar resultados irrelevantes.
  - **Filtro + vector** (búsqueda filtrada): con la v3, en el mismo `WHERE`.
  - **Chunks:** buscar sobre los chunks y agrupar por documento (`MIN(distancia)` por documento).
- **Rendimiento:**
  - Calcula el embedding de la consulta **una vez** (en una variable).
  - Usa índices normales en las columnas de filtro.
  - Elige `TOP` pequeño.
  - Pon los vectores en una tabla estrecha.

---

## 5. Búsqueda híbrida y RRF

**Problema:** el `RANK` de full-text (0–1000) y la distancia coseno (0–2) están en **escalas distintas** y no se pueden sumar. **Reciprocal Rank Fusion (RRF)** usa solo la **posición** de cada resultado en cada lista:

$$RRF(d) = \sum_{\text{listas}} \frac{1}{k + \text{posición}(d)} \quad (k = 60 \text{ habitualmente})$$

- Un documento que aparece arriba **en ambas** listas obtiene la mejor puntuación.
- `k` grande suaviza las diferencias entre posiciones. `k` pequeño premia mucho el primer puesto.
- Se puede **ponderar** cada lista (por ejemplo, 0,6 para el vector y 0,4 para el texto).
- *Knowledge check*: RRF **combina resultados ordenados de varias fuentes sin necesidad de normalizar las puntuaciones**.

```sql
DECLARE @texto NVARCHAR(400) = N'zapatillas trail impermeables Gore-Tex';
DECLARE @q VECTOR(1536) = AI_GENERATE_EMBEDDINGS(@texto USE MODEL Ventas.ModeloEmbeddings);
DECLARE @k INT = 60, @n INT = 50;

WITH Texto AS (
    SELECT TOP (@n) ft.[KEY] AS ProductoId,
           ROW_NUMBER() OVER (ORDER BY ft.[RANK] DESC) AS pos
    FROM FREETEXTTABLE(Ventas.Producto, (Nombre, Descripcion), @texto) AS ft
    ORDER BY ft.[RANK] DESC
),
Vector AS (
    SELECT TOP (@n) WITH APPROXIMATE v.ProductoId,
           ROW_NUMBER() OVER (ORDER BY s.distance) AS pos
    FROM VECTOR_SEARCH(TABLE = Ventas.ProductoVector AS v, COLUMN = Embedding,
                       SIMILAR_TO = @q, METRIC = 'cosine') AS s
    ORDER BY s.distance
)
SELECT TOP (10)
       COALESCE(t.ProductoId, v.ProductoId) AS ProductoId,
       p.Nombre,
       COALESCE(1.0 / (@k + t.pos), 0) + COALESCE(1.0 / (@k + v.pos), 0) AS rrf,
       t.pos AS pos_texto, v.pos AS pos_vector
FROM Texto AS t
FULL OUTER JOIN Vector AS v ON v.ProductoId = t.ProductoId        -- un documento puede estar en una sola lista
JOIN Ventas.Producto AS p ON p.ProductoId = COALESCE(t.ProductoId, v.ProductoId)
ORDER BY rrf DESC;
```

- `FULL OUTER JOIN` + `COALESCE(..., 0)`: los documentos que solo aparecen en una lista también puntúan.
- Se obtiene la posición con `ROW_NUMBER()` o `RANK()` `OVER (ORDER BY ...)`.
- Script completo en [04-laboratorios/scripts/03-busqueda-hibrida-rrf.sql](../04-laboratorios/scripts/03-busqueda-hibrida-rrf.sql).

---

## 6. Evaluar el rendimiento y la calidad

**Calidad** (necesitas un **conjunto de prueba**: consultas con sus documentos relevantes conocidos):

| Métrica | Pregunta | Fórmula intuitiva |
|---|---|---|
| **Precisión@k** | De lo devuelto, ¿cuánto es relevante? | relevantes en el top-k / k |
| ***Recall*@k** | De todo lo relevante, ¿cuánto encontré? | relevantes en el top-k / total de relevantes |
| **MRR** (*Mean Reciprocal Rank*) | ¿En qué posición aparece el **primer** resultado relevante? | media de 1/posición del primer relevante |
| nDCG | ¿Están los más relevantes arriba? (relevancia graduada) | ganancia acumulada descontada y normalizada |

- **Recall del ANN frente al ENN:** compara el top-k de `VECTOR_SEARCH` con el de `VECTOR_DISTANCE` exacto sobre una muestra. El porcentaje de coincidencia es el *recall* del índice.
- La híbrida **suele mejorar el *recall*** frente a la búsqueda solo de texto o solo vectorial.

**Rendimiento:**

- Latencia (p50 y p95), CPU y lecturas.
- **Planes de ejecución:** comprueba que `VECTOR_SEARCH` usa el índice. `SET STATISTICS IO, TIME ON`.
- **Query Store** para seguir la evolución.
- Coste de generar el embedding de la consulta (llamada externa): **caché** de embeddings para las consultas frecuentes.
- Ajusta `TOP` (el *n* candidato de cada lista en la híbrida), los filtros previos, las dimensiones y la métrica.

---

## Trampas típicas del examen

1. Distancia coseno = **0 a 2**. Menor = más similar. `ORDER BY distancia ASC`.
2. ENN = `VECTOR_DISTANCE` (exacta, tablas pequeñas). ANN = `VECTOR_SEARCH` + índice **DiskANN** (tablas grandes, velocidad).
3. `vector(n)`: máximo **1998** dimensiones, float32 = 4 bytes por dimensión (1536 → ~6 KB).
4. `VECTOR_NORMALIZE` antes de usar `dot`. `VECTORPROPERTY` para validar dimensiones.
5. Formas flexivas → `CONTAINS ... FORMSOF(INFLECTIONAL, ...)` **y** `FREETEXT`. Ranking → `CONTAINSTABLE` / `FREETEXTTABLE` (columnas `KEY` y `RANK`).
6. RRF = `Σ 1/(k + posición)`, k = 60, **sin normalizar puntuaciones**, con `FULL OUTER JOIN` entre las listas.
7. Índice vectorial: ≥ 100 filas, sin particionado, sin DACPAC, sin `TRUNCATE`. Sintaxis nueva `TOP (N) WITH APPROXIMATE`. `TOP_N` es de la versión anterior (Msg 42274 con v3).
8. Índice heredado = **post-filtrado** y tabla de solo lectura. v3 = filtrado iterativo y DML completo.
9. Métricas: precisión (lo devuelto es relevante), *recall* (no me dejo nada) y MRR (el primero bueno, arriba).

## Documentación

- [Búsqueda vectorial e índices](https://learn.microsoft.com/en-us/sql/sql-server/ai/vectors) · [Tipo vector](https://learn.microsoft.com/en-us/sql/t-sql/data-types/vector-data-type)
- [VECTOR_DISTANCE](https://learn.microsoft.com/en-us/sql/t-sql/functions/vector-distance-transact-sql) · [VECTOR_SEARCH](https://learn.microsoft.com/en-us/sql/t-sql/functions/vector-search-transact-sql) · [CREATE VECTOR INDEX](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-vector-index-transact-sql) · [VECTOR_NORMALIZE](https://learn.microsoft.com/en-us/sql/t-sql/functions/vector-normalize-transact-sql) · [VECTORPROPERTY](https://learn.microsoft.com/en-us/sql/t-sql/functions/vectorproperty-transact-sql)
- [Full-text search](https://learn.microsoft.com/en-us/sql/relational-databases/search/full-text-search) · [CONTAINS](https://learn.microsoft.com/en-us/sql/t-sql/queries/contains-transact-sql) · [CONTAINSTABLE](https://learn.microsoft.com/en-us/sql/relational-databases/system-functions/containstable-transact-sql)
- [RRF (concepto, Azure AI Search)](https://learn.microsoft.com/en-us/azure/search/hybrid-search-ranking) · [Muestras de búsqueda híbrida en Azure SQL](https://github.com/Azure-Samples/azure-sql-db-vector-search)
- [Anuncio GA de DiskANN (29/09/2026)](https://devblogs.microsoft.com/azure-sql/diskann-vector-index-search-are-now-generally-available-in-azure-sql/)
