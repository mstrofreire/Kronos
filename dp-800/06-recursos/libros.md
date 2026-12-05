# Libros recomendados

> No hay (dic. 2026) ningún libro específico del examen DP-800. Estos son los que mejor cubren su temario. ⭐ = prioritario.

## 1. SQL Server 2025 e IA en SQL

| | Libro | Autor / editorial | Qué cubre del temario |
|---|---|---|---|
| ⭐ | ***SQL Server 2025 Unveiled: The AI-Ready Enterprise Database with Microsoft Fabric Integration*** | **Bob Ward** · Apress, octubre de 2025 · ISBN **979-8-8688-1846-2** · unas 340 páginas · también en eBook ([Springer](https://link.springer.com/book/9798868818462)) | Casi todo el dominio 3 y las novedades de D1: vectores, embeddings, modelos externos, RAG, JSON, regex, REST, CES, optimized locking, seguridad e integración con Fabric. Con reseñas de Kendra Little, Ben Weissman y Andy Yun. Demos en [microsoft/bobsql](https://github.com/microsoft/bobsql) |
| | *Practical Azure SQL Database for Modern Developers* | Davide Mauri, Silvano Coriani, Anna Hoffman, Sanjay Mishra y Jovan Popovic · Apress, 2020 | Azure SQL para desarrolladores: JSON, seguridad, rendimiento y DevOps. Anterior a los vectores, pero la base sigue siendo válida |

## 2. T-SQL (dominio 1)

| | Libro | Autor / editorial | Qué cubre |
|---|---|---|---|
| ⭐ | *T-SQL Fundamentals* (4.ª ed.) | Itzik Ben-Gan · Microsoft Press, 2023 | Base sólida de T-SQL: joins, subconsultas, CTE, ventanas, modificación de datos y transacciones |
| | *T-SQL Window Functions* (2.ª ed.) | Itzik Ben-Gan · Microsoft Press, 2019 | Funciones de ventana a fondo (marcos `ROWS`/`RANGE`, `LAG`/`LEAD`, ranking) |

## 3. Rendimiento (dominio 2)

| | Libro | Autor / editorial | Qué cubre |
|---|---|---|---|
| ⭐ | *SQL Server Execution Plans* (3.ª ed.) | Grant Fritchey · Redgate (**eBook gratuito**: [Simple Talk](https://www.red-gate.com/simple-talk/featured/sql-server-execution-plans-third-edition-by-grant-fritchey/)) | Leer planes de ejecución: operadores, *Key Lookup*, *spills*, estimaciones |
| | *SQL Server 2022 Query Performance Tuning* | Grant Fritchey · Apress, 2022 | Query Store, índices, estadísticas, bloqueos y *deadlocks* |

## 4. IA, embeddings y RAG (conceptos, dominio 3)

| | Libro | Autor / editorial | Qué cubre |
|---|---|---|---|
| | *Hands-On Large Language Models* | Jay Alammar y Maarten Grootendorst · O'Reilly, 2024 | Embeddings, búsqueda semántica, *chunking* y RAG explicados con mucha visualización |
| | *AI Engineering* | Chip Huyen · O'Reilly, 2025 | Diseño de aplicaciones con LLM: RAG, evaluación, prompts y costes |

## 5. Cómo usar los libros

- Para el examen, **los libros complementan, no sustituyen** al curso de Learn y a la documentación: el examen se escribe a partir del *study guide*.
- Lee el libro de **Bob Ward** con SQL Server 2025 instalado (Docker) y ejecuta sus demos.
- Usa los de rendimiento y T-SQL **como consulta** cuando falles preguntas de esos temas.
- Muchas bibliotecas y empresas dan acceso gratuito a **O'Reilly Learning**, que incluye casi todos estos títulos.
