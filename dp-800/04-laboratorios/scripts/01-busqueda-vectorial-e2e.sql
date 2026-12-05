/* =====================================================================================
   DP-800 · Laboratorio 01 · Búsqueda vectorial de extremo a extremo
   Plataforma: Azure SQL Database (o SQL Server 2025 con PREVIEW_FEATURES = ON)
   Requisitos:
     - Recurso de Azure OpenAI / Foundry con un despliegue de "text-embedding-3-small"
     - Identidad administrada del servidor lógico de SQL con el rol
       "Cognitive Services OpenAI User" sobre el recurso de Azure OpenAI
   Sustituye <mi-recurso> por el nombre de tu recurso.
   ===================================================================================== */

-- 0) Preparación --------------------------------------------------------------------------
ALTER DATABASE CURRENT SET COMPATIBILITY_LEVEL = 170;          -- AI_GENERATE_CHUNKS, REGEXP_LIKE...
-- SQL Server 2025 solamente:
-- ALTER DATABASE SCOPED CONFIGURATION SET PREVIEW_FEATURES = ON;   -- índices vectoriales (preview en 2025)
-- EXEC sp_configure 'external rest endpoint enabled', 1; RECONFIGURE WITH OVERRIDE;
GO

IF NOT EXISTS (SELECT 1 FROM sys.symmetric_keys WHERE name = '##MS_DatabaseMasterKey##')
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = N'<Contraseña-Robusta-Para-La-DMK-1>';
GO

-- 1) Credencial SIN secretos (identidad administrada). El nombre = URL base del recurso.
IF NOT EXISTS (SELECT 1 FROM sys.database_scoped_credentials WHERE name = 'https://<mi-recurso>.openai.azure.com/')
    CREATE DATABASE SCOPED CREDENTIAL [https://<mi-recurso>.openai.azure.com/]
    WITH IDENTITY = 'Managed Identity',
         SECRET   = '{"resourceid":"https://cognitiveservices.azure.com"}';
GO

-- 2) Modelo externo ------------------------------------------------------------------------
CREATE SCHEMA IA;
GO
CREATE EXTERNAL MODEL IA.ModeloEmbeddings
WITH (
    LOCATION   = 'https://<mi-recurso>.openai.azure.com/openai/deployments/text-embedding-3-small/embeddings?api-version=2024-02-01',
    API_FORMAT = 'Azure OpenAI',
    MODEL_TYPE = EMBEDDINGS,
    MODEL      = 'text-embedding-3-small',
    CREDENTIAL = [https://<mi-recurso>.openai.azure.com/],
    PARAMETERS = '{"dimensions":1536,"sql_rest_options":{"retry_count":3}}'
);
GO
SELECT name, api_format, model_type_desc, model, location FROM sys.external_models;   -- comprobación
GO

-- 3) Datos de ejemplo -----------------------------------------------------------------------
CREATE SCHEMA Catalogo;
GO
CREATE TABLE Catalogo.Producto (
    ProductoId   INT IDENTITY PRIMARY KEY,
    Nombre       NVARCHAR(200)  NOT NULL,
    Categoria    NVARCHAR(100)  NOT NULL,
    Descripcion  NVARCHAR(MAX)  NOT NULL,
    Precio       DECIMAL(10,2)  NOT NULL,
    Stock        INT            NOT NULL DEFAULT 0,
    -- Texto que se vectoriza: etiquetado y sin datos volátiles (precio, stock)
    TextoEmbedding AS CONCAT(N'Producto: ', Nombre, N'. Categoría: ', Categoria, N'. ', Descripcion)
);

-- Tabla de vectores 1:1 (mantiene estrecha la tabla principal)
CREATE TABLE Catalogo.ProductoVector (
    ProductoId  INT NOT NULL PRIMARY KEY REFERENCES Catalogo.Producto (ProductoId),
    Embedding   VECTOR(1536) NOT NULL,
    Modelo      VARCHAR(100) NOT NULL DEFAULT 'text-embedding-3-small',
    GeneradoEn  DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

INSERT INTO Catalogo.Producto (Nombre, Categoria, Descripcion, Precio, Stock) VALUES
 (N'Zapatilla TrailPro GTX', N'Calzado', N'Zapatilla de trail running con membrana impermeable Gore-Tex y suela de alto agarre para terreno mojado.', 139.90, 25),
 (N'Mochila Alpina 45L',     N'Mochilas', N'Mochila ligera de 45 litros para travesías de varios días, con funda de lluvia integrada y espalda ventilada.', 119.00, 12),
 (N'Chaqueta StormShell',    N'Ropa',     N'Chaqueta impermeable y transpirable de tres capas, ideal para alta montaña y lluvia intensa.', 249.00, 8),
 (N'Bastones Carbon Light',  N'Accesorios', N'Bastones de trekking de carbono, plegables y ultraligeros, para rutas largas.', 89.50, 40),
 (N'Saco Pluma -5',          N'Acampada', N'Saco de dormir de plumón con temperatura de confort de -5 ºC, comprimible.', 210.00, 5);
GO

-- 4) Generar embeddings (por lotes en tablas grandes) ---------------------------------------
INSERT INTO Catalogo.ProductoVector (ProductoId, Embedding)
SELECT p.ProductoId,
       AI_GENERATE_EMBEDDINGS(p.TextoEmbedding USE MODEL IA.ModeloEmbeddings)
FROM Catalogo.Producto AS p
WHERE NOT EXISTS (SELECT 1 FROM Catalogo.ProductoVector v WHERE v.ProductoId = p.ProductoId);
GO

-- Validación con VECTORPROPERTY y VECTOR_NORM
SELECT ProductoId,
       VECTORPROPERTY(Embedding, 'Dimensions') AS dimensiones,
       VECTORPROPERTY(Embedding, 'BaseType')   AS tipo_base,
       VECTOR_NORM(Embedding, 'norm2')         AS norma_l2      -- ≈ 1: los embeddings de OpenAI ya vienen normalizados
FROM Catalogo.ProductoVector;
GO

-- 5) Búsqueda EXACTA (ENN) con VECTOR_DISTANCE --------------------------------------------------
DECLARE @pregunta NVARCHAR(400) = N'algo para correr por la montaña cuando llueve';
DECLARE @q VECTOR(1536) = AI_GENERATE_EMBEDDINGS(@pregunta USE MODEL IA.ModeloEmbeddings);

SELECT TOP (3) p.ProductoId, p.Nombre, p.Precio,
       VECTOR_DISTANCE('cosine', v.Embedding, @q) AS distancia_coseno   -- 0..2, menor = más parecido
FROM Catalogo.ProductoVector AS v
JOIN Catalogo.Producto AS p ON p.ProductoId = v.ProductoId
WHERE p.Stock > 0                                                       -- filtro de negocio
ORDER BY distancia_coseno ASC;
GO

-- 6) Chunking de documentos largos ----------------------------------------------------------------
CREATE TABLE Catalogo.Manual (
    ManualId   INT IDENTITY PRIMARY KEY,
    ProductoId INT NOT NULL REFERENCES Catalogo.Producto (ProductoId),
    Titulo     NVARCHAR(200) NOT NULL,
    Contenido  NVARCHAR(MAX) NOT NULL
);
CREATE TABLE Catalogo.ManualChunk (
    ManualId    INT NOT NULL,
    Orden       INT NOT NULL,
    Desplaz     INT NOT NULL,
    Texto       NVARCHAR(MAX) NOT NULL,
    Embedding   VECTOR(1536) NULL,
    CONSTRAINT PK_ManualChunk PRIMARY KEY (ManualId, Orden)
);
GO
INSERT INTO Catalogo.ManualChunk (ManualId, Orden, Desplaz, Texto, Embedding)
SELECT m.ManualId, c.chunk_order, c.chunk_offset, c.chunk,
       AI_GENERATE_EMBEDDINGS(c.chunk USE MODEL IA.ModeloEmbeddings)
FROM Catalogo.Manual AS m
CROSS APPLY AI_GENERATE_CHUNKS(SOURCE = m.Contenido, CHUNK_TYPE = FIXED,
                               CHUNK_SIZE = 1200,   -- caracteres
                               OVERLAP = 15) AS c;  -- % del chunk anterior
GO

-- 7) Índice vectorial DiskANN (requiere >= 100 filas con vector; si no, error Msg 42266) ---------------
--    En una tabla real (miles o millones de filas):
CREATE VECTOR INDEX vix_ProductoVector_Embedding
ON Catalogo.ProductoVector (Embedding)
WITH (METRIC = 'cosine', TYPE = 'DiskANN');
GO
SELECT i.name, JSON_VALUE(v.build_parameters, '$.Version') AS version_indice
FROM sys.vector_indexes v JOIN sys.indexes i ON i.object_id = v.object_id AND i.index_id = v.index_id;
GO

-- 8) Búsqueda APROXIMADA (ANN) --------------------------------------------------------------------
DECLARE @q VECTOR(1536) = AI_GENERATE_EMBEDDINGS(N'mochila para varios días con lluvia' USE MODEL IA.ModeloEmbeddings);

-- 8a) Índices de la versión actual (v3): TOP (N) WITH APPROXIMATE + filtrado iterativo
SELECT TOP (5) WITH APPROXIMATE
       p.ProductoId, p.Nombre, s.distance
FROM VECTOR_SEARCH(TABLE = Catalogo.ProductoVector AS v,
                   COLUMN = Embedding,
                   SIMILAR_TO = @q,
                   METRIC = 'cosine') AS s
JOIN Catalogo.Producto AS p ON p.ProductoId = v.ProductoId
WHERE p.Stock > 0
ORDER BY s.distance;

-- 8b) Índices de versiones anteriores (sintaxis TOP_N; con un índice v3 da el error Msg 42274)
-- SELECT p.ProductoId, p.Nombre, s.distance
-- FROM VECTOR_SEARCH(TABLE = Catalogo.ProductoVector AS v, COLUMN = Embedding,
--                    SIMILAR_TO = @q, METRIC = 'cosine', TOP_N = 5) AS s
-- JOIN Catalogo.Producto AS p ON p.ProductoId = v.ProductoId
-- ORDER BY s.distance;
GO

-- 9) Medir el recall del ANN frente al ENN sobre una consulta (repetir con un conjunto de consultas) ----------
DECLARE @q VECTOR(1536) = AI_GENERATE_EMBEDDINGS(N'chaqueta para tormenta' USE MODEL IA.ModeloEmbeddings);
WITH Exacto AS (
    SELECT TOP (10) ProductoId FROM Catalogo.ProductoVector
    ORDER BY VECTOR_DISTANCE('cosine', Embedding, @q)
), Aprox AS (
    SELECT TOP (10) WITH APPROXIMATE v.ProductoId
    FROM VECTOR_SEARCH(TABLE = Catalogo.ProductoVector AS v, COLUMN = Embedding, SIMILAR_TO = @q, METRIC = 'cosine') AS s
    ORDER BY s.distance
)
SELECT CAST(COUNT(a.ProductoId) AS FLOAT) / NULLIF((SELECT COUNT(*) FROM Exacto), 0) AS recall_at_10
FROM Exacto e LEFT JOIN Aprox a ON a.ProductoId = e.ProductoId;
GO
