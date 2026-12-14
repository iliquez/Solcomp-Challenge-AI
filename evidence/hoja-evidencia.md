# Hoja de evidencia

Tareas 0.8, 1.E y 2.E. Complementa la [bitácora de IA](bitacora-ia.md).
**Carpeta con todas las grabaciones (SharePoint, AI Impact Lab - Claude AI):** [abrir carpeta](https://solcomp.sharepoint.com/:f:/s/AIImpactLab-ClaudeAI/IgDGws8s_35fTKMibFnCXC8KAQ3naxyqX22sfG07gV01Ed4?e=eCnCy3)

Las grabaciones viven en esa carpeta. Falta anotar abajo la fecha y el nombre exacto del archivo de cada reunión. No inventar datos.

## 1. Registro de reuniones y grabaciones (Teams)

| Fecha | Reunión | Fase | Enlace a la grabación | Responsable del registro | Estado |
|---|---|---|---|---|---|
| — | Reunión de arranque: roles, calendario y canal (0.1) | 0 | En la carpeta de grabaciones (anotar nombre del archivo) | Mirna | Tarea 0.1 marcada Hecha en la hoja |
| — | Sesión de lectura y planeación (Fase 1) | 1 | En la carpeta de grabaciones (anotar nombre del archivo) | Mirna | |
| — | Sesión de modelo dimensional (Fase 2) | 2 | En la carpeta de grabaciones (anotar nombre del archivo) | Mirna | |

## 2. Evidencia por entregable

| Entregable | Evidencia en el repo | Fase | Estado |
|---|---|---|---|
| Integridad de datos | `scripts/verificar_hashes.ps1`, `evidence/resultados_pruebas/0.7-verificacion-hashes.md` | 0–1 | Completa |
| Entorno Fabric | `evidence/resultados_pruebas/0.5-prueba-de-humo.md` | 0 | Completa |
| Lectura y reglas | `docs/contexto/hallazgos.md`, `docs/contexto/perfilado.md` | 1–2 | Completa |
| Requisitos | `docs/plan/matriz-requisitos.md` | 1 | Completa |
| Propuesta comercial | `docs/comercial/alcance-y-exclusiones.md` (borrador; falta propuesta y cotización, tarea 1.4) | 1 | Parcial |
| Modelo dimensional | `docs/arquitectura/`, `fabric/sql/ddl/`, `fabric/sql/control/` | 2 | Completa (falta ejecución en el Lakehouse con captura) |
| Capas y esquemas | `docs/arquitectura/capas-y-nomenclatura.md`, `fabric/sql/bronze/` | 3 | Completa |
| Carga inicial y reglas de cálculo | `notebooks/carga_inicial.py`, `notebooks/reglas_calculo.py`, `tests/test_reglas_calculo.py` | 3 | Completa (tiempos en la sección 4) |
| Controles de calidad (carga inicial) | `fabric/sql/calidad/`, `evidence/resultados_pruebas/3.5-controles-de-calidad.md` | 3 | Completa para `01_inicial`; tras el incremental (4.1) salen sin fallas |
| Métricas de referencia (línea base de `01_inicial`) | `fabric/sql/metricas/`, `evidence/resultados_pruebas/3.6-metricas-de-referencia.md` | 3 | Completa |
| Prompts de Gerson por tarea | `evidence/prompts-gerson.md` (63 prompts textuales de las Fases 0 a 8, 2026-11-19 a 2026-12-14) | 0–8 | Completa |
| Historial de la sesión de Gerson con Claude | `evidence/prompt-gerson.md` (119 mensajes de Gerson y las respuestas de Claude, 2026-11-19 a 2026-12-14, sin llamadas a herramientas) | 0–8 | Completa |
| Consulta con IA: decisión (7.1) | `docs/arquitectura/capacidad-consulta-ia.md`: se hace con Claude sobre consultas agregadas; la capacidad de prueba no admite Copilot ni Data agent | 7 | Completa |
| Consultas agregadas para la IA (7.2) | `fabric/sql/consultas/` (5 consultas y `LEEME.md` con cálculo, fuente y resultados) | 7 | Completa: corren en 26 s y coinciden con el tablero |
| Consulta con IA (7.3) | `scripts/consultar_ia.ps1`, `.claude/skills/consulta-gastos/SKILL.md`, `evidence/resultados_pruebas/7.3-consulta-ia.md` y `7.3-corridas/` (las 5 preguntas respondidas por Claude con su fuente) | 7 | Completa: de 1.7 a 4.1 s por pregunta |
| Verificación de la consulta con IA (7.4) | `scripts/verificar_consulta_ia.ps1`, `powerbi/verificacion/consultas_ia.dax`, `evidence/resultados_pruebas/7.4-verificacion-consulta-ia.md` | 7 | Completa: 10 de 10 resultados iguales al modelo y 43 de 43 cifras citadas correctas (6.8 s SQL, 7.8 s DAX) |
| Diseño del agente de seguimiento (8.1) | `docs/arquitectura/agente-seguimiento.md`: herramienta de solo lectura con 7 reglas de alerta sobre `etl_lote`, `etl_ejecucion`, `dq_rechazos` y gold; Claude emite el resumen con una skill | 8 | Completa |
| Agente de seguimiento de cargas (8.2) | `scripts/agente_cargas.ps1`, `.claude/skills/agente-cargas/SKILL.md`, `evidence/resultados_pruebas/8.2-agente-seguimiento.md` y `8.2-fotos/` | 8 | Completa: las 7 reglas probadas con una foto simulada; con los datos reales, OK con observaciones (unos 5 s por revisión) |
| Fallo controlado y alerta del agente (8.3, prueba 5) | `notebooks/carga_prueba.py` (`nb_carga_prueba` en Fabric), `evidence/resultados_pruebas/8.3-fallo-controlado.md` y `8.3-archivos/` | 8 | Completa: R6 con `importe_inconsistente.csv` y R1 con un archivo sin columna; gold y bronce sin cambios (notebooks de 58 y 59 s) |
| Tablero, página 2: proveedores y cambio tras el incremental | `powerbi/Control de Gastos.Report` (página `a7c3e15d0b92f6481e3d`), 9 medidas nuevas en `Medidas.tmdl`, `evidence/resultados_pruebas/5.4-pagina-2-tablero.md`, `evidence/capturas/5.4-pagina-2-proveedores-incremental.jpg` | 5 | Completa (publicada y verificada sin diferencias) |
| Tablero: segmentadores, interacción y publicación | `powerbi/Control de Gastos.Report` (7 segmentadores), `scripts/publicar_reporte.ps1`, `evidence/resultados_pruebas/5.6-interaccion-y-publicacion.md`, `evidence/capturas/5.6-*.jpg` | 5 | Completa (publicada y probada en el servicio) |
| Tablero: rediseño, ajustes y validación (portada, panel de navegación, filtros plegables, tooltip, subKPIs de año anterior, diseño Solcomp) | `powerbi/Control de Gastos.Report`, 13 medidas nuevas en `Medidas.tmdl`, `scripts/publicar_modelo.ps1`, `evidence/resultados_pruebas/5.7-redisenio-del-tablero.md`, `evidence/capturas/5.7-*.jpg` | 5 | Completa (modelo y reporte publicados; revisado en el servicio) |
| Tablero: respuestas a las 5 preguntas de negocio (selector sucursal/familia, mapa de calor, evolución por región, Pareto de proveedores, prioridad de partidas, página "Qué cambió con el incremental") | `powerbi/Control de Gastos.Report` (5 páginas), 79 medidas y 2 tablas calculadas en el modelo, `fabric/sql/metricas/05_verificacion_mapa_calor.sql`, `evidence/resultados_pruebas/5.8-respuestas-a-las-5-preguntas.md`, `evidence/capturas/5.8-*.jpg` | 5 | Completa (modelo y reporte publicados; cifras verificadas contra consultas independientes) |
| Observaciones en el tablero (6.3): acceso directo `observaciones` en `lh_gastos`, tabla y 5 medidas en el modelo, página "Observaciones" con icono de navegación | `powerbi/Control de Gastos.Report` (página `c7a2d9e4f1b83506a2d7`), `powerbi/Control de Gastos.SemanticModel/definition/tables/Observaciones.tmdl`, `evidence/resultados_pruebas/6.3-observaciones-en-el-tablero.md`, `evidence/capturas/6.3-observaciones.jpg` | 6 | Completa (modelo y reporte publicados; verificada con la observación real de la app) |
| Pruebas controladas de error (8.4, prueba 4): duplicado, referencia inexistente, cantidad faltante e importe inconsistente, uno por vez | `nb_carga_prueba` (`notebooks/carga_prueba.py`), `evidence/resultados_pruebas/8.4-pruebas-controladas.md` y `8.4-archivos/` | 8 | Completa (4 casos en cuarentena con su regla; gold sin cambios; controles 3.5 sin fallas) |

## 3. Cierre por fase

| Fase | Consolidada (x.E) | Fecha | Pendientes para cerrar |
|---|---|---|---|
| 1 | Sí, ver [bitácora](bitacora-ia.md) | 2026-12-01 | Enlace de la grabación; completar prompts reconstruidos |
| 2 | Sí, ver [bitácora](bitacora-ia.md) | 2026-12-01 | Prompts de Gerson completos (2.1 a 2.7, ver [prompts-gerson.md](prompts-gerson.md)); falta la captura de la ejecución de DDL |
| 3 | Parcial (filas 3.1 a 3.5 desde los commits, 2026-12-04) | 2026-12-04 | Prompts de Gerson completos (3.1 a 3.3); faltan los prompts reales de Ismael (3.2, 3.4) y Antonio (3.5); cerrar 3.E cuando termine la fase |

## 4. Tiempos reales (el reto pide registrarlos)

| Medición | Valor | Fuente |
|---|---|---|
| Verificación de 17 archivos contra el manifiesto | *registrar* | `scripts/verificar_hashes.ps1` |
| Métricas de referencia 3.6 (consulta completa) | 11.2 s | `evidence/resultados_pruebas/3.6-metricas-de-referencia.md` |
| Controles de calidad 3.5 sobre 4.9 M de líneas | 21.8 s en total (0.5, 3.6, 3.0 y 5.4 s por consulta) | `evidence/resultados_pruebas/3.5-controles-de-calidad.md` |
| Carga inicial: bronce de `documentos`, `detalle_documentos` y `presupuestos` | 13.9 s (1,225,000 filas), 14.0 s (4,900,000 filas) y 12.2 s (50,400 filas) | `silver.etl_ejecucion`, proceso `CargaBronce` (2026-12-03) |
| Carga inicial: transformación a `fact_gastos` (4.9 M de líneas) | 65.3 s | `silver.etl_ejecucion`, proceso `CargaGastos` |
| Carga inicial: transformación a `fact_gastos_presupuesto` (50,400 filas) | 14.5 s | `silver.etl_ejecucion`, proceso `CargaPresupuesto` |
| Carga inicial: total | 120.0 s de procesamiento (suma de los 5 procesos); 151 s del primer inicio al último fin; 3 min 19 s del notebook completo, con el arranque de Spark | `silver.etl_ejecucion` y la corrida del notebook `nb_carga_inicial` |
| Repetir la carga inicial (omite los 3 archivos por su SHA-256) | 34 s del notebook, 0 filas nuevas | Segunda corrida del notebook (2026-12-03) |
| Carga de catálogos (5 archivos, 2,262 filas) | 47.6 s (de 8.7 a 10.9 s por archivo) | `silver.etl_ejecucion`, proceso `CargaCatalogos` (2026-12-01) |
| Carga incremental (4.1): bronce de `documentos` y `detalle_documentos` | 7.5 s (25,000 filas) y 6.7 s (100,000 filas) | `silver.etl_ejecucion`, proceso `CargaBronce` (2026-12-07) |
| Carga incremental (4.1): `MERGE` a `fact_gastos` por `LineaId` | 42.9 s (100,000 filas, ≈2,300 filas/s frente a ≈75,000 filas/s de la carga inicial) | `silver.etl_ejecucion`, proceso `CargaGastos` |
| Carga incremental (4.1): total | 57.1 s de procesamiento; 68 s del primer inicio al último fin; 2 min 0 s del notebook completo | `silver.etl_ejecucion` y `evidence/resultados_pruebas/4.1-carga-incremental.md` |
| Controles de calidad 3.5 tras el incremental | 1.5, 4.5, 3.7 y 4.7 s por consulta, sin fallas | `evidence/resultados_pruebas/4.1-carga-incremental.md` |
| `OPTIMIZE` de `fact_gastos` (antes de la 4.3) | 22.7 s; de 400 a 24 archivos; consulta de control de 9.57 s a 1.76 s | `evidence/resultados_pruebas/4.3-optimize-previo.md` |
| `OPTIMIZE` de `fact_gastos_presupuesto` | 5.0 s; de 200 a 1 archivo; consulta de control de 2.34 s a 0.63 s | `evidence/resultados_pruebas/4.3-optimize-previo.md` |
| Repetir el incremental (4.3, omite los 2 archivos por su SHA-256) | 43 s del notebook, 0 filas nuevas y 0 diferencias en conteos, totales y huella | `evidence/resultados_pruebas/4.3-repetir-incremental.md` |
| Métricas 3.6 y controles 3.5 tras compactar y repetir | 4.0 s las métricas (11.9 s antes); controles de 0.3 a 3.5 s (antes de 1.9 a 5.0 s) | `evidence/resultados_pruebas/4.3-repetir-incremental.md` |
| Verificación de la página 2 del tablero (5.4): DAX contra SQL | 6.6 s SQL y 6.9 s DAX; 4 resultados y 328 filas comparadas, 0 diferencias | `scripts/verificar_tablero.ps1 -Pagina 2` (2026-12-09) |
| Medidas nuevas de la página 2 (9 medidas en una consulta DAX) | 4.4 s | `executeQueries` sobre el modelo publicado (2026-12-09) |
| Validación PBIR del reporte con `powerbi-report-author validate` (2 páginas) | 6.4 s; 0 errores y 0 advertencias | `evidence/resultados_pruebas/5.4-pagina-2-tablero.md` (2026-12-09) |
| Verificación ampliada de la página "Gasto de Proveedores" (15 medidas, incluida la curva de Pareto) | 8.0 s SQL y 4.9 s DAX; 6 comparaciones y 429 filas, 0 diferencias | `scripts/verificar_tablero.ps1 -Pagina 2` (2026-12-10) |
| Verificación ampliada de la página "Desviaciones del presupuesto" (22 medidas) | Primera corrida: 21.6 s SQL y 9.9 s DAX, 13 OK y 1 FALLA (partidas a revisar: tendencia y prioridad). Tras corregir 3 medidas en el modelo: 13.2 s SQL y 12.7 s DAX, 14 de 14 sin diferencias | `evidence/resultados_pruebas/5.8-verificacion-ampliada-pagina-1.md` (2026-12-10) |
| Verificación de las páginas 3 a 5 del tablero ("Qué cambió con el incremental", "Observaciones" y el tooltip "TT Tendencia") | Página 3: 5.5 s SQL y 4.3 s DAX; página 4: 0.4 s y 1.7 s; página 5: 9.3 s y 3.8 s. 11 comparaciones y 635 filas, 0 diferencias | `evidence/resultados_pruebas/5.8-verificacion-paginas-3-a-5.md` (2026-12-10) |
| Prioridad de las partidas (5.8): tendencia, posición promedio y razón de 122 artículos | 1.7 s | `executeQueries` sobre el modelo publicado (2026-12-10) |
| Mapa de calor (5.8): 120 celdas del modelo contra T-SQL independiente | 120 celdas comparadas, diferencia máxima de 0.0005 puntos porcentuales | `fabric/sql/metricas/05_verificacion_mapa_calor.sql` y `evidence/resultados_pruebas/5.8-respuestas-a-las-5-preguntas.md` |
| Publicación del reporte con la página del incremental (5.8) | 119 partes, `Succeeded` | `scripts/publicar_reporte.ps1` (2026-12-10) |
| Observaciones del tablero (6.3): consulta por partida de 122 artículos con Año = 2026 | 0.8 s | `executeQueries` sobre el modelo publicado (2026-12-10) |
| Publicación del reporte con la página de observaciones (6.3) | 152 partes, `Succeeded` | `scripts/publicar_reporte.ps1` (2026-12-10) |
| Pruebas controladas 8.4: ejecución `CargaPrueba` por archivo | 22.5 s (duplicado), 16.5 s (referencia inexistente) y 23.6 s (cantidad faltante); de 57 a 72 s cada notebook | `silver.etl_ejecucion` y la API de trabajos de Fabric (2026-12-11) |

Entorno de las mediciones de carga: capacidad de prueba de Fabric (FTL64), Starter Pool y Fabric Runtime 2.0. Los tiempos de procesamiento salen de `silver.etl_ejecucion` (columna `DuracionSegundos`); el total del notebook incluye el arranque de la sesión de Spark, el cálculo del SHA-256 de los archivos y las verificaciones finales de conteo.
