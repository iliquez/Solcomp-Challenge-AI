# Bitácora de uso de IA — Equipo Claude

Tareas 0.8 (creación), 1.E (Fase 1) y 2.E (Fase 2). Responsable: Mirna Arbaiza · Apoyo: Marcela Ambrosio.
Regla del reto: todo entregable y toda corrección se genera con IA y deja evidencia. Cada fila apunta al archivo del repo y al commit que la respalda.

Cómo mantenerla: al terminar una tarea, agregar una fila con el prompt (resumido, sin secretos ni tokens), la herramienta, el resultado y el commit. Las filas con prompt entre comillas son textuales (de la evidencia del repo, del historial de Claude Code o de la conversación del proyecto en claude.ai). Las marcadas *reconstruido* salen del historial de git y deben completarse con el prompt real por quien lo ejecutó.

Herramientas: **CC** = Claude Code (desktop o terminal) · **Web** = claude.ai (proyecto "Solcomp Challenge") · **Chrome** = Claude in Chrome.

Los prompts de Gerson Cifuentes, textuales y por tarea (Fases 0 a 8), están en [`prompts-gerson.md`](prompts-gerson.md); las filas de Gerson de esta bitácora los resumen.

## Fase 0 — Preparación

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 0.5 Prueba de humo | Antonio | CC | Pidió verificar sus tareas 0.3 y 0.4; Claude propuso la prueba de humo y Antonio respondió: "Sí, hazla" (listar items del workspace y `SELECT 1` en el endpoint SQL) | Ambas pruebas pasaron | `evidence/resultados_pruebas/0.5-prueba-de-humo.md` (c286ec2) |
| 0.7 Carga a OneLake | Antonio | CC | Antonio pidió continuar con la 0.7 tras subir la evidencia de la 0.5; Claude comparó el SHA-256 de cada archivo en OneLake contra el manifiesto | Hashes coinciden con el manifiesto | `evidence/resultados_pruebas/0.7-verificacion-hashes.md` (2f54a54) |
| 0.6 Repositorio | Ismael | CC | Crear repo y estructura de carpetas; hook SessionStart de sincronización | Repo, `CLAUDE.md`, `.claude/settings.json` | c2e6cd3 |
| Conexión del proyecto y del repositorio | Gerson | CC + Chrome | Abrir el proyecto de claude.ai con Claude in Chrome en Edge; conectar la carpeta local al repositorio y descargar la información | Contexto del reto leído; carpeta clonada | `prompts-gerson.md` (prompts 1 y 2) |
| 0.2 Tenant, capacidad y workspace | Gerson | CC | Mostrar la suscripción de Azure y listar los workspaces; usar "Control de Gastos" y crear el Lakehouse | Workspace con 6 Admin y capacidad de prueba; Lakehouse `lh_gastos` | `prompts-gerson.md` (prompts 5 a 7); Fabric |
| 0.7 Carga a OneLake | Gerson | CC | Tomar los CSV grandes de la carpeta local (no caben en GitHub), subirlos a `lh_gastos` y verificar los hashes contra el manifiesto | 16 archivos en `Files/raw`; 15 de 15 hashes coinciden | `prompts-gerson.md` (prompts 3 y 8); `evidence/resultados_pruebas/0.7-verificacion-hashes.md` (2f54a54) |

## Fase 1 — Lectura y planeación

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| Conexión del proyecto | Marcela | CC + Chrome | "Quiero que abras el proyecto de claude.ai con la extensión de Claude en Chrome [...] para que podamos ver los chats y todo lo que tenemos allí y empecemos a desarrollar este proyecto" | Contexto del reto resumido localmente | memoria local (no versionada) |
| Integridad de datos | Marcela | CC | "verifica los hashes SHA-256 contra el manifiesto" | 17 de 17 archivos coinciden | `scripts/verificar_hashes.ps1` (3ed0251) |
| 1.1 Lectura guiada | Marcela | CC | "Sí, empieza" (tras validar la hoja de tareas y listar sus pendientes); Claude leyó LEEME, DICCIONARIO y MANIFIESTO, verificó las reglas contra los CSV y listó supuestos | Reglas verificadas con 0 diferencias; 6 supuestos | `docs/contexto/hallazgos.md` (d7a5ae9) |
| 1.2 Matriz de requisitos | Marcela | CC | "Marca 1.1 y 1.2 como Hechas, y avanza con el 1.3"; Claude cruzó preguntas de negocio, datos, entregables y responsables | Matriz con brechas de la hoja de tareas | `docs/plan/matriz-requisitos.md` (d7a5ae9) |
| 1.3 Alcance y exclusiones | Marcela (apoyo de Mirna) | CC | "Marca 1.1 y 1.2 como Hechas, y avanza con el 1.3"; Claude redactó alcance, entregables, exclusiones y supuestos | Borrador para la propuesta | `docs/comercial/alcance-y-exclusiones.md` (275e504) |
| Validación de tareas | Marcela | CC + Chrome | "En el project hay un artifact de asignación de tareas y quiero que la valides y me digas qué tengo por hacer" | Hoja actualizada (1.1 a 1.3 en Hecha) | hoja de tareas del proyecto |
| Validación de la hoja de tareas | Gerson | CC | Validar el artifact de asignación de tareas y decir qué le toca; después, pendientes por fase y responsable | 7 observaciones (0.3 inconsistente, Javier sin tareas, sin fechas, entre otras) y pendientes de las Fases 0 y 1 | `prompts-gerson.md` (prompts 4 y 10); hoja de tareas |

## Conversaciones del proyecto en claude.ai (Web)

Conversaciones del proyecto "Solcomp Challenge" visibles desde la cuenta de Marcela (2026-12-04). Es la única que aparece: las de otros integrantes no se ven desde esta cuenta; pasar su transcript para agregarlas.

| Fecha | Quién | Conversación | Prompt | Resultado | Enlace |
|---|---|---|---|---|---|
| 2026-11-19 | Marcela | Análisis de hash y semilla en requerimientos | "puedes analizar el documento de requerimientos e indicarme cómo podríamos abordar la parte del hash del archivo y si hay algo que pueda deducir que debemos evaluar la semilla" | Verificar el hash antes de cargar (primera compuerta); tabla de control de lotes; idempotencia en dos capas (hash de archivo + MERGE por clave natural); leer conteos del manifiesto en vez de fijarlos en el código; la semilla no es un requisito evaluable | https://claude.ai/chat/4d8f2d0b-d29e-40d4-8c20-e66378e56d83 |

## Fase 2 — Modelo dimensional

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 2.1 Perfilado | Gerson | CC | Perfilar los 5 M de líneas (reglas, nulos, rangos) | Informe y notebook | `docs/contexto/perfilado.md`, `notebooks/perfilado.ipynb` (ae10630); prompt 11 de `prompts-gerson.md` |
| Prompts de la fase | Ismael | CC | Definir decisiones D1 a D6 y un prompt por tarea con contexto común | Guía de prompts | `docs/plan/prompts-fase-2.md` (edbcc65) |
| 2.2 a 2.4, 2.6b | Gerson | CC | Contexto común y decisiones D1 a D6 de `prompts-fase-2.md`, y después los prompts de las tareas 2.2 a 2.7 pegados en una sola sesión | Grano, dimensiones, hechos y justificación | `docs/arquitectura/` (f197ffe); prompts 12 y 13 de `prompts-gerson.md` |
| Ajustes al modelo | Gerson | CC | Aplicar los comentarios del equipo: llaves `Sk`, hechos `fact_gastos` y `fact_gastos_presupuesto`, controles en silver, columnas y valores en PascalCase; respuestas a 8 dudas (BIGINT, `total_documento` omitido, parámetro `USUARIO`, entre otras) | Modelo y scripts actualizados y probados en Fabric | `docs/arquitectura/`, `fabric/sql/` (f197ffe); prompts 14 a 16 de `prompts-gerson.md` |
| 2.6a Diagrama | Antonio | CC | Rehacer el diagrama estrella como bosquejo visual al estilo de la vista de modelo de Power BI (sin crear el modelo en Fabric). Dimensiones en una fila arriba y hechos apilados a la izquierda. Conexiones con cajas `1` y `*` y flecha del filtro, por el lado derecho. Nombres de tabla en una línea. Guardar como SVG y reemplazar el Mermaid | `modelo-estrella.svg` y `modelo-estrella.md` actualizados | `docs/arquitectura/modelo-estrella.svg` (aa5c10f) |
| 2.5 y 2.7 Control y DDL | Ismael, Gerson | CC | Tablas de control (`etl_lote`, `etl_ejecucion`, `dq_rechazos`) y DDL del modelo en el Lakehouse, idempotentes; probados en un Lakehouse vacío y con una segunda ejecución sin cambios | Scripts SQL/PySpark y ejecutor | `fabric/sql/` (f197ffe); prompt 13 de `prompts-gerson.md` |

## Fase 3 — Cargas y calidad

Filas armadas desde los commits y la evidencia del repo (a 2026-12-04). Los prompts reales de las filas *reconstruido* se completan con los transcripts de cada sesión.

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 3.1 Capas | Gerson | CC | Solo Lakehouse (sin Warehouse); bronce con prefijo `stg_`, prefijo del origen y nombre de la fuente. Luego, aclarar `stg_file_Documentos` y pasar a snake_case en minúsculas porque Spark guarda los nombres de tabla en minúsculas | Esquemas `bronze`, `silver` y `gold` creados en Fabric; guía de nomenclatura | `fabric/sql/bronze/`, `docs/arquitectura/capas-y-nomenclatura.md` (d9a8c93, 4b7205d); prompts 17 a 19 de `prompts-gerson.md` |
| 3.2 Carga de catálogos | Ismael *(reconstruido)* | CC | Cargar los 5 catálogos a las dimensiones | Notebook de carga | `notebooks/carga_catalogos.py` (edbcc65) |
| 3.2 Ejecución en Fabric | Gerson | CC | Ejecutar el notebook de Ismael en Fabric y revisar si la tarea está finalizada y por qué bronce solo tiene 5 tablas | 5 lotes `Exitoso` (10, 12, 120, 2,000 y 120 filas), dimensiones con su -1, 0 rechazos y repetir no cambia nada; las demás tablas de bronce las crea la 3.3 | `silver.etl_lote` y `silver.etl_ejecucion`; prompts 20 y 21 de `prompts-gerson.md` |
| 3.4 Reglas de cálculo | Ismael *(reconstruido)* | CC | Función HALF_UP de `base_neta`, `impuesto` y `total_linea`, sin excepción de inventario; prueba contra los dos lotes | Función Spark, referencia en Python y prueba | `notebooks/reglas_calculo.py`, `tests/test_reglas_calculo.py` (edbcc65). Revisión de apoyo de Marcela (2026-12-01): aprobada sin cambios |
| 3.3 Carga inicial | Gerson | CC | Comenzar la 3.3: CSV de `01_inicial` a bronce y a `fact_gastos` / `fact_gastos_presupuesto` con MERGE, reglas de 3.4, llaves sustitutas y registro en tablas de control | Notebook de carga inicial: 4,900,000 líneas y 50,400 filas de presupuesto, base neta vigente de 5,287,281,810.78 GTQ igual al perfilado, 0 rechazos; una segunda ejecución no cambia nada | `notebooks/carga_inicial.py` (16e3e39); prompts 22 y 24 de `prompts-gerson.md` |
| 3.5 Controles de calidad | Antonio | CC | "Comencemos con mi siguiente tarea que es la 3.5". Claude leyó la hoja de tareas, la carga, los DDL, el perfilado, el LEEME y el manifiesto; escribió cuatro consultas T-SQL de solo lectura (conteo y hash, 4 líneas por documento, suma de totales, huérfanos y unicidad), las ejecutó y forzó cada control para comprobar que detecta fallas | 0 diferencias en los 4 controles; corrida completa en 21.8 s sobre 4.9 M de líneas | `fabric/sql/calidad/`, `scripts/ejecutar_calidad.ps1`, `evidence/resultados_pruebas/3.5-controles-de-calidad.md` (3f159e4) |
| 3.6 Métricas de referencia | Antonio | CC | "Continuemos con la tarea 3.6". Claude generó la línea base de la carga inicial (conteos, gasto por estado y totales) como consulta T-SQL y la ejecutó con `scripts/ejecutar_calidad.ps1 -Carpeta metricas` (11.2 s) | Línea base para las pruebas 1 y 2 | `fabric/sql/metricas/01_metricas_referencia.sql`, `evidence/resultados_pruebas/3.6-metricas-de-referencia.md` (57508ba) |
| 3.4 Validación de las reglas | Marcela (apoyo) | CC | "sí, revisa reglas_calculo.py"; después "no apliques ningun ajuste y dalo por aprobado" | Reglas aprobadas sin cambios; la hoja registra "Listo" en la 3.4 | `notebooks/reglas_calculo.py` (edbcc65) |
| 3.4 Revisión de estado | Gerson | CC | Preguntar si la 3.4 está hecha; revisar la hoja, el repo y correr la prueba | Prueba en Python con 0 diferencias en 5 M de líneas; uso real en la 3.3 | `prompts-gerson.md` (prompt 23) |
| 0.8, 1.E, 2.E Bitácoras | Marcela | CC | "puedes iniciar la construcción de la parte de las bitacoras que tengo a mi cargo seria el 0.8, el 1.E y 2.E"; después "si registra las bitacoras con los commits realizados, luego te daré transcripts de las sesiones para que complementes las bitacoras" y "actualiza los archivos de bitacora de todo el equipo tomando de base los prompts de las conversaciones del proyecto" | Este documento y `hoja-evidencia.md` | c4596ac y commit posterior |
| 0.8 Prompts de Gerson | Gerson | CC | Agregar el listado de prompts usados en cada etapa, por tarea, para la bitácora y la evidencia | `prompts-gerson.md` y filas de Gerson sin la marca *reconstruido* | `evidence/prompts-gerson.md` (prompt 25) |

## Fase 4 — Carga incremental y pruebas 2 y 3

Filas de Gerson (prompts 26 a 35 de [`prompts-gerson.md`](prompts-gerson.md)); las de los demás integrantes se agregan con sus transcripts.

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 3.3 Tiempos reales | Gerson | CC | Agregar los tiempos de la carga inicial a la hoja de evidencia | Tiempos de `silver.etl_ejecucion` por proceso y del notebook | `hoja-evidencia.md` (7f0ea5f); prompt 26 |
| Planificación de las Fases 4 a 8 | Gerson | CC | Agregar a la hoja las tareas de las fases faltantes con responsables por perfil; después, repartirlas sin Javier | 30 tareas nuevas (17 h); reparto entre 5 integrantes | Hoja de tareas; prompts 27 y 28 |
| 4.1 Carga incremental | Gerson | CC | Continuar con la 4.1: cargar `02_incremental`, correr los controles y registrar conteos y tiempos | +25,000 documentos y +100,000 líneas, 0 rechazos, controles sin fallas | `resultados_pruebas/4.1-carga-incremental.md` (f66f5a3); prompts 29 y 32 |
| Recopilatorio del contexto | Gerson | CC | Hacer un archivo recopilatorio del contexto del proyecto y subirlo al repositorio | Resumen del reto, estado, decisiones, hallazgos y runbook | `docs/contexto/recopilatorio-contexto.md` (0532d4b); prompt 30 |
| `OPTIMIZE` de los hechos | Gerson | CC | Preguntar cuándo hacer el `OPTIMIZE` sugerido; ejecutarlo y registrar resultados | `fact_gastos` de 400 a 24 archivos; consultas de control más rápidas; datos sin cambio | `resultados_pruebas/4.3-optimize-previo.md` (fed8f26); prompt 33 |
| 4.3 Repetir el incremental | Gerson | CC | Continuar con la 4.3: repetir el lote y comprobar que nada cambia | Lote omitido por su SHA-256; 0 diferencias | `resultados_pruebas/4.3-repetir-incremental.md` (147a478); prompt 34 |

## Fase 5 — Tablero

Filas de Gerson (prompts 36 a 40 de [`prompts-gerson.md`](prompts-gerson.md)); las de Antonio (5.1 a 5.3, 5.5 a 5.7) están en su evidencia y se agregan aquí con su transcript.

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 5.4 Página 2 del tablero | Gerson (apoyo; responsable Antonio) | CC | Continuar con la 5.4; aprobar la propuesta de diseño y construir | 9 medidas nuevas y página "Proveedores y cambio tras el incremental" publicada; DAX contra SQL sin diferencias | `resultados_pruebas/5.4-pagina-2-tablero.md` (7841f9f); prompts 36 y 37 |
| 5.4 Validación PBIR | Gerson | CC | Validar la página 2 con la CLI de reportes ya instalada | 0 errores y 0 advertencias | `resultados_pruebas/5.4-pagina-2-tablero.md` (bbf264c); prompt 38 |
| 0.8 Prompts de Gerson (Fases 4 y 5) | Gerson | CC | Agregar el listado de prompts por etapa y tarea a la bitácora y la evidencia | Prompts 26 a 40 y estas filas | `evidence/prompts-gerson.md`; prompt 40 |
| 5.5 y 5.8 Verificación ampliada del tablero | Gerson | CC | Verificar cada página con `verificar_tablero` y ampliar la verificación a todas sus medidas; aplicar la corrección propuesta | Las 5 páginas con todas sus medidas verificadas contra SQL; se encontraron y corrigieron 2 errores en las medidas de prioridad (tendencia de 2 meses y 122 partidas) | `5.8-verificacion-ampliada-pagina-1.md`, `5.8-verificacion-paginas-3-a-5.md`, `5.4-pagina-2-tablero.md` (b012764, 68605df, 3402e73); prompts 42 a 47 |
| 0.8 Historial de la sesión | Gerson | CC | Exportar el historial de la sesión con Claude en Markdown, con encabezados por autor | Historial completo de Gerson, junto al de Antonio | `evidence/prompt-gerson.md` (46f84a9); prompt 41 |
| 5.8 Revisión del tablero contra las 5 preguntas | Antonio | CC | Analizar las páginas "Desviaciones del presupuesto" y "Gasto de proveedores" con `finance:variance-analysis` contra las 5 preguntas del documento de requerimientos y dar sugerencias; después, "vámonos punto por punto" | Tabla de cobertura por pregunta y lista de mejoras que se hicieron una por una | `resultados_pruebas/5.8-respuestas-a-las-5-preguntas.md` (90b3456, 0d99300, 0d6cfec) |
| 5.8 Preguntas 1 y 2 | Antonio | CC | Selector sucursal/familia en celeste; medida de aporte a la desviación y mapa de calor (validado contra T-SQL, dos decimales, degradado más fuerte); tarjetas de conclusión dinámica; evolución 2024–2026 por región | Parámetro de campos, medida de aporte, mapa de calor con 0.0005 pp de diferencia máxima, dos conclusiones y gráfica por región | `5.8-respuestas-a-las-5-preguntas.md`; `fabric/sql/metricas/05_verificacion_mapa_calor.sql` (ffd292b, 90b3456) |
| 5.8 Pregunta 3 | Antonio | CC | Evaluar la página de proveedores; Top 15 desde cero; "el Pareto no se ve como un Pareto normal"; barras en quetzales; línea y color al 80 %; conclusión en lenguaje sencillo; textos de apoyo en los indicadores con el formato de la primera pestaña | Pareto de 100 grupos de proveedores con línea del 80 %, conclusión dinámica e indicadores contra un reparto parejo | `5.8-respuestas-a-las-5-preguntas.md` (90b3456, 0d6cfec) |
| 5.8 Pregunta 4 | Antonio | CC | Usar el promedio de las tres posiciones como prioridad de las partidas; ampliar el canvas para que se vea bien | Prioridad, tendencia reciente y razón en texto; tabla ordenada por prioridad | `5.8-respuestas-a-las-5-preguntas.md` (0d99300) |
| 5.8 Pregunta 5 | Antonio | CC | "Analiza si es mejor hacer una página solo para lo que cambió con la carga incremental"; armar la página y mover lo del incremental | Página nueva "Qué cambió con el incremental" con descomposición volumen/ticket (93 % / 7 %) y reparto por sucursal; quinto icono de navegación | `5.8-respuestas-a-las-5-preguntas.md` (0d6cfec) |

## Fase 6 — Observaciones

Filas de Antonio (6.3); las de Ismael (6.1 y 6.2) y Mirna (6.4) se agregan con sus transcripts.

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 6.3 Observaciones en el tablero | Antonio | CC | "Vamos con la 6.3, cómo hacemos para que la app exponga la BD"; crear el acceso directo; publicar el modelo; "agrega la tabla de observaciones pero en una nueva página, con iconos de navegación" | La base de la app ya se replica a OneLake: acceso directo `observaciones` en `lh_gastos`, tabla y 5 medidas en el modelo, página "Observaciones" con su icono de navegación, verificada con la observación real de Ismael | `resultados_pruebas/6.3-observaciones-en-el-tablero.md` |

## Fase 7 — Consulta con IA

Gerson tomó como responsable la 7.2 a la 7.4 el 2026-12-11 (antes Marcela e Ismael). Prompts 49 a 57 de [`prompts-gerson.md`](prompts-gerson.md).

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 7.1 Capacidad y decisión | Gerson | CC | Revisar si Fabric admite Copilot o Data agent; aclarar el objetivo de la tarea y cerrarla con una decisión corta | La capacidad de prueba no los admite; la consulta con IA se hace con Claude sobre consultas agregadas | `docs/arquitectura/capacidad-consulta-ia.md` (b408463) |
| 7.2 Consultas agregadas | Gerson | CC | Definir las 5 consultas, una por pregunta, con su cálculo y su fuente | 5 consultas T-SQL de hasta 35 filas cada una, que coinciden con el tablero | `fabric/sql/consultas/` (e403593) |
| 7.3 Consulta con IA | Gerson | CC | Construir la experiencia de consulta; evaluar si hacía falta una aplicación aparte | Herramienta `consultar_ia.ps1` y skill `consulta-gastos`; 5 preguntas respondidas con su fuente; sin aplicación aparte | `7.3-consulta-ia.md` (6a7f30d) |
| 7.4 Verificación de la IA | Gerson | CC | Verificar las respuestas contra SQL y el modelo | 10 de 10 resultados iguales al modelo y 43 de 43 cifras citadas correctas; se corrigió un truncamiento en la consulta 3 | `7.4-verificacion-consulta-ia.md` (6431d55) |

## Fase 8 — Agente y pruebas controladas

Filas de Gerson (8.1 a 8.3, prompts 58 a 61 de [`prompts-gerson.md`](prompts-gerson.md); responsable desde el 2026-12-11, antes Marcela e Ismael) y de Antonio (8.4).

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 8.1 Diseño del agente | Gerson | CC | Diseñar qué lee el agente, cuándo alerta y qué resumen emite | Herramienta de solo lectura con 7 reglas (R1 a R7) y skill para el resumen | `docs/arquitectura/agente-seguimiento.md` (a4b2d43) |
| 8.2 Agente de seguimiento | Gerson | CC | Construir el agente según el diseño | `agente_cargas.ps1` y skill `agente-cargas`; las 7 reglas probadas con una foto simulada; con los datos reales, OK con observaciones | `8.2-agente-seguimiento.md` (a73e68c) |
| 8.3 Fallo controlado (prueba 5) | Gerson | CC | Provocar un fallo controlado y demostrar la alerta sin perder integridad | Notebook aislado `nb_carga_prueba`; alertas R6 (calidad) y R1 (carga fallida); gold y bronce sin cambios; ajuste al control 20 de la 3.5 | `8.3-fallo-controlado.md` (bde57db) |
| 8.4 Pruebas controladas de error | Antonio | CC | "Sí, haz pull primero luego empieza con la 8.4" | Los 4 archivos de `03_pruebas_controladas` inyectados uno por uno con `nb_carga_prueba`; cada uno en cuarentena con su regla, gold sin cambios (5,000,000 líneas), controles 3.5 sin fallas y 4 alertas R6 del agente | `resultados_pruebas/8.4-pruebas-controladas.md` y `8.4-archivos/` |
| 8.5 Documentación técnica (Word) | Marcela | CC | "utilizando la plantilla adjunta inicia la construcción del paso 8.5 como mínimo incluye las secciones del documento"; después "quita del documento el detalle de los responsables, o en su defecto lista a todos los integrantes del equipo" | Documento con la plantilla de Documentación de Proyecto: secciones 1.1 a 1.7 de la plantilla, controles, consulta con IA, agente, pasos para reproducir, mediciones y limitaciones | `docs/documentacion-tecnica-control-de-gastos.docx` (ef7509a) |
| 8.E Índice de prompts | Marcela | CC | "Para las tareas de consolidación de bitácora y evidencia genera un archivo .md que sirva como indice hacia los prompts correspondientes del equipo para cada una de las tareas elaboradas"; después "considera que los prompts de Mirna y Javier fueron ejecutados por otros miembros del equipo por lo que podran ubicarlos entre los prompts de Antonio, GErson e Ismael. Y los mios hazle referencia al prompt dentro de la bitacora" | Índice por tarea con enlaces a la línea de cada prompt | `evidence/indice-prompts.md` |

## Aprendizajes

- Con el contexto común pegado al inicio de cada prompt, cada tarea lee del repo la salida de la anterior y el equipo no depende de copiar y pegar entre chats.
- Verificar los datos directamente (no solo el LEEME) evitó dos supuestos falsos: la excepción de inventario no aplica (todo es `GASTO`) y los datos válidos no traen errores.
- Los CSV de más de 100 MB no caben en GitHub: se excluyeron del repo y se comparten por otro medio.
