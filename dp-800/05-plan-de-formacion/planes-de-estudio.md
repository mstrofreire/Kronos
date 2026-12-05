# Planes de estudio para la DP-800

> **Perfil de entrada recomendado:** T-SQL intermedio (joins, agregados, procedimientos), nociones de Azure y Git. Si falta base de T-SQL, añade 2 semanas previas con la ruta [Get started querying with Transact-SQL](https://learn.microsoft.com/en-us/training/paths/get-started-querying-with-transact-sql/).
>
> **Dedicación:** plan intensivo de 4 semanas, unas 10–12 h por semana. Plan estándar de 8 semanas, unas 5–6 h por semana.
>
> **Material de cada sesión:** apuntes del kit (`02-notas`) + módulo de Learn + lab oficial + preguntas del banco (`03-practica`).

---

## Plan intensivo · 4 semanas

| Semana | Días | Contenido | Material | Práctica | Entregable |
|---|---|---|---|---|---|
| **1 · Diseño y T-SQL** | L–M | Tablas, tipos, índices, columnstore, tablas especiales, JSON, restricciones, secuencias y particionado | [D1-1](../02-notas/D1-1-objetos-de-base-de-datos.md) · Módulo 1 | Lab 01 | Esquema de ejemplo con una tabla temporal, una ledger y una particionada |
| | X–J | Vistas, funciones, procedimientos y triggers. CTE, ventanas, JSON, regex, fuzzy, grafo, subconsultas y errores | [D1-2](../02-notas/D1-2-objetos-de-programacion.md) · [D1-3](../02-notas/D1-3-tsql-avanzado.md) · Módulos 2–3 | Labs 02–03 | 10 consultas resueltas (ventanas, JSON y regex) |
| | V–S | Copilot, instrucciones y MCP | [D1-4](../02-notas/D1-4-herramientas-asistidas-por-ia.md) · Módulo 4 | Lab 04 | `copilot-instructions.md` + `mcp.json` propios |
| | D | **Repaso** | — | [Preguntas D1](../03-practica/preguntas-D1-diseno-y-desarrollo.md) | ≥ 80 % de aciertos |
| **2 · Seguridad y rendimiento** | L–M | Always Encrypted, DDM, RLS, permisos, *passwordless*, auditoría, endpoints de modelos y API | [D2-1](../02-notas/D2-1-seguridad-y-cumplimiento.md) · Módulo 5 | Lab 05 + [script 04](../04-laboratorios/scripts/04-seguridad-ddm-rls-permisos.sql) | Matriz "requisito → control" |
| | X–J | Niveles de servicio, aislamiento, planes, DMV, Query Store, bloqueos e interbloqueos | [D2-2](../02-notas/D2-2-rendimiento.md) · Módulo 6 | Lab 06 | Diagnóstico de 3 consultas lentas |
| | V–D | **Repaso** + primer intento del **Practice Assessment** oficial | — | Preguntas D2 (1–22) | Registro de fallos |
| **3 · DevOps e integración** | L–M | SQL Database Projects, SDK-style, datos de referencia, ramas, deriva, pipelines, secretos y pruebas | [D2-3](../02-notas/D2-3-cicd-sql-database-projects.md) · Módulo 7 | Lab 07 + [sql-cicd.yml](../04-laboratorios/scripts/sql-cicd.yml) | Pipeline funcionando en tu repositorio |
| | X–J | Data API builder, despliegue, Azure Monitor, CES, CDC, CT, Functions y Logic Apps | [D2-4](../02-notas/D2-4-integracion-azure-dab-eventos.md) · Módulo 8 | Lab 08 + [dab-config.json](../04-laboratorios/scripts/dab-config.json) | API REST y GraphQL con permisos |
| | V–D | **Repaso** | — | Preguntas D2 (23–40) | ≥ 80 % de aciertos |
| **4 · IA y simulacro** | L | Modelos externos, embeddings, chunking y mantenimiento | [D3-1](../02-notas/D3-1-modelos-y-embeddings.md) · Módulo 9 | Lab 09 + [script 01](../04-laboratorios/scripts/01-busqueda-vectorial-e2e.sql) | Tabla con embeddings |
| | M | Full-text, vectores, ANN/ENN, DiskANN, híbrida, RRF y evaluación | [D3-2](../02-notas/D3-2-busqueda-inteligente.md) · Módulo 10 | Lab 10 + [script 03](../04-laboratorios/scripts/03-busqueda-hibrida-rrf.sql) | Comparativa de *recall* |
| | X | RAG | [D3-3](../02-notas/D3-3-rag.md) · Módulo 11 | Lab 11 + [script 02](../04-laboratorios/scripts/02-rag-procedimiento.sql) | Procedimiento RAG |
| | J | Preguntas D3 + [trampas](../03-practica/trampas-y-tecnica-de-examen.md) | — | [Preguntas D3](../03-practica/preguntas-D3-ia.md) | — |
| | V | **[Simulacro de 50](../03-practica/simulacro-examen-50.md)** + Practice Assessment (objetivo ≥ 85 %) | — | — | Lista de puntos débiles |
| | S–D | Repaso dirigido con la [chuleta](../07-chuletas/chuleta.md) y **examen** | — | Sandbox [aka.ms/examdemo](https://aka.ms/examdemo) | 🎯 |

---

## Plan estándar · 8 semanas

| Semana | Tema | Apuntes y Learn | Labs y scripts | Vídeo recomendado | Autoevaluación |
|---|---|---|---|---|---|
| 1 | Objetos de base de datos | D1-1 · Módulo 1 | Lab 01 | Reactor *Design and Develop* (ETr7V-oFUGE) | Preguntas D1 1–12 |
| 2 | Programación y T-SQL avanzado | D1-2, D1-3 · Módulos 2–3 | Labs 02–03 | Data Exposed *Regex* (7-9uAZ8FgCE) | Preguntas D1 13–29 |
| 3 | Herramientas de IA para el desarrollo | D1-4 · Módulo 4 | Lab 04 | Jerry Nixon *SQL MCP Server* (ver [videos.md](../06-recursos/videos.md)) | Preguntas D1 30–35 |
| 4 | Seguridad | D2-1 · Módulo 5 | Lab 05 + script 04 | Reactor *Secure and Ship* (YusaKwNcJ6c) | Preguntas D2 1–12 |
| 5 | Rendimiento | D2-2 · Módulo 6 | Lab 06 | — | Preguntas D2 13–22 + **Practice Assessment n.º 1** |
| 6 | CI/CD e integración | D2-3, D2-4 · Módulos 7–8 | Labs 07–08 + sql-cicd.yml + dab-config.json | Data Exposed *DAB 2.0* (8b_4ftQP1IY) | Preguntas D2 23–40 |
| 7 | IA: embeddings, búsqueda y RAG | D3-1, D3-2, D3-3 · Módulos 9–11 | Labs 09–11 + scripts 01–03 y 05 | Reactor *AI/Embeddings/RAG* (l9jJj_LlIYU) · *Vector Search and the RAG Pattern* (Wq4dLUuboek) | Preguntas D3 |
| 8 | Simulacro y repaso | Trampas + chuleta | Retos de [04-laboratorios](../04-laboratorios/README.md#4-retos-propuestos-sin-solución-para-el-formador) | Reactor *Prepare for exam day* (SzITLDDpyhg) · *DP-800 in One Hour* (fqY1mVQKMo4) | **Simulacro de 50** + **Practice Assessment n.º 2** (≥ 85 %) → **examen** |

---

## Rutina semanal recomendada

1. **Leer** los apuntes del kit (45–60 min) y marcar las dudas.
2. **Hacer** el módulo de Learn y su *knowledge check*.
3. **Practicar** con el lab oficial y los scripts del kit. Escribir el código a mano, sin copiar y pegar.
4. **Preguntas** del banco: anotar cada fallo con el porqué en un "cuaderno de errores".
5. **Repaso espaciado:** al empezar cada semana, repasa las tarjetas Anki de las semanas anteriores (por ejemplo, el mazo de [kengio](https://github.com/kengio/dp-800-study-guide)) y la chuleta.

## Criterios de "listo para el examen"

- ✅ ≥ 85 % en el Practice Assessment oficial (dos intentos distintos).
- ✅ ≥ 80 % en el simulacro de 50 sin consultar.
- ✅ Saber explicar sin apuntes: ANN y ENN, RRF, la credencial con identidad administrada, el patrón RAG, RLS, el flujo dacpac → publish, DAB (vista con `key-fields`, procedimiento con `execute`), y CES, CDC y CT.
- ✅ Haber escrito tú mismo, al menos una vez, un modelo externo, una búsqueda con `VECTOR_SEARCH`, un procedimiento RAG, una política RLS, un `dab-config.json` y un workflow de GitHub Actions.
