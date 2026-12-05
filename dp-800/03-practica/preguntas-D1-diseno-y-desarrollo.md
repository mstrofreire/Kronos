# Banco de preguntas · Dominio 1: Diseñar y desarrollar soluciones de base de datos (35–40 %)

> 35 preguntas **originales**, escritas para este kit siguiendo el estilo de los exámenes de Microsoft. **No son preguntas reales del examen.** Cada respuesta está explicada y enlaza con los apuntes. Marca tus respuestas antes de desplegar la solución.

---

### 1. Tablas especiales
Una aseguradora debe poder consultar el estado exacto de cualquier póliza en una fecha pasada. Además, la historia debe mantenerse automáticamente sin cambiar las sentencias UPDATE de la aplicación. ¿Qué implementas?
- A. Una tabla ledger *append-only*
- B. Una tabla temporal *system-versioned* con `HISTORY_TABLE`
- C. Un trigger AFTER UPDATE que copie las filas a una tabla de auditoría
- D. Change Data Capture

<details><summary>Respuesta</summary>

**B.** Las tablas temporales guardan la historia automáticamente y permiten `FOR SYSTEM_TIME AS OF`. A no admite UPDATE. C funciona, pero es manual y no ofrece la sintaxis *point-in-time*. D sirve para ETL y no para consultas de "estado en una fecha". → [D1-1 §3.2](../02-notas/D1-1-objetos-de-base-de-datos.md#32-tablas-temporales-system-versioned)
</details>

### 2. Ledger
Los auditores exigen poder **demostrar criptográficamente** que nadie ha modificado ni borrado los registros de pagos. Los pagos **nunca** se modifican después de insertarse. ¿Qué sentencia usas?
- A. `CREATE TABLE ... WITH (LEDGER = ON)`
- B. `CREATE TABLE ... WITH (LEDGER = ON (APPEND_ONLY = ON))`
- C. `CREATE TABLE ... WITH (SYSTEM_VERSIONING = ON)`
- D. `CREATE TABLE ... WITH (MEMORY_OPTIMIZED = ON)`

<details><summary>Respuesta</summary>

**B.** Una tabla ledger *append-only* solo admite INSERT y aporta evidencia criptográfica de manipulación. A crea una tabla ledger actualizable, que funcionaría pero permite UPDATE y DELETE (con historia). C no tiene verificación criptográfica.
</details>

### 3. In-Memory OLTP
Una aplicación de sesiones de juego necesita miles de inserciones por segundo con latencia de microsegundos. Los datos se pueden perder si el servicio se reinicia. La base de datos está en Azure SQL Database. ¿Qué dos acciones son necesarias? (Elige dos.)
- A. Usar el nivel Business Critical
- B. Usar el nivel Hyperscale
- C. Crear la tabla con `MEMORY_OPTIMIZED = ON, DURABILITY = SCHEMA_ONLY`
- D. Crear un índice columnstore agrupado
- E. Crear la tabla con `DURABILITY = SCHEMA_AND_DATA`

<details><summary>Respuesta</summary>

**A y C.** In-Memory OLTP solo está disponible en Business Critical (o Premium). `SCHEMA_ONLY` evita el registro en el log: es lo más rápido y los datos se pierden al reiniciar, cosa que el enunciado acepta.
</details>

### 4. Índices
Un plan de ejecución muestra un *Index Seek* sobre `IX_Pedido_ClienteId` seguido de un *Key Lookup* que supone el 85 % del coste. La consulta devuelve `FechaPedido` y `Total`. ¿Qué haces?
- A. Reconstruir el índice clustered
- B. Añadir `FechaPedido` y `Total` como columnas `INCLUDE` en `IX_Pedido_ClienteId`
- C. Añadir la pista `WITH (NOLOCK)`
- D. Crear un índice columnstore no agrupado

<details><summary>Respuesta</summary>

**B.** Un índice cubriente elimina el *Key Lookup*.
</details>

### 5. Columnstore
Una tabla de hechos de 900 millones de filas se consulta para agregaciones por mes y región. Las consultas tardan minutos. ¿Qué índice ofrece la mayor mejora?
- A. Nonclustered sobre `(Fecha, Region)`
- B. Clustered columnstore index
- C. Índice filtrado por el último año
- D. Índice hash

<details><summary>Respuesta</summary>

**B.** El columnstore comprime los datos y procesa en *batch mode*, lo ideal para agregaciones masivas.
</details>

### 6. JSON
Guardas atributos variables de productos en una columna de tipo `json` (SQL Server 2025). Muchas consultas filtran por `$.marca` y `$.color`. ¿Qué es lo más adecuado?
- A. `CREATE JSON INDEX IX_Atrib ON dbo.Producto(Atributos) FOR ('$.marca', '$.color')`
- B. `CREATE FULLTEXT INDEX` sobre la columna
- C. Un índice nonclustered directamente sobre la columna `json`
- D. Convertir la columna a `nvarchar(max)`

<details><summary>Respuesta</summary>

**A.** El índice JSON nativo se crea sobre columnas de tipo `json` y admite rutas concretas. C no es posible (`json` no es una clave de índice B-tree). Con `nvarchar(max)` se usaría una columna calculada con `JSON_VALUE` + índice.
</details>

### 7. Restricciones
La columna `Email` debe ser única, pero se permiten varios clientes **sin** email (NULL). ¿Qué implementas?
- A. Restricción `UNIQUE (Email)`
- B. `PRIMARY KEY (Email)`
- C. Índice único filtrado `WHERE Email IS NOT NULL`
- D. `CHECK (Email IS NOT NULL)`

<details><summary>Respuesta</summary>

**C.** En SQL Server, `UNIQUE` solo admite un NULL. El índice filtrado aplica la unicidad solo a los valores no nulos.
</details>

### 8. Secuencias
Tres tablas (FacturaEspaña, FacturaPortugal y FacturaFrancia) deben compartir una numeración única. Además, la aplicación necesita conocer el número **antes** de insertar. ¿Qué usas?
- A. `IDENTITY(1,1)` en cada tabla
- B. Una `SEQUENCE` con `NEXT VALUE FOR`
- C. `NEWSEQUENTIALID()`
- D. `ROW_NUMBER()`

<details><summary>Respuesta</summary>

**B.** Una secuencia es un objeto independiente que pueden compartir varias tablas y permite obtener el valor antes del INSERT.
</details>

### 9. Particionado
Debes archivar cada mes los datos del mes más antiguo de una tabla de 2.000 millones de filas, con el mínimo impacto. La tabla está particionada por mes. ¿Qué operación usas?
- A. `DELETE ... WHERE Fecha < @limite` en lotes
- B. `ALTER TABLE ... SWITCH PARTITION 1 TO dbo.Archivo`
- C. `TRUNCATE TABLE`
- D. `ALTER INDEX ... REBUILD PARTITION = 1`

<details><summary>Respuesta</summary>

**B.** `SWITCH` es una operación de solo metadatos (instantánea) y requiere índices alineados y una tabla de destino vacía con la misma estructura.
</details>

### 10. Particionado (cálculo)
`CREATE PARTITION FUNCTION pf (int) AS RANGE LEFT FOR VALUES (100, 200, 300)`. ¿En qué partición cae el valor **200**?
- A. 1
- B. 2
- C. 3
- D. 4

<details><summary>Respuesta</summary>

**B.** Con `RANGE LEFT`, cada límite pertenece a la partición de su izquierda: P1 ≤ 100, P2 = (100, 200], P3 = (200, 300], P4 > 300. Con `RANGE RIGHT` caería en la 3.
</details>

### 11. Vistas
Quieres que las actualizaciones hechas a través de `vw_ClientesActivos` (con `WHERE Activo = 1`) no puedan dejar filas con `Activo = 0`. ¿Qué añades?
- A. `WITH SCHEMABINDING`
- B. `WITH CHECK OPTION`
- C. `WITH ENCRYPTION`
- D. Un índice clustered en la vista

<details><summary>Respuesta</summary>

**B.**
</details>

### 12. Vista indexada
Creas una vista con `SUM(Total)` y `GROUP BY ProductoId` y quieres materializarla. ¿Qué dos requisitos son obligatorios? (Elige dos.)
- A. `WITH SCHEMABINDING`
- B. `COUNT_BIG(*)` en la lista de selección
- C. `WITH CHECK OPTION`
- D. Un índice nonclustered como primer índice
- E. `OUTER JOIN` con la tabla de productos

<details><summary>Respuesta</summary>

**A y B.** Además, el primer índice debe ser **unique clustered** (no nonclustered) y no se admiten `OUTER JOIN`.
</details>

### 13. Funciones
Una consulta sobre 20 millones de filas usa `WHERE dbo.ufn_EsClienteVip(ClienteId) = 1` (una función escalar con varias sentencias y acceso a datos) y es muy lenta. ¿Cuál es la mejor solución?
- A. Añadir `WITH SCHEMABINDING` a la función
- B. Reescribir la lógica como una función inline con valores de tabla y usar `CROSS APPLY` o un JOIN
- C. Convertir la función en un procedimiento almacenado
- D. Añadir `OPTION (RECOMPILE)`

<details><summary>Respuesta</summary>

**B.** La inline TVF se expande en la consulta y el optimizador la trata como una vista. Un procedimiento no se puede usar en un `WHERE`.
</details>

### 14. Triggers
Un trigger AFTER UPDATE hace `SELECT @Id = ProductoId FROM inserted` y registra un único cambio. Cuando se actualizan 1.000 filas con una sola sentencia, solo se registra una. ¿Por qué?
- A. Los triggers se ejecutan una vez por fila, pero solo se confirma la última
- B. El trigger se ejecuta **una vez por sentencia**, e `inserted` contiene las 1.000 filas
- C. Falta `SET NOCOUNT ON`
- D. `inserted` solo contiene la primera fila

<details><summary>Respuesta</summary>

**B.** Hay que reescribirlo en modo conjunto: `INSERT ... SELECT FROM inserted JOIN deleted`.
</details>

### 15. Triggers INSTEAD OF
Una aplicación heredada inserta en la vista `vw_ClienteDireccion`, que une `Cliente` y `Direccion`. ¿Qué permite que funcione?
- A. Un trigger AFTER INSERT en `Cliente`
- B. Un trigger INSTEAD OF INSERT en la vista
- C. `WITH CHECK OPTION`
- D. Un trigger DDL

<details><summary>Respuesta</summary>

**B.**
</details>

### 16. CTE
Debes obtener todos los empleados que dependen (a cualquier nivel) de una directora, en una jerarquía de profundidad desconocida. ¿Qué usas?
- A. `ROW_NUMBER() OVER (PARTITION BY JefeId)`
- B. Una CTE recursiva
- C. Tantos *self-joins* como niveles
- D. `STRING_SPLIT`

<details><summary>Respuesta</summary>

**B.** Si la jerarquía puede tener más de 100 niveles, añade `OPTION (MAXRECURSION n)`.
</details>

### 17. Funciones de ventana
Completa la consulta para obtener el total acumulado de ventas por cliente, ordenado por fecha, de forma que las filas con la misma fecha **no** se sumen juntas:

`SUM(Total) OVER (PARTITION BY ClienteId ORDER BY FechaPedido ____ )`
- A. `RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`
- B. `ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`
- C. `ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING`
- D. (nada; el marco por defecto es correcto)

<details><summary>Respuesta</summary>

**B.** El marco por defecto con `ORDER BY` es `RANGE ...`, que agrupa los empates (y además es más lento).
</details>

### 18. Ranking
Con las puntuaciones 100, 90, 90 y 80, ¿qué función devuelve 1, 2, 2, **3**?
- A. `ROW_NUMBER()`
- B. `RANK()`
- C. `DENSE_RANK()`
- D. `NTILE(3)`

<details><summary>Respuesta</summary>

**C.** `RANK()` devolvería 1, 2, 2, 4 y `ROW_NUMBER()` 1, 2, 3, 4.
</details>

### 19. JSON
Debes devolver, por cada cliente, un documento JSON con su nombre y un **array** con sus pedidos. Quieres hacerlo en una consulta con `GROUP BY`. ¿Qué combinación usas?
- A. `OPENJSON` + `CROSS APPLY`
- B. `JSON_OBJECT` + `JSON_ARRAYAGG`
- C. `JSON_VALUE` + `JSON_QUERY`
- D. `ISJSON` + `JSON_MODIFY`

<details><summary>Respuesta</summary>

**B.**
</details>

### 20. JSON
`DECLARE @j NVARCHAR(MAX) = N'{"cliente":{"nombre":"Ana"}}'`. ¿Qué devuelve `JSON_VALUE(@j, 'strict $.cliente.email')`?
- A. NULL
- B. Una cadena vacía
- C. Un error
- D. `{}`

<details><summary>Respuesta</summary>

**C.** En modo `strict`, una ruta inexistente da error. En `lax` (el modo por defecto) devolvería NULL.
</details>

### 21. JSON_CONTAINS
La columna `Datos` (tipo `json`) contiene `{"tags":["sql","ia"]}`. ¿Qué expresión devuelve **1**?
- A. `JSON_CONTAINS(Datos, 'sql', '$.tags[*]')`
- B. `JSON_VALUE(Datos, '$.tags') = 'sql'`
- C. `JSON_PATH_EXISTS(Datos, 'sql')`
- D. `ISJSON(Datos, 'sql')`

<details><summary>Respuesta</summary>

**A.** `JSON_CONTAINS(objetivo, valor, ruta)` devuelve 1 si el valor escalar está en la ruta.
</details>

### 22. Regex
Quieres impedir que se inserten códigos postales que no tengan exactamente 5 dígitos. La base de datos tiene nivel de compatibilidad 170. ¿Qué restricción es correcta?
- A. `CHECK (CodigoPostal LIKE '[0-9]{5}')`
- B. `CHECK (REGEXP_LIKE(CodigoPostal, '^[0-9]{5}$'))`
- C. `CHECK (REGEXP_COUNT(CodigoPostal, '[0-9]') > 0)`
- D. `CHECK (ISNUMERIC(CodigoPostal) = 1)`

<details><summary>Respuesta</summary>

**B.** `LIKE` no admite cuantificadores `{5}`. C acepta cualquier cadena con al menos un dígito. D acepta "1e5" y longitudes distintas.
</details>

### 23. Regex
Necesitas dividir `'sql;ia|rag,vectores'` en filas usando cualquiera de los separadores `;`, `|` o `,`. ¿Qué función usas?
- A. `STRING_SPLIT`
- B. `REGEXP_SPLIT_TO_TABLE`
- C. `REGEXP_REPLACE`
- D. `REGEXP_INSTR`

<details><summary>Respuesta</summary>

**B.** `STRING_SPLIT` solo admite un separador de un carácter.
</details>

### 24. Regex (compatibilidad)
En una base de datos con compatibilidad 160, `REGEXP_REPLACE` funciona pero `REGEXP_LIKE` da error. ¿Por qué?
- A. `REGEXP_LIKE` requiere la edición Enterprise
- B. `REGEXP_LIKE` requiere nivel de compatibilidad 170
- C. `REGEXP_LIKE` solo existe en Fabric
- D. Falta habilitar `PREVIEW_FEATURES`

<details><summary>Respuesta</summary>

**B.** El resto de las funciones escalares de regex funcionan en cualquier nivel de compatibilidad.
</details>

### 25. Fuzzy matching
Debes detectar clientes duplicados cuyos **nombres** tienen pequeñas variaciones ("Jon Smyth" frente a "John Smith"). ¿Qué función es la más adecuada?
- A. `SOUNDEX`
- B. `LIKE '%Smith%'`
- C. `JARO_WINKLER_SIMILARITY` (o `JARO_WINKLER_DISTANCE`)
- D. `REGEXP_LIKE`

<details><summary>Respuesta</summary>

**C.** Jaro-Winkler está optimizado para cadenas cortas como nombres y da más peso al prefijo común.
</details>

### 26. Fuzzy matching
¿Qué devuelve `EDIT_DISTANCE_SIMILARITY('casa', 'casa')`?
- A. 0
- B. 1
- C. 100
- D. NULL

<details><summary>Respuesta</summary>

**C.** Las funciones `*_SIMILARITY` devuelven de 0 a 100, donde 100 significa idénticas. `EDIT_DISTANCE` devolvería 0.
</details>

### 27. Grafo
Tienes las tablas `Persona AS NODE` y `Sigue AS EDGE`. ¿Qué cláusula devuelve las personas a las que sigue Ana?
- A. `WHERE MATCH(p1-(s)->p2) AND p1.Nombre = 'Ana'`
- B. `JOIN Sigue s ON s.PersonaId = p1.PersonaId`
- C. `WHERE p1 MATCHES p2`
- D. `CONNECT BY PRIOR`

<details><summary>Respuesta</summary>

**A.** El `FROM` lista `Persona p1, Sigue s, Persona p2` separados por comas.
</details>

### 28. Subconsultas
`SELECT * FROM Cliente WHERE ClienteId NOT IN (SELECT ClienteId FROM Pedido)` devuelve **0 filas**, aunque hay clientes sin pedidos. ¿Cuál es la causa más probable?
- A. Falta un índice en `Pedido.ClienteId`
- B. `Pedido.ClienteId` contiene algún NULL
- C. `NOT IN` no admite subconsultas
- D. Hay que usar `DISTINCT`

<details><summary>Respuesta</summary>

**B.** Con un NULL en la lista, `NOT IN` da UNKNOWN para todas las filas. Usa `NOT EXISTS`.
</details>

### 29. Control de errores
Un procedimiento actualiza dos tablas en una transacción. Si falla la segunda, debe deshacerse todo y el llamador debe recibir el error **original**. ¿Qué patrón es correcto?
- A. `BEGIN TRY ... COMMIT END TRY BEGIN CATCH PRINT ERROR_MESSAGE() END CATCH`
- B. `BEGIN TRY ... COMMIT END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; THROW; END CATCH`
- C. Comprobar `@@ERROR` solo al final
- D. `RAISERROR` con severidad 10 en el CATCH

<details><summary>Respuesta</summary>

**B.** Con severidad 10, `RAISERROR` es informativo. A se traga el error y deja la transacción abierta.
</details>

### 30. Copilot y MCP
Tu equipo quiere que GitHub Copilot siga siempre las convenciones de nombres y el patrón de control de errores del equipo en todo el repositorio. Además, quieren que el agente pueda consultar el **esquema real** de la base de datos de desarrollo. ¿Qué dos elementos configuras? (Elige dos.)
- A. `.github/copilot-instructions.md`
- B. `README.md` en la raíz
- C. `.vscode/mcp.json` con un servidor MCP (por ejemplo, SQL MCP Server) conectado a la base de datos de desarrollo con permisos de solo lectura
- D. Una API key de Azure OpenAI en `settings.json`
- E. Un fichero `.prompt.md` en la carpeta `docs/`

<details><summary>Respuesta</summary>

**A y C.** Los ficheros `.prompt.md` van en `.github/prompts/` y son prompts reutilizables, no instrucciones permanentes. → [D1-4](../02-notas/D1-4-herramientas-asistidas-por-ia.md)
</details>

---

## Preguntas extra de herramientas de IA (D1-4)

### 31.
Un desarrollador quiere asistencia de IA mientras escribe T-SQL en **SSMS 22**. ¿Qué debe instalar?
- A. La extensión MSSQL de VS Code
- B. GitHub Copilot mediante la carga de trabajo **AI Assistance** del Visual Studio Installer
- C. Copilot en Fabric
- D. Azure Data Studio

<details><summary>Respuesta</summary>

**B.**
</details>

### 32.
Un equipo quiere que su asistente de IA consulte un **lakehouse de Fabric** desde VS Code. ¿Qué hacen?
- A. Conectarse con la extensión MSSQL al endpoint SQL del lakehouse y pegar los resultados en el chat
- B. Publicar un **data agent** de Fabric y añadir su URL de la pestaña *Model Context Protocol* en `mcp.json`
- C. Exportar el lakehouse a CSV
- D. Configurar Copilot en Fabric con una API key

<details><summary>Respuesta</summary>

**B.**
</details>

### 33.
¿Cuál es la **peor** práctica de seguridad con asistentes de IA?
- A. Usar una cuenta de solo lectura para el servidor MCP
- B. Pegar la cadena de conexión de producción, con su contraseña, en el chat para que Copilot "entienda mejor"
- C. Revisar el SQL generado antes del commit
- D. Usar `inputs` con `password: true` en `mcp.json`

<details><summary>Respuesta</summary>

**B.**
</details>

### 34.
¿Dónde se crean los **prompts reutilizables** que el equipo invoca desde el chat de Copilot?
- A. `.github/prompts/*.prompt.md`
- B. `.vscode/prompts.json`
- C. `.github/workflows/`
- D. `copilot-instructions.md` en la raíz

<details><summary>Respuesta</summary>

**A.**
</details>

### 35.
¿Qué requisito de capacidad tiene Copilot en Fabric?
- A. Cualquier licencia Pro
- B. Capacidad F2 o superior (o Power BI Premium P1 o superior) y la opción de tenant habilitada
- C. Solo funciona con capacidades de prueba
- D. Una suscripción de GitHub Copilot Enterprise

<details><summary>Respuesta</summary>

**B.**
</details>
