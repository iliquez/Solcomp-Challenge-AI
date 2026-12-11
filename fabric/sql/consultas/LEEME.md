# Consultas agregadas para la consulta con IA (tarea 7.2)

Responsable: Gerson Cifuentes (reasignada desde Marcela el 2026-12-11) · Apoyo: Ismael Liquez y Marcela Ambrosio · Fase 7.

Son cinco consultas, una por pregunta de negocio. La consulta con IA (7.3) las usa como herramientas: Claude ejecuta la consulta de la pregunta, lee el resultado y responde citando el archivo del que sale cada cifra. Cada consulta devuelve como máximo 35 filas, así que la IA nunca lee el detalle de los 5 millones de líneas.

Todas son T-SQL de solo lectura sobre el endpoint SQL de `lh_gastos` y siguen las mismas reglas que el tablero:
- **Gasto:** base neta (sin impuesto) de documentos vigentes.
- **Meses completos:** excluyen el mes parcial de la última carga ([criterio de noviembre](../../../docs/arquitectura/criterio-noviembre.md)).
- **Presupuesto:** el mensual de `presupuestos.csv`.

## Cómo se ejecutan

Desde la raíz del repo, en Windows PowerShell, con `az login` hecho:

```powershell
powershell -NoProfile -File .\scripts\ejecutar_calidad.ps1 -Carpeta consultas
```

Para una sola consulta: `-Archivo 03_concentracion_de_proveedores.sql`.

## Las cinco consultas

| # | Pregunta | Archivo | Cálculo | Resultados | Fuente | En el tablero |
|---|---|---|---|---|---|---|
| 1 | ¿Qué sucursales y conceptos explican las desviaciones del presupuesto? | [`01_desviaciones_por_sucursal_y_concepto.sql`](01_desviaciones_por_sucursal_y_concepto.sql) | Desviación = gasto − presupuesto de meses completos; relativa = desviación ÷ presupuesto; aporte = desviación del elemento ÷ desviación total | Por sucursal (12 filas), por familia (10) y los 10 artículos con mayor desviación | `fact_gastos`, `fact_gastos_presupuesto`, `dim_sucursal`, `dim_articulo` | Desviaciones del presupuesto |
| 2 | ¿Cómo evoluciona el gasto neto mensual por región? | [`02_gasto_mensual_por_region.sql`](02_gasto_mensual_por_region.sql) | Suma mensual por región. El mes parcial se marca y se acompaña del gasto por día, que sí se compara entre meses | 35 filas (2024-01 a 2026-11), una columna por región | `fact_gastos`, `dim_sucursal` | Gasto por mes y región |
| 3 | ¿Qué proveedores concentran el gasto? | [`03_concentracion_de_proveedores.sql`](03_concentracion_de_proveedores.sql) | Gasto por proveedor de mayor a menor y participación acumulada (Pareto) | Resumen de concentración (1 fila), por segmento (3) y los 10 mayores | `fact_gastos`, `dim_tercero` | Gasto de Proveedores |
| 4 | ¿Qué partidas deben revisarse primero y por qué? | [`04_partidas_a_revisar.sql`](04_partidas_a_revisar.sql) | Por artículo: desviación absoluta, relativa y tendencia (los últimos 3 meses completos contra los anteriores). La prioridad sale del promedio de las 3 posiciones, con una razón en texto | Las 10 primeras partidas | `fact_gastos`, `fact_gastos_presupuesto`, `dim_articulo` | Partidas a revisar |
| 5 | ¿Qué cambió tras la carga incremental? | [`05_cambio_tras_el_incremental.sql`](05_cambio_tras_el_incremental.sql) | Separa los lotes con la marca de agua del lote inicial en `silver.etl_lote`. Compara conteos, anulados, gasto, ritmo por día, ticket y veces el presupuesto (el del incremental, prorrateado) | Lote contra lote (2 filas) y cambio de participación por sucursal (12) | `silver.etl_lote`, `fact_gastos`, `fact_gastos_presupuesto`, `dim_sucursal` | Qué cambió con el incremental |

## Resultados al 2026-12-11 y contraste con el tablero

Corrieron en 26 s en total: 14.0 s la primera, que incluye abrir la conexión, y de 2.2 a 3.6 s las demás. Las cifras coinciden con el tablero, que ya está verificado contra SQL en sus 5 páginas.

| # | Respuesta corta | Contraste |
|---|---|---|
| 1 | Todas las sucursales superan su presupuesto entre 522 % y 683 %. Ninguna explica la desviación sola: Sucursal 01 aporta 8.5 % y Sucursal 10, 8.2 %. Por familia, Equipamiento aporta 12.0 % y Servicios 8.0 %. El artículo con mayor desviación es el 0029 (78.7 M) | Igual que las conclusiones de la página 1 |
| 2 | El gasto mensual es parejo entre regiones (cada una cerca del 25 %). Sube cada octubre a diciembre. Noviembre 2026 es parcial: 125.9 M en 5 días, 25.2 M por día contra unos 5.3 M en 2026 | Igual que la 4.2 y la página 3 |
| 3 | No hay concentración: los 10 mayores suman 0.57 %, los 100 mayores 5.46 % y el 20 % con más gasto, 21.2 %. Para llegar al 80 % del gasto hacen falta 1,575 de 2,000 proveedores. Por segmento: Pequeño 49.5 %, Mediano 36.2 % y Corporativo 14.4 % | El tablero dice 1,580 porque su curva de Pareto agrupa los proveedores de 1 % en 1 %; la consulta cuenta proveedor por proveedor |
| 4 | Revisar primero los artículos 0056, 0072, 0029, 0034 y 0093. Destacan por monto y gastan de 11 a 16 veces su presupuesto, aunque su desviación mejoró en los últimos 3 meses | Igual que la tabla de partidas de la página 1, ya corregida |
| 5 | El incremental trae 100,000 líneas y 25,000 documentos en 5 días. Un día del incremental gasta 4.7 veces un día normal de 2026, sobre todo por volumen: de 1,160 a 4,904 documentos por día y un ticket +11.7 %. Contra su presupuesto prorrateado gasta 25.44 veces, frente a 4.64 en los meses completos de 2026. La participación por sucursal cambia como mucho 0.33 puntos | Igual que la 4.2, la 4.4 y la página 3 |

## Prompt

> Sí, la 7.2
