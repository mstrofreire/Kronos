# Programa para el formador · Curso DP-800 (formato bootcamp)

> Diseñado para impartir la preparación de la DP-800 a un grupo de 6–15 personas con este kit. Hay dos formatos: **intensivo de 5 días** (35 h) o **10 sesiones de 3,5 h** (por ejemplo, dos tardes por semana durante 5 semanas). Sigue la estructura del curso oficial **DP-800T00-A** (3 días), ampliado con laboratorios, debate y evaluación.

## 1. Objetivos de aprendizaje

Al terminar, el alumno será capaz de:

1. Diseñar esquemas en SQL Server 2025, Azure SQL y Fabric con los tipos, índices, tablas especiales, JSON y particionado adecuados.
2. Escribir T-SQL moderno: ventanas, JSON, regex, fuzzy, grafo y control de errores.
3. Usar GitHub Copilot, ficheros de instrucciones y servidores MCP de forma segura.
4. Proteger los datos con cifrado, DDM, RLS, permisos, identidades administradas y auditoría, incluidos los endpoints de modelos y de API.
5. Diagnosticar y optimizar el rendimiento con planes, DMV y Query Store, y resolver bloqueos.
6. Aplicar DevOps de bases de datos: SQL Database Projects, CI/CD con GitHub Actions, pruebas y deriva.
7. Publicar APIs con Data API builder y diseñar integraciones orientadas a eventos.
8. Implementar embeddings, búsqueda vectorial e híbrida y RAG en T-SQL.
9. Superar el examen DP-800.

## 2. Requisitos del aula

- Una suscripción de Azure por alumno (o grupos de recursos aislados), con **cuota de Azure OpenAI** (embeddings y chat). Alternativa sin coste: SQL Server 2025 en Docker + Ollama (ver [04-laboratorios](../04-laboratorios/README.md#2-preparar-un-entorno-de-prácticas)).
- GitHub (Copilot Free como mínimo), VS Code con MSSQL, SQL Database Projects y Copilot, SSMS 22, .NET 8 SDK, SqlPackage y la CLI de DAB.
- Opcional: una capacidad de Fabric (o la prueba) para la demostración de Copilot en Fabric y del data agent como servidor MCP.
- **Prepara los entornos el día antes:** el *throttling* de Azure OpenAI y los permisos RBAC son la causa nº 1 de los labs fallidos.

## 3. Calendario (intensivo de 5 días)

| Día | Mañana (3,5 h) | Tarde (3,5 h) |
|---|---|---|
| **1** | **Bienvenida y examen** (30'): formato, dominios y política (`00-examen`). **Objetos de base de datos** (D1-1): teoría y demostración de tabla temporal, ledger e In-Memory → **Lab 01** | **Programación** (D1-2) y **T-SQL avanzado** (D1-3): ventanas, JSON y regex en directo → **Labs 02–03** · Quiz D1 (15') |
| **2** | **Herramientas de IA** (D1-4): Copilot en VS Code y SSMS, `copilot-instructions.md`, prompts y MCP (SQL MCP Server + data agent de Fabric) → **Lab 04** · Debate: riesgos de seguridad de la IA | **Seguridad** (D2-1): Always Encrypted (demo), DDM, RLS multi-tenant, *passwordless* y auditoría → **Lab 05** + script 04 |
| **3** | **Rendimiento** (D2-2): niveles de servicio, RCSI y SNAPSHOT (demo de conflicto con dos sesiones), planes, Query Store (forzar un plan), bloqueos y deadlocks (demo) → **Lab 06** | **CI/CD** (D2-3): proyecto SDK-style desde cero, PostDeploy, Schema Compare (provocar una deriva), GitHub Actions con OIDC y entornos → **Lab 07** · Quiz D2 parte 1 |
| **4** | **Integración** (D2-4): DAB (REST, GraphQL, relaciones, procedimientos y permisos), despliegue en Container Apps, Application Insights y KQL, CES, CDC, CT y Functions → **Lab 08** | **Modelos y embeddings** (D3-1) → **Lab 09** · **Búsqueda inteligente** (D3-2): full-text, ENN y ANN, DiskANN, híbrida y RRF → **Lab 10** |
| **5** | **RAG** (D3-3) → **Lab 11** · **Reto integrador** en equipos (ver §5) | **Simulacro de 50** (100') · Corrección comentada · Técnica de examen y trampas · Plan personal de repaso y fecha de examen |

> **Formato de 10 sesiones:** cada medio día del intensivo equivale a una sesión. Entre sesiones, el alumno hace las preguntas del banco y la lectura de los apuntes de la sesión siguiente (aula invertida).

## 4. Guion de cada bloque (plantilla)

1. **Activación** (5'): una pregunta tipo examen del banco, para votar a mano alzada.
2. **Concepto** (20–30'): diapositivas o pizarra con los apuntes del kit. Destaca las tablas de decisión ("¿qué uso cuando...?").
3. **Demostración en directo** (15–20'): los scripts de `04-laboratorios/scripts`.
4. **Laboratorio** (45–75'): el lab oficial. Quien termine antes hace los retos.
5. **Cierre** (10'): 3 preguntas del banco + las "trampas típicas" del apunte.

## 5. Reto integrador (día 5, en equipos de 3)

*Contoso Outdoor* (el mismo escenario del caso práctico del simulacro):

1. Esquema del catálogo con JSON de atributos y una tabla de reseñas con chunks.
2. Embeddings con un modelo externo e identidad administrada. Índice vectorial.
3. Procedimiento de búsqueda híbrida con RRF y procedimiento RAG con citas.
4. RLS por país (ES, PT, FR) y DDM en el email del cliente.
5. Exposición con DAB (`/api/buscar` y `/api/preguntar`) con autenticación.
6. Proyecto SDK-style + workflow con aprobación.
7. **Presentación** (10' por equipo): arquitectura, decisiones y una demo.

**Rúbrica (sobre 20):** funcionalidad (6), seguridad (4), calidad del código y estándares (3), DevOps (3), presentación y justificación de las decisiones (4).

## 6. Evaluación del curso

| Instrumento | Peso | Cuándo |
|---|---|---|
| Quizzes de cada dominio (bancos D1, D2 y D3) | 20 % | Al cierre de cada dominio |
| Labs completados (evidencias: capturas o scripts) | 20 % | Durante el curso |
| Reto integrador | 25 % | Día 5 |
| **Simulacro de 50** | 35 % | Día 5 |

**Apto:** ≥ 70 % global y ≥ 75 % en el simulacro. Recomendación: no presentarse al examen real hasta tener ≥ 85 % en el **Practice Assessment oficial**.

## 7. Recursos para el formador

- Curso oficial **DP-800T00-A**: los MCT tienen acceso al material (diapositivas y notas) en el portal de MCT / Microsoft Learn for Educators. Repositorio público de los labs: [MicrosoftLearning/mslearn-sql-developer](https://github.com/MicrosoftLearning/mslearn-sql-developer).
- Serie **Get Certified: SQL AI Developer (DP-800)** de Microsoft Reactor (en inglés, español y portugués), útil para que el alumno repase en casa (ver [videos.md](../06-recursos/videos.md)).
- Repositorio de muestras: [Azure-Samples/azure-sql-db-vector-search](https://github.com/Azure-Samples/azure-sql-db-vector-search).
- Novedades posteriores al temario: [novedades-y-cambios.md](../06-recursos/novedades-y-cambios.md). Revísalas antes de cada edición del curso.
- **Vouchers:** comprueba si hay una campaña activa (Data Days, Ignite, Cloud Skills Challenge o ESI de tu empresa) para que el grupo se examine con descuento (ver [ficha del examen](../00-examen/ficha-del-examen.md#descuentos-y-vouchers)).

## 8. Preguntas de debate (para dinamizar)

- ¿Cuándo **no** usarías la búsqueda vectorial dentro de SQL y elegirías Azure AI Search?
- ¿Es aceptable que un agente de IA tenga acceso de escritura a una base de datos mediante MCP? ¿Con qué controles?
- ¿Trigger, Change Tracking + Function o CES para mantener los embeddings? Defiende tu elección según el volumen y la latencia.
- ¿Qué ventajas y riesgos tiene exponer un procedimiento RAG directamente como API pública?
- DDM o vistas filtradas o RLS: ¿cuál elegirías para un portal de soporte y por qué?
