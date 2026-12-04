# Tarea 2.6a: Modelo estrella

Diagrama del modelo definido en [`dimensiones.md`](dimensiones.md) y [`hechos.md`](hechos.md), dibujado al estilo de la vista de modelo de Power BI. Las siete dimensiones van en una fila arriba y los dos hechos apilados a la izquierda. Cada conexión es de uno a muchos: una fila de la dimensión se usa en muchas filas del hecho. Las llaves sustitutas llevan el sufijo `Sk`.

![Modelo estrella: 2 hechos y 7 dimensiones](modelo-estrella.svg)

Archivo fuente: [`modelo-estrella.svg`](modelo-estrella.svg) (se abre en cualquier navegador).


## Cómo leerlo

Cada conexión sale por el lado derecho del hecho y sube a la dimensión. La caja `1` marca el lado uno (dimensión), la caja `*` el lado muchos (hecho) y el triángulo indica hacia dónde se propaga el filtro: de la dimensión al hecho. `dim_sucursal`, `dim_articulo` y `dim_fecha` tienen dos conexiones porque las usan los dos hechos. El diagrama muestra las llaves y los atributos principales; el detalle de columnas está en [`dimensiones.md`](dimensiones.md) y [`hechos.md`](hechos.md).

| Relación | Cardinalidad | Nota |
|---|---|---|
| Dimensión → `fact_gastos` por las 6 llaves sustitutas | Uno a muchos | Cada fila del hecho apunta a exactamente una fila de la dimensión; si la llave no se resuelve, apunta al miembro -1 |
| `dim_fecha` → `fact_gastos` por `FechaDocumento` | Cero o uno a muchos | La fecha puede ser NULL cuando no aplica |
| `dim_sucursal`, `dim_articulo` → `fact_gastos_presupuesto` | Uno a muchos | Mismas dimensiones que el gasto |
| `dim_fecha` → `fact_gastos_presupuesto` por `FechaPresupuesto` | Cero o uno a muchos | Primer día del mes del periodo |

`FechaVencimiento` y `FechaActualizacion` son columnas informativas de `fact_gastos` y no se relacionan con `dim_fecha`. `fact_gastos_presupuesto` no tiene operador, tercero, estado ni tipo porque el presupuesto no se define a ese nivel. Los dos hechos se combinan por sucursal, artículo y fecha (mes).
