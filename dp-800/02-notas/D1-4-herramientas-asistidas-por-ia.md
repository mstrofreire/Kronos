# D1-4 · Diseñar e implementar soluciones SQL con herramientas asistidas por IA

> **Dominio 1** · Módulo de Learn: [Design and implement SQL solutions by using AI-assisted tools](https://learn.microsoft.com/en-us/training/modules/design-implement-sql-solutions-ai-assisted-tools/) · Lab: [04 – AI-assisted tools](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/04-design-implement-sql-solutions-ai-assisted-tools.html)

Objetivos oficiales:

- Interpretar el **impacto de seguridad** de las herramientas de IA.
- Habilitar **GitHub Copilot** y **Copilot en Fabric**.
- Configurar el **modelo** y las **herramientas MCP** en una sesión de chat.
- Crear y configurar **ficheros de instrucciones** de Copilot.
- Conectar con **endpoints de servidores MCP** (SQL Server y lakehouse de Fabric).

---

## 1. Panorama de herramientas

| Herramienta | Dónde | Para qué |
|---|---|---|
| **GitHub Copilot en VS Code** + extensión **MSSQL** | VS Code | Completar código, chat (modos Ask, Edit y **Agent**), *Chat with this database* (`@mssql` en el chat), MCP |
| **GitHub Copilot en SSMS** (SSMS 21/22) | SSMS | Chat con contexto de la conexión activa, explicar y optimizar consultas, generar T-SQL. Se instala con la carga de trabajo **AI Assistance** del Visual Studio Installer |
| **Copilot en Fabric** (SQL database, Warehouse) | Portal de Fabric | Lenguaje natural a SQL, completar código, *Fix* y *Explain* consultas. Requiere capacidad **F2 o superior** (o Power BI Premium P1 o superior) y que el administrador lo habilite en el tenant |
| **Data agent de Fabric** | Portal de Fabric | Agente conversacional sobre lakehouse, warehouse o SQL database. **Se puede publicar como servidor MCP** |
| **SQL MCP Server** | Contenedor o host propio | Servidor MCP *open source* de Microsoft, basado en **Data API builder** (1.7 o superior; 2.0 GA en junio de 2026). Expone las entidades configuradas como herramientas MCP |
| **Azure MCP Server** | VS Code o CLI | Herramientas MCP para recursos de Azure, incluido Azure SQL |
| **Copilot en el portal de Azure** (Azure SQL) | Portal | Diagnóstico del rendimiento y de la configuración en lenguaje natural |

---

## 2. Impacto de seguridad

**Qué datos se envían al servicio de IA:**

- El código que estás editando.
- El contenido de los ficheros abiertos que da contexto.
- La información del esquema cuando hay una conexión activa.
- Tus *prompts*.
- Si una herramienta MCP **consulta datos**, también las filas devueltas.

**Preguntas de política de la organización:**

- **Clasificación de datos:** ¿la base de datos contiene PII, datos financieros o de salud?
- **Cumplimiento normativo:** GDPR, HIPAA, etc.
- **Propiedad intelectual:** el esquema puede considerarse un secreto comercial.
- **Control de accesos:** las licencias de IA deben alinearse con los permisos sobre las bases de datos.

**Funciones de seguridad de GitHub Copilot:**

- Filtrado de contenido (evita patrones inseguros como la inyección SQL).
- **Políticas de organización:** qué repositorios lo usan y si se permiten sugerencias que coinciden con código público.
- *Content exclusion* (excluir ficheros o rutas).
- **Registros de auditoría** en GitHub Enterprise Cloud.
- En los planes Business y Enterprise, los prompts y sugerencias **no se usan para entrenar** los modelos.

**Buenas prácticas:**

1. **Nunca pegues credenciales** ni cadenas de conexión con contraseña en un prompt. Guárdalas en variables de entorno, Key Vault o los *inputs* de `mcp.json`.
2. **Revisa** siempre el SQL generado: lógica, rendimiento, permisos e inyección. Comprueba que no incluya secretos antes del commit.
3. Para las conexiones MCP, **mínimo privilegio**: una cuenta dedicada y de **solo lectura** del esquema si la IA solo necesita metadatos.
4. **Separa los entornos:** no conectes asistentes de IA a producción durante el desarrollo diario.
5. **Red:** endpoints privados o VPN en entornos sensibles. Si el MCP hace *data sampling*, entiende qué datos salen.
6. **Monitoriza** el uso de los servidores MCP (logs).

> *Knowledge check*: ¿qué práctica seguir con las credenciales? → **Variables de entorno y nunca pegarlas en prompts.**

---

## 3. Habilitar las herramientas

### GitHub Copilot en SSMS (21/22)

1. Abre el **Visual Studio Installer**, busca SSMS y elige **Modify**.
2. En la pestaña *Workloads*, marca **AI Assistance** y pulsa *Modify*.
3. En SSMS, pulsa la insignia de Copilot, elige *Open Chat Window* e inicia sesión con una cuenta de GitHub que tenga Copilot. Si no tienes suscripción, puedes usar *Copilot Free*.

> *Knowledge check*: para tener IA en SSMS se instala **GitHub Copilot mediante la carga de trabajo AI Assistance**.

### GitHub Copilot en VS Code

1. Instala las extensiones **GitHub Copilot** y **GitHub Copilot Chat**, e inicia sesión.
2. Instala la extensión **SQL Server (mssql)** y conéctate a la base de datos desde la vista *Connections*.
3. En el chat, elige el modo **Agent** para que Copilot pueda usar herramientas (MCP, terminal, etc.).

### Copilot en Fabric

1. En el **portal de administración de Fabric**, ve a *Tenant settings* y activa *Users can use Copilot and other features powered by Azure OpenAI*. Limítalo a grupos de seguridad.
2. Puede requerir habilitar también el procesamiento de datos fuera de la región geográfica, según dónde esté la capacidad.
3. Abre la SQL database en el editor de consultas y usa el botón de **Copilot** (chat, *Fix query* o *Explain query*).

---

## 4. Elegir modelo y herramientas MCP en el chat

- **Selector de modelo:** el desplegable del chat. Las opciones incluyen modelos de OpenAI GPT, Anthropic Claude y Google Gemini, según la configuración y el plan. Usa modelos más capaces para el diseño complejo y modelos rápidos para completar código.
- **MCP (Model Context Protocol):** protocolo abierto para que un asistente de IA acceda a **datos y herramientas externas** con contexto en tiempo real (esquema, metadatos y consultas).
  - **Host MCP:** el entorno de IA (VS Code con Copilot, Claude, etc.).
  - **Cliente MCP:** el componente que habla el protocolo.
  - **Servidor MCP:** expone *tools*, *resources* y *prompts* de un sistema (base de datos, Fabric, Azure).
- **Transportes:** `stdio` (proceso local) y `http` (*streamable HTTP*, remoto).
- **Gestionar las herramientas:** en modo Agent, el icono de herramientas permite activar o desactivar cada servidor y cada *tool*. Menos herramientas significa más precisión y menos riesgo.

> *Knowledge check*: ¿qué permite MCP? → **Conectar directamente con fuentes de datos para acceder en tiempo real al esquema y los metadatos.**

### `.vscode/mcp.json`

```json
{
  "inputs": [
    {
      "type": "promptString",
      "id": "mcp-token",
      "description": "Token para el servidor MCP (no se guarda en el fichero)",
      "password": true
    }
  ],
  "servers": {
    "sql-mcp": {
      "type": "http",
      "url": "https://mi-sql-mcp.<region>.azurecontainerapps.io/mcp",
      "headers": { "Authorization": "Bearer ${input:mcp-token}" }
    },
    "fabric-agente-ventas": {
      "type": "http",
      "url": "<URL copiada de Settings > Model Context Protocol del data agent>"
    }
  }
}
```

- Otra forma de añadirlo: Command Palette → **MCP: Add Server**, elegir HTTP o stdio e indicar la URL.
- VS Code detecta el fichero y propone **iniciar** el servidor. La autenticación es interactiva con Entra ID, *service principal* o API key mediante `inputs`.
- Comparte `mcp.json` en el repositorio **sin secretos**, para que todo el equipo use los mismos endpoints.

### SQL MCP Server (Data API builder)

- Se ejecuta con la misma imagen de DAB (`mcr.microsoft.com/azure-databases/data-api-builder`) y la misma configuración `dab-config.json`, con la sección `runtime.mcp` habilitada. Por defecto escucha en la ruta `/mcp`.
- Las herramientas expuestas son operaciones DML genéricas sobre las **entidades** configuradas (describir, leer, crear, actualizar, borrar y ejecutar). **Respeta los permisos por rol** de DAB: el agente solo ve lo que el rol permite.
- La versión 2.0 añade *autoentities* (descubrir entidades automáticamente) y una configuración por defecto dentro de la imagen, de modo que basta pasar la cadena de conexión en `DAB_CONNSTRING`.
- Ventaja frente a dar al agente acceso SQL libre: superficie limitada, sin SQL generado al vuelo contra las tablas y con auditoría y control de roles. Seguridad de los endpoints: ver [D2-1 §9](D2-1-seguridad-y-cumplimiento.md#9-proteger-endpoints-graphql-rest-y-mcp).

### Fabric: data agent como servidor MCP

1. Crea un **data agent** en el área de trabajo y dale acceso al lakehouse, warehouse o SQL database.
2. **Publícalo**.
3. Ve a *Settings* > pestaña **Model Context Protocol** y copia la URL del servidor MCP y la descripción de la herramienta.
4. Añade la URL a `.vscode/mcp.json` (o con *MCP: Add Server*) y autentícate con tu cuenta Microsoft.

> *Knowledge check*: para conectar un asistente a un **lakehouse de Fabric** → **publicar un data agent como servidor MCP y usar su URL**.

### Azure SQL mediante Azure MCP Server

Instala la extensión **Azure MCP Server**, autentícate en Azure y trabaja en modo Agent. El firewall de Azure SQL debe permitir tu IP (o una red privada). Para escenarios automatizados o compartidos, usa **service principals**.

---

## 5. Ficheros de instrucciones y de prompts

| Fichero | Ubicación | Ámbito |
|---|---|---|
| **`copilot-instructions.md`** | **`.github/`** en la raíz del repositorio | Todo el repositorio, todos los usuarios. Se añade automáticamente al contexto del chat |
| `*.instructions.md` | `.github/instructions/` | Instrucciones por tipo de fichero o ruta (cabecera `applyTo: "**/*.sql"`) |
| **`*.prompt.md`** | **`.github/prompts/`** | Prompts reutilizables para tareas concretas. Se invocan desde el chat con `#` o `/nombre`, o desde el selector de prompts |
| `AGENTS.md` | Raíz del repositorio | Instrucciones para agentes, admitido por VS Code y otros agentes |
| Instrucciones personales u organizativas | Ajustes de usuario u organización en GitHub | Capas: organización → repositorio → personal |

> *Knowledge check*: ¿dónde va `copilot-instructions.md`? → **En la carpeta de configuración de GitHub (`.github`) en la raíz del repositorio.**

Ejemplo de **`.github/copilot-instructions.md`** para un equipo de bases de datos (hay una versión completa en [04-laboratorios/scripts/copilot-instructions.md](../04-laboratorios/scripts/copilot-instructions.md)):

```markdown
# Estándares de desarrollo de base de datos

## Convenciones de nombres
- Tablas en PascalCase y singular (Cliente, LineaPedido); siempre con esquema (Ventas.Cliente).
- Procedimientos: usp_AccionEntidad (usp_ObtenerPedidosCliente). Vistas: vw_. Índices: IX_Tabla_Columna.

## Estilo T-SQL
- Nunca SELECT *; lista explícita de columnas.
- JOIN ANSI; nada de tablas separadas por comas (salvo MATCH de grafo).
- SET NOCOUNT ON y SET XACT_ABORT ON en procedimientos; TRY...CATCH con THROW.

## Seguridad
- Nunca GRANT a public. SQL dinámico solo con sp_executesql y parámetros.
- No escribir credenciales; usar identidades administradas.

## Plataforma
- Destino: Azure SQL Database (compatibilidad 170). Embeddings con AI_GENERATE_EMBEDDINGS y modelo externo Ventas.EmbeddingModel.
```

Ejemplo de **`.github/prompts/crear-procedimiento.prompt.md`**:

```markdown
---
mode: agent
description: Genera un procedimiento almacenado con nuestros estándares
---
Genera un procedimiento almacenado llamado ${input:nombre} que ${input:proposito}.
- Incluye SET NOCOUNT ON, TRY...CATCH, transacción explícita y THROW.
- Usa el prefijo usp_ y comentarios de cabecera.
- Añade un test unitario de ejemplo.
```

**Buenas prácticas para las instrucciones:**

- Sé **específico**: no basta con "buenos nombres", hay que dar el patrón exacto.
- Incluye **ejemplos de código**.
- Pon lo más importante **primero**.
- Pruébalas de forma iterativa.
- Mantenlas **versionadas** en git y al día.
- Organízalas en capas: estándares de la organización y añadidos por repositorio.

Ajustes: en VS Code, *Settings* → "GitHub Copilot: Instructions" (por ejemplo, `github.copilot.chat.codeGeneration.useInstructionFiles`). En Visual Studio o SSMS, *Tools* → *Options* → *GitHub* → *Copilot*.

---

## 6. Flujos de trabajo típicos con IA en el desarrollo SQL

- **Generar** DDL y procedimientos a partir de una descripción y revisarlos con el esquema real (contexto MCP o conexión MSSQL).
- **Explicar** consultas heredadas, **optimizar** (sugerir índices y reescrituras) y **documentar** (comentarios, diccionario de datos).
- **Generar pruebas** unitarias (tSQLt o pruebas de SQL Database Projects) y datos de ejemplo.
- **Migrar** dialectos (Oracle o PostgreSQL → T-SQL) o actualizar sintaxis (por ejemplo, `LIKE` complejos a `REGEXP_LIKE`).
- **Agentes con herramientas MCP:** consultar el esquema, ejecutar consultas de solo lectura y crear objetos en una base de datos de **desarrollo**.

## Trampas típicas del examen

1. `copilot-instructions.md` va en **`.github/`**, no en la raíz ni en `.vscode/`. `mcp.json` sí va en **`.vscode/`**.
2. Los prompts reutilizables son `.prompt.md` en `.github/prompts/`.
3. MCP **no** es "un modelo más potente" ni cifrado: es acceso a datos y herramientas con contexto.
4. Lakehouse de Fabric → data agent **publicado** como servidor MCP (pestaña *Model Context Protocol*).
5. Copilot en Fabric exige capacidad F2 o superior (o P1) y habilitarlo en el tenant.
6. Copilot en SSMS se instala con la carga de trabajo *AI Assistance* del Visual Studio Installer.
7. Credenciales: variables de entorno, `inputs` de `mcp.json` o Key Vault. **Nunca** en prompts ni en ficheros de instrucciones.
8. Cuenta MCP con **mínimo privilegio** (lectura del esquema), en entornos de desarrollo o test.

## Documentación

- [GitHub Copilot en SSMS](https://learn.microsoft.com/en-us/ssms/github-copilot/overview) · [Extensión MSSQL + Copilot](https://learn.microsoft.com/en-us/sql/tools/visual-studio-code-extensions/github-copilot/overview)
- [Copilot en Fabric (SQL database)](https://learn.microsoft.com/en-us/fabric/database/sql/copilot-sql-database) · [Data agent como MCP](https://learn.microsoft.com/en-us/fabric/data-science/data-agent-mcp-server)
- [SQL MCP Server](https://learn.microsoft.com/en-us/azure/data-api-builder/mcp/overview) · [MCP en VS Code](https://code.visualstudio.com/docs/copilot/chat/mcp-servers)
- [Instrucciones personalizadas de Copilot](https://docs.github.com/en/copilot/customizing-copilot/adding-repository-custom-instructions-for-github-copilot) · [Prompt files en VS Code](https://code.visualstudio.com/docs/copilot/copilot-customization)
