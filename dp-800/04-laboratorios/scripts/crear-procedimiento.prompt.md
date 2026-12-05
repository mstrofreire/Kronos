---
mode: agent
description: Genera un procedimiento almacenado siguiendo los estándares del equipo
---
<!-- Copia este fichero a .github/prompts/crear-procedimiento.prompt.md y úsalo desde el chat con /crear-procedimiento -->

Genera un procedimiento almacenado llamado `${input:nombre:Api.usp_AccionEntidad}` que ${input:proposito:describe qué hace}.

Requisitos:
- Parámetros: ${input:parametros:lista de parámetros con tipo}.
- Sigue `.github/copilot-instructions.md` (nombres, `SET NOCOUNT ON`, `SET XACT_ABORT ON`, TRY...CATCH con THROW).
- Consulta el esquema real con la herramienta MCP `sql-mcp` antes de escribir el código. No inventes columnas.
- Añade un comentario de cabecera con propósito, parámetros y ejemplo de uso.
- Crea el fichero en `Ventas/Api/StoredProcedures/` y una prueba unitaria en `Ventas.Tests/`.
- Si modifica datos, devuelve las filas afectadas con `OUTPUT`.
