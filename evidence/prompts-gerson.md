# Prompts de Gerson Cifuentes por tarea

Complementa la [bitácora de IA](bitacora-ia.md) y la [hoja de evidencia](hoja-evidencia.md). Rol: ingeniería de datos (líder). Herramienta: **CC** = Claude Code (desktop); **Chrome** = Claude in Chrome en Edge. Sesiones del 2026-11-19 al 2026-12-14.

Los textos van **tal como se escribieron** (con sus erratas). El enlace privado del proyecto de claude.ai se omitió. Los prompts largos que se pegaron desde [`docs/plan/prompts-fase-2.md`](../docs/plan/prompts-fase-2.md) se indican por referencia, sin copiarlos otra vez. Las instrucciones de control (`pull`, `push`, `commit`) están al final.

## Fase 0: Preparación

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 1 | Conexión del proyecto | CC + Chrome | "Quiero que abras el projecto [enlace del proyecto de claude.ai] con la extension de claude en edge y yo iniciare sesion para que puedas ver los chats y todo lo que tenemos alli. para que empecemos a desarrollar este proyecto" | Se leyeron las instrucciones del proyecto y los dos chats sobre Fabric y GitHub | Memoria local (no versionada) |
| 2 | 0.6 Repositorio (apoyo) | CC | "conecta la carpeta al repositorio: https://github.com/iliquez/Solcomp-Challenge-AI.git y descargua la informacion de forma local" | Carpeta clonada y conectada al repo | Repo `iliquez/Solcomp-Challenge-AI` |
| 3 | Integridad de datos (0.7) | CC | ".\scripts\verificar_hashes.ps1 -Base .\01_Claude_Gastos\01_Claude_Gastos" | 0 de 17 por los saltos de línea (CRLF); con LF, 15 de 15 archivos de datos coinciden | `scripts/verificar_hashes.ps1` (3ed0251) |
| 4 | Validación de la hoja de tareas | CC | "En el project hay un artifact de asignacion de tareas y quiero que la valides y me digas que tengo por hacer" | Validación de 30 tareas y 11 h, y 7 observaciones (0.3 inconsistente, Javier sin tareas, falta de fechas, entre otras) | Hoja de tareas del proyecto |
| 5 | 0.2 Tenant, capacidad y workspace | CC | "ya me conecte con azure_cli, puedes mostrarme la informacion de la suscripcion donde me conecte, enlista los workspace" | Suscripción Azure Sponsorship, 9 workspaces y 5 capacidades | Fabric (sin archivo en el repo) |
| 6 | 0.2 Workspace | CC | "el workspace que utilizaré para este proyecto será el "Control de Gastos"" | Workspace "Control de Gastos" confirmado: 6 integrantes Admin, capacidad de prueba | Fabric |
| 7 | 0.2 / 0.7 Lakehouse | CC | "Sí, créalo" (respuesta a crear el Lakehouse) | Lakehouse `lh_gastos` (esquemas habilitados) | Fabric |
| 8 | 0.7 Subida a OneLake | CC | "los archivos grandes, estan en C:\solcomp\Solcomp-Challenge-AI\01_Claude_Gastos\01_Claude_Gastos, los arcivos grandes no se subiran al repositorio, porque sobrepasa el tamaño permitido en el github, por lo que tomalos de la ubicacion local" | 16 archivos subidos a `Files/raw`; 15 de 15 hashes verificados en OneLake | `evidence/resultados_pruebas/0.7-verificacion-hashes.md` (2f54a54, verificación de Antonio) |
| 9 | 0.5 Prueba de humo (apoyo) | CC | "explicame que es la prueba de humo" | Explicación de la tarea | `evidence/resultados_pruebas/0.5-prueba-de-humo.md` (c286ec2, de Antonio) |
| 10 | Seguimiento de la hoja | CC | "de la fase 0 que actividades estan pendientes y de que responsables" y "de la fase 1 que tareas estan pendientes y quienes son los responsables" | Pendientes por fase y responsable | Hoja de tareas |

## Fase 2: Modelo dimensional

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 11 | 2.1 Perfilado | CC | "Sí, perfilado" (respuesta a empezar el perfilado) | Notebook de perfilado en Spark (1 min 44 s sobre 6.4 M de filas) e informe | `docs/contexto/perfilado.md`, `notebooks/perfilado.ipynb` (ae10630) |
| 12 | 2.2 a 2.7 Contexto y decisiones | CC | Prompt pegado: "Contexto común" (reglas R1 a R10) de `prompts-fase-2.md`. Luego, respuesta a las dudas: "Pegar D1 a D6 aquí" y "Diseño + DDL", y las decisiones D1 a D6 pegadas | Primer diseño de grano, dimensiones y hechos, y DDL probado en Fabric (después reemplazado por el de la fila 13) | Sin commit propio; superado por f197ffe |
| 13 | 2.2 a 2.7 Prompts de la fase | CC | "Quiero continuar con las tareas planificadas:" seguido de los prompts 2.2, 2.3, 2.4, 2.5, 2.6a, 2.6b y 2.7 de `prompts-fase-2.md` | `grano-y-decisiones.md`, `dimensiones.md`, `hechos.md`, `modelo-estrella.md`, `justificacion-modelo.md`, DDL del modelo y tablas de control (probados en Fabric con una segunda ejecución sin cambios) | `docs/arquitectura/`, `fabric/sql/ddl/`, `fabric/sql/control/` (f197ffe) |
| 14 | Revisión del modelo | CC | "Primero revisar" y "dame mas detalle de la duda 6 de dq_rechazos, que se necesita aclarar" | Orden de revisión y explicación de la columna `RegistroOriginal` | — |
| 15 | Ajustes al modelo (comentarios del equipo) | CC | "quiero que modifiques en base a estos comentarios: para las llaves sustitutas usar la nomenclatura nombrellave_sk en lugar de nombrellave_key / renombar "fact_gasto_linea" a "fact_gastos", y la "fact_presupuesto" a "fact_gastos_presupuesto" / los controles deben estar en la silver y no en la gold / Modificar a Camel Case los nombres de las columnas en tablas y tambien a los valores en la data. / tambien te doy las respuestas de las dudas: 1. usa bigint 2. omite el campo total_documento que viene en los archivos, eso se calculará en el modelo semantico 3. incluir campos de fecha_vencimiento y fecha_actualizacion pero no relacionar con dimension de fechas 4. esquema de control en capa silver 5. en la dimension de fecha la llave se debe llamar solo "fecha" 6. esta bien el campo adicional 7. el usuario debe estar como parametro en los notebook, si el parametro esta vacio, colocarle por default trusted-service-user 8. esta bien que el campo familia_id este como null cuando no venga la información". Decisiones por respuesta: columnas en "PascalCase", llaves como "SucursalSk" y valores "Solo dominios" | Modelo con columnas en PascalCase, llaves `Sk`, hechos renombrados, control en `silver`, `total_documento` omitido y parámetro `USUARIO` | `docs/arquitectura/`, `fabric/sql/` (f197ffe) |
| 16 | 2.2 a 2.7 Cierre y preparación de Fabric | CC | "marca como completadas las tareas 2.2 a la 2.7, ya que estas tareas se realizaron en conjunto con todo el equipo. prepara todo en fabric para comenzar la tarea 3.1" | Tareas marcadas en la hoja; scripts en `Files/scripts` y notebook `nb_crear_modelo` sin ejecutar | Hoja de tareas; Fabric |

## Fase 3: Cargas y calidad

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 17 | 3.1 Capas | CC | "Todavía no" (a ejecutar `nb_crear_modelo` antes de decidir) y luego: "te doy mis comentarios de los dos puntos: 1. vamos a utilizar solo LakeHouse, no vamos a crear ningun WareHouse, 2. la campa bronce debe tener el prefijo de stg_, tambien un prefijo del origen de datos (file, nombre db, etc.) y el nombre de la tabla debe ser en base al nombre de la fuente (con pascal case). con esto ya puedemos comenzar con la tarea 3.1" | Esquemas `bronze`, `silver` y `gold` creados; silver con 3 tablas de control; gold con 7 dimensiones y 2 hechos | `fabric/sql/bronze/`, `docs/arquitectura/capas-y-nomenclatura.md` (d9a8c93) |
| 18 | 3.1 Nomenclatura de bronce | CC | "tengo una duda con las tablas stg_file_documentos y stg_File_documentos, podrias ampliar lo que hiciste con estas tablas", "deja stg_file_Documentos" y, tras el hallazgo de las minúsculas, "snake_case (recomendado)" | Regla `stg_<origen>_<nombre_fuente>` en minúsculas y snake_case; función `nombre_staging` corregida | `docs/arquitectura/capas-y-nomenclatura.md`, `notebooks/carga_catalogos.py` (4b7205d) |
| 19 | 3.1 Cierre | CC | "marca la 3.1 como hecha" | Tarea marcada en la hoja | Hoja de tareas |
| 20 | 3.2 Carga de catálogos (ejecución) | CC | "Sí, ejecútala" (respuesta a ejecutar el notebook de Ismael en Fabric) | 5 lotes `Exitoso`, dimensiones con su -1 y 0 rechazos; repetir no cambia nada | `notebooks/carga_catalogos.py` (edbcc65, de Ismael); control en `silver.etl_lote` |
| 21 | 3.2 Revisión | CC | "la 3.2 esta finalizada?" y "antes de marcarla, quiero revisar un tema, dentro de la capa bronce, solo veo 5 tablas, faltan las tablas que recibiran los documentos, los documentos por linea y el presupuesto, esto en que etapa lo cubriremos?" | Estado de la 3.2 y aclaración de que las 3 tablas restantes las crea la 3.3 | Hoja de tareas |
| 22 | 3.2 / 3.3 Cierre y arranque | CC | "marca la tarea 3.2 como hecha y comencemos con la tarea 3.3" | 3.2 marcada; notebook de carga inicial escrito y ejecutado: 4,900,000 líneas y 50,400 filas de presupuesto, base neta vigente de 5,287,281,810.78 GTQ igual al perfilado, 0 rechazos | `notebooks/carga_inicial.py` (16e3e39) |
| 23 | 3.4 Reglas de cálculo (revisión) | CC | "la tarea 3.4 ya esta hecha?" | Verificación: prueba en Python con 0 diferencias en 5 M de líneas y uso real en la 3.3 | `notebooks/reglas_calculo.py`, `tests/test_reglas_calculo.py` (edbcc65, de Ismael) |
| 24 | 3.3 Cierre | CC | "marca la 3.3 como hecha" | Tarea marcada; ya terminó todas sus tareas como responsable | Hoja de tareas |
| 25 | 0.8 Bitácora y evidencia | CC | "Puedes agregar el listado de prompts que he usado en cada etapa del proyecto, indicando cada tarea, esto para la bitacora y la evidencia." | Este documento y las filas de Gerson actualizadas en la bitácora | `evidence/prompts-gerson.md`, `evidence/bitacora-ia.md` |

## Seguimiento de la Fase 3 y planificación (2026-12-04)

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 26 | 3.3 Tiempos reales | CC | "agrega los tiempos de la carga inicial a la hoja de evidencia" | Tiempos de `silver.etl_ejecucion`: 13.9, 14.0 y 12.2 s a bronce; 65.3 s a `fact_gastos`; 14.5 s a presupuesto; 3 min 19 s del notebook | `evidence/hoja-evidencia.md` (7f0ea5f) |
| 27 | Planificación de las Fases 4 a 8 | CC | "Quiero que actualices el artefacto de la planificacion, agregando las tareas faltantes de las fases que aun no se han incluido, genera responsables en base a los perfiles" | 30 tareas nuevas (Fases 4 a 8, 17 h) con responsable y apoyo por perfil, y el resumen actualizado | Hoja de tareas del proyecto |
| 28 | Reparto sin Javier | CC | "en la planificación no tomes en cuenta a Javier para distribuir tareas." | Pestaña de Javier retirada y sus tareas repartidas entre los otros 5 (de 5.25 a 5.75 h cada uno) | Hoja de tareas del proyecto |

## Fase 4: Carga incremental y pruebas 2 y 3 (2026-12-07)

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 29 | 4.1 Carga incremental | CC | "Quiero continuar con la tarea 4.1" | `02_incremental` cargado con el notebook de carga (`LOTE = 02_incremental`): +25,000 documentos y +100,000 líneas (5,000,000 en total), 0 rechazos y controles 3.5 sin fallas. El bronce del incremental se agrega en vez de reemplazarse | `evidence/resultados_pruebas/4.1-carga-incremental.md`, `notebooks/carga_inicial.py` (f66f5a3) |
| 30 | Recopilatorio del contexto | CC | "quiero que hagas un archivo recopilatorio del contexto y lo subas al repocitorio" | Resumen del reto, equipo, estado por fase, entorno de Fabric, decisiones, cifras, hallazgos, runbook y pendientes | `docs/contexto/recopilatorio-contexto.md` (0532d4b) |
| 31 | 4.1 Cierre | CC | "marca la 4.1 como hecha" | Tarea marcada en la hoja | Hoja de tareas |
| 32 | 4.1 Tiempos reales | CC | "traslada los tiempos de la carga incremental a la hoja de evidencia" | 7.5 y 6.7 s a bronce; 42.9 s del `MERGE` a `fact_gastos`; 2 min 0 s del notebook | `evidence/hoja-evidencia.md` (35d6531) |
| 33 | `OPTIMIZE` antes de la 4.3 | CC | "nos habias sugerido hacer optimize, en que momento recomiendas realizarlo?" y después "Sí, ejecútalo y registra los resultados" | Recomendación: antes de repetir el incremental. Ejecutado en Fabric: `fact_gastos` de 400 a 24 archivos y `fact_gastos_presupuesto` de 200 a 1, sin cambio en los datos | `evidence/resultados_pruebas/4.3-optimize-previo.md`, `notebooks/optimizar_gold.py` (fed8f26) |
| 34 | 4.3 Repetir el incremental | CC | "Quiero continuar con la tarea 4.3" | Segunda corrida omitida por el SHA-256; 0 diferencias en conteos, totales, huella y controles | `evidence/resultados_pruebas/4.3-repetir-incremental.md` (147a478) |
| 35 | 4.2 y 4.3 Cierre | CC | "marca la 4.2 y la 4.3 como hecha" | 4.2 (de Antonio, apoyo de Gerson) y 4.3 marcadas en la hoja | Hoja de tareas |

## Fase 5: Tablero (2026-12-09)

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 36 | 5.4 Página 2 del tablero (diseño) | CC | "Quiero continuar con la tarea 5.4" | Consulta en SQL de la concentración de proveedores (los 10 mayores suman 0.57 %) y propuesta de diseño con medidas nuevas | — |
| 37 | 5.4 Página 2 del tablero (construcción) | CC | "Aprobar y construir" (respuesta a la propuesta de diseño) | 9 medidas nuevas en el modelo publicado y la página "Proveedores y cambio tras el incremental" publicada; verificación DAX contra SQL sin diferencias en 328 filas | `evidence/resultados_pruebas/5.4-pagina-2-tablero.md`, `powerbi/verificacion/pagina2.dax`, `fabric/sql/metricas/04_verificacion_pagina2.sql` (7841f9f) |
| 38 | 5.4 Validación PBIR | CC | "verifica la validacion de la pagina 2, ya que ya esta instalado node.js y la herramienta de reportes" | `powerbi-report-author validate` sobre el reporte: 0 errores y 0 advertencias en 6.4 s | `evidence/resultados_pruebas/5.4-pagina-2-tablero.md` (bbf264c) |
| 39 | 5.4 Cierre | CC | "marca la 5.4 como hecha" | 5.4 marcada en las pestañas de Antonio (responsable) y Gerson (apoyo) | Hoja de tareas |
| 40 | Bitácora y evidencia | CC | "Puedes agregar el listado de prompts que he usado en cada etapa del proyecto, indicando cada tarea, esto para la bitacora y la evidencia." | Filas 26 a 40 de este documento y filas de Gerson de las Fases 4 y 5 en la bitácora | `evidence/prompts-gerson.md`, `evidence/bitacora-ia.md` |

## Historial y verificación del tablero (2026-12-09 y 2026-12-10)

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 41 | Historial de la sesión | CC | Texto pegado: "Quiero que puedas extraer el historial de chats de esta sesion en un archivo .md / El formato debe de ser el siguiente / mis mensajes llevaran como encabezado mi nombre seguido del mensaje que hice / tus mensajes llevaran como encabezado Claude seguido de tu respuesta / Remplaza el archivo que esta en evidencias". Después, a la pregunta de en qué archivo: "Nuevo prompt-gerson.md" | Historial exportado sin tocar el de Antonio | `evidence/prompt-gerson.md` (46f84a9) |
| 42 | Verificación de la página 2 | CC | "verifica la pagina 2 con verificar_tablero" | Sin diferencias, pero cubría 5 de las 15 medidas de la página rediseñada "Gasto de Proveedores" | — |
| 43 | Ampliación de la página 2 | CC | "Sí, ampliarla" | Curva de Pareto y textos de apoyo agregados: 429 filas, 0 diferencias; la prueba de control detectó 101 | `5.4-pagina-2-tablero.md`, `pagina2.dax` (b012764) |
| 44 | Verificación de la página 1 | CC | "verifica la pagina 1 con verificar_tablero" | Sin diferencias, pero cubría 5 de las 22 medidas de "Desviaciones del presupuesto" | — |
| 45 | Ampliación de la página 1 | CC | "Sí, ampliarla" | 13 de 14 comparaciones OK; FALLA en "Partidas a revisar": la tendencia usaba 2 meses y la prioridad contaba 122 partidas | `5.8-verificacion-ampliada-pagina-1.md` |
| 46 | Corrección de las medidas de prioridad | CC | "Sí, aplicarla" | 3 medidas corregidas en el modelo publicado; páginas 1 y 2 sin diferencias | `5.8-verificacion-ampliada-pagina-1.md`, `Medidas.tmdl` (68605df) |
| 47 | Verificación de las páginas 3 a 5 | CC | "verifica la pagina 3, 4 y 5 del tablero" | "Qué cambió con el incremental", "Observaciones" y el tooltip: 635 filas, 0 diferencias | `5.8-verificacion-paginas-3-a-5.md` (3402e73) |
| 48 | Seguimiento | CC | "que esta pendiente?" | Pendientes por responsable: Fases 7 y 8 y consolidaciones | Hoja de tareas |

## Fase 7: Consulta con IA (2026-12-11)

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 49 | 7.1 Capacidad de Fabric | CC | "Sí, la 7.1" | La capacidad de prueba no admite Copilot ni Data agent; `solcomp` es F8 e inactiva | — |
| 50 | 7.1 Aclaración | CC | "no entiendo el punto 71., todo el proyecto se trabajo en un Trial de Fabric, todo se realizo con Claude y un repositorio en Github, cual es el fin de la tarea 7.1?" | Explicación: la tarea venía del plan original con la IA de Fabric; se recomendó cerrarla con una decisión de una línea | — |
| 51 | 7.1 Cierre | CC | "sí, redúcelo y marca la 7.1 como hecha" | Decisión: la consulta con IA se hace con Claude sobre consultas agregadas | `docs/arquitectura/capacidad-consulta-ia.md` (b408463) |
| 52 | Seguimiento | CC | "que esta pendiente de la fase 7?" | 7.2 a 7.4 y 7.E pendientes | Hoja de tareas |
| 53 | Reasignación | CC | "voy a tomar como responsable las tareas de la 7.2 a la 7.4" | Gerson responsable de la 7.2 a la 7.4; Marcela e Ismael como apoyo | Hoja de tareas |
| 54 | 7.2 Consultas agregadas | CC | "Sí, la 7.2" | 5 consultas T-SQL, una por pregunta, que coinciden con el tablero | `fabric/sql/consultas/` (e403593) |
| 55 | 7.3 Consulta con IA | CC | "Quiero continuar con la tarea 7.3" | Herramienta `consultar_ia.ps1`, skill `consulta-gastos` y las 5 preguntas respondidas con su fuente | `7.3-consulta-ia.md` (6a7f30d) |
| 56 | 7.3 Alcance | CC | "Nos recomiendas hacer una aplicación, para poder usar esta skill, para tener un agente como se planteaba originalmente en la 7.1?" y después "Sí, cerrar la 7.3" | Recomendación: no hacer una aplicación aparte; la skill cumple lo que pide el reto | — |
| 57 | 7.4 Verificación de la IA | CC | "Sí, la 7.4" | 10 de 10 resultados iguales al modelo y 43 de 43 cifras citadas correctas | `7.4-verificacion-consulta-ia.md` (6431d55) |

## Fase 8: Agente de seguimiento y prueba 5 (2026-12-11)

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 58 | Reasignación | CC | "quiero tomar la responsabilidad de las tareas 8.1, 8.2 y 8.3" | Gerson responsable de la 8.1 a la 8.3; Marcela e Ismael como apoyo | Hoja de tareas |
| 59 | 8.1 Diseño del agente | CC | "Sí, la 8.1" | Herramienta de solo lectura con 7 reglas de alerta y skill para el resumen | `docs/arquitectura/agente-seguimiento.md` (a4b2d43) |
| 60 | 8.2 Agente de seguimiento | CC | "Sí, la 8.2" | `agente_cargas.ps1` y skill `agente-cargas`; las 7 reglas probadas con una foto simulada | `8.2-agente-seguimiento.md` (a73e68c) |
| 61 | 8.3 Fallo controlado (prueba 5) | CC | "Sí, la 8.3" | Alertas R6 (prueba de calidad) y R1 (carga fallida) en Fabric; gold y bronce sin cambios; notebook aislado `nb_carga_prueba` | `8.3-fallo-controlado.md` (bde57db) |

## Seguimiento final (2026-12-14)

| # | Tarea | Herramienta | Prompt | Resultado | Evidencia |
|---|---|---|---|---|---|
| 62 | Seguimiento | CC | "que esta pendiente?" | Quedan 8.5, 8.7 y las consolidaciones 4.E a 8.E; inconsistencias en la hoja | Hoja de tareas |
| 63 | Bitácora y evidencia | CC | "Sí, actualizar" (a la propuesta de actualizar los prompts y el historial) | Prompts 41 a 63, filas de Gerson de las Fases 5 a 8 en la bitácora e historial regenerado | `evidence/prompts-gerson.md`, `evidence/bitacora-ia.md`, `evidence/prompt-gerson.md` |

## Instrucciones de control (git y revisión)

Se repitieron varias veces durante el proyecto; no producen un entregable propio.

| Instrucción | Para qué |
|---|---|
| "has pull del repositorio", "pull", "haz un pull" | Traer los cambios del equipo antes de seguir (también antes de las tareas 4.x y 5.x) |
| "Confirma los cambios del árbol de trabajo con un mensaje razonable.", "Haz commit de los cambios de la 3.1", "Haz commit de los cambios del árbol de trabajo con un mensaje adecuado." | Commits `ae10630`, `f197ffe`, `d9a8c93`, `4b7205d` y `16e3e39` |
| "Sí, push" | Subir cada commit a `origin/main` |
| "Sí, cúsbelos", "Sí, commit y push" (botones de cierre de cada tarea) | Commits `7f0ea5f`, `0532d4b`, `f66f5a3`, `35d6531`, `fed8f26`, `147a478`, `7841f9f` y `bbf264c`, cada uno subido a `origin/main` |
| "Sí, commit y push", "Sí, ambas" (commit, push y marcar la tarea como hecha en la hoja) | Commits `118bdb2`, `46f84a9`, `b012764`, `68605df`, `3402e73`, `b408463`, `e403593`, `6a7f30d`, `6431d55`, `a4b2d43`, `a73e68c` y `bde57db`, cada uno subido a `origin/main` |
