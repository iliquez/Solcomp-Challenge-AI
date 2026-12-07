# Recopilatorio del contexto del proyecto

Equipo Claude · Reto de productividad con IA 2026 (Soluciones Computarizadas) · Caso 01 "Gastos y presupuesto".
Estado al **2026-12-07**. Sirve para retomar el trabajo sin releer los chats: qué se pide, qué ya existe, dónde está, qué se decidió, qué falló y qué falta. Cada afirmación apunta al archivo del repositorio que la respalda. Este documento resume; el detalle está en los archivos enlazados.

## 1. El reto en una página

- **Objetivo:** una solución de analítica de extremo a extremo para identificar desviaciones del gasto frente al presupuesto, sus causas y las partidas que requieren atención. Documentación técnica y comercial, modelo, cargas, tablero, interfaz de observaciones, consulta con IA y agente de seguimiento ([instrucciones](../../Instrucciones_01_Claude_Gastos%201.pdf)).
- **Cierre:** 2026-12-10. **Esfuerzo orientativo:** 25 a 30 horas por equipo.
- **Datos sintéticos, GTQ:** 12 sucursales, 120 operadores, 2,000 terceros, 120 artículos, 10 familias. Lote inicial `01_inicial` (2024-01-01 a 2026-10-31): 1,225,000 documentos y 4,900,000 líneas. Lote `02_incremental` (2026-11-01 a 2026-11-05): 25,000 documentos y 100,000 líneas. Presupuesto mensual por sucursal y artículo: 50,400 filas (2024-01 a 2026-11). Cada documento tiene 4 líneas.
- **Cinco preguntas de negocio:** (1) qué sucursales y conceptos explican las desviaciones del presupuesto; (2) cómo evoluciona el gasto neto mensual por región; (3) qué proveedores concentran el gasto; (4) qué partidas revisar primero y por qué; (5) qué cambió tras la carga incremental.
- **Reglas del reto:** todo entregable y toda corrección se generan con IA (no se edita a mano) y deja evidencia; las reuniones se hacen en Teams y se graban; la IA consulta resultados agregados, nunca millones de filas en un prompt; el prototipo no incluye integración con sistemas reales ni despliegue productivo.
- **Pruebas obligatorias:** (1) cargar `01_inicial` con conteos y tiempos; (2) cargar `02_incremental` y explicar las variaciones; (3) repetirlo sin cambiar conteos ni métricas; (4) inyectar por separado duplicado, referencia inexistente, cantidad faltante y total inconsistente (`03_pruebas_controladas`); (5) demostrar la alerta del agente.
- **Evaluación propuesta (100 puntos):** modelo, transformaciones y calidad 30; tablero e interacción a la medida 20; consumo con IA y agente 20; documentación técnica y comercial 15; uso de IA, evidencia y aprendizaje 15.

## 2. Equipo y reparto

| Integrante | Rol | Horas asignadas | Horas hechas (hoja) |
|---|---|---|---|
| Gerson Cifuentes | Ingeniería de datos (líder) | 5.25 | 3.00 |
| Marcela Ambrosio | Arquitectura de datos y documentación técnica | 5.50 | 2.00 |
| Mirna Arbaiza | Documentación comercial y evidencia | 5.75 | 2.00 |
| Antonio Lagunas | Visualización (líder) | 5.75 | 1.50 |
| Ismael Liquez | Claude Code, código a la medida e IA | 5.75 | 1.75 |
| **Total** | | **28.00** | **10.25 (37 %)** |

Javier Escobar queda fuera de la distribución de tareas (decisión del equipo). La planificación vive en la hoja "Tareas Fases 1-3 por integrante - Equipo Claude" del proyecto de claude.ai (su título no se pudo actualizar a "Fases 0 a 8"). El reparto de las fases 4 a 8 es una **propuesta por perfil** del 2026-12-04, todavía por confirmar con el equipo.

## 3. Estado por fase (hoja de tareas)

| Fase | Contenido | Horas hechas / asignadas | Situación |
|---|---|---|---|
| 0 | Arranque y gobernanza | 2.25 / 2.25 | Completa: workspace, Lakehouse, datos en OneLake con hashes verificados, prueba de humo |
| 1 | Definición y comercial | 2.25 / 2.75 | Falta la presentación comercial en borrador (1.5). La propuesta y cotización (1.4) figura Hecha en la hoja, pero en el repo solo está el borrador de [alcance y exclusiones](../comercial/alcance-y-exclusiones.md) |
| 2 | Perfilado y modelo dimensional | 2.75 / 2.75 | Completa: perfilado, grano, dimensiones, hechos, DDL y control |
| 3 | Carga inicial y calidad | 3.00 / 3.25 | Cargas, reglas de cálculo, controles y métricas hechos; la consolidación de la evidencia (3.E) está en curso |
| 4 | Carga incremental y pruebas 2 y 3 | 0 / 1.75 | **4.1 ejecutada el 2026-12-07** ([evidencia](../../evidence/resultados_pruebas/4.1-carga-incremental.md); aún sin marcar en la hoja); 4.3 ejecutada el 2026-12-07 ([evidencia](../../evidence/resultados_pruebas/4.3-repetir-incremental.md)); faltan 4.2 (hecha por Antonio, pendiente de marcar) y 4.4 |
| 5 a 8 | Tablero, observaciones, consulta con IA, agente y cierre | 0 / 15.25 | Sin iniciar |

## 4. Arquitectura y entorno

**Plataforma:** Microsoft Fabric. Un solo Lakehouse, sin Warehouse (decisión del 2026-12-01).

| Elemento | Valor |
|---|---|
| Workspace | "Control de Gastos" (`2fab3dda-136a-4701-92f1-c98355abb356`); los 6 integrantes son Admin |
| Capacidad | Prueba (FTL64, West US). La capacidad F2 `solcomp` está inactiva |
| Lakehouse | `lh_gastos` (`2813d425-4d72-4fc7-889e-168aef58cbbf`), esquemas habilitados, Spark Runtime 2.0 |
| Notebooks en Fabric | `nb_perfilado`, `nb_crear_modelo`, `nb_carga_catalogos`, `nb_carga_inicial` (carga un lote por su parámetro `LOTE`) |
| Archivos | `Files/raw` (datos y `MANIFIESTO.json`), `Files/scripts` (scripts de `fabric/sql` y `reglas_calculo.py`), `Files/profiling` (perfilado) |

**Capas** ([capas-y-nomenclatura.md](../arquitectura/capas-y-nomenclatura.md)):

| Capa | Esquema | Contenido |
|---|---|---|
| Bronce | `bronze` | 8 tablas `stg_file_*` con la copia fiel de cada fuente en texto, más `LoteId`, `FechaCarga` y `UsuarioCarga` |
| Plata | `silver` | Tablas de control: `etl_lote`, `etl_ejecucion`, `dq_rechazos` |
| Oro | `gold` | Esquema estrella: 7 dimensiones (`dim_sucursal`, `dim_articulo`, `dim_operador`, `dim_tercero`, `dim_estado_documento`, `dim_tipo_documento`, `dim_fecha`) y 2 hechos (`fact_gastos`, `fact_gastos_presupuesto`) |

**Flujo de carga** ([carga_inicial.py](../../notebooks/carga_inicial.py)): CSV, a bronce (el lote inicial sobrescribe y el incremental agrega), a oro. Cada línea se integra con su cabecera, se validan los importes con [`reglas_calculo.py`](../../notebooks/reglas_calculo.py) y cada llave de negocio se resuelve a su llave sustituta (`Sk`, o `-1` "Desconocido" con registro en `dq_rechazos`). `MERGE` por `LineaId` (gasto) y por `FechaPresupuesto` + `SucursalSk` + `ArticuloSk` (presupuesto). Es idempotente por el SHA-256 de cada archivo en `silver.etl_lote`. Los catálogos los carga [`carga_catalogos.py`](../../notebooks/carga_catalogos.py).

**Modelo** ([grano-y-decisiones.md](../arquitectura/grano-y-decisiones.md), [dimensiones.md](../arquitectura/dimensiones.md), [hechos.md](../arquitectura/hechos.md), [modelo-estrella.md](../arquitectura/modelo-estrella.md), [justificacion-modelo.md](../arquitectura/justificacion-modelo.md)): el gasto tiene el grano de la línea de documento (5,000,000 filas con los dos lotes) y el presupuesto el de mes × sucursal × artículo (50,400).

## 5. Decisiones tomadas

| Tema | Decisión |
|---|---|
| Plataforma | Lakehouse en Fabric, sin Warehouse; Power BI como tablero oficial |
| Grano | Gasto: una fila por línea de documento, con su cabecera integrada. Presupuesto: mes × sucursal × artículo, fecha = día 1 del mes |
| Dimensiones | Siete; la familia es un atributo de `dim_articulo`; `dim_fecha` usa la fecha como llave (`Fecha`) y no tiene miembro -1 |
| Llaves | Sustitutas `BIGINT` IDENTITY con sufijo `Sk`; las columnas IDENTITY solo existen desde Runtime 2.0 y se crean con la API `DeltaTableBuilder` |
| `total_documento` | No se carga; el total del documento se calcula en el modelo semántico sumando `TotalLinea` |
| Fechas | `FechaVencimiento` y `FechaActualizacion` van en el hecho sin relacionarse con `dim_fecha` |
| Nombres | Tablas en snake_case; columnas y valores de dominio en PascalCase; bronce `stg_<origen>_<nombre_fuente>` en minúsculas (`stg_file_detalle_documentos`) |
| Capas | Modelo en `gold`; control en `silver` |
| Usuario | Parámetro `USUARIO` de los notebooks; si está vacío, `trusted-service-user` |
| Reglas de negocio | Solo documentos Vigentes cuentan; importes decimales con HALF_UP por línea; todo es `Gasto` (no aplica la excepción de inventario) |

## 6. Cifras de referencia

| Medida | Valor |
|---|---|
| Base neta vigente, lote inicial | 5,287,281,810.78 GTQ |
| Base neta vigente, con el incremental | 5,413,189,973.23 GTQ |
| Base neta con anulados, con el incremental | 5,523,130,641.81 GTQ |
| Líneas vigentes / anuladas (con el incremental) | 4,900,516 / 99,484 |
| Presupuesto total | 792,896,472.00 GTQ |
| Gasto frente a presupuesto | Unas 7 veces el presupuesto en todos los años (comparación gruesa del perfilado) |
| Diferencia de cálculo en las 5,000,000 de líneas | 0 |
| Carga inicial (procesos / total del notebook) | 120.0 s / 3 min 19 s para 4.9 M de líneas y 50,400 de presupuesto |
| Carga incremental (procesos / total del notebook) | 57.1 s / 2 min 0 s para 100,000 líneas |

Fuentes: [perfilado.md](perfilado.md), [3.5](../../evidence/resultados_pruebas/3.5-controles-de-calidad.md), [3.6](../../evidence/resultados_pruebas/3.6-metricas-de-referencia.md) y la [hoja de evidencia](../../evidence/hoja-evidencia.md). Los datos válidos están limpios: 0 nulos, 0 duplicados y 0 huérfanos.

## 7. Hallazgos técnicos que conviene recordar

1. **Los nombres de tabla quedan en minúsculas** en Fabric (`stg_file_Articulos` quedó `stg_file_articulos`). El endpoint SQL distingue mayúsculas de minúsculas (collation `Latin1_General_100_BIN2_UTF8`); Spark no.
2. **El endpoint SQL no siempre se actualiza solo** tras una carga. Se fuerza con la API `POST /v1/workspaces/{ws}/sqlEndpoints/{id}/refreshMetadata`.
3. **Restricciones en un Lakehouse:** `NOT NULL` y `CHECK` se cumplen; `PRIMARY KEY` y `FOREIGN KEY` las rechaza Fabric. La unicidad la dan el `MERGE` y los controles de calidad.
4. **Las llaves IDENTITY dejan huecos**, también con `MERGE`.
5. **El `MERGE` del incremental es lento** (unas 2,300 filas/s contra unas 75,000 de la carga inicial) porque lee la tabla de hechos, que está en unos 400 archivos pequeños. Conviene `OPTIMIZE`.
6. **Spark 4 usa ANSI por defecto:** los casts se hacen con `try_cast` para que un valor inválido no detenga la carga.
7. **Saltos de línea:** con `core.autocrlf=true` los CSV se descargan con CRLF y los hashes del manifiesto no coinciden. Los archivos originales están en LF.
8. **Los CSV de más de 100 MB no caben en GitHub:** `documentos.csv` y `detalle_documentos.csv` de `01_inicial` se comparten por otro medio y viven en `Files/raw` del Lakehouse.
9. **Copilot y Data agent** requieren una capacidad pagada F2 o superior; la de prueba no los incluye.
10. **El incremental es más denso por día** que la carga inicial (5,000 documentos por día contra unos 1,180), y su gasto vigente de 5 días es 4.2 veces el presupuesto de todo noviembre.

## 8. Cómo operar

Requisitos: `az login` en el tenant del reto y Windows PowerShell 5.1. Si `az` no está en el PATH, usar `C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd`.

| Qué | Cómo |
|---|---|
| Traer cambios | `git pull --ff-only` (el hook de `.claude/settings.json` lo hace al abrir una sesión) |
| Crear esquemas, control y modelo en Fabric | Ejecutar `nb_crear_modelo` (corre `fabric/sql/bronze`, `control` y `ddl` desde `Files/scripts`) |
| Cargar catálogos | `nb_carga_catalogos` |
| Cargar un lote | `nb_carga_inicial` con `LOTE = 01_inicial` o `02_incremental` y `USUARIO` |
| Controles de calidad (3.5) | `powershell -NoProfile -File .\scripts\ejecutar_calidad.ps1` |
| Métricas de referencia (3.6) | `powershell -NoProfile -File .\scripts\ejecutar_calidad.ps1 -Carpeta metricas` |
| Verificar hashes locales | `.\scripts\verificar_hashes.ps1 -Base .\01_Claude_Gastos\01_Claude_Gastos` |
| Prueba de reglas de cálculo | `python tests/test_reglas_calculo.py` (unos 2 minutos sobre los dos lotes) |

Detalle de los scripts de Fabric: [`fabric/sql/LEEME.md`](../../fabric/sql/LEEME.md) y [`fabric/sql/calidad/LEEME.md`](../../fabric/sql/calidad/LEEME.md).

## 9. Mapa del repositorio

| Carpeta o archivo | Contenido |
|---|---|
| `CLAUDE.md` | Guía para Claude Code (parte del texto está desactualizada: dice que todavía no hay código) |
| `01_Claude_Gastos/01_Claude_Gastos/` | Paquete de datos: `01_inicial`, `02_incremental`, `03_pruebas_controladas`, `LEEME.txt`, `DICCIONARIO.csv`, `MANIFIESTO.json` (sin los dos CSV grandes) |
| `docs/contexto/` | Hallazgos, perfilado y este recopilatorio |
| `docs/arquitectura/` | Grano, dimensiones, hechos, diagrama (SVG), justificación y capas |
| `docs/plan/` | Matriz de requisitos y prompts de la Fase 2 |
| `docs/comercial/` | Alcance y exclusiones (borrador de la propuesta) |
| `fabric/sql/` | Scripts de Fabric: `bronze`, `control`, `ddl`, `calidad`, `metricas` y el ejecutor |
| `notebooks/` | Perfilado, carga de catálogos, carga de lotes y reglas de cálculo |
| `tests/` | Prueba de las reglas de cálculo |
| `scripts/` | Verificación de hashes, ejecutor de controles y hook de sincronización |
| `evidence/` | Bitácora de IA, hoja de evidencia, prompts de Gerson y resultados de pruebas |
| `powerbi/` | Vacía: espera el tablero (fase 5) |

## 10. Lo que falta (fases 4 a 8)

Cada fila indica el responsable y entre paréntesis las horas y el apoyo. Es el reparto propuesto en la hoja.

| Fase | Tareas |
|---|---|
| 4 Incremental | 4.1 Cargar `02_incremental` (Gerson, 0.5 h, con Antonio) **ejecutada**; 4.2 Explicar las variaciones (Antonio, 0.5 h); 4.3 Repetir el incremental y comprobar que nada cambia (Gerson, 0.25 h, **ejecutada**); 4.4 Criterio de noviembre parcial (Marcela, 0.25 h) |
| 5 Tablero | 5.1 Modelo semántico (Antonio, 0.75 h); 5.2 Medidas DAX (Marcela, 0.75 h); 5.3 Página 1 (Antonio, 0.75 h); 5.4 Página 2 (Antonio, 0.5 h); 5.5 Verificar los indicadores contra la línea base (Marcela, 0.5 h); 5.6 Interacción y publicación (Antonio, 0.5 h) |
| 6 Observaciones | 6.1 Decidir tecnología y diseñar la tabla (Ismael, 0.5 h); 6.2 Crear tabla y función (Ismael, 1.0 h); 6.3 Mostrar la observación en el tablero (Antonio, 0.5 h); 6.4 Probar la interfaz (Mirna, 0.5 h) |
| 7 Consulta con IA | 7.1 Confirmar la capacidad para Copilot y Data agent (Gerson, 0.25 h); 7.2 Definir las 5 consultas (Marcela, 0.5 h); 7.3 Construir la experiencia (Ismael, 1.25 h); 7.4 Verificar contra el SQL (Gerson, 0.5 h) |
| 8 Agente y cierre | 8.1 Diseñar el agente (Marcela, 0.5 h); 8.2 Construirlo (Ismael, 1.25 h); 8.3 Fallo controlado (Gerson, 0.75 h); 8.4 Pruebas controladas de error (Antonio, 0.75 h); 8.5 Documentación técnica final (Marcela, 1.0 h); 8.6 Propuesta, cotización y presentación finales (Mirna, 0.75 h); 8.7 Ensayo y demostración (Mirna, 0.5 h) |
| Cada fase | Consolidar la bitácora y la evidencia (Mirna, 0.25 h por fase, con Marcela) |

## 11. Pendientes y riesgos

- **Tiempo:** el cierre es el 2026-12-10 y de las 28 h solo hay 10.25 h hechas.
- **Capacidad:** Copilot y Data agent no funcionan con la capacidad de prueba; hay que reactivar la F2 o usar consultas con herramientas (tarea 7.1).
- **Criterio de noviembre:** el incremental cubre 5 días frente a un presupuesto mensual completo; hay que fijarlo antes de publicar porcentajes de ejecución (4.4).
- **Interfaz de observaciones:** la tecnología sigue por decidir (6.1).
- **Control de `total_documento` (3.5):** la hoja y la matriz lo mencionan, pero el campo no se carga a oro; hoy el control lo lee de bronce.
- **Propuesta comercial:** la hoja marca la 1.4 (propuesta y cotización) como Hecha, pero en el repo solo hay el borrador de alcance y exclusiones; falta además la presentación de 5 diapositivas (1.5).
- **Evidencia:** faltan los prompts reales de Ismael (3.2 y 3.4), la captura de la ejecución del DDL, el enlace por reunión de las grabaciones y la medición de la verificación de hashes. Los tiempos de la carga incremental ya están en la hoja de evidencia (sección 4).
- **Documentos desactualizados:** `CLAUDE.md`, `docs/plan/prompts-fase-2.md` (usa los nombres anteriores del modelo), la matriz de requisitos y el Plan Maestro (el de "TiendaDemo", que no corresponde a este caso).
- **Los hechos tienen unos 400 archivos pequeños:** conviene compactarlos antes de repetir el incremental.

## 12. Convenciones de trabajo

- Documentación y respuestas en español.
- Cada tarea deja su salida en el repositorio y su evidencia en `evidence/`; la bitácora de IA registra el prompt de cada tarea (los de Gerson están en [prompts-gerson.md](../../evidence/prompts-gerson.md)).
- Commits con mensaje descriptivo y el trailer de coautoría de Claude; antes de subir, `git pull` para evitar conflictos en la bitácora y la hoja de evidencia, que editan varias personas.
- Los datos grandes y los secretos no se suben al repositorio: ni tokens ni claves; los hashes y los IDs de recursos de Fabric sí se documentan.
