# Ficha del examen DP-800

| Campo | Valor | Fuente |
|---|---|---|
| Código | **DP-800** | [Study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/dp-800) |
| Título | *Developing AI-Enabled Database Solutions* | idem |
| Certificación | **Microsoft Certified: SQL AI Developer Associate** (nivel *Associate*, rol *Developer*) | [Página de la certificación](https://learn.microsoft.com/en-us/credentials/certifications/developing-ai-enabled-database-solutions/) |
| Requisitos previos | Ninguno obligatorio. Se recomienda experiencia con T-SQL, desarrollo de bases de datos en plataformas SQL de Microsoft, CI/CD en GitHub, herramientas de desarrollo asistidas por IA y conceptos de IA (embeddings, vectores, modelos) | Study guide |
| Duración | **120 minutos** de examen (el tiempo total en el asiento es algo mayor por el acuerdo de confidencialidad y la encuesta) | Página de la certificación |
| Nº de preguntas | No es oficial: la comunidad habla de **40 a 60** (unas 50), con un **caso práctico** de 4 a 6 preguntas | Experiencias publicadas ([kengio](https://github.com/kengio/dp-800-study-guide), Reactor "Prepare for exam day") |
| Aprobado | **700 sobre 1000** (puntuación escalada; no equivale al 70 % de aciertos) | [Puntuación e informes](https://learn.microsoft.com/en-us/credentials/certifications/exam-scoring-reports) |
| Tipos de pregunta | Opción única, respuesta múltiple, arrastrar y soltar, ordenar una lista (*build list*), zona activa (*hot area*), completar código con desplegables, casos prácticos. Puede haber componentes interactivos | [Duración y experiencia del examen](https://learn.microsoft.com/en-us/credentials/support/exam-duration-exam-experience) · [Sandbox del examen](https://aka.ms/examdemo) |
| Idiomas | Inglés, japonés, chino simplificado, chino tradicional, coreano, alemán, francés, italiano, portugués (Brasil) y **español** | Página de la certificación |
| Tiempo extra | Si el examen no está en tu idioma, puedes pedir **30 minutos adicionales** | Study guide |
| Modalidad | Supervisado (*proctored*) por **Pearson VUE**, online desde casa o en un centro examinador | Página de la certificación |
| Precio | Depende del país. Referencias: **165 USD** en EE. UU. y unos **126 € + IVA** en la zona euro (lista de Global Knowledge). Confírmalo al programar el examen | [Programar en Pearson VUE](https://learn.microsoft.com/en-us/credentials/certifications/schedule-through-pearson-vue?examUid=exam.DP-800&examUrl=https://learn.microsoft.com/credentials/certifications) · [Global Knowledge](https://www.globalknowledge.com/en-be/products/microsoft/dp-800) |
| Repetición | Se puede repetir **24 h** después del primer suspenso. Para los siguientes intentos el plazo es mayor (habitualmente 14 días, con un máximo de 5 intentos en 12 meses) | [Política de repetición](https://learn.microsoft.com/en-us/credentials/support/retake-policy) |
| Validez y renovación | Caduca al año. Se renueva **gratis** con una evaluación online en Microsoft Learn, disponible desde 6 meses antes de la caducidad | [Renovación](https://learn.microsoft.com/en-us/credentials/certifications/renew-your-microsoft-certification) |
| Acceso a Learn durante el examen | En los exámenes *role-based* de Microsoft se puede abrir Microsoft Learn dentro del examen, pero el tiempo que dedicas a consultar cuenta. Úsalo solo para dudas puntuales de sintaxis | Comentarios en el [anuncio oficial](https://techcommunity.microsoft.com/blog/skills-hub-blog/new-microsoft-certified-sql-ai-developer-associate-certification/4494113) |
| Adaptaciones | Más tiempo, tecnologías de apoyo, etc. | [Solicitar adaptaciones](https://learn.microsoft.com/en-us/credentials/certifications/request-accommodations) |

## Historia y cronología

| Fecha | Hito |
|---|---|
| Feb.–mar. 2026 | Microsoft anuncia la certificación **SQL AI Developer Associate** y el examen DP-800 en **beta** ([blog oficial](https://techcommunity.microsoft.com/blog/skills-hub-blog/new-microsoft-certified-sql-ai-developer-associate-certification/4494113)). |
| 12/03/2026 | Fecha del *skills measured*, el temario vigente. |
| Hasta el 03/04/2026 | Oferta de beta: 80 % de descuento para los 300 primeros candidatos (código público `DP800Belzoni`). No estaba disponible en Turquía, Pakistán, India ni China. **Ya caducada.** |
| 30/03/2026 | Publicación del curso con instructor **DP-800T00-A** (3 días). |
| Mayo de 2026 | Disponibilidad general (GA) de la certificación. Empieza la serie *Get Certified: SQL AI Developer (DP-800)* en Microsoft Reactor (en inglés, español y portugués). |
| 29/09/2026 | Los índices vectoriales **DiskANN** y `VECTOR_SEARCH` pasan a **GA** en Azure SQL Database, Azure SQL Managed Instance (*Always-up-to-date*) y SQL database in Fabric ([blog](https://devblogs.microsoft.com/azure-sql/diskann-vector-index-search-are-now-generally-available-in-azure-sql/)). |
| 28/10/2026 | Última revisión de la página del study guide, que añade el aviso del nuevo Practice Assessment en AI Skills Navigator. |
| 2/11 – 15/12/2026 | **Microsoft Data Days: AI @ Work**, con preparación de la DP-800 y vouchers (ver más abajo). |
| 17–20/11/2026 | **Microsoft Ignite 2026**: DDM basado en regex (GA), identidad administrada a nivel de base de datos (preview), consultas entre bases de datos en Hyperscale (preview), etc. ([resumen](https://devblogs.microsoft.com/azure-sql/whats-new-across-microsoft-sql-at-microsoft-ignite-2026/)). |

> Las novedades que pueden hacer que una pregunta se responda de forma distinta a como lo explica el curso de Learn están resumidas en [novedades-y-cambios.md](../06-recursos/novedades-y-cambios.md).

## Cómo prepararse con lo oficial (todo gratis)

1. **Study guide**: <https://aka.ms/DP800-StudyGuide>
2. **Curso autodidacta**: 3 rutas de aprendizaje y 11 módulos, unas 18 h. Ver el [índice completo de unidades](../01-temario/curso-oficial-learn.md).
3. **Plan de Learn** *Become a SQL AI Developer: Prepare for Certification Exam DP-800*: <https://learn.microsoft.com/plans/n583cjtknp60ke>
4. **Laboratorios oficiales** (11): <https://microsoftlearning.github.io/mslearn-sql-developer/> (repositorio: [MicrosoftLearning/mslearn-sql-developer](https://github.com/MicrosoftLearning/mslearn-sql-developer))
5. **Practice Assessment oficial** (gratuito): en la página de la certificación y en su versión nueva, más parecida al examen real, en **AI Skills Navigator**: <http://aka.ms/DP800-PA>
6. **Sandbox del examen**, para probar la interfaz: <https://aka.ms/examdemo>
7. **Vídeos oficiales**: serie de Reactor (ver [videos.md](../06-recursos/videos.md)).

## Descuentos y vouchers

- **Microsoft Data Days: AI @ Work** (2 de noviembre a 15 de diciembre de 2026). Según el blog de Azure SQL y publicaciones de la comunidad, hay **vouchers del 100 % para DP-600, DP-700 y DP-800** y del 50 % para PL-300, DP-900, DP-300 y DP-420. Requisitos publicados: unirse a la Fabric Community, ver **2 sesiones** de Data Days (en directo o grabadas), sacar **≥ 85 % en el Practice Assessment oficial** y enviar el formulario. Hay cupos limitados y fechas límite para examinarse que varían según la oferta (se han citado el 30/11 y el 31/12/2026). **Comprueba las condiciones vigentes** en <https://aka.ms/dd/vouchers> y <https://aka.ms/dd/cert>. Calendario: <https://aka.ms/dd/schedule>. Grupo de estudio: <https://aka.ms/dd/studygroup>.
- **Exam Replay** (segunda oportunidad con descuento) y otras ofertas: <https://learn.microsoft.com/en-us/credentials/certifications/deals>
- Eventos de Microsoft (Ignite, AI Tour, Cloud Skills Challenges) y los programas para empresas (ESI) y estudiantes suelen incluir vouchers.

## Qué evalúa en realidad (lectura del temario)

- **No es un examen de DBA**: la administración (HA/DR, backups) es terreno de la DP-300. La DP-800 se centra en el **desarrollador de bases de datos**: diseño de esquemas, T-SQL moderno (JSON, regex, fuzzy matching, grafos), seguridad aplicada al desarrollo, rendimiento de consultas, **DevOps de bases de datos** (SQL Database Projects y GitHub Actions), APIs con **Data API builder** y la parte de **IA**: modelos externos, embeddings, búsqueda vectorial e híbrida y RAG en T-SQL.
- **Funciones de SQL Server 2025 y Azure SQL** que hay que dominar: tipo `vector`, `VECTOR_DISTANCE`, `VECTOR_SEARCH`, índices DiskANN, `CREATE EXTERNAL MODEL`, `AI_GENERATE_EMBEDDINGS`, `AI_GENERATE_CHUNKS`, `sp_invoke_external_rest_endpoint`, tipo e índices `json`, `JSON_OBJECT`/`JSON_ARRAY`/`JSON_ARRAYAGG`/`JSON_CONTAINS`, las funciones `REGEXP_*`, `EDIT_DISTANCE` y `JARO_WINKLER_*`, y Change Event Streaming.
- **Herramientas**: VS Code con la extensión MSSQL, SSMS 21/22 con GitHub Copilot, Copilot en Fabric, MCP (SQL MCP Server y el data agent de Fabric), SqlPackage, `dotnet build`, `azure/sql-action`, la CLI de DAB, Azure Monitor y Application Insights.
- Las preguntas de código **no piden escribir desde cero**: piden completar huecos, elegir la línea correcta, ordenar pasos o decir qué devuelve una consulta. Hay que reconocer la sintaxis exacta.

## Certificaciones relacionadas

| Examen | Certificación | Relación con la DP-800 |
|---|---|---|
| DP-900 | Azure Data Fundamentals | Base conceptual (opcional) |
| DP-300 | Azure Database Administrator Associate | Complementaria (administración y operación). Comparte rendimiento y seguridad |
| DP-420 | Azure Cosmos DB Developer Specialty | Desarrollo NoSQL y vectores en Cosmos DB |
| DP-600 / DP-700 | Fabric Analytics Engineer / Fabric Data Engineer | Ecosistema Fabric (SQL database in Fabric, lakehouse) |
| AI-102 / AI-103 | Azure AI Engineer | Modelos, Foundry y RAG desde la parte de aplicación |
