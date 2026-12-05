# 04 · Laboratorios

## 1. Laboratorios oficiales (Microsoft Learning)

Repositorio: [MicrosoftLearning/mslearn-sql-developer](https://github.com/MicrosoftLearning/mslearn-sql-developer) · Índice publicado: <https://microsoftlearning.github.io/mslearn-sql-developer/>

| # | Laboratorio | Módulo | Apuntes |
|---|---|---|---|
| 01 | [Create database objects](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/01-create-database-objects.html) | Design and implement database objects | [D1-1](../02-notas/D1-1-objetos-de-base-de-datos.md) |
| 02 | [Implement programmability objects](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/02-implement-programmability-objects.html) | Implement programmability objects | [D1-2](../02-notas/D1-2-objetos-de-programacion.md) |
| 03 | [Write advanced T-SQL code](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/03-write-advanced-tsql-code.html) | Write advanced SQL code | [D1-3](../02-notas/D1-3-tsql-avanzado.md) |
| 04 | [Design and implement SQL solutions with AI-assisted tools](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/04-design-implement-sql-solutions-ai-assisted-tools.html) | AI-assisted tools | [D1-4](../02-notas/D1-4-herramientas-asistidas-por-ia.md) |
| 05 | [Implement security and compliance](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/05-implement-security-compliance.html) | Implement data security and compliance | [D2-1](../02-notas/D2-1-seguridad-y-cumplimiento.md) |
| 06 | [Optimize database performance](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/06-optimize-database-performance.html) | Optimize database performance | [D2-2](../02-notas/D2-2-rendimiento.md) |
| 07 | [Implement CI/CD with SQL Database Projects](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/07-implement-cicd-sql-database-projects.html) | Implement CI/CD | [D2-3](../02-notas/D2-3-cicd-sql-database-projects.md) |
| 08 | [Integrate SQL solutions with Azure services](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/08-integrate-sql-solutions-azure-services.html) | Integrate with Azure services (DAB) | [D2-4](../02-notas/D2-4-integracion-azure-dab-eventos.md) |
| 09 | [Generate and update embeddings](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/09-generate-update-embedings-sql.html) | Models and embeddings | [D3-1](../02-notas/D3-1-modelos-y-embeddings.md) |
| 10 | [Implement intelligent search](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/10-implement-intelligent-search.html) | Intelligent search | [D3-2](../02-notas/D3-2-busqueda-inteligente.md) |
| 11 | [Implement RAG solutions](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/11-implement-rag-solutions.html) | RAG | [D3-3](../02-notas/D3-3-rag.md) |

> Los labs oficiales asumen una suscripción de Azure. Algunos necesitan acceso a **Azure OpenAI** o a Microsoft Foundry (cuota de modelos de embeddings y de chat) y **GitHub Copilot**. Revisa los requisitos de cada uno antes de la sesión.

## 2. Preparar un entorno de prácticas

### Opción A — Azure SQL Database con la oferta gratuita (recomendada)

- **Azure SQL Database free offer:** hasta 10 bases de datos serverless General Purpose por suscripción, cada una con 100.000 segundos de vCore al mes y 32 GB, gratis de forma indefinida. Se elige *Apply offer* al crearla en el portal. Tiene todas las funciones de IA de Azure SQL (`vector`, `VECTOR_SEARCH`, `AI_GENERATE_EMBEDDINGS`, `REGEXP_*`, JSON, etc.).
- Documentación: [Free offer](https://learn.microsoft.com/en-us/azure/azure-sql/database/free-tier).
- Configura la **autenticación de Microsoft Entra** (tú como administrador) y, para practicar *passwordless*, habilita la **identidad administrada** del servidor.

### Opción B — SQL Server 2025 en Docker (local y gratis)

```bash
docker run -e "ACCEPT_EULA=Y" -e "MSSQL_SA_PASSWORD=<Contraseña-Robusta-1>" \
  -p 1433:1433 --name sql2025 -d mcr.microsoft.com/mssql/server:2025-latest
```

- Conéctate con **VS Code + extensión MSSQL** o **SSMS 22**.
- Para las funciones en preview: `ALTER DATABASE SCOPED CONFIGURATION SET PREVIEW_FEATURES = ON;` y compatibilidad 170.
- Llamadas REST: `EXEC sp_configure 'external rest endpoint enabled', 1; RECONFIGURE;`.
- Laboratorio local de la comunidad con SQL Server 2025 + **Ollama** + nginx (HTTPS) para embeddings sin nube: [mainlyer/dp-800-sql-ai-dev-local-lab](https://github.com/mainlyer/dp-800-sql-ai-dev-local-lab).

### Opción C — SQL database in Microsoft Fabric

- **Prueba de Fabric** (60 días) o una capacidad F2 o superior. Crea un área de trabajo y una **SQL database**.
- Sirve para practicar Copilot en Fabric, el data agent como servidor MCP, la replicación a OneLake y la seguridad por roles del área de trabajo.

### Modelos de IA

| Opción | Cuándo |
|---|---|
| **Azure OpenAI / Microsoft Foundry** | Fiel al examen. Despliega `text-embedding-3-small` y un modelo de chat (por ejemplo, `gpt-4o-mini`). Asigna a la identidad del servidor SQL el rol *Cognitive Services OpenAI User* |
| **Ollama local** (`nomic-embed-text`, `llama3.2`) | Sin coste. Requiere **HTTPS** (`sp_invoke_external_rest_endpoint` y `CREATE EXTERNAL MODEL` solo admiten HTTPS), por ejemplo con nginx como proxy inverso y un certificado de confianza |
| **ONNX Runtime** (SQL Server 2025 en Windows) | Ejecutar el modelo dentro del servidor |

### Herramientas

- **VS Code** con las extensiones *SQL Server (mssql)*, *SQL Database Projects*, *GitHub Copilot* y *Copilot Chat*.
- **SSMS 22** (carga de trabajo *AI Assistance* para Copilot).
- **.NET 8 SDK** + `dotnet tool install -g microsoft.sqlpackage` + `dotnet new install Microsoft.Build.Sql.Templates`.
- **Data API builder CLI:** `dotnet tool install -g Microsoft.DataApiBuilder`.
- **Azure CLI**, **Git** y una cuenta de **GitHub** (Copilot Free sirve para practicar).

## 3. Scripts del kit (originales, comentados en español)

| Script | Qué practica |
|---|---|
| [scripts/01-busqueda-vectorial-e2e.sql](scripts/01-busqueda-vectorial-e2e.sql) | Credencial con identidad administrada → modelo externo → tabla con `vector` → chunking → embeddings → ENN → índice DiskANN → ANN |
| [scripts/02-rag-procedimiento.sql](scripts/02-rag-procedimiento.sql) | Procedimiento RAG completo con registro, control de errores y reintentos |
| [scripts/03-busqueda-hibrida-rrf.sql](scripts/03-busqueda-hibrida-rrf.sql) | Full-text + vector + RRF ponderado, y evaluación de *recall* y MRR |
| [scripts/04-seguridad-ddm-rls-permisos.sql](scripts/04-seguridad-ddm-rls-permisos.sql) | DDM, RLS con `SESSION_CONTEXT`, roles, permisos y usuario de Entra |
| [scripts/05-mantenimiento-embeddings.sql](scripts/05-mantenimiento-embeddings.sql) | Change Tracking, marcado de filas pendientes, regeneración por lotes y CES |
| [scripts/dab-config.json](scripts/dab-config.json) | Data API builder: tabla, vista, procedimiento, relaciones, caché y permisos |
| [scripts/sql-cicd.yml](scripts/sql-cicd.yml) | GitHub Actions: build, pruebas, artefacto y despliegue con OIDC y aprobación |
| [scripts/copilot-instructions.md](scripts/copilot-instructions.md) | Instrucciones de Copilot para un repositorio de base de datos |
| [scripts/crear-procedimiento.prompt.md](scripts/crear-procedimiento.prompt.md) | Prompt reutilizable de Copilot |
| [scripts/mcp.json](scripts/mcp.json) | `.vscode/mcp.json` con SQL MCP Server y un data agent de Fabric |

> Sustituye los nombres de recursos (`mi-recurso`, `mi-servidor`) por los tuyos. **No guardes secretos** en estos ficheros.

## 4. Retos propuestos (sin solución, para el formador)

1. **Catálogo inteligente:** carga 1.000 productos (por ejemplo, del conjunto *AdventureWorksLT*), genera embeddings, crea un índice vectorial y compara el *recall* de ANN frente a ENN para 20 consultas.
2. **Asistente de soporte:** divide en chunks 50 artículos de una base de conocimiento, implementa la búsqueda híbrida y un procedimiento RAG que cite la fuente. Expónlo con DAB como `POST /api/preguntar`.
3. **DevOps:** convierte la base de datos del reto 1 en un proyecto SDK-style, añade datos de referencia en PostDeploy, una prueba unitaria y un workflow con aprobación manual a "producción".
4. **Seguridad:** convierte el catálogo en multi-tenant con RLS, enmascara el email de los clientes y conecta la aplicación con identidad administrada.
5. **Eventos:** cuando cambie la descripción de un producto, regenera su embedding con una Azure Function (SQL trigger) y publica el cambio en Event Hubs con CES.
