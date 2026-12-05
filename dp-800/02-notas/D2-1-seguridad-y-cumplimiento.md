# D2-1 · Implementar seguridad y cumplimiento de datos

> **Dominio 2** (35–40 %) · Módulo de Learn: [Implement data security and compliance](https://learn.microsoft.com/en-us/training/modules/implement-data-security-compliance/) · Lab: [05 – Implement security and compliance](https://microsoftlearning.github.io/mslearn-sql-developer/Instructions/Labs/05-implement-security-compliance.html)

Objetivos oficiales:

- Cifrado: Always Encrypted y cifrado por columna.
- Dynamic Data Masking.
- Row-Level Security.
- Permisos a nivel de objeto.
- Acceso seguro **sin contraseña**.
- Auditoría.
- Proteger los **endpoints de modelos** (identidad administrada).
- Proteger los endpoints **GraphQL, REST y MCP**.

---

## 1. Mapa de decisión: ¿qué control uso?

| Requisito | Control |
|---|---|
| Cifrar **todo** en reposo (ficheros, backups) sin cambiar la aplicación | **TDE**, activo por defecto en Azure SQL |
| Que ni los **DBA** ni el proveedor cloud vean el dato en claro | **Always Encrypted** |
| …y además buscar por **igualdad** | Always Encrypted **determinista** |
| …y buscar por **rango o `LIKE`**, o cifrar sin sacar los datos | Always Encrypted **con enclaves seguros** |
| Cifrar columnas concretas con claves gestionadas en la base de datos | **Cifrado por columna** (`ENCRYPTBYKEY`) |
| Mostrar el dato **parcialmente** (últimos 4 dígitos) sin cambiar lo almacenado | **Dynamic Data Masking** |
| Que cada usuario o tenant vea **solo sus filas**, incluso con SQL libre | **Row-Level Security** |
| Limitar **qué tablas, columnas o procedimientos** usa cada principal | **GRANT / DENY / REVOKE**, roles y esquemas |
| Eliminar contraseñas de la configuración de la aplicación | **Identidad administrada + Microsoft Entra** |
| Registrar quién hizo qué, con retención larga e inmutable | **Auditoría de Azure SQL** a Blob Storage **inmutable** |
| Prueba criptográfica de no manipulación | **Ledger** ([D1-1](D1-1-objetos-de-base-de-datos.md#34-tablas-ledger)) |

---

## 2. Cifrado

### 2.1 TDE (Transparent Data Encryption)

- Cifra en reposo los ficheros de datos, de log y los backups. Es transparente para la aplicación.
- En Azure SQL está **activo por defecto** con una clave gestionada por el servicio. Con **BYOK**, el protector de TDE es una clave del cliente en **Azure Key Vault** o Managed HSM. En Ignite 2026 se anunció la GA de la clave gestionada por el cliente (CMK) para TDE con cifrado AES.
- **No protege** frente a un usuario con permisos de `SELECT`: los datos se descifran al leer.

### 2.2 Always Encrypted

Los datos se cifran y descifran **en el driver del cliente**. El motor solo ve texto cifrado y las claves **nunca** llegan al servidor en claro. Así se separan los roles entre quien **administra** la base de datos y quien **puede ver** los datos.

| Clave | Dónde está | Función |
|---|---|---|
| **CMK** (*Column Master Key*) | **Fuera** de la base de datos: Azure Key Vault, Managed HSM o el almacén de certificados de Windows | Protege las CEK |
| **CEK** (*Column Encryption Key*) | En la base de datos, **cifrada** con la CMK | Cifra los datos de la columna |

| Tipo | Permite | Seguridad |
|---|---|---|
| **Determinista** | Igualdad (`=`), `JOIN`, `GROUP BY`, `DISTINCT` e índices. En columnas de texto exige una collation **`*_BIN2`** | Menor: el mismo valor siempre da el mismo cifrado, lo que permite deducir patrones en columnas con pocos valores distintos |
| **Aleatorio** (*randomized*) | Nada sin enclave (solo almacenar y devolver) | Mayor |
| **Con enclaves seguros** (VBS en Azure SQL Database) | Rangos, `LIKE`, ordenación y **cifrado *in situ*** (sin sacar los datos de la base de datos), también sobre columnas aleatorias habilitadas para enclave | Alta |

```sql
-- (La CMK y la CEK se crean normalmente con SSMS o PowerShell; T-SQL equivalente:)
CREATE COLUMN MASTER KEY CMK_KV
WITH (KEY_STORE_PROVIDER_NAME = 'AZURE_KEY_VAULT',
      KEY_PATH = 'https://mikv.vault.azure.net/keys/AE-CMK/<versión>');

CREATE TABLE Ventas.Tarjeta (
    TarjetaId INT IDENTITY PRIMARY KEY,
    Numero VARCHAR(19) COLLATE Latin1_General_BIN2
        ENCRYPTED WITH (COLUMN_ENCRYPTION_KEY = CEK_Tarjetas,
                        ENCRYPTION_TYPE = DETERMINISTIC,
                        ALGORITHM = 'AEAD_AES_256_CBC_HMAC_SHA_256') NOT NULL
);
```

- **Cliente:** la cadena de conexión lleva `Column Encryption Setting=Enabled` y el driver necesita acceso a la CMK (por ejemplo, permisos `get`, `unwrapKey` y `verify` en Key Vault).
- Las consultas deben estar **parametrizadas**: un literal en el SQL no se puede cifrar.
- *Knowledge check*: tarjetas con búsquedas por igualdad que los DBA no deben ver → **Always Encrypted determinista**.

### 2.3 Cifrado por columna (claves simétricas en la base de datos)

```sql
CREATE MASTER KEY ENCRYPTION BY PASSWORD = '<contraseña robusta>';
CREATE CERTIFICATE CertNomina WITH SUBJECT = 'Cifrado de nóminas';
CREATE SYMMETRIC KEY ClaveNomina WITH ALGORITHM = AES_256 ENCRYPTION BY CERTIFICATE CertNomina;

OPEN SYMMETRIC KEY ClaveNomina DECRYPTION BY CERTIFICATE CertNomina;
UPDATE RRHH.Empleado SET SalarioCifrado = ENCRYPTBYKEY(KEY_GUID('ClaveNomina'), CAST(Salario AS VARCHAR(20)));
SELECT CAST(DECRYPTBYKEY(SalarioCifrado) AS VARCHAR(20)) AS Salario FROM RRHH.Empleado;
CLOSE SYMMETRIC KEY ClaveNomina;
```

- Las claves viven **en la base de datos**, así que un administrador con permisos puede descifrar. **No** separa roles como Always Encrypted.
- Se cifra en el servidor y la columna es `varbinary`. Exige cambiar las consultas, y la columna no es indexable de forma útil (salvo con un hash auxiliar).

### 2.4 En tránsito

TLS 1.2 o superior siempre. En la cadena de conexión: `Encrypt=True` (o `Strict` con TDS 8.0) y `TrustServerCertificate=False`.

---

## 3. Dynamic Data Masking (DDM)

Enmascara el resultado de las consultas para los usuarios **sin el permiso `UNMASK`**. El dato almacenado **no cambia**.

| Función | Ejemplo | Resultado |
|---|---|---|
| `default()` | texto, número o fecha | `xxxx`, `0`, `1900-01-01` |
| `email()` | `ana@contoso.com` | `aXXX@XXXX.com` |
| `partial(prefijo, "relleno", sufijo)` | `partial(0,"XXX-XXX-",4)` | `XXX-XXX-1234` |
| `random(ini, fin)` | números | un valor aleatorio en el rango |
| `datetime("Y")` (2022+) | fechas | enmascara la parte indicada (Y, M, D, h, m, s) |

```sql
ALTER TABLE Ventas.Cliente ALTER COLUMN Telefono
    ADD MASKED WITH (FUNCTION = 'partial(0,"XXX-XXX-",4)');
ALTER TABLE Ventas.Cliente ALTER COLUMN Email
    ADD MASKED WITH (FUNCTION = 'email()');

GRANT UNMASK TO RolFacturacion;                               -- toda la base de datos
GRANT UNMASK ON Ventas.Cliente(Telefono) TO RolSoporteSenior;  -- granular (2022+ / Azure SQL)
```

- **No es una frontera de seguridad.** Un usuario con `SELECT` puede **inferir** valores con predicados (`WHERE Salario > 50000`) o con fuerza bruta. Se combina con permisos, RLS o cifrado.
- Los usuarios con `db_owner` o permisos de administración ven siempre los datos sin máscara.
- Copiar datos enmascarados con `SELECT INTO` o `INSERT ... SELECT` guarda la **máscara** en el destino.
- Novedad: el **enmascaramiento basado en expresiones regulares** pasó a GA en Ignite 2026 (ver [novedades](../06-recursos/novedades-y-cambios.md)).
- *Knowledge check*: el soporte ve solo los últimos 4 dígitos del teléfono y el dato real no cambia → **DDM con `partial`**.

---

## 4. Row-Level Security (RLS)

1. Una **función inline con valores de tabla** con `SCHEMABINDING` que devuelve una fila si el acceso está permitido.
2. Una **directiva de seguridad** que la aplica como:
   - **predicado de filtro** (filtra en silencio SELECT, UPDATE y DELETE);
   - **predicado de bloqueo** (impide escrituras que violan la regla: `AFTER INSERT`, `AFTER UPDATE`, `BEFORE UPDATE` y `BEFORE DELETE`).

```sql
CREATE SCHEMA Seguridad;
GO
CREATE FUNCTION Seguridad.fn_PredicadoTenant (@TenantId INT)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN SELECT 1 AS Permitido
       WHERE @TenantId = CAST(SESSION_CONTEXT(N'TenantId') AS INT)
          OR IS_MEMBER('RolAdminPlataforma') = 1;
GO
CREATE SECURITY POLICY Seguridad.PoliticaTenant
    ADD FILTER PREDICATE Seguridad.fn_PredicadoTenant(TenantId) ON Ventas.Pedido,
    ADD BLOCK  PREDICATE Seguridad.fn_PredicadoTenant(TenantId) ON Ventas.Pedido AFTER INSERT,
    ADD BLOCK  PREDICATE Seguridad.fn_PredicadoTenant(TenantId) ON Ventas.Pedido AFTER UPDATE
WITH (STATE = ON, SCHEMABINDING = ON);
GO
-- La aplicación (o DAB con "set-session-context": true) fija el tenant al abrir la conexión
EXEC sys.sp_set_session_context @key = N'TenantId', @value = 42, @read_only = 1;
SELECT * FROM Ventas.Pedido;   -- solo las filas del tenant 42
```

- **`SESSION_CONTEXT`** es la forma recomendada de pasar la identidad de la aplicación con un *pool* de conexiones. `@read_only = 1` impide que se cambie durante la sesión. Alternativas: `USER_NAME()` o `SUSER_SNAME()` cuando cada usuario se conecta con su propia identidad.
- **Rendimiento:** indexa la columna del predicado y mantén la función simple (sin joins costosos).
- **Riesgos:** ataques de canal lateral con consultas que provocan errores (por ejemplo, divisiones por cero condicionadas). Si existe un predicado de filtro sin predicado de bloqueo, un usuario puede **insertar filas de otro tenant**.
- *Knowledge check*: SaaS multi-tenant con una columna `TenantID` y usuarios que escriben SQL directamente → **directiva de seguridad con predicado de filtro sobre `SESSION_CONTEXT`**.

---

## 5. Permisos a nivel de objeto

- **GRANT** concede, **DENY** prohíbe explícitamente (**gana** sobre GRANT, incluso heredado de un rol) y **REVOKE** quita un GRANT o un DENY previo.
- **Jerarquía de *securables*:** servidor → base de datos → **esquema** → objeto → columna. Dar permisos **a nivel de esquema** simplifica la gestión: `GRANT SELECT ON SCHEMA::Informes TO RolAnalista`.
- **Roles fijos:** `db_datareader`, `db_datawriter`, `db_ddladmin`, `db_owner`, etc. Mejor crear **roles personalizados** con lo mínimo necesario.
- **Ownership chaining:** si el procedimiento y las tablas tienen el mismo propietario, basta con `GRANT EXECUTE` sobre el procedimiento. No se aplica al SQL dinámico. En ese caso se usa `EXECUTE AS` o la **firma de módulos** con certificados.
- Permisos a nivel de **columna**: `GRANT SELECT ON Ventas.Cliente (ClienteId, Nombre) TO RolSoporte`.

```sql
CREATE ROLE RolApiPedidos;
GRANT EXECUTE ON SCHEMA::Api TO RolApiPedidos;           -- solo procedimientos del esquema Api
DENY SELECT ON Ventas.Tarjeta TO RolApiPedidos;           -- prohibición explícita
ALTER ROLE RolApiPedidos ADD MEMBER [app-pedidos];        -- identidad administrada de la app

-- ¿Qué permisos efectivos tengo?
SELECT * FROM fn_my_permissions('Ventas.Pedido', 'OBJECT');
```

---

## 6. Acceso seguro sin contraseña (*passwordless*)

- **Autenticación con Microsoft Entra ID** en lugar de usuarios SQL.
- **Identidad administrada** (*managed identity*): Azure gestiona y rota las credenciales y no hay secretos en la configuración.
  - **Asignada por el sistema:** ligada al ciclo de vida del recurso (App Service, Function, Container App, VM).
  - **Asignada por el usuario:** un recurso independiente que se puede reutilizar entre varios servicios.
- Opción **Microsoft Entra-only authentication** en el servidor lógico: deshabilita la autenticación SQL.

```sql
-- En la base de datos de usuario (conectado como administrador de Entra)
CREATE USER [app-pedidos] FROM EXTERNAL PROVIDER;        -- nombre de la identidad administrada
ALTER ROLE db_datareader ADD MEMBER [app-pedidos];
ALTER ROLE RolApiPedidos ADD MEMBER [app-pedidos];
```

```text
# Cadena de conexión, sin contraseña
Server=tcp:mi-servidor.database.windows.net,1433;Database=Ventas;Encrypt=True;
Authentication=Active Directory Managed Identity;      # o "Active Directory Default" (DefaultAzureCredential)
# Con identidad asignada por el usuario: añadir User Id=<client-id>
```

- *Knowledge check*: App Service sin credenciales almacenadas → **identidad administrada asignada por el sistema + autenticación de Entra**. Un *service principal* con secreto **sí** almacena una credencial.
- Novedad: la **identidad administrada a nivel de base de datos** está en preview desde Ignite 2026.

---

## 7. Auditoría

| Plataforma | Mecanismo | Destinos |
|---|---|---|
| **Azure SQL Database / MI** | **Azure SQL Auditing**, a nivel de servidor (se aplica a todas las bases de datos) o de base de datos | **Blob Storage** (admite almacenamiento **inmutable**), **Log Analytics** y **Event Hubs** |
| **SQL Server** | **SQL Server Audit** (`CREATE SERVER AUDIT` + especificación de servidor o de base de datos) | Fichero, registro de seguridad o de aplicación de Windows |

**Grupos de acciones habituales:**

- Por defecto en Azure: `BATCH_COMPLETED_GROUP`, `SUCCESSFUL_DATABASE_AUTHENTICATION_GROUP` y `FAILED_DATABASE_AUTHENTICATION_GROUP`.
- Cambios de seguridad: `DATABASE_PERMISSION_CHANGE_GROUP`, `DATABASE_ROLE_MEMBER_CHANGE_GROUP` y `DATABASE_PRINCIPAL_CHANGE_GROUP`.
- Cambios de esquema: `SCHEMA_OBJECT_CHANGE_GROUP`.
- Acciones concretas: `SELECT`, `INSERT`, `UPDATE` y `DELETE` sobre objetos concretos.

```sql
-- SQL Server: auditar modificaciones en una tabla sensible
CREATE SERVER AUDIT AuditoriaCumplimiento TO FILE (FILEPATH = 'D:\Audit\', MAXSIZE = 1 GB);
ALTER SERVER AUDIT AuditoriaCumplimiento WITH (STATE = ON);
CREATE DATABASE AUDIT SPECIFICATION AuditNomina
FOR SERVER AUDIT AuditoriaCumplimiento
    ADD (INSERT, UPDATE, DELETE ON RRHH.Nomina BY public),
    ADD (DATABASE_PERMISSION_CHANGE_GROUP)
WITH (STATE = ON);

-- Leer los registros (Azure SQL en Blob o SQL Server en fichero)
SELECT event_time, action_id, server_principal_name, statement
FROM sys.fn_get_audit_file('https://mialmacen.blob.core.windows.net/sqldbauditlogs/...', DEFAULT, DEFAULT);
```

- **Retención y protección:**
  - Define la retención según la normativa (por ejemplo, 7 años en finanzas).
  - Usa una **directiva de inmutabilidad** (WORM) en el contenedor de Blob para que ni los administradores borren los logs.
  - Archiva en nivel *cool* o *archive*.
  - Configura alertas.
- *Knowledge check*: retener 7 años, protegido frente a borrados de los DBA → **Azure SQL Auditing a Blob Storage con directiva inmutable**.
- **Complementos:**
  - **Data Discovery & Classification** (`ADD SENSITIVITY CLASSIFICATION`): las etiquetas aparecen en la auditoría.
  - **Microsoft Defender for SQL**: evaluación de vulnerabilidades y protección avanzada contra amenazas.
  - **Ledger**.

---

## 8. Proteger los endpoints de modelos

La base de datos llama a servicios de IA (Azure OpenAI, Foundry, Azure ML u Ollama) con `CREATE EXTERNAL MODEL` y `sp_invoke_external_rest_endpoint`. Riesgos: **coste**, **fuga de datos** sensibles al modelo y **credenciales**.

```sql
-- 1) Clave maestra (necesaria para guardar credenciales)
CREATE MASTER KEY ENCRYPTION BY PASSWORD = '<contraseña robusta>';

-- 2) Credencial con IDENTIDAD ADMINISTRADA (sin claves). El nombre = URL base del recurso
CREATE DATABASE SCOPED CREDENTIAL [https://mi-openai.openai.azure.com/]
WITH IDENTITY = 'Managed Identity',
     SECRET   = '{"resourceid":"https://cognitiveservices.azure.com"}';
-- En Azure: asignar a la identidad del servidor SQL el rol "Cognitive Services OpenAI User" sobre el recurso.

-- (Alternativa menos segura: API key en cabecera)
-- CREATE DATABASE SCOPED CREDENTIAL [https://mi-openai.openai.azure.com/]
-- WITH IDENTITY = 'HTTPEndpointHeaders', SECRET = '{"api-key":"<clave>"}';

-- 3) Permisos mínimos
GRANT EXECUTE ANY EXTERNAL ENDPOINT TO RolIA;             -- para usar sp_invoke_external_rest_endpoint
GRANT REFERENCES ON DATABASE SCOPED CREDENTIAL::[https://mi-openai.openai.azure.com/] TO RolIA;
GRANT EXECUTE ON EXTERNAL MODEL::Ventas.ModeloEmbeddings TO RolIA;   -- para AI_GENERATE_EMBEDDINGS
ALTER ROLE RolIA ADD MEMBER [app-busqueda];
```

- **Siempre HTTPS.** En Azure SQL Database, `sp_invoke_external_rest_endpoint` solo admite una **lista de dominios permitidos** (Azure OpenAI, Foundry, Functions, etc.).
- Encapsula las llamadas en **procedimientos** y concede `EXECUTE` a un **rol** concreto. Registra cada llamada (quién, cuándo, tamaño, estado y duración) para controlar costes y detectar anomalías.
- **Red:** endpoint privado del recurso de Azure OpenAI y deshabilitar el acceso público. Filtrado de contenido en Azure OpenAI.
- **Fabric:** el acceso a las funciones de IA lo controlan los **roles del área de trabajo**. Se monitoriza con las métricas de capacidad y el registro de actividad.

---

## 9. Proteger endpoints GraphQL, REST y MCP

Data API builder (DAB) expone tablas, vistas y procedimientos como **REST** (`/api`), **GraphQL** (`/graphql`) y **MCP** (`/mcp`). Configuración en [D2-4](D2-4-integracion-azure-dab-eventos.md).

```json
{
  "runtime": {
    "rest":    { "enabled": true, "path": "/api" },
    "graphql": { "enabled": true, "path": "/graphql", "allow-introspection": false, "depth-limit": 5 },
    "host": {
      "mode": "production",
      "cors": { "origins": ["https://app.contoso.com"], "allow-credentials": false },
      "authentication": {
        "provider": "EntraID",
        "jwt": {
          "audience": "api://pedidos-api",
          "issuer": "https://login.microsoftonline.com/<tenant-id>/v2.0"
        }
      }
    }
  },
  "entities": {
    "Pedido": {
      "source": { "object": "Ventas.Pedido", "type": "table" },
      "permissions": [
        { "role": "authenticated",
          "actions": [
            { "action": "read",
              "fields": { "include": ["*"], "exclude": ["CosteInterno", "NotasInternas"] },
              "policy": { "database": "@item.ClienteId eq @claims.clienteId" } }
          ] },
        { "role": "admin", "actions": ["*"] }
      ]
    }
  }
}
```

- **Autenticación:** proveedor `EntraID` (antes `AzureAD`) con JWT, `AppService` (EasyAuth), `StaticWebApps`, o `Simulator` (**solo desarrollo**).
- **Roles:** `anonymous`, `authenticated` y roles personalizados que el cliente elige con la cabecera `X-MS-API-ROLE` (deben venir en el token).
- **Autorización por entidad:** acciones (`create`, `read`, `update`, `delete` y `execute` para procedimientos), **campos** incluidos y excluidos, y **políticas de base de datos** (filtros por fila con `@claims` e `@item`). Con `"set-session-context": true`, los *claims* llegan a `SESSION_CONTEXT` para usarlos con RLS.
- **GraphQL:** **desactiva la introspección en producción**, limita la profundidad (`depth-limit`) y la paginación máxima.
- **REST:** solo HTTPS, limita los métodos por entidad y configura **CORS** restrictivo.
- **MCP:**
  - Operaciones de **solo lectura** cuando no haga falta escribir.
  - **Excluye** tablas con credenciales o configuración sensible.
  - **Limita el tamaño** de los resultados (contra la exfiltración).
  - **Registra** todas las operaciones.
- **Red:**
  - Integración con VNet en App Service o Container Apps.
  - **Private Endpoint** para Azure SQL.
  - *Managed private endpoints* en Fabric.
  - Secretos en Key Vault y conexión de DAB a SQL con **identidad administrada**.

---

## Trampas típicas del examen

1. TDE **no** impide que un usuario con SELECT vea los datos. Always Encrypted sí lo impide, también para los DBA.
2. Determinista = igualdad e índices, con collation BIN2. Aleatorio = más seguro, sin búsquedas (salvo con enclaves).
3. DDM **no cifra** y es vulnerable a la inferencia. `UNMASK` lo desactiva para quien lo tenga.
4. RLS = función **inline** con `SCHEMABINDING` + `CREATE SECURITY POLICY`. Para impedir escrituras en filas ajenas hace falta un **predicado de bloqueo**.
5. **DENY gana** sobre GRANT. REVOKE solo elimina una entrada.
6. Sin contraseñas = identidad administrada + `CREATE USER ... FROM EXTERNAL PROVIDER`.
7. Auditoría con retención larga y protección = Blob **inmutable**. Para análisis con KQL, Log Analytics.
8. Para `sp_invoke_external_rest_endpoint` hace falta `EXECUTE ANY EXTERNAL ENDPOINT`. Para usar un modelo externo, `EXECUTE ON EXTERNAL MODEL`.
9. Credencial de base de datos con `IDENTITY = 'Managed Identity'` y el rol **Cognitive Services OpenAI User** sobre el recurso de Azure OpenAI.
10. GraphQL en producción: `allow-introspection: false`. El proveedor `Simulator` es solo para desarrollo.

## Documentación

- [Always Encrypted](https://learn.microsoft.com/en-us/sql/relational-databases/security/encryption/always-encrypted-database-engine) · [Con enclaves](https://learn.microsoft.com/en-us/sql/relational-databases/security/encryption/always-encrypted-enclaves) · [TDE](https://learn.microsoft.com/en-us/azure/azure-sql/database/transparent-data-encryption-tde-overview)
- [Dynamic Data Masking](https://learn.microsoft.com/en-us/sql/relational-databases/security/dynamic-data-masking) · [Row-Level Security](https://learn.microsoft.com/en-us/sql/relational-databases/security/row-level-security)
- [Permisos](https://learn.microsoft.com/en-us/sql/relational-databases/security/permissions-database-engine) · [Autenticación con Microsoft Entra](https://learn.microsoft.com/en-us/azure/azure-sql/database/authentication-aad-overview) · [Identidades administradas en Azure SQL](https://learn.microsoft.com/en-us/azure/azure-sql/database/authentication-azure-ad-user-assigned-managed-identity)
- [Auditoría de Azure SQL](https://learn.microsoft.com/en-us/azure/azure-sql/database/auditing-overview) · [SQL Server Audit](https://learn.microsoft.com/en-us/sql/relational-databases/security/auditing/sql-server-audit-database-engine)
- [CREATE DATABASE SCOPED CREDENTIAL](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-database-scoped-credential-transact-sql) · [sp_invoke_external_rest_endpoint](https://learn.microsoft.com/en-us/sql/relational-databases/system-stored-procedures/sp-invoke-external-rest-endpoint-transact-sql)
- [Seguridad en DAB](https://learn.microsoft.com/en-us/azure/data-api-builder/concept/security/overview)
