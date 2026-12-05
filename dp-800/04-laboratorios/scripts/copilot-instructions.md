# Instrucciones de Copilot para este repositorio de base de datos
<!-- Copia este fichero a .github/copilot-instructions.md en la raíz del repositorio -->

## Contexto
- Plataforma de destino: **Azure SQL Database**, nivel de compatibilidad **170**. Proyecto **SDK-style** (`Microsoft.Build.Sql`) en `/Ventas`.
- Las funciones de IA usan el modelo externo `IA.ModeloEmbeddings` (embeddings de 1536 dimensiones) y la columna `vector(1536)`.
- Despliegue con GitHub Actions (`azure/sql-action`) y OIDC. Nunca se despliega a mano en producción.

## Convenciones de nombres
- Tablas en PascalCase y singular (`Cliente`, `LineaPedido`), siempre con esquema (`Ventas.Cliente`).
- Claves primarias `PK_Tabla`, foráneas `FK_Tabla_Referencia`, índices `IX_Tabla_Columnas`, restricciones `CK_`, `DF_` y `UQ_` con nombre explícito.
- Procedimientos `usp_AccionEntidad` en el esquema `Api` cuando se exponen con Data API builder.
- Vistas `vw_`, funciones `ufn_`.

## Estilo T-SQL
- Nunca `SELECT *`: usa una lista explícita de columnas.
- JOIN ANSI. Alias cortos y significativos.
- `SET NOCOUNT ON;` y `SET XACT_ABORT ON;` al inicio de cada procedimiento.
- Patrón obligatorio de errores:

```sql
BEGIN TRY
    BEGIN TRANSACTION;
    -- ...
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH
```

- Predicados *sargables* (nunca funciones sobre columnas indexadas en el `WHERE`).
- Totales acumulados con funciones de ventana y marco `ROWS`.
- JSON con `JSON_OBJECT`, `JSON_ARRAY`, `JSON_ARRAYAGG` o `FOR JSON PATH`. Nunca concatenando cadenas.

## Seguridad
- Nunca `GRANT` a `public`. Permisos a roles, a nivel de esquema.
- SQL dinámico solo con `sp_executesql` y parámetros. Identificadores con `QUOTENAME`.
- Sin credenciales en el código: identidades administradas y `DATABASE SCOPED CREDENTIAL` con `IDENTITY = 'Managed Identity'`.
- Las columnas con datos personales llevan Dynamic Data Masking. Las tablas multi-tenant, RLS con `SESSION_CONTEXT(N'TenantId')`.

## IA y vectores
- Embeddings con `AI_GENERATE_EMBEDDINGS(texto USE MODEL IA.ModeloEmbeddings)`, en lotes.
- Búsqueda aproximada: `SELECT TOP (N) WITH APPROXIMATE ... FROM VECTOR_SEARCH(...) ORDER BY distance`. Exacta con `VECTOR_DISTANCE('cosine', ...)` solo en tablas pequeñas.
- No incluyas precio, stock ni datos personales en el texto que se vectoriza.

## Proyecto y despliegue
- Un fichero por objeto. Los datos de referencia van en `Scripts/PostDeployment.sql` con `MERGE` idempotente e incluidos con `:r`.
- Los índices vectoriales se crean en un script posterior al despliegue (no se pueden desplegar con DACPAC).
- Cada cambio de esquema incluye o actualiza su prueba unitaria en `/Ventas.Tests`.
