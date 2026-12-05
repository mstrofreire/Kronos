/* =====================================================================================
   DP-800 · Laboratorio 04 · Seguridad: DDM, RLS multi-tenant, permisos y acceso sin contraseña
   Plataforma: Azure SQL Database / SQL Server 2022+
   ===================================================================================== */

CREATE SCHEMA Ventas;
GO
CREATE TABLE Ventas.Cliente (
    ClienteId INT IDENTITY PRIMARY KEY,
    TenantId  INT NOT NULL,
    Nombre    NVARCHAR(100) NOT NULL,
    Email     NVARCHAR(256) NOT NULL,
    Telefono  VARCHAR(20)   NULL,
    LimiteCredito DECIMAL(12,2) NOT NULL DEFAULT 0
);
CREATE INDEX IX_Cliente_TenantId ON Ventas.Cliente (TenantId);   -- el predicado RLS filtra por aquí
GO
INSERT Ventas.Cliente (TenantId, Nombre, Email, Telefono, LimiteCredito) VALUES
 (1, N'Ana Gil',    N'ana@contoso.com',    '600111222', 5000),
 (1, N'Luis Pardo', N'luis@contoso.com',   '600333444', 1200),
 (2, N'Marta Ruiz', N'marta@fabrikam.com', '611555666', 9000);
GO

/* 1) Dynamic Data Masking ------------------------------------------------------------------------- */
ALTER TABLE Ventas.Cliente ALTER COLUMN Email         ADD MASKED WITH (FUNCTION = 'email()');
ALTER TABLE Ventas.Cliente ALTER COLUMN Telefono      ADD MASKED WITH (FUNCTION = 'partial(0,"XXX-XX",4)');
ALTER TABLE Ventas.Cliente ALTER COLUMN LimiteCredito ADD MASKED WITH (FUNCTION = 'default()');
GO

/* 2) Roles y permisos (mínimo privilegio) ------------------------------------------------------------- */
CREATE ROLE RolSoporte;
CREATE ROLE RolFacturacion;
GRANT SELECT ON SCHEMA::Ventas TO RolSoporte;
GRANT SELECT ON SCHEMA::Ventas TO RolFacturacion;
GRANT UNMASK ON Ventas.Cliente(Telefono) TO RolFacturacion;     -- granular (SQL 2022+ / Azure SQL)
GRANT UNMASK ON Ventas.Cliente(LimiteCredito) TO RolFacturacion;
DENY  SELECT ON Ventas.Cliente(LimiteCredito) TO RolSoporte;      -- DENY gana sobre el GRANT del esquema
GO

-- Usuarios de prueba sin login (para simular)
CREATE USER UsuSoporte WITHOUT LOGIN;      ALTER ROLE RolSoporte     ADD MEMBER UsuSoporte;
CREATE USER UsuFactura WITHOUT LOGIN;      ALTER ROLE RolFacturacion ADD MEMBER UsuFactura;
GO
EXECUTE AS USER = 'UsuSoporte';
SELECT ClienteId, Nombre, Email, Telefono FROM Ventas.Cliente;     -- email y teléfono enmascarados
-- SELECT LimiteCredito FROM Ventas.Cliente;                        -- error: DENY
REVERT;
EXECUTE AS USER = 'UsuFactura';
SELECT ClienteId, Nombre, Email, Telefono, LimiteCredito FROM Ventas.Cliente;   -- teléfono y límite sin máscara
REVERT;
GO

/* 3) Row-Level Security multi-tenant con SESSION_CONTEXT ---------------------------------------------- */
CREATE SCHEMA Seguridad;
GO
CREATE FUNCTION Seguridad.fn_PredicadoTenant (@TenantId INT)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN SELECT 1 AS Permitido
       WHERE @TenantId = CAST(SESSION_CONTEXT(N'TenantId') AS INT)
          OR IS_MEMBER('db_owner') = 1;              -- los administradores ven todo (decisión de diseño)
GO
CREATE SECURITY POLICY Seguridad.PoliticaTenant
    ADD FILTER PREDICATE Seguridad.fn_PredicadoTenant(TenantId) ON Ventas.Cliente,
    ADD BLOCK  PREDICATE Seguridad.fn_PredicadoTenant(TenantId) ON Ventas.Cliente AFTER INSERT,
    ADD BLOCK  PREDICATE Seguridad.fn_PredicadoTenant(TenantId) ON Ventas.Cliente AFTER UPDATE
WITH (STATE = ON, SCHEMABINDING = ON);
GO

GRANT INSERT, UPDATE ON Ventas.Cliente TO RolSoporte;
EXECUTE AS USER = 'UsuSoporte';
EXEC sys.sp_set_session_context @key = N'TenantId', @value = 1, @read_only = 1;
SELECT ClienteId, TenantId, Nombre FROM Ventas.Cliente;            -- solo el tenant 1
-- INSERT Ventas.Cliente (TenantId, Nombre, Email) VALUES (2, N'X', N'x@x.com');  -- falla por el block predicate
REVERT;
GO

/* 4) Acceso sin contraseña (ejecutar conectado como administrador de Microsoft Entra) ------------------- */
-- CREATE USER [app-tienda] FROM EXTERNAL PROVIDER;         -- identidad administrada del App Service o la Container App
-- ALTER ROLE RolSoporte ADD MEMBER [app-tienda];
-- Cadena de conexión de la app:
--   Server=tcp:<servidor>.database.windows.net,1433;Database=<bd>;Encrypt=True;Authentication=Active Directory Managed Identity;

/* 5) Comprobaciones ------------------------------------------------------------------------------------- */
SELECT c.name AS columna, c.is_masked, m.masking_function
FROM sys.masked_columns m JOIN sys.columns c ON c.object_id = m.object_id AND c.column_id = m.column_id;

SELECT p.name AS politica, p.is_enabled, pr.predicate_type_desc, pr.operation_desc, pr.predicate_definition
FROM sys.security_policies p JOIN sys.security_predicates pr ON pr.object_id = p.object_id;

SELECT pr.name AS principal, pe.permission_name, pe.state_desc, OBJECT_NAME(pe.major_id) AS objeto
FROM sys.database_permissions pe JOIN sys.database_principals pr ON pr.principal_id = pe.grantee_principal_id
WHERE pr.name IN ('RolSoporte', 'RolFacturacion');
GO
