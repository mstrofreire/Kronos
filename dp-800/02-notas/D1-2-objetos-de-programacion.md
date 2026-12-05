# D1-2 · Implementar objetos de programación

> **Dominio 1** · Módulo de Learn: [Implement programmability objects](https://learn.microsoft.com/en-us/training/modules/implement-programmability-objects/) · Lab: [02 – Implement programmability objects](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/02-implement-programmability-objects.html)

Objetivos oficiales: crear **vistas**, **funciones escalares**, **funciones con valores de tabla**, **procedimientos almacenados** y **triggers**.

---

## 1. Cuál elegir

| Necesito… | Objeto | Por qué |
|---|---|---|
| Ocultar joins complejos o exponer solo algunas columnas | **Vista** | Es una capa de abstracción y de seguridad. No admite parámetros. |
| Un resultado *materializado* para agregaciones caras y repetidas | **Vista indexada** | Guarda físicamente el resultado y se mantiene sola. |
| Lógica de negocio con varias sentencias, transacciones y control de errores | **Procedimiento almacenado** | Admite parámetros de entrada y salida, reutiliza el plan y se le puede dar permiso de EXECUTE sin dar acceso a las tablas. |
| Un valor calculado para usar en `SELECT` o `WHERE` | **Función escalar** | Reutilizable, pero cuidado con el rendimiento si se aplica fila a fila. |
| Un conjunto de filas *parametrizado* para usar en `FROM` o `JOIN` | **Función con valores de tabla (TVF)** | Una inline TVF es como una "vista con parámetros" que el optimizador expande. |
| Reaccionar automáticamente a un INSERT, UPDATE o DELETE | **Trigger DML** | Auditoría, reglas que no caben en un CHECK o sincronización entre tablas. |
| Reaccionar a cambios de esquema (DDL) o a inicios de sesión | **Trigger DDL / logon** | Gobernanza: impedir `DROP TABLE` o registrar cambios de esquema. |

> **Errores comunes** que el módulo destaca:
>
> - Funciones escalares en el `WHERE` de tablas grandes.
> - Triggers para lógica que debería estar en un procedimiento.
> - Vistas anidadas sobre vistas.
> - Procedimientos cuando el resultado se necesita dentro de un `SELECT`: ahí encaja una función.

---

## 2. Vistas

```sql
CREATE OR ALTER VIEW Ventas.vw_PedidosCliente
WITH SCHEMABINDING            -- impide cambiar las tablas base de forma incompatible
AS
SELECT c.ClienteId, c.Nombre, p.PedidoId, p.FechaPedido, p.Total
FROM Ventas.Cliente AS c
JOIN Ventas.Pedido  AS p ON p.ClienteId = c.ClienteId;   -- columnas explícitas, nunca SELECT *
GO

-- Vista actualizable que impide "escaparse" del filtro
CREATE OR ALTER VIEW Ventas.vw_PedidosPendientes
AS
SELECT PedidoId, ClienteId, Estado FROM Ventas.Pedido WHERE Estado = 'Pendiente'
WITH CHECK OPTION;   -- un UPDATE que deje Estado = 'Enviado' falla
```

- **Actualizables:** se puede hacer INSERT, UPDATE o DELETE a través de una vista si cada sentencia afecta a **una sola tabla base** y la vista no tiene agregados, `DISTINCT`, `GROUP BY` ni columnas calculadas en las columnas modificadas. Si no se cumple, hace falta un trigger `INSTEAD OF`.
- **`WITH CHECK OPTION`:** las filas modificadas a través de la vista deben seguir cumpliendo su `WHERE`.
- **`WITH SCHEMABINDING`:** obliga a usar nombres de dos partes (`esquema.objeto`) y bloquea los cambios incompatibles en las tablas base. Es obligatorio para vistas indexadas.
- **`WITH ENCRYPTION`:** ofusca la definición. No es una medida de seguridad fuerte.
- **Seguridad:** dar `SELECT` sobre la vista sin dar permisos sobre las tablas funciona gracias al **ownership chaining**, siempre que el propietario sea el mismo.

### Vistas indexadas (materializadas)

```sql
CREATE VIEW Ventas.vw_VentasPorProducto
WITH SCHEMABINDING
AS
SELECT ProductoId, SUM(Total) AS TotalVentas, COUNT_BIG(*) AS NumFilas   -- COUNT_BIG(*) obligatorio con GROUP BY
FROM Ventas.LineaPedido
GROUP BY ProductoId;
GO
CREATE UNIQUE CLUSTERED INDEX IXV_VentasPorProducto ON Ventas.vw_VentasPorProducto (ProductoId);
```

- Requisitos: `SCHEMABINDING`, funciones deterministas, `COUNT_BIG(*)` si hay `GROUP BY`, y sin `OUTER JOIN`, subconsultas ni `TOP`. El **primer índice** debe ser **unique clustered**.
- Coste: cada INSERT o UPDATE en las tablas base mantiene la vista. Encaja en cargas de mucha lectura.
- En las ediciones distintas de Enterprise (o para forzarlo) se usa la pista `WITH (NOEXPAND)`.
- Una vista con `VECTOR_SEARCH` no se puede usar como cuerpo de vista ni de vista indexada (ver [D3-2](D3-2-busqueda-inteligente.md)).

---

## 3. Procedimientos almacenados

```sql
CREATE OR ALTER PROCEDURE Ventas.usp_CrearPedido
    @ClienteId  INT,
    @Lineas     Ventas.TipoLineaPedido READONLY,   -- parámetro con valores de tabla (TVP)
    @PedidoId   INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;     -- evita mensajes "n filas afectadas"
    SET XACT_ABORT ON;  -- cualquier error de ejecución revierte la transacción

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Ventas.Pedido (ClienteId, FechaPedido, Estado)
        VALUES (@ClienteId, SYSUTCDATETIME(), 'Pendiente');
        SET @PedidoId = SCOPE_IDENTITY();

        INSERT INTO Ventas.LineaPedido (PedidoId, ProductoId, Cantidad, Precio)
        SELECT @PedidoId, ProductoId, Cantidad, Precio FROM @Lineas;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;   -- relanza el error original al llamador
    END CATCH
END;
GO

-- Llamada
DECLARE @id INT, @l Ventas.TipoLineaPedido;
INSERT @l VALUES (10, 2, 9.95);
EXEC Ventas.usp_CrearPedido @ClienteId = 1, @Lineas = @l, @PedidoId = @id OUTPUT;
```

**Ventajas:**

- **Reutilización del plan** (caché).
- Menos tráfico de red.
- **Seguridad:** `GRANT EXECUTE` sin acceso a las tablas, y protección contra la inyección SQL si no se concatena SQL dinámico.
- Encapsulan la lógica.
- Pueden exponerse como API con Data API builder ([D2-4](D2-4-integracion-azure-dab-eventos.md)).

**Detalles que caen en el examen:**

- **Parameter sniffing.** El plan se compila con los primeros valores recibidos. Soluciones:
  - `OPTION (RECOMPILE)`.
  - `OPTIMIZE FOR (@p = valor)` u `OPTIMIZE FOR UNKNOWN`.
  - **PSP optimization** (compatibilidad 160 o superior), que guarda varios planes por rango de cardinalidad.
  - Forzar un plan con Query Store.
- **`EXECUTE AS OWNER | CALLER | 'usuario'`:** cambia el contexto de seguridad dentro del procedimiento.
- **SQL dinámico seguro:** `sp_executesql` con parámetros y `QUOTENAME()` para los identificadores. Nunca `EXEC('... ' + @entrada)`.
- `RETURN` devuelve solo un `int` (estado). Los datos salen por `OUTPUT` o por conjuntos de resultados.

```sql
-- SQL dinámico parametrizado (seguro)
DECLARE @sql NVARCHAR(MAX) = N'SELECT * FROM Ventas.Pedido WHERE ClienteId = @c AND Estado = @e';
EXEC sys.sp_executesql @sql, N'@c INT, @e VARCHAR(20)', @c = @ClienteId, @e = @Estado;
```

---

## 4. Funciones escalares

```sql
CREATE OR ALTER FUNCTION dbo.ufn_PrecioConIva (@Precio DECIMAL(10,2), @Tipo DECIMAL(4,2))
RETURNS DECIMAL(10,2)
WITH SCHEMABINDING, RETURNS NULL ON NULL INPUT
AS
BEGIN
    RETURN ROUND(@Precio * (1 + @Tipo / 100.0), 2);
END;
```

- **Deterministas** (mismo resultado con las mismas entradas) frente a **no deterministas** (`GETDATE()`, `NEWID()`). Solo las deterministas (y con `SCHEMABINDING`) sirven para columnas calculadas indexadas o persistidas y para vistas indexadas.
- **Rendimiento:** históricamente se ejecutaban **fila a fila** e impedían el paralelismo. Desde SQL Server 2019 (compatibilidad 150 o superior) existe el **Scalar UDF Inlining**, que las convierte en expresiones relacionales cuando cumplen ciertos requisitos: sin bucles complejos, sin `GETDATE()` y sin `TRY...CATCH`, entre otros. La columna `is_inlineable` de `sys.sql_modules` indica si una función es *inlineable*.
- No pueden modificar datos (no admiten INSERT, UPDATE ni DELETE sobre tablas permanentes) ni usar `TRY...CATCH` o SQL dinámico.

---

## 5. Funciones con valores de tabla (TVF)

| | **Inline TVF** | **Multi-statement TVF (MSTVF)** |
|---|---|---|
| Cuerpo | Un único `RETURN (SELECT ...)` | `RETURNS @t TABLE (...)` + `BEGIN ... END` con varias sentencias |
| Optimización | Se **expande** en la consulta como una vista. Usa estadísticas reales | Caja negra. La estimación de filas era fija (1, o 100 desde SQL Server 2014). Desde SQL Server 2017 hay *interleaved execution* |
| Rendimiento | ✅ Normalmente excelente | ⚠️ Peor con muchos datos |
| Cuándo | Casi siempre | Lógica procedural imposible en un solo SELECT |

```sql
-- Inline: "vista con parámetros"
CREATE OR ALTER FUNCTION Ventas.ufn_PedidosDeCliente (@ClienteId INT)
RETURNS TABLE
AS
RETURN (
    SELECT PedidoId, FechaPedido, Total
    FROM Ventas.Pedido
    WHERE ClienteId = @ClienteId
);
GO
SELECT * FROM Ventas.ufn_PedidosDeCliente(42);

-- Para aplicarla por cada fila de otra tabla: CROSS APPLY (como INNER JOIN) / OUTER APPLY (como LEFT JOIN)
SELECT c.Nombre, p.PedidoId, p.Total
FROM Ventas.Cliente AS c
CROSS APPLY Ventas.ufn_PedidosDeCliente(c.ClienteId) AS p;

-- Multi-statement
CREATE OR ALTER FUNCTION Ventas.ufn_ResumenCliente (@ClienteId INT)
RETURNS @r TABLE (Concepto NVARCHAR(50), Valor DECIMAL(12,2))
AS
BEGIN
    INSERT @r SELECT N'Total pedidos', COUNT(*) FROM Ventas.Pedido WHERE ClienteId = @ClienteId;
    INSERT @r SELECT N'Importe total', ISNULL(SUM(Total),0) FROM Ventas.Pedido WHERE ClienteId = @ClienteId;
    RETURN;
END;
```

> **Patrón de examen:** una función escalar en el `WHERE` hace lenta una consulta sobre millones de filas. La solución es reescribirla como **inline TVF** con `CROSS APPLY`, o integrar la lógica en la consulta.

---

## 6. Triggers

### 6.1 Triggers DML

| Tipo | Cuándo se ejecuta | Uso |
|---|---|---|
| **AFTER** (`FOR`) | Después de la modificación, dentro de la misma transacción | Auditoría, validaciones complejas (con `ROLLBACK`) o mantener tablas derivadas. Solo en tablas |
| **INSTEAD OF** | **En lugar** de la operación | Hacer actualizables vistas con varias tablas, borrados lógicos o redirigir escrituras. En tablas y vistas (uno por operación) |

**Pseudo-tablas `inserted` y `deleted`:**

| Operación | `inserted` | `deleted` |
|---|---|---|
| INSERT | filas nuevas | vacía |
| DELETE | vacía | filas borradas |
| UPDATE | valores **nuevos** | valores **anteriores** |

```sql
CREATE OR ALTER TRIGGER Ventas.trg_Producto_AuditoriaPrecio
ON Ventas.Producto
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(Precio) RETURN;            -- solo si la columna estaba en el SET

    INSERT INTO Ventas.AuditoriaPrecio (ProductoId, PrecioAnterior, PrecioNuevo, Usuario, Fecha)
    SELECT d.ProductoId, d.Precio, i.Precio, SUSER_SNAME(), SYSUTCDATETIME()
    FROM inserted AS i
    JOIN deleted  AS d ON d.ProductoId = i.ProductoId
    WHERE i.Precio <> d.Precio;              -- escrito en modo conjunto, no fila a fila
END;
```

> **Clave:** un trigger se dispara **una vez por sentencia**, no por fila. Debe procesar `inserted` y `deleted` como conjuntos. Un trigger que hace `SELECT @id = Id FROM inserted` está mal escrito: falla con INSERT de varias filas.

```sql
-- INSTEAD OF: borrado lógico
CREATE OR ALTER TRIGGER Ventas.trg_Cliente_BorradoLogico
ON Ventas.Cliente
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE c SET Activo = 0, BajaEn = SYSUTCDATETIME()
    FROM Ventas.Cliente AS c JOIN deleted AS d ON d.ClienteId = c.ClienteId;
END;
```

### 6.2 Triggers DDL y de logon

```sql
-- Impedir borrar tablas en producción y registrar el intento
CREATE OR ALTER TRIGGER trg_BloquearDropTable
ON DATABASE
FOR DROP_TABLE, ALTER_TABLE
AS
BEGIN
    DECLARE @e XML = EVENTDATA();
    INSERT INTO dbo.LogDDL (Evento, Objeto, Sentencia, Usuario, Fecha)
    VALUES (@e.value('(/EVENT_INSTANCE/EventType)[1]','nvarchar(100)'),
            @e.value('(/EVENT_INSTANCE/ObjectName)[1]','nvarchar(256)'),
            @e.value('(/EVENT_INSTANCE/TSQLCommand/CommandText)[1]','nvarchar(max)'),
            ORIGINAL_LOGIN(), SYSUTCDATETIME());
    IF @e.value('(/EVENT_INSTANCE/EventType)[1]','nvarchar(100)') = 'DROP_TABLE'
    BEGIN
        RAISERROR('No se permite DROP TABLE en esta base de datos.', 16, 1);
        ROLLBACK;
    END
END;
```

- Los triggers DDL tienen ámbito `ON DATABASE` o `ON ALL SERVER`. Los triggers de logon (`FOR LOGON`) solo existen a nivel de servidor (SQL Server o MI).
- **Riesgos de los triggers:**
  - Lógica oculta.
  - Recursividad: la opción `RECURSIVE_TRIGGERS` y el anidamiento, de hasta 32 niveles (`TRIGGER_NESTLEVEL()`).
  - Alargan la transacción y aumentan los bloqueos.
  - Rendimiento.
- **Alternativas a un trigger** para mantener embeddings o propagar cambios: Change Tracking, CDC, Change Event Streaming y Azure Functions con SQL trigger (ver [D2-4](D2-4-integracion-azure-dab-eventos.md) y [D3-1](D3-1-modelos-y-embeddings.md)).
- `sp_settriggerorder` define qué trigger va primero y cuál último.
- Los triggers **no se disparan** con `TRUNCATE TABLE` ni con las cargas masivas que no indican `FIRE_TRIGGERS`.

---

## Trampas típicas del examen

1. Un trigger DML recibe **todas** las filas afectadas de una vez. El código debe estar basado en conjuntos.
2. En un UPDATE, `deleted` contiene los valores **antiguos** e `inserted` los **nuevos**.
3. `INSTEAD OF` es la única forma de que una vista con varias tablas acepte INSERT. `AFTER` no se puede definir sobre vistas.
4. Una vista indexada necesita `SCHEMABINDING`, un índice **unique clustered** primero y `COUNT_BIG(*)` con `GROUP BY`.
5. Una inline TVF supera casi siempre a una MSTVF y a una función escalar aplicada fila a fila.
6. Las funciones no pueden modificar datos. Si hay que modificar, se usa un procedimiento.
7. Con `SET XACT_ABORT ON`, los errores de ejecución revierten toda la transacción. Es la recomendación habitual en procedimientos con transacciones.
8. La vista es la respuesta para simplificar consultas complejas y exponer solo algunas columnas (pregunta del *knowledge check*).

## Autoevaluación

1. Una aplicación necesita insertar en una vista que une `Cliente` y `Direccion`. ¿Qué haces?
2. Quieres que nadie pueda actualizar una fila por medio de `vw_ClientesES` de manera que deje de ser de España. ¿Qué opción usas?
3. ¿Qué objeto devuelve un conjunto de filas que se puede usar en el `FROM` y aceptar parámetros?
4. El trigger de auditoría solo registra una fila cuando se actualizan 500. ¿Por qué?

<details><summary>Respuestas</summary>

1. Un trigger `INSTEAD OF INSERT` sobre la vista que reparta los datos entre las dos tablas.
2. `WITH CHECK OPTION`.
3. Una función con valores de tabla (mejor *inline*).
4. Está escrito para una sola fila (asigna variables desde `inserted`). Hay que reescribirlo con `INSERT ... SELECT` desde `inserted` y `deleted`.
</details>

## Documentación

- [CREATE VIEW](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-view-transact-sql) · [Vistas indexadas](https://learn.microsoft.com/en-us/sql/relational-databases/views/create-indexed-views)
- [CREATE PROCEDURE](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-procedure-transact-sql) · [sp_executesql](https://learn.microsoft.com/en-us/sql/relational-databases/system-stored-procedures/sp-executesql-transact-sql)
- [CREATE FUNCTION](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-function-transact-sql) · [Scalar UDF Inlining](https://learn.microsoft.com/en-us/sql/relational-databases/user-defined-functions/scalar-udf-inlining)
- [CREATE TRIGGER](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-trigger-transact-sql) · [Triggers DDL](https://learn.microsoft.com/en-us/sql/relational-databases/triggers/ddl-triggers)
