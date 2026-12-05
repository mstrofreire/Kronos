# Banco de preguntas · Dominio 3: Implementar capacidades de IA (25–30 %)

> 32 preguntas **originales** (no son del examen real), con su explicación.

---

## Modelos y embeddings (D3-1)

### 1.
¿Qué es un **modelo externo** (`CREATE EXTERNAL MODEL`) en Azure SQL Database?
- A. Un modelo de ML que se ejecuta dentro del motor
- B. Un objeto de base de datos que guarda los **metadatos del endpoint** de inferencia (ubicación, formato de la API, modelo, credencial)
- C. Una copia del modelo descargada en el servidor
- D. Una vista sobre Azure ML

<details><summary>Respuesta</summary>

**B.** Solo con `API_FORMAT = 'ONNX Runtime'` en SQL Server 2025 se ejecuta localmente.
</details>

### 2.
Completa la sentencia para usar un despliegue de Azure OpenAI:

```sql
CREATE EXTERNAL MODEL dbo.Emb WITH (
  LOCATION = 'https://r.cognitiveservices.azure.com/openai/deployments/te3s/embeddings?api-version=2024-02-01',
  API_FORMAT = [ 1 ], MODEL_TYPE = [ 2 ], MODEL = 'text-embedding-3-small', CREDENTIAL = [https://r.cognitiveservices.azure.com/]);
```
- A. 1 = `'OpenAI'`, 2 = `CHAT`
- B. 1 = `'Azure OpenAI'`, 2 = `EMBEDDINGS`
- C. 1 = `'REST'`, 2 = `VECTOR`
- D. 1 = `'Foundry'`, 2 = `COMPLETIONS`

<details><summary>Respuesta</summary>

**B.**
</details>

### 3.
¿Qué sintaxis genera un embedding con el modelo `dbo.Emb`?
- A. `AI_GENERATE_EMBEDDINGS(@texto, 'dbo.Emb')`
- B. `AI_GENERATE_EMBEDDINGS(@texto USE MODEL dbo.Emb)`
- C. `EXEC dbo.Emb @texto`
- D. `VECTOR_EMBED(@texto) WITH MODEL = dbo.Emb`

<details><summary>Respuesta</summary>

**B.**
</details>

### 4.
La organización quiere generar embeddings **sin que los datos salgan de su red**, con SQL Server 2025 *on-premises* y un modelo local. ¿Qué dos opciones son válidas? (Elige dos.)
- A. `API_FORMAT = 'Ollama'` con un servidor Ollama interno por HTTPS
- B. `API_FORMAT = 'ONNX Runtime'` con `LOCAL_RUNTIME_PATH`
- C. `API_FORMAT = 'Azure OpenAI'` con un endpoint público
- D. `sp_invoke_external_rest_endpoint` contra la API pública de OpenAI
- E. Copiar el modelo en una columna `varbinary`

<details><summary>Respuesta</summary>

**A y B.**
</details>

### 5.
Tu catálogo de productos se consulta en español, inglés y portugués. Los usuarios deben encontrar productos aunque busquen en un idioma distinto al de la descripción. ¿Qué criterio es **decisivo** al elegir el modelo de embeddings?
- A. Que admita salida estructurada
- B. Que sea **multilingüe**
- C. Que tenga el mayor número de dimensiones posible
- D. Que sea multimodal

<details><summary>Respuesta</summary>

**B.**
</details>

### 6.
Necesitas que el modelo de chat devuelva siempre JSON con el esquema `{ "categoria": ..., "urgencia": ... }` para procesarlo con `OPENJSON`. ¿Qué capacidad del modelo es clave?
- A. Multimodalidad
- B. **Salida estructurada** (`response_format` / `json_schema`)
- C. Ventana de contexto de 1M de tokens
- D. Tamaño pequeño

<details><summary>Respuesta</summary>

**B.**
</details>

### 7.
¿Qué columnas **no** deberías incluir en el texto que se vectoriza para un buscador semántico de productos? (Elige dos.)
- A. Descripción
- B. Stock disponible
- C. Categoría
- D. Precio (que cambia a diario)
- E. Nombre del producto

<details><summary>Respuesta</summary>

**B y D.** Son datos volátiles, sin carga semántica, que se filtran con `WHERE`.
</details>

### 8.
¿Cuál es el propósito principal del **chunking**?
- A. Comprimir los vectores
- B. Dividir textos largos en segmentos que **quepan en el límite de tokens** y mejoren la precisión de la recuperación
- C. Cifrar los datos antes de enviarlos
- D. Traducir los textos

<details><summary>Respuesta</summary>

**B.**
</details>

### 9.
`AI_GENERATE_CHUNKS(SOURCE = Texto, CHUNK_TYPE = FIXED, CHUNK_SIZE = 1000, OVERLAP = 20)`. ¿Qué significa `OVERLAP = 20`?
- A. 20 caracteres de solapamiento
- B. El **20 %** del tamaño del chunk anterior se repite al inicio del siguiente
- C. 20 tokens
- D. Un máximo de 20 chunks

<details><summary>Respuesta</summary>

**B.** `CHUNK_SIZE` se mide en caracteres y `OVERLAP` en porcentaje (0–50).
</details>

### 10.
`AI_GENERATE_CHUNKS` devuelve "función no encontrada" en una base de datos de Azure SQL. ¿Cuál es la causa más probable?
- A. Falta `sp_configure 'external rest endpoint enabled'`
- B. El nivel de compatibilidad es inferior a **170**
- C. Falta un modelo externo
- D. La tabla no tiene clave primaria

<details><summary>Respuesta</summary>

**B.**
</details>

### 11.
Las descripciones de los productos cambian varias veces al día. Los embeddings deben actualizarse en segundos, **sin alargar las transacciones** de la aplicación y con reintentos ante el *throttling* del modelo. ¿Qué método eliges?
- A. Un trigger AFTER UPDATE que llame a `AI_GENERATE_EMBEDDINGS`
- B. **Azure Functions con SQL trigger binding** (sobre Change Tracking) que regenere los embeddings
- C. Regenerar todo cada noche
- D. Logic Apps con sondeo cada hora

<details><summary>Respuesta</summary>

**B.** A llamaría al modelo dentro de la transacción, lo que añade latencia y fallos al DML.
</details>

### 12.
Has cambiado el modelo de embeddings de `text-embedding-ada-002` a `text-embedding-3-small`. ¿Qué debes hacer?
- A. Nada: los vectores son compatibles
- B. **Regenerar todos** los embeddings almacenados con el nuevo modelo, porque consulta y documentos deben usar el mismo modelo
- C. Normalizar los vectores antiguos
- D. Solo generar con el nuevo modelo los documentos nuevos

<details><summary>Respuesta</summary>

**B.**
</details>

## Búsqueda inteligente (D3-2)

### 13.
¿Cuál es el rango de valores de la **distancia coseno** que devuelve `VECTOR_DISTANCE('cosine', ...)`?
- A. −1 a 1
- B. 0 a 1
- C. **0 a 2**
- D. 0 a ∞

<details><summary>Respuesta</summary>

**C.**
</details>

### 14.
Tabla con 2 millones de embeddings y la prioridad es la **latencia**. ¿Qué combinación usas?
- A. `VECTOR_DISTANCE` + `ORDER BY` + `TOP`
- B. Índice **DiskANN** + `VECTOR_SEARCH`
- C. Índice full-text
- D. Índice columnstore sobre la columna `vector`

<details><summary>Respuesta</summary>

**B.**
</details>

### 15.
Una tabla de 8.000 documentos y se exige *recall* del 100 %. ¿Qué usas?
- A. Búsqueda exacta (ENN) con `VECTOR_DISTANCE`
- B. Índice DiskANN obligatoriamente
- C. `FREETEXT`
- D. `VECTOR_NORMALIZE`

<details><summary>Respuesta</summary>

**A.**
</details>

### 16.
Ordena la consulta de búsqueda exacta para obtener los 5 documentos **más parecidos**:

`SELECT TOP (5) Id, VECTOR_DISTANCE('cosine', Emb, @q) AS d FROM Docs ORDER BY d ____;`
- A. `DESC`
- B. `ASC`
- C. Da igual
- D. `RANDOM`

<details><summary>Respuesta</summary>

**B.** Menor distancia = más parecido.
</details>

### 17.
Los vectores de la tabla se normalizaron a longitud 1 y quieres la métrica más eficiente que dé el mismo orden que el coseno. ¿Cuál?
- A. `euclidean`
- B. `dot`
- C. `manhattan`
- D. `hamming`

<details><summary>Respuesta</summary>

**B.** Con vectores normalizados, el producto escalar equivale al coseno.
</details>

### 18.
Quieres comprobar que todas las filas tienen embeddings de 1536 dimensiones antes de crear el índice. ¿Qué función usas?
- A. `VECTOR_NORM`
- B. `VECTORPROPERTY(Emb, 'Dimensions')`
- C. `DATALENGTH`
- D. `LEN`

<details><summary>Respuesta</summary>

**B.**
</details>

### 19.
Al crear un índice vectorial sobre una tabla con 40 filas recibes el error **Msg 42266**. ¿Por qué?
- A. La métrica no es válida
- B. El índice requiere **al menos 100 filas** con vector no nulo
- C. Falta `PREVIEW_FEATURES`
- D. La tabla está particionada

<details><summary>Respuesta</summary>

**B.**
</details>

### 20.
Con un índice vectorial de la **versión actual**, la consulta `VECTOR_SEARCH(..., TOP_N = 10)` falla con **Msg 42274**. ¿Cómo la corriges?
- A. Cambiando `TOP_N` por `TOP_K`
- B. Usando `SELECT TOP (10) WITH APPROXIMATE ... FROM VECTOR_SEARCH(...) ORDER BY distance`
- C. Volviendo a crear el índice con `TYPE = 'HNSW'`
- D. Añadiendo `OPTION (RECOMPILE)`

<details><summary>Respuesta</summary>

**B.**
</details>

### 21.
¿Qué afirmación sobre los índices vectoriales DiskANN es **falsa**?
- A. No admiten particionado
- B. Se pueden desplegar con un `.dacpac` como cualquier otro índice
- C. Se ordena por distancia ascendente
- D. La métrica del índice debe coincidir con la de la consulta

<details><summary>Respuesta</summary>

**B.** No se pueden desplegar con DACPAC: se crean con un script posterior.
</details>

### 22.
¿Qué predicado de full-text encuentra "corriendo" y "corrió" al buscar "correr"? (Elige la opción **más completa**.)
- A. `CONTAINS(col, 'FORMSOF(INFLECTIONAL, "correr")')`
- B. `FREETEXT(col, 'correr')`
- C. **Ambos**, A y B
- D. Ninguno: hace falta búsqueda vectorial

<details><summary>Respuesta</summary>

**C.**
</details>

### 23.
Los usuarios buscan por **códigos de error exactos** ("0x80070005") y también con frases como "no puedo acceder a la carpeta compartida". ¿Qué estrategia ofrece el mejor *recall*?
- A. Solo vectorial
- B. Solo full-text
- C. **Híbrida** (full-text + vectorial) fusionada con **RRF**
- D. `LIKE '%...%'`

<details><summary>Respuesta</summary>

**C.**
</details>

### 24.
¿Qué problema resuelve **Reciprocal Rank Fusion**?
- A. Acelera la búsqueda vectorial
- B. Combina listas ordenadas de fuentes distintas **sin normalizar las puntuaciones**, usando solo las posiciones
- C. Convierte resultados de full-text en vectores
- D. Crea índices full-text automáticamente

<details><summary>Respuesta</summary>

**B.**
</details>

### 25.
Con k = 60, un documento está en la posición 1 de la lista de texto y en la posición 3 de la vectorial. ¿Cuál es su puntuación RRF?
- A. 1/61 + 1/63 ≈ 0,0323
- B. 1 + 3 = 4
- C. 60/1 + 60/3 = 80
- D. (1 + 3)/2 = 2

<details><summary>Respuesta</summary>

**A.**
</details>

### 26.
¿Qué métrica de evaluación mide **en qué posición aparece el primer resultado relevante**?
- A. Precisión
- B. *Recall*
- C. **MRR**
- D. Latencia p95

<details><summary>Respuesta</summary>

**C.**
</details>

## RAG (D3-3)

### 27.
¿Cuál es la ventaja principal de RAG frente al *fine-tuning*?
- A. Respuestas más rápidas
- B. Usa datos recuperados **en el momento de la consulta**: las respuestas reflejan información actual **sin reentrenar**
- C. Ocupa menos almacenamiento
- D. Elimina la necesidad de un modelo

<details><summary>Respuesta</summary>

**B.**
</details>

### 28.
Para enviar como contexto **un único** producto como objeto JSON (sin `[ ]`), ¿qué opción añades a `FOR JSON PATH`?
- A. `ROOT('producto')`
- B. `INCLUDE_NULL_VALUES`
- C. **`WITHOUT_ARRAY_WRAPPER`**
- D. `AUTO`

<details><summary>Respuesta</summary>

**C.**
</details>

### 29.
Tras llamar a un despliegue de *chat completions* con `sp_invoke_external_rest_endpoint`, ¿qué ruta extrae el texto de la respuesta?
- A. `$.response.message.content`
- B. **`$.result.choices[0].message.content`**
- C. `$.result.content`
- D. `$.choices[0].text`

<details><summary>Respuesta</summary>

**B.** El cuerpo de la respuesta del servicio va dentro de `result`.
</details>

### 30.
`EXEC @rc = sp_invoke_external_rest_endpoint ...` devuelve `@rc = 429` en momentos de alta carga. ¿Qué haces?
- A. Nada: 429 significa éxito
- B. Implementar **reintentos con espera exponencial** (respetando `retry-after`) y/o aumentar la cuota TPM del despliegue
- C. Cambiar `@method` a GET
- D. Quitar la credencial

<details><summary>Respuesta</summary>

**B.** El valor de retorno 0 significa HTTP 2xx. Cualquier otro valor es el código HTTP del error.
</details>

### 31. (bonus)
En un prompt RAG, ¿dónde colocas reglas como "responde solo con la información del contexto; si no está, di que no lo sabes"?
- A. En el mensaje `assistant`
- B. En el mensaje **`system`**
- C. En la URL del endpoint
- D. En `max_tokens`

<details><summary>Respuesta</summary>

**B.**
</details>

### 32. (bonus)
¿Por qué conviene construir el *payload* con `JSON_OBJECT`/`JSON_ARRAY` en lugar de concatenar cadenas?
- A. Es más rápido para el modelo
- B. **Escapa correctamente** las comillas y los saltos de línea del contexto y evita JSON inválido o inyecciones en el *payload*
- C. Reduce el número de tokens
- D. Es obligatorio para `sp_invoke_external_rest_endpoint`

<details><summary>Respuesta</summary>

**B.**
</details>
