# Prompts de Gerson Cifuentes por tarea

Complementa la [bitácora de IA](bitacora-ia.md) y la [hoja de evidencia](hoja-evidencia.md). Rol: ingeniería de datos (líder). Herramienta: **CC** = Claude Code (desktop); **Chrome** = Claude in Chrome en Edge. Sesiones del 2026-11-19 al 2026-12-04.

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

## Instrucciones de control (git y revisión)

Se repitieron varias veces durante el proyecto; no producen un entregable propio.

| Instrucción | Para qué |
|---|---|
| "has pull del repositorio", "pull", "haz un pull" | Traer los cambios del equipo antes de seguir |
| "Confirma los cambios del árbol de trabajo con un mensaje razonable.", "Haz commit de los cambios de la 3.1", "Haz commit de los cambios del árbol de trabajo con un mensaje adecuado." | Commits `ae10630`, `f197ffe`, `d9a8c93`, `4b7205d` y `16e3e39` |
| "Sí, push" | Subir cada commit a `origin/main` |
