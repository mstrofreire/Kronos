# D3-1 · Diseñar e implementar modelos y embeddings

> **Dominio 3** (25–30 %) · Módulo de Learn: [Design and implement models and embeddings with SQL](https://learn.microsoft.com/en-us/training/modules/design-implement-models-embeddings-with-sql/) · Lab: [09 – Generate and update embeddings](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/09-generate-update-embedings-sql.html)

Objetivos oficiales:

- **Evaluar modelos externos**: multimodales, multilingües, tamaño y salida estructurada.
- **Crear y gestionar modelos externos**.
- **Elegir el método de mantenimiento** de los embeddings: triggers, Change Tracking, Azure Functions con SQL trigger, Logic Apps, CDC, CES y Microsoft Foundry.
- Decidir **qué columnas incluir** en los embeddings.
- Diseñar e implementar **chunks**.
- **Generar embeddings**.

---

## 1. Conceptos básicos

- **Embedding:** un vector de números reales (por ejemplo, 1536 dimensiones) que representa el **significado** de un texto (o de una imagen, en los modelos multimodales). Textos con significado parecido tienen vectores **cercanos**, de modo que "portátil ligero" y "ultrabook" quedan juntos aunque no compartan palabras.
- **Modelo de embeddings** (por ejemplo, `text-embedding-3-small`, 1536 dimensiones; `text-embedding-3-large`, 3072; `nomic-embed-text` en Ollama) frente a **modelo de chat o completions** (GPT-4o, GPT-4.1, gpt-5, Phi o Llama), que genera texto en el RAG.
- **Tokens:** la unidad de proceso del modelo (aproximadamente ¾ de palabra en inglés). Hay **límites de entrada**: un modelo de embeddings acepta unos 8K tokens; uno de chat, de 128K en adelante. **El coste es por token.**
- Los vectores se guardan en el tipo **`vector(n)`** ([D3-2](D3-2-busqueda-inteligente.md)). *Knowledge check*: el tipo para guardar embeddings es **`VECTOR`**, no `NVARCHAR(MAX)` ni JSON.
- **Regla de oro:** consulta y documentos deben vectorizarse con **el mismo modelo** (y las mismas dimensiones). Si cambias de modelo, hay que **regenerar todos** los embeddings.

## 2. Evaluar modelos externos

| Criterio | Preguntas clave | Impacto en SQL |
|---|---|---|
| **Modalidad** (texto, imagen, audio: **multimodal**) | ¿Los datos incluyen imágenes de producto, PDF escaneados? | Un modelo multimodal permite buscar imágenes por texto |
| **Idiomas** (**multilingüe**) | ¿Usuarios o contenidos en varios idiomas? | Un modelo multilingüe permite buscar en español y encontrar documentos en inglés |
| **Tamaño y capacidad** | Calidad frente a latencia y coste | Los modelos grandes razonan mejor pero son caros y lentos. Para clasificar o extraer, uno pequeño (`gpt-4o-mini`, Phi) puede bastar |
| **Dimensiones** del embedding | 384, 768, 1536, 3072… | Más dimensiones dan más matiz pero más almacenamiento (`vector(1536)` en float32 ≈ 6 KB por fila) y búsquedas más lentas. `text-embedding-3-*` admite **reducir dimensiones** con el parámetro `dimensions` |
| **Salida estructurada** | ¿Necesito JSON válido con un esquema? | Con `response_format` / `json_schema`, la respuesta se procesa con `OPENJSON` o `JSON_VALUE` sin depender del texto libre |
| **Ventana de contexto** | ¿Cuánto contexto RAG cabe? | Limita el top-k y el tamaño de los chunks |
| **Despliegue y residencia** | Azure OpenAI o Foundry (gestionado), OpenAI, **Ollama** (local o *on-premises*), **ONNX Runtime** (dentro del servidor, en SQL Server 2025) | Privacidad, latencia, coste y conectividad |

Catálogo: **Microsoft Foundry Models** (antes *Azure AI Foundry*), con modelos de OpenAI, Meta, Mistral, Cohere, Microsoft y otros.

## 3. Crear y gestionar modelos externos

Un **modelo externo** es un **objeto de base de datos que guarda los metadatos del endpoint de inferencia**: ubicación, formato de la API, tipo, nombre del modelo, credencial y parámetros. El modelo **no** se ejecuta dentro del motor (salvo con ONNX Runtime local). *Knowledge check*: "un objeto de base de datos que almacena metadatos sobre el endpoint de un modelo de IA".

```sql
-- 0) (SQL Server 2025) habilitar las llamadas REST; en Azure SQL Database y Fabric viene activado
EXEC sp_configure 'external rest endpoint enabled', 1;  RECONFIGURE WITH OVERRIDE;

-- 1) Clave maestra + credencial (identidad administrada: sin secretos)
CREATE MASTER KEY ENCRYPTION BY PASSWORD = '<contraseña robusta>';
CREATE DATABASE SCOPED CREDENTIAL [https://mi-recurso.cognitiveservices.azure.com/]
WITH IDENTITY = 'Managed Identity',
     SECRET   = '{"resourceid":"https://cognitiveservices.azure.com"}';
-- (o con API key)  WITH IDENTITY = 'HTTPEndpointHeaders', SECRET = '{"api-key":"<clave>"}';

-- 2) Modelo externo
CREATE EXTERNAL MODEL Ventas.ModeloEmbeddings
WITH (
    LOCATION   = 'https://mi-recurso.cognitiveservices.azure.com/openai/deployments/text-embedding-3-small/embeddings?api-version=2024-02-01',
    API_FORMAT = 'Azure OpenAI',          -- 'OpenAI' | 'Azure OpenAI' | 'Ollama' | 'ONNX Runtime'
    MODEL_TYPE = EMBEDDINGS,              -- de momento, el único tipo
    MODEL      = 'text-embedding-3-small',
    CREDENTIAL = [https://mi-recurso.cognitiveservices.azure.com/],
    PARAMETERS = '{"dimensions": 1536}'   -- parámetros por defecto del cuerpo de la petición
);

-- Ollama local (sin credencial)
CREATE EXTERNAL MODEL dbo.ModeloOllama
WITH (LOCATION = 'https://localhost:11435/api/embed', API_FORMAT = 'Ollama',
      MODEL_TYPE = EMBEDDINGS, MODEL = 'nomic-embed-text');

-- ONNX Runtime dentro de SQL Server 2025 (el modelo se ejecuta en el servidor)
-- CREATE EXTERNAL MODEL dbo.ModeloOnnx WITH (LOCATION = 'C:\onnx_model\', API_FORMAT = 'ONNX Runtime',
--      MODEL_TYPE = EMBEDDINGS, MODEL = 'allMiniLM', LOCAL_RUNTIME_PATH = 'C:\onnx_runtime\');

-- 3) Gestión
ALTER EXTERNAL MODEL Ventas.ModeloEmbeddings SET (MODEL = 'text-embedding-3-large', PARAMETERS = '{"dimensions": 1536}');
SELECT * FROM sys.external_models;
DROP EXTERNAL MODEL dbo.ModeloOllama;

-- 4) Permisos
GRANT CREATE EXTERNAL MODEL TO RolDesarrolloIA;            -- crear (también ALTER ANY EXTERNAL MODEL)
GRANT EXECUTE ON EXTERNAL MODEL::Ventas.ModeloEmbeddings TO RolApp;   -- usarlo
```

- **Solo HTTPS.** La credencial se llama con la **URL base** del recurso.
- La identidad administrada del servidor SQL (o de la base de datos) necesita el rol **Cognitive Services OpenAI User** sobre el recurso.
- `PARAMETERS` admite `sql_rest_options` (por ejemplo, `{"sql_rest_options":{"retry_count":3}}`) para reintentos ante errores transitorios.
- **Ventaja** frente a llamar con `sp_invoke_external_rest_endpoint` a mano: cambiar de proveedor o de modelo es un `ALTER EXTERNAL MODEL`, sin tocar el código que lo usa.

## 4. Diseñar los embeddings: qué columnas incluir

- Incluye las columnas con **significado semántico** que el usuario usaría para buscar: nombre, descripción, categoría, marca, características, reseñas o el texto del documento.
- **No incluyas**:
  - Identificadores, claves y códigos internos.
  - **Datos que cambian a menudo** sin cambiar el significado (stock, precio, fechas de actualización): se filtran con SQL, no con el vector.
  - **Datos sensibles** (PII, salarios) que no deben enviarse al modelo.
  - Columnas numéricas para comparar por rango (eso es un `WHERE`).
- **Concatenar con etiquetas** da contexto al modelo:

```sql
-- Texto que se vectoriza: etiquetado y sin campos volátiles
ALTER TABLE Ventas.Producto ADD TextoEmbedding AS
    CONCAT(N'Producto: ', Nombre, N'. Categoría: ', Categoria, N'. Marca: ', Marca,
           N'. Descripción: ', Descripcion) PERSISTED;
```

- **Un embedding por fila o varios:** un solo embedding para registros cortos (productos). **Varios chunks** por registro para documentos largos (manuales, contratos, tickets con historial), en una **tabla hija** `(DocumentoId, ChunkId, Texto, Embedding)`.
- Guarda también **metadatos** (categoría, fecha, tenant, idioma) para el **filtrado híbrido** (`WHERE` + vector) y la seguridad (RLS).

## 5. Chunking: dividir el texto

**Por qué:**

- Los modelos tienen **límites de tokens**.
- Un embedding de un documento enorme "promedia" el significado y pierde precisión.
- En el RAG hay que enviar al LLM **solo los fragmentos relevantes**.

*Knowledge check*: el propósito del chunking es dividir textos grandes en segmentos que **quepan en los límites de tokens**.

| Estrategia | Descripción | Pros y contras |
|---|---|---|
| **Tamaño fijo** (caracteres o tokens) | Cortes cada N caracteres | Simple. Puede partir frases |
| **Con solapamiento** (*overlap*) | Cada chunk repite el final del anterior (10–20 % es típico) | Mantiene el contexto en los bordes. Algo más de almacenamiento |
| **Por estructura** (párrafo, sección, encabezados Markdown, frases) | Respeta las unidades semánticas | Mejor calidad. Requiere preprocesar |
| **Semántico** | Corta donde cambia el tema (con embeddings) | La mejor calidad. Es el más costoso |

```sql
-- AI_GENERATE_CHUNKS (SQL Server 2025 / Azure SQL; requiere compatibilidad 170)
SELECT d.DocumentoId, c.chunk, c.chunk_order, c.chunk_offset, c.chunk_length
FROM Docs.Documento AS d
CROSS APPLY AI_GENERATE_CHUNKS(
        SOURCE = d.Contenido,
        CHUNK_TYPE = FIXED,          -- de momento, el único tipo
        CHUNK_SIZE = 1000,           -- en CARACTERES
        OVERLAP = 15                 -- PORCENTAJE (0–50) del chunk anterior incluido
        -- , ENABLE_CHUNK_SET_ID = 1 → añade la columna chunk_set_id (agrupa los chunks de cada origen)
     ) AS c;
```

- **Columnas que devuelve:** `chunk`, `chunk_order`, `chunk_offset`, `chunk_length` y, opcionalmente, `chunk_set_id`.
- **Tamaño típico:** de 200 a 1000 tokens (unos 800–4000 caracteres). Si es demasiado pequeño se pierde contexto; si es demasiado grande, precisión.
- Guarda la posición (`chunk_order`, `chunk_offset`) para reconstruir el contexto o citar la fuente.

## 6. Generar embeddings

```sql
-- Un valor
DECLARE @v VECTOR(1536) = AI_GENERATE_EMBEDDINGS(N'zapatillas de trail impermeables' USE MODEL Ventas.ModeloEmbeddings);

-- Rellenar una tabla (por lotes, para controlar el coste y los límites de peticiones)
UPDATE TOP (500) p
SET    Embedding = AI_GENERATE_EMBEDDINGS(p.TextoEmbedding USE MODEL Ventas.ModeloEmbeddings)
FROM   Ventas.Producto AS p
WHERE  p.Embedding IS NULL;

-- Con parámetros específicos de la llamada
SELECT AI_GENERATE_EMBEDDINGS(N'texto' USE MODEL Ventas.ModeloEmbeddings PARAMETERS '{"dimensions": 768}');

-- Chunking + embeddings en una sola sentencia
INSERT INTO Docs.Chunk (DocumentoId, Orden, Texto, Embedding)
SELECT d.DocumentoId, c.chunk_order, c.chunk,
       AI_GENERATE_EMBEDDINGS(c.chunk USE MODEL Ventas.ModeloEmbeddings)
FROM Docs.Documento AS d
CROSS APPLY AI_GENERATE_CHUNKS(SOURCE = d.Contenido, CHUNK_TYPE = FIXED, CHUNK_SIZE = 1000, OVERLAP = 10) AS c
WHERE d.Procesado = 0;
```

**Alternativas cuando no hay `AI_GENERATE_EMBEDDINGS`** (versiones anteriores o modelos no compatibles):

- `sp_invoke_external_rest_endpoint` y extraer `$.result.data[0].embedding` con `JSON_QUERY`, y convertirlo con `CAST(... AS VECTOR(1536))`.
- Generarlos **fuera** (aplicación, Azure Functions, pipeline de Fabric o ADF, *skillset* de Azure AI Search) y escribirlos en la columna `vector`.

```sql
DECLARE @resp NVARCHAR(MAX);
EXEC sp_invoke_external_rest_endpoint
     @url = N'https://mi-recurso.cognitiveservices.azure.com/openai/deployments/text-embedding-3-small/embeddings?api-version=2024-02-01',
     @method = 'POST',
     @credential = [https://mi-recurso.cognitiveservices.azure.com/],
     @payload = N'{"input": "zapatillas de trail"}',
     @response = @resp OUTPUT;
DECLARE @v VECTOR(1536) = CAST(JSON_QUERY(@resp, '$.result.data[0].embedding') AS VECTOR(1536));
```

**Diagnóstico:**

- Evento extendido `ai_generate_embeddings_summary` (código de estado y errores de la llamada REST).
- Errores típicos: **429** (*throttling*: reduce el tamaño de los lotes o sube la cuota TPM), 401/403 (credencial o rol RBAC) y textos que superan el límite de tokens (haz chunking).

## 7. Mantener los embeddings actualizados

Cuando cambia el texto de origen, el embedding queda **obsoleto**. Opciones (comparativa detallada en [D2-4 §6](D2-4-integracion-azure-dab-eventos.md#6-gestionar-cambios-patrones-orientados-a-eventos)):

| Método | Cómo | Pros | Contras | Cuándo |
|---|---|---|---|---|
| **Trigger de tabla** | `AFTER INSERT, UPDATE` que regenera el embedding o **marca la fila como pendiente** | Inmediato y simple | Llamar al modelo **dentro de la transacción** añade latencia y fallos al DML. Mejor que solo marque | Volumen bajo o solo marcar la fila |
| **Change Tracking + tarea programada** | Proceso periódico que lee `CHANGETABLE` y regenera | Desacoplado y en lotes | No es inmediato. Hay que programarlo (Elastic Jobs, SQL Agent, ADF) | Lotes periódicos |
| **Azure Functions + SQL trigger** | La función recibe los cambios (vía Change Tracking), llama al modelo y escribe el vector | Casi tiempo real, escalable, con reintentos y fuera de la transacción | Un componente más que operar | **Recomendado** para mantenimiento continuo |
| **Azure Logic Apps** | Flujo sin código que reacciona a cambios y llama a Azure OpenAI | Sin código | Sondeo, menos control y coste por ejecución | Equipos *low-code*, poco volumen |
| **CDC** | Lectura incremental de los cambios con valores antiguos y nuevos (ETL) | Permite saber si cambió una columna relevante | Más pesado. Proceso consumidor aparte | Pipelines ETL o Fabric |
| **CES** | Eventos *push* a Event Hubs que un consumidor procesa (Function o Stream Analytics) | Sin sondeo, alto volumen, varios consumidores | Preview. Requiere Event Hubs | Arquitecturas de eventos |
| **Microsoft Foundry** (agentes o pipelines de ingesta) / Azure AI Search *indexers* | Pipeline gestionado de vectorización | Gestión integrada (chunking y embedding) | Los datos vectorizados viven fuera de SQL | Cuando la búsqueda vive en AI Search o Foundry |

```sql
-- Patrón seguro con trigger: solo marcar (sin llamar al modelo en la transacción)
CREATE OR ALTER TRIGGER Ventas.trg_Producto_MarcarEmbedding ON Ventas.Producto
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- En un INSERT, UPDATE(col) devuelve TRUE para todas las columnas
    IF UPDATE(Nombre) OR UPDATE(Descripcion) OR UPDATE(Categoria)
        UPDATE p SET EmbeddingPendiente = 1
        FROM Ventas.Producto p JOIN inserted i ON i.ProductoId = p.ProductoId;
END;
-- Un proceso (Function, Elastic Job) regenera después: WHERE EmbeddingPendiente = 1
```

- Regenera **solo si cambian las columnas incluidas** en el embedding. Un cambio de stock no debe disparar una llamada al modelo.
- Guarda **qué modelo y versión** generó cada vector (columna `ModeloEmbedding`) para migrar de forma controlada.

---

## Trampas típicas del examen

1. `CREATE EXTERNAL MODEL` guarda **metadatos del endpoint**: no descarga el modelo. `MODEL_TYPE = EMBEDDINGS`.
2. Valores de `API_FORMAT`: `Azure OpenAI`, `OpenAI`, `Ollama` y `ONNX Runtime`.
3. Credencial con identidad administrada: `IDENTITY = 'Managed Identity'` + `SECRET = '{"resourceid":"https://cognitiveservices.azure.com"}'` + rol **Cognitive Services OpenAI User**.
4. Sintaxis: `AI_GENERATE_EMBEDDINGS(texto USE MODEL nombre [PARAMETERS ...])`. Sin modelo externo no funciona.
5. `AI_GENERATE_CHUNKS`: `CHUNK_SIZE` en **caracteres**, `OVERLAP` en **porcentaje (0–50)**, `CHUNK_TYPE = FIXED`. Requiere compatibilidad 170.
6. No metas en el embedding columnas volátiles (stock, precio) ni datos sensibles. Fíltralas con `WHERE`.
7. Mismo modelo para indexar y para consultar. Si cambias de modelo, regenera todo.
8. Mantenimiento casi en tiempo real sin bloquear la transacción → **Azure Functions con SQL trigger** (que requiere Change Tracking).
9. `sp_configure 'external rest endpoint enabled'` solo hace falta en SQL Server. En Azure SQL Database y Fabric viene activado.

## Documentación

- [CREATE EXTERNAL MODEL](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-external-model-transact-sql) · [AI_GENERATE_EMBEDDINGS](https://learn.microsoft.com/en-us/sql/t-sql/functions/ai-generate-embeddings-transact-sql) · [AI_GENERATE_CHUNKS](https://learn.microsoft.com/en-us/sql/t-sql/functions/ai-generate-chunks-transact-sql)
- [Embeddings y vectores en el motor SQL](https://learn.microsoft.com/en-us/sql/sql-server/ai/vectors) · [IA inteligente en Azure SQL](https://learn.microsoft.com/en-us/azure/azure-sql/database/ai-artificial-intelligence-intelligent-applications)
- [Modelos de Foundry](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure) · [Modelos de embeddings de Azure OpenAI](https://learn.microsoft.com/en-us/azure/foundry/openai/how-to/embeddings)
- [Ejemplos de Azure SQL + IA (GitHub)](https://github.com/Azure-Samples/azure-sql-db-vector-search)
