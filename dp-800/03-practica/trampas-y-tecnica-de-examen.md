# Trampas frecuentes y técnica de examen

## A. Las 40 trampas más probables (resumen de todo el temario)

### Diseño y T-SQL

1. Una **FK no crea índice**. Una **PK** sí (clustered por defecto).
2. `UNIQUE` admite **un** NULL. Para admitir varios, un índice único **filtrado** (`WHERE col IS NOT NULL`).
3. **Temporal** = historia automática + `FOR SYSTEM_TIME`. **Ledger** = prueba criptográfica de manipulación. **Append-only** = solo INSERT.
4. **In-Memory OLTP** en Azure SQL Database solo existe en **Business Critical / Premium**.
5. `SWITCH PARTITION` exige índices **alineados** y destino vacío. `RANGE LEFT` y `RANGE RIGHT` cambian dónde cae el límite.
6. **SEQUENCE** se comparte entre tablas y da el valor antes del INSERT. **IDENTITY** está ligada a una columna. Ninguna garantiza numeración sin huecos.
7. Vista indexada: `SCHEMABINDING` + `COUNT_BIG(*)` + primer índice **unique clustered**.
8. `WITH CHECK OPTION` impide que una modificación a través de la vista deje la fila fuera de su `WHERE`.
9. Insertar en una vista de varias tablas requiere un trigger **INSTEAD OF**.
10. Los triggers se ejecutan **una vez por sentencia**: hay que escribirlos en modo conjunto con `inserted` y `deleted`.
11. **Inline TVF** > MSTVF > función escalar aplicada fila a fila (en rendimiento).
12. Total acumulado = `SUM() OVER (ORDER BY ... ROWS ...)`. El marco por defecto (`RANGE`) agrupa los empates.
13. `JSON_VALUE` → escalar. `JSON_QUERY` → objeto o array. Modo `strict` → error si no existe la ruta. `lax` → NULL.
14. Agregar filas en un array JSON → `JSON_ARRAYAGG`. Una fila sin corchetes → `WITHOUT_ARRAY_WRAPPER`.
15. `REGEXP_LIKE` requiere **compatibilidad 170**, es booleano y su flag por defecto es `c` (distingue mayúsculas).
16. `EDIT_DISTANCE` (0 = igual) frente a `*_SIMILARITY` (100 = igual). Jaro-Winkler es para **nombres**.
17. `NOT IN` con NULL devuelve **cero filas**. Usa `NOT EXISTS`.
18. Patrón de errores: `TRY...CATCH` + `IF @@TRANCOUNT > 0 ROLLBACK` + `THROW;`. `XACT_ABORT ON`.
19. `copilot-instructions.md` va en **`.github/`**. `mcp.json` en **`.vscode/`**. Los prompts en `.github/prompts/*.prompt.md`.
20. Lakehouse de Fabric para un asistente: **data agent publicado como MCP**.

### Seguridad, rendimiento y despliegue

21. Que los **DBA no vean** el dato = **Always Encrypted**. Búsqueda por igualdad = **determinista**. Rangos o LIKE = **enclaves**.
22. **DDM no cifra** y es vulnerable a la inferencia. **TDE** no protege de los usuarios con SELECT.
23. **RLS**: inline TVF con `SCHEMABINDING` + `SECURITY POLICY`. Filtrar lecturas = *filter predicate*. Impedir escrituras = *block predicate*. `SESSION_CONTEXT` con *pools* de conexión.
24. **DENY gana** sobre GRANT.
25. Sin contraseñas = **identidad administrada** + `CREATE USER ... FROM EXTERNAL PROVIDER`.
26. Auditoría con retención y sin borrados = **Blob inmutable**. Análisis = **Log Analytics**.
27. Endpoint de modelos: credencial `Managed Identity` + rol **Cognitive Services OpenAI User**. `EXECUTE ANY EXTERNAL ENDPOINT`. `EXECUTE ON EXTERNAL MODEL`.
28. GraphQL en producción: **sin introspección**. `Simulator` solo en desarrollo.
29. < 2 ms + réplica gratis = **Business Critical**. 128 TB = **Hyperscale**. Uso intermitente = **serverless**.
30. **RCSI** es el nivel por defecto en Azure SQL Database. **SNAPSHOT**: la primera en confirmar gana y la segunda recibe el **error 3960**.
31. **Key Lookup** → `INCLUDE`. Predicado no *sargable* → reescribirlo.
32. Regresión de plan → **plan forcing** o `FORCE_LAST_GOOD_PLAN`. Pista sin tocar el código → **Query Store hints**.
33. *Head blocker* = `blocking_session_id = 0` y bloquea a otros. Interbloqueo = **1205** + reintento + mismo orden de acceso.
34. `.dacpac` ← `dotnet build`. Despliegue ← SqlPackage **Publish** / `azure/sql-action`. Revisión ← **Script** / **DeployReport**.
35. *Hotfix* fuera del proyecto = **schema drift** → **Schema Compare**.
36. Datos de referencia → **PostDeploy idempotente** (`MERGE`) + `:r`.
37. Sin secretos en CI = **OIDC**. Aprobación = **environment + required reviewers**. Revisores por ruta = **CODEOWNERS**.
38. DAB: `@env()`, vistas con `key-fields`, procedimientos con `execute` (y `mutation` si escriben), paginación `$first`/`$after`, filtros `$filter=... gt ...`.

### IA

39. Distancia **coseno 0–2**, menor = más parecido. **ENN** = `VECTOR_DISTANCE`. **ANN** = `VECTOR_SEARCH` + **DiskANN**. **RRF** = `Σ 1/(k+posición)`, k = 60, sin normalizar. `AI_GENERATE_CHUNKS`: tamaño en **caracteres** y solapamiento en **%**.
40. RAG: respuesta en `$.result.choices[0].message.content`. Valor de retorno 0 = 2xx. 429 → reintento. Reglas de grounding en el mensaje `system`.

## B. Diferencias entre el curso de Learn y la documentación vigente

Si una pregunta parece tener dos respuestas, puede deberse a uno de estos cambios. Ver [novedades-y-cambios.md](../06-recursos/novedades-y-cambios.md).

| Tema | Curso de Learn | Documentación vigente (dic. 2026) |
|---|---|---|
| Sintaxis ANN | `VECTOR_SEARCH(..., TOP_N = k)` | `SELECT TOP (N) WITH APPROXIMATE ... FROM VECTOR_SEARCH(...) ORDER BY distance` con los índices de la versión actual (TOP_N da el error Msg 42274) |
| Índices vectoriales | Preview, tabla de solo lectura, post-filtrado | **GA** en Azure SQL, MI y Fabric (29/09/2026): DML completo y filtrado iterativo. Siguen en preview en SQL Server 2025 |
| CES | `CREATE EVENT STREAMING GROUP` (pseudo-sintaxis) | Procedimientos `sys.sp_enable_event_stream`, `sp_create_event_stream_group` y `sp_add_object_to_event_stream_group` |
| Jaro-Winkler | `JARO_WINKLER_DISTANCE`: 1 = idénticas | Documentación: **distancia** (0 = idénticas). La similitud 0–100 es `JARO_WINKLER_SIMILARITY` |
| Ledger *append-only* | `LEDGER = ON, APPEND_ONLY = ON` | `LEDGER = ON (APPEND_ONLY = ON)` |
| `REGEXP_LIKE` | `REGEXP_LIKE(...) = 1` | Predicado booleano: `WHERE REGEXP_LIKE(...)` |

> **Consejo:** el examen se escribe a partir del temario y se revisa periódicamente. Ante la duda, elige la respuesta que sea **conceptualmente correcta**: ANN frente a ENN, push frente a pull, mínimo privilegio. No te quedes con el detalle de sintaxis que haya cambiado.

## C. Técnica de examen

1. **Lee primero la última frase** (qué te piden) y después el escenario. Subraya las restricciones: "*minimizar el coste*", "*sin cambiar el código*", "*sin almacenar credenciales*", "*con el mínimo esfuerzo administrativo*".
2. **Elimina** las opciones imposibles (sintaxis inexistente, servicio que no aplica) y decide entre las dos que queden.
3. **"Elige dos" o "elige tres":** cada opción suele ser una parte de la solución. Comprueba que juntas resuelven el problema completo.
4. **Casos prácticos:** lee los requisitos y las restricciones técnicas **una vez**, con calma, y vuelve a ellos en cada pregunta. Al salir de un caso práctico **no podrás volver** a él.
5. **Preguntas de "¿cumple el objetivo?"** (sí o no, en serie): no se puede volver atrás. Evalúa cada solución por separado.
6. **Marca para revisar** (*Mark for review*) y no te atasques: hay tiempo, pero no de sobra.
7. **Microsoft Learn dentro del examen:** úsalo solo para confirmar un nombre o un parámetro. Buscar consume minutos.
8. **Sin penalización** por error: **no dejes nada en blanco**.
9. Antes del examen, haz el **sandbox** (<https://aka.ms/examdemo>) para conocer la interfaz y el **Practice Assessment** oficial (<http://aka.ms/DP800-PA>) hasta superar el 85 %.
10. **Online (OnVUE):**
    - Haz el *system test* un día antes.
    - Mesa despejada, una sola pantalla, sin relojes inteligentes.
    - Conéctate 30 minutos antes.
    - Ten a mano un documento de identidad válido.
