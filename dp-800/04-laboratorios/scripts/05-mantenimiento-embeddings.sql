/* =====================================================================================
   DP-800 · Laboratorio 05 · Mantener los embeddings actualizados
   Opciones: trigger que solo marca + proceso por lotes, Change Tracking (para Azure Functions)
   y Change Event Streaming (CES, preview) hacia Event Hubs.
   ===================================================================================== */

/* A) Marcar las filas pendientes con un trigger (sin llamar al modelo dentro de la transacción) ------------- */
ALTER TABLE Catalogo.Producto ADD EmbeddingPendiente BIT NOT NULL CONSTRAINT DF_Producto_EmbPend DEFAULT 1;
GO
CREATE OR ALTER TRIGGER Catalogo.trg_Producto_MarcarEmbedding
ON Catalogo.Producto
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Solo si cambian las columnas que forman parte del texto vectorizado
    IF UPDATE(Nombre) OR UPDATE(Categoria) OR UPDATE(Descripcion)
        UPDATE p SET EmbeddingPendiente = 1
        FROM Catalogo.Producto AS p
        JOIN inserted AS i ON i.ProductoId = p.ProductoId;
END;
GO

-- Proceso por lotes (Elastic Job, SQL Agent, Azure Function con temporizador...)
CREATE OR ALTER PROCEDURE IA.usp_RegenerarEmbeddingsPendientes @Lote INT = 200
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ids TABLE (ProductoId INT PRIMARY KEY);

    INSERT @ids SELECT TOP (@Lote) ProductoId FROM Catalogo.Producto WHERE EmbeddingPendiente = 1;

    MERGE Catalogo.ProductoVector AS d
    USING (SELECT p.ProductoId,
                  AI_GENERATE_EMBEDDINGS(p.TextoEmbedding USE MODEL IA.ModeloEmbeddings) AS Emb
           FROM Catalogo.Producto p JOIN @ids i ON i.ProductoId = p.ProductoId) AS o
       ON d.ProductoId = o.ProductoId
    WHEN MATCHED THEN UPDATE SET Embedding = o.Emb, GeneradoEn = SYSUTCDATETIME()
    WHEN NOT MATCHED THEN INSERT (ProductoId, Embedding) VALUES (o.ProductoId, o.Emb);

    UPDATE p SET EmbeddingPendiente = 0
    FROM Catalogo.Producto p JOIN @ids i ON i.ProductoId = p.ProductoId;
END;
GO

/* B) Change Tracking: requisito del SQL trigger binding de Azure Functions --------------------------------- */
ALTER DATABASE CURRENT SET CHANGE_TRACKING = ON (CHANGE_RETENTION = 2 DAYS, AUTO_CLEANUP = ON);
ALTER TABLE Catalogo.Producto ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);
GO
-- Consumo manual (lo que hace internamente la Function con sus tablas az_func.*)
DECLARE @ultima BIGINT = 0;
SELECT ct.ProductoId, ct.SYS_CHANGE_OPERATION, ct.SYS_CHANGE_VERSION,
       CHANGE_TRACKING_IS_COLUMN_IN_MASK(COLUMNPROPERTY(OBJECT_ID('Catalogo.Producto'), 'Descripcion', 'ColumnId'),
                                         ct.SYS_CHANGE_COLUMNS) AS cambio_descripcion
FROM CHANGETABLE(CHANGES Catalogo.Producto, @ultima) AS ct;
SELECT CHANGE_TRACKING_CURRENT_VERSION() AS version_actual;
GO

/* C) Change Event Streaming (preview) -> Azure Event Hubs (Kafka, puerto 9093) -------------------------------
   Requisitos: rol "Azure Event Hubs Data Sender" para la identidad administrada del servidor.
   SQL Server 2025: ALTER DATABASE SCOPED CONFIGURATION SET PREVIEW_FEATURES = ON;                     */
-- CREATE DATABASE SCOPED CREDENTIAL CredEventHubs WITH IDENTITY = 'Managed Identity';
-- EXEC sys.sp_enable_event_stream;
-- EXEC sys.sp_create_event_stream_group
--      @stream_group_name      = N'GrupoCatalogo',
--      @destination_type       = N'AzureEventHubs',
--      @destination_location   = N'<espacio-de-nombres>.servicebus.windows.net:9093/catalogo',
--      @destination_credential = CredEventHubs,
--      @max_message_size_kb    = 1024,
--      @partition_key_scheme   = N'Table';
-- EXEC sys.sp_add_object_to_event_stream_group N'GrupoCatalogo', N'Catalogo.Producto';
-- EXEC sys.sp_help_change_feed_table @source_schema = N'Catalogo', @source_name = N'Producto';
GO

/* D) Comparativa rápida (ver D2-4 y D3-1)
   - Trigger que marca + lote : simple, no bloquea, latencia = frecuencia del lote
   - Azure Functions + SQL trigger (Change Tracking): casi tiempo real, fuera de la transacción, con reintentos
   - CES -> Event Hubs        : push sin sondeo, varios consumidores, preview
   - CDC                      : valores antes y después, orientado a ETL
   - Logic Apps               : sin código, sondeo                                                    */
