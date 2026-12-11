# Diseño del agente de seguimiento de cargas (tarea 8.1)

Responsable: Gerson Cifuentes (reasignada desde Marcela el 2026-12-11) · Apoyo: Ismael Liquez y Marcela Ambrosio · Fase 8.

El reto pide "un agente que supervise ejecuciones y alerte sobre una prueba fallida". La matriz de requisitos lo concreta así: registrar estado, duración y filas de cada carga y alertar ante un fallo. La prueba 5 es demostrar la alerta y el tratamiento del error con un fallo controlado.

## Decisión

**El agente es Claude con una herramienta de solo lectura y una skill del proyecto**, igual que la consulta con IA ([7.3](../../evidence/resultados_pruebas/7.3-consulta-ia.md)).

- **La herramienta decide si hay alerta.** Aplica reglas fijas sobre las tablas de control y devuelve los hallazgos. Así la alerta no depende de la redacción de la IA y se puede repetir y probar.
- **Claude explica la alerta.** Lee el resultado, redacta el resumen, explica la causa y propone la acción.
- **La IA nunca lee el detalle de los datos.** Solo lee filas de control y conteos.

| Pieza | Archivo (se construye en la 8.2) | Qué hace |
|---|---|---|
| Herramienta | `scripts/agente_cargas.ps1` | Consulta las tablas de control y los conteos de gold en el endpoint SQL de `lh_gastos`, aplica las reglas de alerta y devuelve JSON con el estado, los lotes, las ejecuciones, los rechazos y las alertas. Sale con código 1 si hay una alerta crítica, para poder usarla en una tarea programada |
| Instrucciones para Claude | `.claude/skills/agente-cargas/SKILL.md` | Claude ejecuta la herramienta y emite el resumen con el formato de abajo. No inventa estados ni cifras |
| Registro de alertas | `evidence/resultados_pruebas/8.3-…` (en la prueba 5) | Cada corrida con alerta deja el JSON y el resumen como evidencia |

No se usa Data Activator ni otro servicio de alertas de Fabric: dependen de la capacidad (ver la [7.1](capacidad-consulta-ia.md)) y no son necesarios para el prototipo.

## Qué lee

Todo es de solo lectura, sobre el endpoint SQL de `lh_gastos`:

| Fuente | Columnas que usa | Para qué |
|---|---|---|
| `silver.etl_lote` | `LoteId`, `Archivo`, `Sha256`, `TipoLote`, `FilasLeidas`, `FilasCargadas`, `FilasRechazadas`, `WatermarkFechaActualizacion`, `Estado`, `FechaInicio`, `FechaFin` | Estado y filas de cada archivo cargado (un lote por archivo) |
| `silver.etl_ejecucion` | `LoteId`, `Proceso`, `Estado`, `FechaInicio`, `FechaFin`, `DuracionSegundos`, `FilasProcesadas`, `MensajeError` | Duración, filas y error de cada proceso: `CargaBronce`, `CargaGastos`, `CargaPresupuesto` y `CargaCatalogos` |
| `silver.dq_rechazos` | `LoteId`, `TablaOrigen`, `LlaveNatural`, `ReglaIncumplida`, `Motivo` | Rechazos por regla (`Duplicado`, `ReferenciaInexistente`, `CampoObligatorio`, `ImporteInconsistente`); usa conteos y hasta 3 ejemplos por regla, nunca `RegistroOriginal` completo |
| `gold.fact_gastos`, `gold.fact_gastos_presupuesto` | Conteo de filas y huella (suma de `LineaId`) | Integridad: que lo cargado cuadre con los lotes exitosos |
| `MANIFIESTO.json` (en el repositorio) | `ruta`, `filas_datos` | Filas esperadas por archivo |

Por defecto revisa los lotes de los últimos 7 días. Con el parámetro `-Todos` revisa todos, y con `-LoteId` uno solo.

## Cuándo alerta

| # | Regla | Nivel | Condición |
|---|---|---|---|
| R1 | Carga fallida | **Crítica** | Un lote o una ejecución tiene `Estado = 'Fallido'`; se incluye su `MensajeError` |
| R2 | Integridad de gold | **Crítica** | Las filas de `fact_gastos` no son la suma de `FilasCargadas` de los lotes exitosos de `detalle_documentos`, o hay más filas que líneas distintas (`LineaId`) |
| R3 | Carga colgada | **Crítica** | Un lote o una ejecución sigue `EnCurso` más de 30 minutos después de empezar |
| R4 | Filas que no cuadran | Advertencia | En un lote exitoso, `FilasLeidas` ≠ `FilasCargadas` + `FilasRechazadas` |
| R5 | Distinto del manifiesto | Advertencia | Un lote de `01_inicial` o `02_incremental` leyó un número de filas distinto al de `MANIFIESTO.json` |
| R6 | Registros en cuarentena | Advertencia | El lote tiene filas en `dq_rechazos`. En un lote de tipo `Prueba` es lo esperado, y la alerta lo dice: es la "prueba fallida" que el reto pide detectar |
| R7 | Carga lenta | Información | Una ejecución de 30 s o más procesó menos de un tercio de las filas por segundo de la mediana de su mismo proceso, por ejemplo el `MERGE` incremental frente a la carga inicial. El mínimo de 30 s evita marcar las cargas a bronce de archivos chicos, que son casi todo arranque |

El estado general es **ALERTA** si hay alguna regla crítica o de advertencia. Si solo hay información, es **OK con observaciones**, y si no hay hallazgos, **OK**.

## Qué resumen emite

Claude responde siempre con esta estructura, en español:

1. **Estado general** en una línea: OK, OK con observaciones o ALERTA, con el número de alertas por nivel.
2. **Alertas**, de la más grave a la más leve: regla, lote o proceso, qué pasó con sus cifras, causa probable y acción sugerida. Por ejemplo, "revisar los 3 registros en cuarentena de `importe_inconsistente.csv`; la regla `ImporteInconsistente` los separó y no entraron a `fact_gastos`".
3. **Cargas del periodo**: una tabla por lote con archivo, tipo, estado, inicio, duración, filas leídas, cargadas y rechazadas.
4. **Integridad**: filas de `fact_gastos` y su huella contra lo esperado, para confirmar que una prueba fallida no tocó los datos válidos.
5. **Fuente**: la herramienta, la hora de la corrida y el rango de lotes revisado.

## Cómo se usa

- **Después de cada carga:** en Claude Code, pedir "revisa las cargas" o usar `/agente-cargas`.
- **Programado (opcional):** la herramienta puede correr sola, por ejemplo con el Programador de tareas de Windows. Su código de salida (1 si hay una alerta crítica) sirve para disparar un aviso. No se configura en el prototipo.

## La prueba 5 (tarea 8.3)

Para demostrar la alerta y el tratamiento del error se hacen dos fallos controlados, uno por vez:

1. **Prueba fallida por calidad (R6):** se inyecta uno de los archivos de `03_pruebas_controladas`, como lote de tipo `Prueba`. El agente debe alertar con la regla y los registros en cuarentena, y la integridad de `fact_gastos` debe seguir igual: 5,000,000 filas y la misma huella.
2. **Carga fallida (R1):** una carga que se interrumpe a propósito, por ejemplo con un archivo con una columna menos. El agente debe alertar como crítica con el `MensajeError`, y el lote debe quedar `Fallido` sin filas nuevas en gold.

**Dependencia con la 8.4 (Antonio):** la carga de un archivo de `03_pruebas_controladas` como lote `Prueba` es parte de las pruebas controladas. Si la 8.4 no está lista al hacer la 8.3, la 8.3 inyecta el archivo que necesite con el notebook de carga y lo documenta.

## Estado actual de las tablas de control (2026-12-11)

| Tabla | Contenido |
|---|---|
| `etl_lote` | 10 lotes, todos `Exitoso`: 8 de tipo Inicial y 2 Incremental. Ninguno de tipo `Prueba` todavía |
| `etl_ejecucion` | 13 ejecuciones exitosas: `CargaBronce` (6.7 a 14.0 s), `CargaCatalogos` (8.7 a 10.9 s), `CargaPresupuesto` (14.5 s) y `CargaGastos` (42.9 y 65.3 s) |
| `dq_rechazos` | Vacía |

Con este estado, el agente debería responder OK con una observación R7: el `MERGE` del incremental procesó unas 2,300 filas por segundo, contra unas 75,000 de la carga inicial.

## Prompt

> Sí, la 8.1
