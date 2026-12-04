# Bitácora de uso de IA — Equipo Claude

Tareas 0.8 (creación), 1.E (Fase 1) y 2.E (Fase 2). Responsable: Mirna Arbaiza · Apoyo: Marcela Ambrosio.
Regla del reto: todo entregable y toda corrección se genera con IA y deja evidencia. Cada fila apunta al archivo del repo y al commit que la respalda.

Cómo mantenerla: al terminar una tarea, agregar una fila con el prompt (resumido, sin secretos ni tokens), la herramienta, el resultado y el commit. Las filas con prompt entre comillas son textuales (de la evidencia del repo, del historial de Claude Code o de la conversación del proyecto en claude.ai). Las marcadas *reconstruido* salen del historial de git y deben completarse con el prompt real por quien lo ejecutó.

Herramientas: **CC** = Claude Code (desktop o terminal) · **Web** = claude.ai (proyecto "Solcomp Challenge") · **Chrome** = Claude in Chrome.

## Fase 0 — Preparación

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 0.5 Prueba de humo | Antonio | CC | Pidió verificar sus tareas 0.3 y 0.4; Claude propuso la prueba de humo y Antonio respondió: "Sí, hazla" (listar items del workspace y `SELECT 1` en el endpoint SQL) | Ambas pruebas pasaron | `evidence/resultados_pruebas/0.5-prueba-de-humo.md` (c286ec2) |
| 0.7 Carga a OneLake | Antonio | CC | Antonio pidió continuar con la 0.7 tras subir la evidencia de la 0.5; Claude comparó el SHA-256 de cada archivo en OneLake contra el manifiesto | Hashes coinciden con el manifiesto | `evidence/resultados_pruebas/0.7-verificacion-hashes.md` (2f54a54) |
| 0.6 Repositorio | Ismael | CC | Crear repo y estructura de carpetas; hook SessionStart de sincronización | Repo, `CLAUDE.md`, `.claude/settings.json` | c2e6cd3 |

## Fase 1 — Lectura y planeación

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| Conexión del proyecto | Marcela | CC + Chrome | "Quiero que abras el proyecto de claude.ai con la extensión de Claude en Chrome [...] para que podamos ver los chats y todo lo que tenemos allí y empecemos a desarrollar este proyecto" | Contexto del reto resumido localmente | memoria local (no versionada) |
| Integridad de datos | Marcela | CC | "verifica los hashes SHA-256 contra el manifiesto" | 17 de 17 archivos coinciden | `scripts/verificar_hashes.ps1` (3ed0251) |
| 1.1 Lectura guiada | Marcela | CC | "Sí, empieza" (tras validar la hoja de tareas y listar sus pendientes); Claude leyó LEEME, DICCIONARIO y MANIFIESTO, verificó las reglas contra los CSV y listó supuestos | Reglas verificadas con 0 diferencias; 6 supuestos | `docs/contexto/hallazgos.md` (d7a5ae9) |
| 1.2 Matriz de requisitos | Marcela | CC | "Marca 1.1 y 1.2 como Hechas, y avanza con el 1.3"; Claude cruzó preguntas de negocio, datos, entregables y responsables | Matriz con brechas de la hoja de tareas | `docs/plan/matriz-requisitos.md` (d7a5ae9) |
| 1.3 Alcance y exclusiones | Marcela (apoyo de Mirna) | CC | Redactar alcance, entregables, exclusiones y supuestos | Borrador para la propuesta | `docs/comercial/alcance-y-exclusiones.md` (275e504) |
| Validación de tareas | Marcela | CC + Chrome | "En el project hay un artifact de asignación de tareas y quiero que la valides y me digas qué tengo por hacer" | Hoja actualizada (1.1 a 1.3 en Hecha) | hoja de tareas del proyecto |

## Conversaciones del proyecto en claude.ai (Web)

Conversaciones del proyecto "Solcomp Challenge" visibles desde la cuenta de Marcela (2026-12-04). Es la única que aparece: las de otros integrantes no se ven desde esta cuenta; pasar su transcript para agregarlas.

| Fecha | Quién | Conversación | Prompt | Resultado | Enlace |
|---|---|---|---|---|---|
| 2026-11-19 | Marcela | Análisis de hash y semilla en requerimientos | "puedes analizar el documento de requerimientos e indicarme cómo podríamos abordar la parte del hash del archivo y si hay algo que pueda deducir que debemos evaluar la semilla" | Verificar el hash antes de cargar (primera compuerta); tabla de control de lotes; idempotencia en dos capas (hash de archivo + MERGE por clave natural); leer conteos del manifiesto en vez de fijarlos en el código; la semilla no es un requisito evaluable | https://claude.ai/chat/4d8f2d0b-d29e-40d4-8c20-e66378e56d83 |

## Fase 2 — Modelo dimensional

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 2.1 Perfilado | Gerson | CC | Perfilar los 5 M de líneas (reglas, nulos, rangos) | Informe y notebook | `docs/contexto/perfilado.md`, `notebooks/perfilado.ipynb` (ae10630) |
| Prompts de la fase | Ismael | CC | Definir decisiones D1 a D6 y un prompt por tarea con contexto común | Guía de prompts | `docs/plan/prompts-fase-2.md` (edbcc65) |
| 2.2 a 2.4, 2.6b | Gerson *(reconstruido)* | CC | Seguir los prompts de `prompts-fase-2.md` | Grano, dimensiones, hechos y justificación | `docs/arquitectura/` (f197ffe) |
| 2.6a Diagrama | Antonio | CC | Rehacer el diagrama estrella como bosquejo visual al estilo de la vista de modelo de Power BI (sin crear el modelo en Fabric). Dimensiones en una fila arriba y hechos apilados a la izquierda. Conexiones con cajas `1` y `*` y flecha del filtro, por el lado derecho. Nombres de tabla en una línea. Guardar como SVG y reemplazar el Mermaid | `modelo-estrella.svg` y `modelo-estrella.md` actualizados | `docs/arquitectura/modelo-estrella.svg` (aa5c10f) |
| 2.5 y 2.7 Control y DDL | Ismael, Gerson *(reconstruido)* | CC | Tablas de control y DDL en Lakehouse | Scripts SQL/PySpark | `fabric/sql/` (f197ffe) |

## Fase 3 — Cargas y calidad

Filas armadas desde los commits y la evidencia del repo (a 2026-12-04). Los prompts reales de las filas *reconstruido* se completan con los transcripts de cada sesión.

| Tarea | Quién | Herramienta | Prompt / instrucción (resumen) | Resultado | Evidencia |
|---|---|---|---|---|---|
| 3.1 Capas | Gerson *(reconstruido)* | CC | Crear esquemas bronze, silver y gold en `lh_gastos`; nomenclatura de capas | Esquemas y guía de nomenclatura; luego tablas de bronce en snake_case minúsculas | `fabric/sql/bronze/`, `docs/arquitectura/capas-y-nomenclatura.md` (d9a8c93, 4b7205d) |
| 3.2 Carga de catálogos | Ismael *(reconstruido)* | CC | Cargar los 5 catálogos a las dimensiones | Notebook de carga | `notebooks/carga_catalogos.py` (edbcc65) |
| 3.4 Reglas de cálculo | Ismael *(reconstruido)* | CC | Función HALF_UP de `base_neta`, `impuesto` y `total_linea`, sin excepción de inventario; prueba contra los dos lotes | Función Spark, referencia en Python y prueba | `notebooks/reglas_calculo.py`, `tests/test_reglas_calculo.py` (edbcc65). Revisión de apoyo de Marcela (2026-12-01): aprobada sin cambios |
| 3.3 Carga inicial | Gerson *(reconstruido)* | CC | CSV a bronce y a `fact_gastos` / `fact_gastos_presupuesto` con MERGE, reglas de 3.4, llaves sustitutas y registro en tablas de control | Notebook de carga inicial | `notebooks/carga_inicial.py` (16e3e39) |
| 3.5 Controles de calidad | Antonio | CC | "Comencemos con mi siguiente tarea que es la 3.5". Claude leyó la hoja de tareas, la carga, los DDL, el perfilado, el LEEME y el manifiesto; escribió cuatro consultas T-SQL de solo lectura (conteo y hash, 4 líneas por documento, suma de totales, huérfanos y unicidad), las ejecutó y forzó cada control para comprobar que detecta fallas | 0 diferencias en los 4 controles; corrida completa en 21.8 s sobre 4.9 M de líneas | `fabric/sql/calidad/`, `scripts/ejecutar_calidad.ps1`, `evidence/resultados_pruebas/3.5-controles-de-calidad.md` (3f159e4) |
| 3.6 Métricas de referencia | Antonio | CC | "Continuemos con la tarea 3.6". Claude generó la línea base de la carga inicial (conteos, gasto por estado y totales) como consulta T-SQL y la ejecutó con `scripts/ejecutar_calidad.ps1 -Carpeta metricas` (11.2 s) | Línea base para las pruebas 1 y 2 | `fabric/sql/metricas/01_metricas_referencia.sql`, `evidence/resultados_pruebas/3.6-metricas-de-referencia.md` (57508ba) |
| 0.8, 1.E, 2.E Bitácoras | Marcela | CC | Crear la bitácora de IA y la hoja de evidencia con los commits de las Fases 0 a 2; actualizar con la Fase 3 | Este documento y `hoja-evidencia.md` | c4596ac y commit posterior |

## Aprendizajes

- Con el contexto común pegado al inicio de cada prompt, cada tarea lee del repo la salida de la anterior y el equipo no depende de copiar y pegar entre chats.
- Verificar los datos directamente (no solo el LEEME) evitó dos supuestos falsos: la excepción de inventario no aplica (todo es `GASTO`) y los datos válidos no traen errores.
- Los CSV de más de 100 MB no caben en GitHub: se excluyeron del repo y se comparten por otro medio.
