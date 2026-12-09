# Medidas DAX del modelo Control de Gastos (tarea 5.2)

Responsable: Antonio Lagunas · Fase 5. Las 39 medidas viven en la tabla **Medidas** del modelo publicado `Control de Gastos` y en su TMDL ([`Medidas.tmdl`](Control%20de%20Gastos.SemanticModel/definition/tables/Medidas.tmdl)), organizadas en las carpetas de visualización Gasto, Documentos, Presupuesto, Desviación, Mes parcial, Recurrencia, Periodo parcial, Incremental y Concentración (estas dos últimas, con 9 medidas, se agregaron en la 5.4). `Medidas` es una tabla calculada sin datos (`ROW("Medidas", BLANK())`, con su única columna oculta) que no se relaciona con nada. Importes en GTQ, siempre base neta (sin impuesto) salvo donde se dice.

## Reglas que aplican todas

- **Solo documentos vigentes** cuentan en el gasto de negocio: el filtro es `Estado del documento[Cuenta en métricas] = TRUE`. Las medidas de documentos anulados y el total del documento son la excepción y lo dicen en su descripción.
- **Mes parcial** ([criterio de noviembre](../docs/arquitectura/criterio-noviembre.md)): se calcula desde la última fecha de documento cargada (hoy 2026-11-05, noviembre con 5 de 30 días), no se escribe a mano. El presupuesto de ese mes se prorratea por días cargados entre días del mes, y el mes se deja fuera de los totales y los rankings de desviación.
- **Sin cálculo de agregados implícitos:** las columnas numéricas del hecho están ocultas y el modelo desalienta las medidas implícitas.

## Gasto y documentos (carpetas Gasto y Documentos)

| Medida | Qué calcula |
|---|---|
| Gasto neto vigente | Base neta de documentos vigentes |
| Gasto neto anulado | Base neta de documentos anulados |
| Impuesto vigente | Impuesto de documentos vigentes |
| Gasto neto vigente de meses completos | Gasto neto vigente sin el mes parcial; es el gasto de totales y rankings |
| Participación del gasto | Gasto de la fila entre el gasto de todas las filas visibles (respeta segmentadores). Para proveedores, sucursales y familias |
| Total del documento | Suma del total de línea. Con un documento en contexto es su total con las cuatro líneas, incluso anulado; no se carga, se calcula aquí |
| Líneas vigentes, Documentos vigentes, Documentos anulados | Conteos (documentos distintos) |
| Tasa de anulación | Documentos anulados entre el total de documentos |
| Gasto promedio por documento | Base neta vigente entre documentos vigentes |

## Presupuesto y desviación (carpetas Presupuesto, Desviación, Mes parcial y Recurrencia)

| Medida | Qué calcula |
|---|---|
| Presupuesto | Suma del presupuesto mensual tal como viene, mes completo |
| Presupuesto comparable | Meses completos completos y el mes parcial prorrateado por días cargados |
| Presupuesto de meses completos | Presupuesto sin el mes parcial |
| Desviación absoluta | Gasto neto vigente menos presupuesto, solo meses completos |
| Desviación relativa | Desviación absoluta entre presupuesto (un 600 % es 7 veces el presupuesto) |
| Ejecución del presupuesto | Gasto entre presupuesto, solo meses completos |
| Gasto vigente del mes parcial, Presupuesto prorrateado del mes parcial, Desviación absoluta del mes parcial, Desviación relativa del mes parcial | La lectura aparte de noviembre: 5 días de gasto contra 5 días de presupuesto |
| Meses sobre presupuesto, Meses con presupuesto | Meses completos de la selección con gasto mayor al presupuesto y con presupuesto |
| Recurrencia de la desviación | Meses sobre presupuesto entre meses con presupuesto: un 100 % es una desviación que se repite cada mes |

## Periodo parcial (carpeta Periodo parcial)

| Medida | Qué calcula |
|---|---|
| Fecha de corte | Última fecha de documento cargada, sin importar filtros |
| Mes parcial | Periodo aaaa-mm del último mes si no está completo; vacío si lo está |
| Días cargados del mes parcial, Días del mes parcial | 5 y 30 hoy |
| Nota de periodo parcial | Texto para pie de gráfica cuando la selección incluye el mes parcial |
| Es mes completo (oculta) | 1 o 0 para un mes en contexto; sirve de filtro de visual |

## Incremental y concentración (carpetas Incremental y Concentración, tarea 5.4)

Las agregó Gerson Cifuentes con Claude Code el 2026-12-09 para la página 2 del tablero ([evidencia 5.4](../evidence/resultados_pruebas/5.4-pagina-2-tablero.md)). El incremental es el mes parcial del criterio 4.4. Hoy coincide con el lote `02_incremental`.

| Medida | Qué calcula | Valor hoy |
|---|---|---|
| Líneas cargadas del mes parcial | Líneas del mes parcial, vigentes y anuladas | 100,000 |
| Documentos cargados del mes parcial | Documentos distintos del mes parcial, vigentes y anulados | 25,000 |
| Tasa de anulación del mes parcial | Documentos anulados entre documentos del mes parcial | 1.92 % |
| Gasto diario del mes parcial | Gasto vigente del mes parcial entre días cargados | 25,181,632.49 |
| Gasto diario de meses completos | Gasto vigente por día con gasto de los meses completos del año del mes parcial, sin el filtro de fechas | 5,334,188.32 (enero a octubre 2026, 304 días) |
| Veces el gasto diario normal | Gasto diario del mes parcial entre el de meses completos | 4.72 |
| Proveedores con gasto | Proveedores de la selección con gasto vigente | 2,000 |
| Participación de los 10 mayores proveedores | Gasto de los 10 proveedores con más gasto entre el gasto de la selección (`TOPN` sobre `ALLSELECTED`) | 0.57 % |
| Participación de los 100 mayores proveedores | Igual, con los 100 mayores | 5.46 % |

## Validación contra la línea base (consultas DAX sobre el modelo publicado, 2026-12-08)

| Medida | Resultado | Contra |
|---|---|---|
| Gasto neto vigente / anulado | 5,413,189,973.23 / 109,940,668.58 | 4.1 |
| Impuesto vigente | 649,582,871.01 | 4.1 |
| Total del documento (todas las líneas) | 6,185,906,396.07 | 4.1 (total de línea) |
| Líneas / documentos vigentes; documentos anulados | 4,900,516 / 1,225,129; 24,871 | 4.1 |
| Gasto neto vigente de meses completos | 5,287,281,810.78 | Base neta vigente de la carga inicial (3.6) |
| Presupuesto / de meses completos / prorrateado de noviembre | 792,896,472.00 / 763,206,516.00 / 4,948,326.00 | `presupuestos.csv`; criterio 4.4 |
| Gasto vigente del mes parcial | 125,908,162.45 | 4.2 |
| Desviación relativa del mes parcial | 2,444 % (25.44 veces el presupuesto prorrateado) | 4.2 |
| Ejecución del presupuesto, meses completos | 692.77 % (6.93 veces) | Perfilado, orden de 7 veces |
| Recurrencia | 100 % (34 de 34 meses completos sobre presupuesto) | Consistente con el gasto 7 veces el presupuesto |
| Total del documento 1 a 5 | 4,035.80, 6,954.40, 3,040.65, 3,479.07, 6,923.34 | `total_documento` del origen; el documento 5 está anulado y conserva su total con gasto vigente vacío |

Medidas por contexto: región (participaciones 24.96 % a 25.04 %, suman 100 %) y mes (septiembre y octubre 2026 completos con desviación de 3.54 y 4.28 veces; noviembre con presupuesto comparable de 4,948,326.00).

## Límites conocidos

- **Pareto de proveedores** (porcentaje acumulado) no es una medida: con 2,000 proveedores su cálculo por fila es costoso. Se resuelve en el visual de la página 2 con un Top N y la participación.
- **Una gráfica mensual** con la desviación relativa deja vacío el mes parcial a propósito; para verlo, usar las medidas del mes parcial o la nota de periodo parcial.
- **Todo el gasto supera al presupuesto** (recurrencia 100 % en cada región), así que la recurrencia solo discrimina a nivel de sucursal y artículo; las listas priorizadas (pregunta 4) deben ordenarse por desviación absoluta y relativa.

## Prompt

> Sí, empecemos con la 5.2

Claude Code leyó la matriz de requisitos y el criterio de noviembre, creó las medidas en el modelo con el servidor MCP de modelado, las probó con consultas DAX contra las líneas base y exportó el TMDL.
