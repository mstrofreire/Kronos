# Kit de formación DP-800 · *Developing AI-Enabled Database Solutions*

**Certificación:** Microsoft Certified: **SQL AI Developer Associate** · **Idioma del kit:** español · **Actualizado:** 5 de diciembre de 2026 (temario vigente: *skills measured* del 12/03/2026)

Kit completo para **preparar el examen DP-800 por tu cuenta** o para **impartir un curso** de preparación. Incluye el temario traducido y enlazado, apuntes propios de cada objetivo, más de 150 preguntas originales con explicación, un simulacro con caso práctico, laboratorios y scripts, planes de estudio, un programa para el formador y una recopilación de recursos oficiales y de la comunidad (vídeos, personas, conferencias, libros).

> ⚠️ Lee [novedades-y-cambios.md](06-recursos/novedades-y-cambios.md): desde que se publicó el temario han cambiado cosas que afectan a las respuestas (DiskANN GA, `TOP (N) WITH APPROXIMATE`, sintaxis real de CES...).

---

## Índice

### [00 · El examen](00-examen/ficha-del-examen.md)
Formato, duración, puntuación, idiomas, precio, repetición y renovación, cronología, vouchers (Data Days), qué evalúa y certificaciones relacionadas.

### 01 · Temario
| Fichero | Contenido |
|---|---|
| [temario-oficial.md](01-temario/temario-oficial.md) | **Índice del temario**: los 3 dominios y todos sus objetivos (EN + ES), con los enlaces a Learn, a la documentación, a los labs y a los apuntes del kit. Lista de autoevaluación por dominio |
| [curso-oficial-learn.md](01-temario/curso-oficial-learn.md) | Índice del curso oficial de Learn: 3 rutas, 11 módulos y 108 unidades con su duración |

### 02 · Apuntes por objetivo
| Dominio | Apuntes |
|---|---|
| **D1 · Diseñar y desarrollar soluciones de bases de datos (35–40 %)** | [D1-1 Objetos de base de datos](02-notas/D1-1-objetos-de-base-de-datos.md) · [D1-2 Objetos de programación](02-notas/D1-2-objetos-de-programacion.md) · [D1-3 T-SQL avanzado](02-notas/D1-3-tsql-avanzado.md) · [D1-4 Herramientas asistidas por IA](02-notas/D1-4-herramientas-asistidas-por-ia.md) |
| **D2 · Proteger, optimizar y desplegar (35–40 %)** | [D2-1 Seguridad y cumplimiento](02-notas/D2-1-seguridad-y-cumplimiento.md) · [D2-2 Rendimiento](02-notas/D2-2-rendimiento.md) · [D2-3 CI/CD con SQL Database Projects](02-notas/D2-3-cicd-sql-database-projects.md) · [D2-4 Integración: DAB y eventos](02-notas/D2-4-integracion-azure-dab-eventos.md) |
| **D3 · Implementar capacidades de IA (25–30 %)** | [D3-1 Modelos y embeddings](02-notas/D3-1-modelos-y-embeddings.md) · [D3-2 Búsqueda inteligente](02-notas/D3-2-busqueda-inteligente.md) · [D3-3 RAG](02-notas/D3-3-rag.md) |

Cada apunte incluye objetivos, teoría, ejemplos de T-SQL, tablas de decisión, trampas típicas, autoevaluación y enlaces a la documentación oficial.

### [03 · Práctica](03-practica/README.md)
| Fichero | Contenido |
|---|---|
| [preguntas-D1](03-practica/preguntas-D1-diseno-y-desarrollo.md) · [preguntas-D2](03-practica/preguntas-D2-seguridad-rendimiento-despliegue.md) · [preguntas-D3](03-practica/preguntas-D3-ia.md) | **107 preguntas** por dominio (35 + 40 + 32) con su explicación |
| [simulacro-examen-50.md](03-practica/simulacro-examen-50.md) | **Simulacro de 50 preguntas** con caso práctico (*Contoso Outdoor*) y solucionario |
| [simulacro-interactivo.html](03-practica/simulacro-interactivo.html) | El simulacro en versión interactiva (ábrelo en el navegador): temporizador, hoja de respuestas, modo práctica y corrección por dominio |
| [trampas-y-tecnica-de-examen.md](03-practica/trampas-y-tecnica-de-examen.md) | 40 trampas habituales, diferencias entre Learn y la documentación, técnica de examen |

### [04 · Laboratorios](04-laboratorios/README.md)
Los 11 labs oficiales, cómo montar un entorno gratis (Azure SQL gratuito, SQL Server 2025 en Docker, Fabric, Ollama), 5 scripts SQL de extremo a extremo (búsqueda vectorial, RAG, híbrida con RRF, seguridad, mantenimiento de embeddings), ficheros de ejemplo (`dab-config.json`, workflow de GitHub Actions, `copilot-instructions.md`, `mcp.json`, prompt reutilizable) y retos propuestos.

### 05 · Plan de formación
| Fichero | Para quién |
|---|---|
| [planes-de-estudio.md](05-plan-de-formacion/planes-de-estudio.md) | **Alumno:** plan intensivo de 4 semanas y estándar de 8, rutina semanal y criterios de "listo para el examen" |
| [programa-formador.md](05-plan-de-formacion/programa-formador.md) | **Formador:** bootcamp de 5 días o 10 sesiones, calendario, guion de cada bloque, reto integrador con rúbrica, evaluación y preguntas de debate |

### [06 · Recursos](06-recursos/README.md)
[Oficiales](06-recursos/oficiales.md) · [Vídeos (99)](06-recursos/videos.md) · [Comunidad y redes](06-recursos/comunidad.md) · [Cursos y tests](06-recursos/cursos-y-tests.md) · [Personas de referencia](06-recursos/personas-de-referencia.md) · [Conferencias y eventos](06-recursos/conferencias-y-eventos.md) · [Libros](06-recursos/libros.md) · [Novedades y cambios](06-recursos/novedades-y-cambios.md)

### [07 · Chuleta](07-chuletas/chuleta.md)
Repaso del último día: tablas "¿qué uso cuando...?", sintaxis clave y números que conviene recordar.

---

## Cómo usar el kit

**Si estudias por tu cuenta**
1. Lee la [ficha del examen](00-examen/ficha-del-examen.md) y mira el *Exam Tour* y *DP-800 in One Hour* ([vídeos](06-recursos/videos.md#1-oficiales-microsoft-reactor--get-certified-sql-ai-developer-dp-800)).
2. Haz el **Practice Assessment oficial** una vez para conocer tu nivel de partida.
3. Elige un [plan de estudio](05-plan-de-formacion/planes-de-estudio.md) (4 u 8 semanas). Para cada tema: apuntes → módulo de Learn → lab → preguntas del banco.
4. Repasa con las [trampas](03-practica/trampas-y-tecnica-de-examen.md) y la [chuleta](07-chuletas/chuleta.md). Haz el [simulacro](03-practica/simulacro-examen-50.md).
5. Cuando tengas **≥ 85 % en el Practice Assessment** y ≥ 80 % en el simulacro, programa el examen (y revisa si hay [vouchers](00-examen/ficha-del-examen.md#descuentos-y-vouchers)).

**Si vas a formar a otras personas**
1. Sigue el [programa del formador](05-plan-de-formacion/programa-formador.md): calendario, guion de cada bloque y evaluación.
2. Usa los apuntes como base de las diapositivas, los scripts de [04-laboratorios](04-laboratorios/README.md) para las demos y los bancos de preguntas para los quizzes.
3. Revisa [novedades-y-cambios.md](06-recursos/novedades-y-cambios.md) antes de cada edición.

---

## Fuentes y criterios

- **Fuentes primarias:** [study guide de la DP-800](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/dp-800), [página de la certificación](https://learn.microsoft.com/en-us/credentials/certifications/developing-ai-enabled-database-solutions/), el curso de Microsoft Learn (las 108 unidades), los [labs oficiales](https://github.com/MicrosoftLearning/mslearn-sql-developer), la documentación de SQL Server, Azure SQL, Fabric y Data API builder en learn.microsoft.com, y el [blog de Azure SQL](https://devblogs.microsoft.com/azure-sql/).
- **Fuentes secundarias:** guías y vídeos de la comunidad (citados en [06-recursos](06-recursos/README.md)), siempre contrastados con la documentación.
- **Discrepancias:** cuando el curso de Learn y la documentación no coinciden, se explica en el apunte, en las [trampas](03-practica/trampas-y-tecnica-de-examen.md#b-diferencias-entre-el-curso-de-learn-y-la-documentación-vigente) y en las [novedades](06-recursos/novedades-y-cambios.md).
- **Preguntas originales:** todas las preguntas se han escrito para este kit a partir del temario público. **No contiene preguntas del examen real** ni material de dumps.
- Kit no oficial y sin afiliación con Microsoft. Las marcas pertenecen a sus propietarios.
