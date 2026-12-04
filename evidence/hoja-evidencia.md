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
| Carga inicial y reglas de cálculo | `notebooks/carga_inicial.py`, `notebooks/reglas_calculo.py`, `tests/test_reglas_calculo.py` | 3 | Completa (falta la medición de tiempo de la carga) |
| Controles de calidad (carga inicial) | `fabric/sql/calidad/`, `evidence/resultados_pruebas/3.5-controles-de-calidad.md` | 3 | Completa para `01_inicial`; el incremental sale PENDIENTE |
| Métricas de referencia (línea base de `01_inicial`) | `fabric/sql/metricas/`, `evidence/resultados_pruebas/3.6-metricas-de-referencia.md` | 3 | Completa |
| Prompts de Gerson por tarea | `evidence/prompts-gerson.md` (prompts textuales de las Fases 0 a 3, 2026-11-19 a 2026-12-04) | 0–3 | Completa |
| Carga incremental, pruebas controladas, tablero, observaciones, consulta IA y agente | — | 3–8 | Sin iniciar |

## 3. Cierre por fase

| Fase | Consolidada (x.E) | Fecha | Pendientes para cerrar |
|---|---|---|---|
| 1 | Sí, ver [bitácora](bitacora-ia.md) | 2026-12-01 | Enlace de la grabación; completar prompts reconstruidos |
| 2 | Sí, ver [bitácora](bitacora-ia.md) | 2026-12-01 | Prompts de Gerson completos (2.1 a 2.7, ver [prompts-gerson.md](prompts-gerson.md)); falta la captura de la ejecución de DDL |
| 3 | Parcial (filas 3.1 a 3.5 desde los commits, 2026-12-04) | 2026-12-04 | Prompts de Gerson completos (3.1 a 3.3); faltan los prompts reales de Ismael (3.2, 3.4) y Antonio (3.5); medición de la carga inicial; cerrar 3.E cuando termine la fase |

## 4. Tiempos reales (el reto pide registrarlos)

| Medición | Valor | Fuente |
|---|---|---|
| Verificación de 17 archivos contra el manifiesto | *registrar* | `scripts/verificar_hashes.ps1` |
| Métricas de referencia 3.6 (consulta completa) | 11.2 s | `evidence/resultados_pruebas/3.6-metricas-de-referencia.md` |
| Controles de calidad 3.5 sobre 4.9 M de líneas | 21.8 s en total (0.5, 3.6, 3.0 y 5.4 s por consulta) | `evidence/resultados_pruebas/3.5-controles-de-calidad.md` |
| Carga inicial (4.9 M líneas) | *registrar en la Fase 3* | `etl_ejecucion` |
| Carga incremental (100 k líneas) | *registrar en la Fase 3* | `etl_ejecucion` |
