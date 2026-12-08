# Criterio para noviembre parcial (tarea 4.4)

Responsable: Antonio Lagunas (asumida desde Marcela Ambrosio, que no puede ejecutarla por ahora) · Apoyo: Marcela Ambrosio · Fase 4 · Borrador para decisión del equipo.

## Decisión propuesta

**Noviembre 2026 se muestra aparte, rotulado como periodo parcial, y se compara contra el presupuesto prorrateado por los días cargados. No entra en los totales de 2026 ni en los rankings de desviación que se leen contra meses completos.**

El problema: el incremental solo trae del 1 al 5 de noviembre (5 de 30 días), pero `presupuestos.csv` trae noviembre completo. Si se compara tal cual, el gasto de 5 días contra el presupuesto de 30 días da un porcentaje de ejecución que no significa nada.

## Regla

1. **Mes parcial:** el mes de la fecha máxima de documento cargada (`MAX(FechaDocumento)` en `gold.fact_gastos`), cuando esa fecha no es el último día del mes. Hoy: noviembre 2026, con corte el 2026-11-05. La regla no nombra a noviembre: si mañana se carga otro lote, el corte se mueve solo.
2. **Días cargados:** días del mes con documentos hasta la fecha máxima (5 en noviembre).
3. **Presupuesto comparable de un mes parcial:** presupuesto mensual × días cargados ÷ días del mes. Para noviembre: 29,689,956.00 × 5 ÷ 30 = 4,948,326.00 GTQ.
4. **Meses completos** (enero 2024 a octubre 2026): sin cambios, gasto vigente contra presupuesto del mes.
5. **Dónde aparece noviembre:** en tarjetas y gráficas con la etiqueta "Nov 2026 (parcial, 5 de 30 días)". No se suma al acumulado de 2026 ni entra en el ranking de sucursales y conceptos de la pregunta 1; el acumulado de 2026 se rotula "enero a octubre".

Gasto = base neta de documentos Vigentes, sin impuesto, como en el resto del modelo.

## Por qué este criterio

Con los datos cargados (fuente: [4.2](../../evidence/resultados_pruebas/4.2-variaciones-incremental.md)):

| Lectura | Valor | Problema |
|---|---|---|
| Gasto 1 al 5 de noviembre | 125,908,162.45 GTQ | |
| Contra el mes completo (29,689,956.00) | 4.24 veces | Compara 5 días contra 30: subestima la desviación y se parece al 4.6 de los meses normales por casualidad |
| Contra el presupuesto prorrateado (4,948,326.00) | 25.44 veces | Es la comparación de igual a igual y muestra que noviembre gasta mucho más que lo normal |
| Meses completos de 2026 (enero a octubre) | 1,621,593,250.63 contra 349,293,600.00 = 4.64 veces | Referencia para leer noviembre |

- **Prorratear** es la única comparación de igual a igual: los mismos días de gasto contra los mismos días de presupuesto. El mes completo hace parecer normal un noviembre que no lo es.
- **Mostrarlo aparte** evita que el 25.4 contamine los totales y los rankings, que se leen contra meses completos. Mezclarlos movería el acumulado de 2026 y sesgaría la lista de partidas a revisar primero.
- **Prorrateo uniforme por día:** `presupuestos.csv` es mensual, no diario, y no se inventa un patrón dentro del mes. Si el equipo prefiere otro reparto (por días hábiles, por ejemplo), cambia solo el factor de la regla 3.

## Qué queda por definir y límites

- **Aprobación del equipo:** el criterio es libre y se evalúa por su justificación (`docs/contexto/hallazgos.md`). Esta propuesta debe confirmarla el equipo antes de usarse en el tablero; Marcela, dueña de las medidas (5.2), debe conocerla porque las implementa.
- **Medidas (5.2):** deben implementar las reglas 1 a 3 en DAX con el mes parcial calculado desde `MAX(FechaDocumento)`, no escrito a mano.
- **Salto de volumen:** el gasto diario de noviembre es unas 4.7 veces el de 2026 en la carga inicial, parejo en todas las sucursales y familias. Ningún criterio de presupuesto lo corrige; el prorrateo solo lo hace visible.
- **No se corrigió ningún dato:** el criterio es de presentación. Gold y las cargas no cambian.

## Prompt

> la 4.2 y 4.3 ya estan hechas revisa, y luego podemos empezar con 4.4

Claude Code leyó las evidencias 4.1 a 4.3, la matriz de requisitos y los documentos del modelo, y redactó esta propuesta con las cifras de la evidencia 4.2.
