/* =====================================================================================
   DP-800 · Laboratorio 03 · Búsqueda híbrida (full-text + vectorial) con RRF y evaluación
   Requiere los objetos del script 01.
   ===================================================================================== */

-- 1) Índice full-text --------------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM sys.fulltext_catalogs WHERE name = 'ftCatalogo')
    CREATE FULLTEXT CATALOG ftCatalogo AS DEFAULT;
GO
DECLARE @pk SYSNAME = (SELECT name FROM sys.indexes
                       WHERE object_id = OBJECT_ID('Catalogo.Producto') AND is_primary_key = 1);
DECLARE @sql NVARCHAR(MAX) = N'CREATE FULLTEXT INDEX ON Catalogo.Producto (Nombre LANGUAGE 3082, Descripcion LANGUAGE 3082)
    KEY INDEX ' + QUOTENAME(@pk) + N' WITH (CHANGE_TRACKING = AUTO, STOPLIST = SYSTEM);';
EXEC sys.sp_executesql @sql;
GO

-- Pruebas de predicados full-text
SELECT ProductoId, Nombre FROM Catalogo.Producto WHERE CONTAINS(Descripcion, N'FORMSOF(INFLECTIONAL, "impermeable")');
SELECT ProductoId, Nombre FROM Catalogo.Producto WHERE CONTAINS(Descripcion, N'NEAR((mochila, lluvia), 10)');
SELECT ProductoId, Nombre FROM Catalogo.Producto WHERE FREETEXT(Descripcion, N'correr montaña mojado');
GO

-- 2) Procedimiento de búsqueda híbrida con RRF ponderado --------------------------------------------------
CREATE OR ALTER PROCEDURE Api.usp_BuscarHibrido
    @Texto        NVARCHAR(400),
    @Top          INT   = 10,
    @Candidatos   INT   = 50,        -- tamaño de cada lista antes de fusionar
    @K            INT   = 60,        -- constante RRF
    @PesoTexto    FLOAT = 1.0,
    @PesoVector   FLOAT = 1.0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @q VECTOR(1536) = AI_GENERATE_EMBEDDINGS(@Texto USE MODEL IA.ModeloEmbeddings);

    WITH Texto AS (
        SELECT TOP (@Candidatos) ft.[KEY] AS ProductoId,
               ROW_NUMBER() OVER (ORDER BY ft.[RANK] DESC) AS pos
        FROM FREETEXTTABLE(Catalogo.Producto, (Nombre, Descripcion), @Texto) AS ft
        ORDER BY ft.[RANK] DESC
    ),
    Vector AS (
        SELECT TOP (@Candidatos) WITH APPROXIMATE v.ProductoId,
               ROW_NUMBER() OVER (ORDER BY s.distance) AS pos
        FROM VECTOR_SEARCH(TABLE = Catalogo.ProductoVector AS v, COLUMN = Embedding,
                           SIMILAR_TO = @q, METRIC = 'cosine') AS s
        ORDER BY s.distance
        -- Sin índice vectorial (tabla pequeña) usa ENN:
        -- SELECT TOP (@Candidatos) ProductoId, ROW_NUMBER() OVER (ORDER BY VECTOR_DISTANCE('cosine', Embedding, @q)) AS pos
        -- FROM Catalogo.ProductoVector ORDER BY VECTOR_DISTANCE('cosine', Embedding, @q)
    ),
    Fusion AS (
        SELECT COALESCE(t.ProductoId, v.ProductoId) AS ProductoId,
               @PesoTexto  * COALESCE(1.0 / (@K + t.pos), 0)
             + @PesoVector * COALESCE(1.0 / (@K + v.pos), 0) AS rrf,
               t.pos AS pos_texto,
               v.pos AS pos_vector
        FROM Texto AS t
        FULL OUTER JOIN Vector AS v ON v.ProductoId = t.ProductoId
    )
    SELECT TOP (@Top) f.ProductoId, p.Nombre, p.Precio, f.rrf, f.pos_texto, f.pos_vector
    FROM Fusion AS f
    JOIN Catalogo.Producto AS p ON p.ProductoId = f.ProductoId
    ORDER BY f.rrf DESC;
END;
GO

EXEC Api.usp_BuscarHibrido @Texto = N'TrailPro impermeable para barro';      -- nombre exacto + intención
EXEC Api.usp_BuscarHibrido @Texto = N'algo calentito para dormir en la nieve', @PesoTexto = 0.5, @PesoVector = 1.0;
GO

-- 3) Evaluación de la calidad: precisión@k, recall@k y MRR -------------------------------------------
CREATE TABLE Api.EvalConsulta  (ConsultaId INT PRIMARY KEY, Texto NVARCHAR(400) NOT NULL);
CREATE TABLE Api.EvalRelevante (ConsultaId INT NOT NULL, ProductoId INT NOT NULL, PRIMARY KEY (ConsultaId, ProductoId));
CREATE TABLE Api.EvalResultado (Metodo VARCHAR(20), ConsultaId INT, Posicion INT, ProductoId INT);
GO
INSERT Api.EvalConsulta VALUES (1, N'zapatillas para lluvia'), (2, N'dormir con frío'), (3, N'equipaje para varios días');
INSERT Api.EvalRelevante VALUES (1, 1), (1, 3), (2, 5), (3, 2), (3, 4);
GO
-- (Rellena Api.EvalResultado ejecutando cada método (texto, vector e híbrido) por cada consulta y guardando el top-k.)

DECLARE @k INT = 5;
WITH R AS (
    SELECT r.Metodo, r.ConsultaId, r.Posicion,
           CASE WHEN rel.ProductoId IS NOT NULL THEN 1 ELSE 0 END AS esRelevante
    FROM Api.EvalResultado r
    LEFT JOIN Api.EvalRelevante rel ON rel.ConsultaId = r.ConsultaId AND rel.ProductoId = r.ProductoId
    WHERE r.Posicion <= @k
), PorConsulta AS (
    SELECT Metodo, ConsultaId,
           SUM(esRelevante) * 1.0 / @k AS precision_k,
           SUM(esRelevante) * 1.0 / (SELECT COUNT(*) FROM Api.EvalRelevante x WHERE x.ConsultaId = R.ConsultaId) AS recall_k,
           COALESCE(1.0 / MIN(CASE WHEN esRelevante = 1 THEN Posicion END), 0) AS rr
    FROM R GROUP BY Metodo, ConsultaId
)
SELECT Metodo, AVG(precision_k) AS precision_media, AVG(recall_k) AS recall_medio, AVG(rr) AS MRR
FROM PorConsulta GROUP BY Metodo ORDER BY MRR DESC;
GO
