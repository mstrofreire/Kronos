# D2-3 · Implementar CI/CD con SQL Database Projects

> **Dominio 2** · Módulo de Learn: [Implement CI/CD by using SQL Database Projects](https://learn.microsoft.com/en-us/training/modules/implement-cicd-sql-database-projects/) · Lab: [07 – Implement CI/CD](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/07-implement-cicd-sql-database-projects.html)

Objetivos oficiales:

- Estrategia de **pruebas** (unitarias e integración).
- **Datos de referencia** en el control de código.
- Crear, compilar y validar proyectos (incluido **SDK-style**).
- **Control de código fuente**.
- **Ramas, pull requests y conflictos**.
- **Gestión de secretos**.
- Detectar la **deriva del esquema** (*schema drift*).
- Actualizar el proyecto y **desplegar**.
- **Controles del pipeline**: políticas de rama, *triggers*, aprobaciones, autenticación y *code owners*.

---

## 1. SQL Database Projects: el modelo declarativo

- El proyecto contiene la **definición deseada** de cada objeto, con un fichero `CREATE` por objeto: tablas, vistas, procedimientos, seguridad, etc.
- **Compilar** valida la sintaxis y las referencias entre objetos y genera un **`.dacpac`**: un paquete con el modelo del esquema.
- **Desplegar** (`SqlPackage /Action:Publish`) **compara** el `.dacpac` con la base de datos de destino y genera y ejecuta **solo los cambios** (`ALTER`, `CREATE`, `DROP`). Es un despliegue **declarativo**, no basado en migraciones.

| | Proyecto **original** (SSDT, `.sqlproj` clásico) | Proyecto **SDK-style** (`Microsoft.Build.Sql`) |
|---|---|---|
| Herramientas | Visual Studio en Windows | **VS Code** (extensión *SQL Database Projects*), Visual Studio, **CLI `dotnet`** en Windows, Linux o macOS |
| Ficheros | Todos listados en el `.sqlproj` | Los `.sql` de la carpeta se incluyen **automáticamente** (*globbing*) |
| Build | MSBuild / Visual Studio | **`dotnet build`** |
| Referencias | `.dacpac` locales | También **paquetes NuGet** (por ejemplo, `Microsoft.SqlServer.Dacpacs.Master`) |
| CI/CD | Agente Windows | Cualquier agente, ideal para GitHub Actions en Linux |

```xml
<!-- Database.sqlproj (SDK-style) -->
<Project Sdk="Microsoft.Build.Sql/1.0.0">
  <PropertyGroup>
    <Name>Ventas</Name>
    <DSP>Microsoft.Data.Tools.Schema.Sql.SqlAzureV12DatabaseSchemaProvider</DSP>  <!-- plataforma de destino -->
    <ModelCollation>1033, CI</ModelCollation>
  </PropertyGroup>
  <ItemGroup>
    <!-- excluir del modelo y tratar como script de pre o post-despliegue -->
    <Build Remove="Scripts\**\*.sql" />
    <PostDeploy Include="Scripts\PostDeployment.sql" />
    <PreDeploy Include="Scripts\PreDeployment.sql" />
    <None Include="Scripts\DatosReferencia\*.sql" />
  </ItemGroup>
  <ItemGroup>
    <PackageReference Include="Microsoft.SqlServer.Dacpacs.Azure.Master" Version="170.*" />
  </ItemGroup>
</Project>
```

```bash
# Crear, compilar y desplegar desde la línea de comandos
dotnet new install Microsoft.Build.Sql.Templates
dotnet new sqlproj -n Ventas -tp SqlAzureV12            # plataforma de destino
dotnet build Ventas/Ventas.sqlproj                       # → bin/Debug/Ventas.dacpac
dotnet tool install -g microsoft.sqlpackage

# Partir de una base de datos existente: extraer a ficheros por esquema y tipo de objeto
sqlpackage /Action:Extract /SourceConnectionString:"<cadena>" /TargetFile:Ventas /p:ExtractTarget=SchemaObjectType
```

- **Validación en el build:** errores de referencia (SQL71501: objeto no encontrado), sintaxis y **análisis de código** (reglas SR0001 y siguientes, como `SELECT *` o los nombres con prefijo `sp_`). Se activa con `<RunSqlCodeAnalysis>True</RunSqlCodeAnalysis>`.
- **Plataforma de destino (DSP):** la compilación valida que la sintaxis sea compatible con Azure SQL Database, SQL Server 2025, Fabric, etc.
- Limitación: los **índices vectoriales no se pueden desplegar con DACPAC** (hay que crearlos con scripts posteriores, ver [D3-2](D3-2-busqueda-inteligente.md)).

---

## 2. Control de código fuente y datos de referencia

**Estructura habitual del repositorio:**

```text
/Ventas
  Ventas.sqlproj
  /Ventas            ← esquema
    /Tables  /Views  /StoredProcedures  /Functions
  /Seguridad
  /Scripts
    PreDeployment.sql
    PostDeployment.sql
    /DatosReferencia  Paises.sql  EstadosPedido.sql
/Ventas.Tests
.github/workflows/sql-ci.yml
.gitignore   ← bin/  obj/  *.dacpac  *.dbmdl  *.jfm
```

- **`.gitignore`:** excluye `bin/`, `obj/` y los `.dacpac` generados. El `.dacpac` es un artefacto del build, no código.
- **Un solo script de PreDeploy y uno de PostDeploy** por proyecto. Para varios ficheros se usan *includes* de SQLCMD con **`:r`**.

```sql
-- Scripts/PostDeployment.sql
:r .\DatosReferencia\Paises.sql
:r .\DatosReferencia\EstadosPedido.sql
```

```sql
-- Scripts/DatosReferencia/EstadosPedido.sql — IDEMPOTENTE (se puede ejecutar en cada despliegue)
MERGE INTO Ventas.EstadoPedido AS destino
USING (VALUES (1, N'Pendiente'), (2, N'Enviado'), (3, N'Entregado'), (4, N'Cancelado'))
      AS origen (EstadoId, Nombre)
   ON destino.EstadoId = origen.EstadoId
WHEN MATCHED AND destino.Nombre <> origen.Nombre THEN UPDATE SET Nombre = origen.Nombre
WHEN NOT MATCHED BY TARGET THEN INSERT (EstadoId, Nombre) VALUES (origen.EstadoId, origen.Nombre)
WHEN NOT MATCHED BY SOURCE THEN DELETE;   -- opcional: elimina los que ya no existen
```

- **PreDeploy:** se ejecuta **antes** de aplicar el modelo (por ejemplo, copiar datos de una columna que se va a renombrar o eliminar). **PostDeploy:** después (datos de referencia y permisos que dependen de datos).
- **Idempotencia:** `MERGE`, `IF NOT EXISTS ... INSERT`, o `INSERT ... WHERE NOT EXISTS`. Los scripts de despliegue se ejecutan **siempre**, en cada publicación.
- **Variables SQLCMD** (`$(Entorno)`) para valores que dependen del entorno.

---

## 3. Ramas, pull requests y conflictos

- **Ramas de funcionalidad** (`feature/añadir-fidelizacion`) a partir de `main`. Cada cambio de esquema pasa por una **pull request**.
- **En la PR:**
  - **Build de validación** obligatorio (`dotnet build` + análisis de código + pruebas).
  - Revisión del **script o informe de despliegue** generado contra un entorno de staging.
  - Revisores automáticos con **CODEOWNERS**.
- **Conflictos en proyectos SQL:**
  - Como cada objeto está en su propio fichero, los conflictos son menos frecuentes y más fáciles de resolver.
  - Los conflictos más habituales están en el **`.sqlproj`** (en SDK-style se reducen gracias al *globbing*) y en el **mismo objeto** modificado en dos ramas.
  - Tras resolverlos, **vuelve a compilar**: el build detecta referencias rotas que git no ve.
- **Refactorizar** (renombrar una columna) con la herramienta de refactorización: queda registrado en `.refactorlog` y el despliegue hace `sp_rename` en lugar de DROP + CREATE, **sin perder datos**.

---

## 4. Detectar y resolver la deriva del esquema (*schema drift*)

**Deriva** = la base de datos real **difiere** del proyecto. Lo habitual es un *hotfix* manual en producción, un índice creado por el DBA o el ajuste automático (`CREATE_INDEX`).

| Herramienta | Qué hace |
|---|---|
| **Schema Compare** (VS Code, Visual Studio o SSMS) | Compara proyecto ↔ base de datos (o `.dacpac` ↔ base de datos) y permite **aplicar** en cualquiera de los dos sentidos: actualizar el proyecto con el cambio de producción o desplegarlo |
| `sqlpackage /Action:DriftReport` | Informe XML de los cambios hechos en una base de datos **registrada como aplicación de capa de datos** desde el último despliegue |
| `sqlpackage /Action:DeployReport` | XML con las operaciones que **haría** un despliegue (incluye avisos de pérdida de datos) |
| `sqlpackage /Action:Script` | Genera el **script T-SQL** de despliegue para revisarlo sin aplicarlo |
| `sqlpackage /Action:Extract` | Extrae el esquema de una base de datos a `.dacpac` o a ficheros (`/p:ExtractTarget=SchemaObjectType`) |
| **DacpacVerify** | Verifica la consistencia o integridad de un `.dacpac` (por ejemplo, entre lo compilado y lo que se despliega) |

```bash
sqlpackage /Action:DeployReport /SourceFile:bin/Debug/Ventas.dacpac /TargetConnectionString:"<cadena>" /OutputPath:informe.xml
sqlpackage /Action:Script       /SourceFile:bin/Debug/Ventas.dacpac /TargetConnectionString:"<cadena>" /DeployScriptPath:despliegue.sql
```

- **Cómo resolverla:** si el cambio de producción es correcto, **se incorpora al proyecto** (Schema Compare → *Update project*), se commitea y se despliega por el pipeline. Si no, el siguiente despliegue lo revierte (por ejemplo, con `DropObjectsNotInSource`).
- **Propiedades de publicación importantes:**
  - `/p:BlockOnPossibleDataLoss=True` (por defecto) detiene el despliegue si se perderían datos.
  - `/p:DropObjectsNotInSource=False` (por defecto) no elimina objetos que no estén en el proyecto.
  - `/p:GenerateSmartDefaults=True` permite añadir columnas `NOT NULL` a tablas con datos.
  - Se pueden guardar en un **perfil de publicación** (`.publish.xml`).
- *Knowledge check*: un *hotfix* en producción que añade un índice que no está en el proyecto → **schema drift, detectado con schema comparison**.

---

## 5. Pipelines de CI/CD

**Estructura:**

- **CI:** en cada PR o push → checkout → `dotnet build` (validación y análisis) → pruebas → publicar el `.dacpac` como **artefacto**.
- **CD:** promoción por **entornos** (dev → staging → producción) con el **mismo** `.dacpac` y aprobaciones antes de producción.

### GitHub Actions (versión completa en [04-laboratorios/scripts/sql-cicd.yml](../04-laboratorios/scripts/sql-cicd.yml))

```yaml
name: SQL CI/CD
on:
  pull_request:
    branches: [main]
    paths: ['Ventas/**']
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  id-token: write      # necesario para OIDC
  contents: read

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-dotnet@v4
        with: { dotnet-version: '8.0.x' }
      - run: dotnet build Ventas/Ventas.sqlproj -c Release -o out
      - uses: actions/upload-artifact@v4
        with: { name: dacpac, path: out/Ventas.dacpac }

  deploy-prod:
    if: github.ref == 'refs/heads/main'
    needs: build
    runs-on: ubuntu-latest
    environment: production          # reglas de protección: revisores obligatorios y solo la rama main
    steps:
      - uses: actions/download-artifact@v4
        with: { name: dacpac }
      - uses: azure/login@v2         # OIDC: credencial federada, sin secretos de cliente
        with:
          client-id: ${{ secrets.AZURE_CLIENT_ID }}
          tenant-id: ${{ secrets.AZURE_TENANT_ID }}
          subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
      - uses: azure/sql-action@v2.3
        with:
          connection-string: ${{ secrets.AZURE_SQL_CONNECTION_STRING }}   # Authentication=Active Directory Default
          path: './Ventas.dacpac'
          action: 'publish'
          arguments: '/p:BlockOnPossibleDataLoss=true'
```

- **`azure/sql-action`:**
  - Despliega `.dacpac`, `.sqlproj` (lo compila) o scripts `.sql`.
  - Admite autenticación SQL, Entra ID y *service principal*.
  - Junto con `azure/login`, **añade una regla de firewall temporal** para la IP del *runner* y la elimina al terminar.
  - *Knowledge check*: ¿qué acción despliega un `.dacpac` y configura el firewall? → **`azure/sql-action`**.
- **Azure DevOps:** tarea **`SqlAzureDacpacDeployment@1`** (o `SqlPackage` en script), con una *service connection* de ARM con identidad federada.

### Gestión de secretos

| Nivel | Uso |
|---|---|
| **Secretos de repositorio** (`${{ secrets.X }}`) | Valores comunes |
| **Secretos de entorno** | Solo los ven los jobs que usan ese `environment` (por ejemplo, la cadena de conexión de producción) |
| **OIDC + credencial federada** (`azure/login`) | **Sin contraseña de cliente** que rotar ni que se pueda filtrar. La confianza se basa en el repositorio, la rama o el entorno |
| **Azure Key Vault** (`azure/get-keyvault-secrets`, grupos de variables vinculados en Azure DevOps) | Centralizar y rotar los secretos |
| **Identidad administrada** del agente autohospedado o de la base de datos | Eliminar completamente las credenciales |

- Nunca pongas cadenas de conexión con contraseña en el YAML, el `.sqlproj` ni los perfiles de publicación commiteados.

### Controles del pipeline de despliegue

| Control | GitHub | Azure DevOps |
|---|---|---|
| **Aprobaciones** antes de desplegar | *Environments* → **Required reviewers**, *wait timer* | *Environments* → *Approvals and checks* |
| Qué ramas pueden desplegar en un entorno | *Environment* → **Deployment branches** (solo `main`) | **Branch control check** en la *service connection* |
| Proteger `main` | **Branch protection rules** / **rulesets**: PR obligatoria, *status checks* (build y pruebas), revisiones mínimas, sin *force-push* | **Branch policies**: revisores mínimos, *build validation*, enlace a *work items*, resolución de comentarios |
| Revisores por ruta | **`CODEOWNERS`** (`/Ventas/Seguridad/ @equipo-seguridad`) | *Automatically included reviewers* |
| **Triggers** | `on: pull_request`, `push`, `workflow_dispatch` (manual), `schedule`, con filtros de `paths` y `branches` | `trigger:`, `pr:`, *scheduled* |
| Autenticación | OIDC con `azure/login`, permisos mínimos del `GITHUB_TOKEN` (`permissions:`) | *Workload identity federation* en las *service connections* |

```text
# .github/CODEOWNERS
/Ventas/Tables/          @org/dba-team
/Ventas/Seguridad/       @org/security-team
*.sqlproj                @org/dba-team
```

---

## 6. Estrategia de pruebas

| Nivel | Qué valida | Herramienta |
|---|---|---|
| **Build / análisis estático** | Sintaxis, referencias, reglas de código | `dotnet build`, análisis de código |
| **Unitarias** | Un procedimiento, función o trigger aislado, con datos controlados | **SQL Server unit tests** (proyecto de pruebas de SSDT), **tSQLt** |
| **Integración** | Varios objetos y la aplicación juntos, despliegue real sobre una base de datos de pruebas | Pipeline que despliega en una base de datos efímera (contenedor de SQL Server o Azure SQL de test) y ejecuta pruebas |
| **Despliegue** | Que el `.dacpac` se aplique sin pérdida de datos | `DeployReport` y `Script` en staging |

**SQL Server unit tests (SSDT):**

- Cada prueba tiene un script **pre-test**, un script **test** y un script **post-test** (también hay inicialización y limpieza comunes).
- **Condiciones de prueba:**
  - *Row Count*.
  - *Scalar Value*.
  - *Empty ResultSet* y *Not Empty ResultSet*.
  - **Expected Schema**.
  - *Checksum*.
  - *Execution Time*.
  - *Inconclusive*.
- **Pruebas negativas:** el atributo **`[ExpectedSqlException]`** (con número de error, severidad y estado) indica que la prueba **espera** un error SQL. *Knowledge check*: procedimiento que debe fallar con un parámetro NULL → `[ExpectedSqlException]`.
- En CI se ejecutan con **`dotnet test`** o la tarea **VSTest@2** contra una base de datos desplegada para pruebas.

**tSQLt** (*framework open source* en T-SQL):

- `tSQLt.NewTestClass`, `tSQLt.FakeTable` (aísla las tablas), `tSQLt.SpyProcedure`, `tSQLt.AssertEquals`, `tSQLt.AssertEqualsTable`, `tSQLt.ExpectException` y `tSQLt.RunAll`.

**Buenas prácticas para las bases de datos de prueba:**

- Base de datos **dedicada y efímera** (contenedor o base de datos por ejecución).
- Datos de prueba **deterministas**.
- Cada prueba deja el estado como estaba (transacción con *rollback* o *post-test*).
- No uses nunca producción.

---

## Trampas típicas del examen

1. El `.dacpac` lo genera `dotnet build`. Lo despliega **SqlPackage Publish** o **`azure/sql-action`**.
2. **SDK-style** = `Microsoft.Build.Sql`, multiplataforma, inclusión automática de ficheros y paquetes NuGet como referencias.
3. Datos de referencia → script **PostDeploy** idempotente (`MERGE`). Un solo Pre y un solo Post por proyecto, con `:r` para incluir otros.
4. *Hotfix* en producción que no está en el proyecto = **schema drift**, se detecta con **Schema Compare** (o DeployReport/DriftReport).
5. Revisar los cambios antes de aplicarlos: `Script` (T-SQL) o `DeployReport` (XML).
6. Sin secretos: **OIDC** con `azure/login` + credencial federada. Si hacen falta secretos: secretos **de entorno** o Key Vault.
7. Aprobación manual antes de producción → **environment** con **required reviewers**. Solo desde `main` → *deployment branches* o *branch control check*.
8. Revisores obligatorios por carpeta → **CODEOWNERS**.
9. Prueba negativa → `[ExpectedSqlException]`.
10. `.gitignore` excluye `bin/`, `obj/` y `*.dacpac`.

## Documentación

- [SQL Database Projects](https://learn.microsoft.com/en-us/sql/tools/sql-database-projects/sql-database-projects) · [SDK-style](https://learn.microsoft.com/en-us/sql/ssdt/sql-server-data-tools-sdk-style) · [Microsoft.Build.Sql (GitHub)](https://github.com/microsoft/DacFx)
- [SqlPackage](https://learn.microsoft.com/en-us/sql/tools/sqlpackage/sqlpackage) · [Publish](https://learn.microsoft.com/en-us/sql/tools/sqlpackage/sqlpackage-publish) · [Schema Compare](https://learn.microsoft.com/en-us/sql/tools/sql-database-projects/howto/compare-database-project)
- [azure/sql-action](https://github.com/Azure/sql-action) · [Tutorial: desplegar con GitHub Actions](https://learn.microsoft.com/en-us/sql/tools/sql-database-projects/tutorials/create-deploy-sql-project) · [OIDC con Azure](https://learn.microsoft.com/en-us/azure/developer/github/connect-from-azure-openid-connect)
- [Environments en GitHub](https://docs.github.com/en/actions/managing-workflow-runs-and-deployments/managing-deployments/managing-environments-for-deployment) · [CODEOWNERS](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners)
- [SQL Server unit tests](https://learn.microsoft.com/en-us/sql/ssdt/creating-and-defining-sql-server-unit-tests) · [tSQLt](https://tsqlt.org/)
