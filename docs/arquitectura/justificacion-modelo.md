# Justificación del modelo dimensional

Tarea 2.6b. Resume y justifica las decisiones de [`grano-y-decisiones.md`](grano-y-decisiones.md), [`dimensiones.md`](dimensiones.md) y [`hechos.md`](hechos.md); el diagrama está en [`modelo-estrella.md`](modelo-estrella.md) y los scripts en [`fabric/sql/`](../../fabric/sql/LEEME.md). Cifras de [`perfilado.md`](../contexto/perfilado.md).

## 1. Por qué una estrella

Las cinco preguntas del caso agregan una sola medida (gasto neto) o la comparan con otra (presupuesto) cortando por sucursal, concepto, región, proveedor, mes y lote. Eso es lo que una estrella hace bien: dos hechos con medidas aditivas y siete dimensiones pequeñas (la más grande, terceros, tiene 2,000 filas), sin joins entre dimensiones. Los datos de origen ya vienen limpios (0 nulos, 0 duplicados, 0 huérfanos en los lotes válidos), así que el modelo no necesita una capa de corrección: los errores solo aparecen en las pruebas controladas y se desvían a cuarentena.

## 2. Grano

- **Gasto (`fact_gastos`): la línea de documento.** Es el nivel más fino del origen y permite cualquier agregación; un grano por documento perdería el artículo (el "concepto" de la pregunta 1). Cada línea lleva integrada su cabecera, de modo que no hay tabla de cabecera ni riesgo de multiplicar filas al unirlas. Son 5,000,000 de filas, vigentes y anuladas.
- **Presupuesto (`fact_gastos_presupuesto`): mes × sucursal × artículo** (50,400 filas), el grano del origen y el nivel donde se compara contra el gasto.
- **Dos hechos separados** porque no comparten grano ni dimensiones (el presupuesto no tiene operador, tercero, estado ni tipo); se combinan por sucursal, artículo y mes.

## 3. Llaves sustitutas, miembro -1 y fecha

- **Llaves sustitutas** (`SucursalSk`, `ArticuloSk`...) en todas las dimensiones salvo fecha, y solo ellas en los hechos (R3): aíslan el modelo de los códigos del origen (`sucursal_id` "no es una clave dimensional", dice el diccionario) y mantienen estables las relaciones si un código cambia. Son columnas IDENTITY de Delta, que en Fabric son `BIGINT`.
- **Miembro -1 "Desconocido".** Si una llave de negocio no se encuentra, la fila no se pierde ni queda con llave nula: apunta al miembro -1 y el caso se registra en `silver.dq_rechazos`. Así los totales siempre cuadran con el origen. El miembro -1 de estado tiene `CuentaEnMetricas = false`, para que un documento sin estado reconocido nunca infle el gasto.
- **`dim_fecha` con llave natural.** La llave es la propia fecha (columna `Fecha`): es única, legible y se ordena sola, y una llave sustituta no aporta nada a un calendario. Por eso no tiene miembro -1; cuando la fecha no aplica, el hecho guarda NULL. Cubre 2024-01-01 a 2026-12-31 (1,096 días), el rango de los documentos y del presupuesto. `FechaVencimiento` y `FechaActualizacion` quedan en el hecho como datos informativos, sin relación con el calendario.

## 4. Decisiones D1 a D6 y qué resuelven

| Decisión | Efecto en el modelo |
|---|---|
| D1 métricas, fechas, `DocumentoId`, `LineaId` | El hecho conserva el rastro al origen y la llave natural de la carga |
| D2 fecha ligada a `FechaDocumento`, NULL si no aplica | Un calendario compartido; sin fechas inventadas |
| D3 forma de trabajo de Lakehouse | Tablas Delta, scripts en Spark/PySpark, llaves IDENTITY, restricciones solo las que Delta soporta |
| D4 familia dentro de artículo | Una dimensión menos; la familia (10 valores) es un atributo |
| D5 grano mes × sucursal × artículo | 50,400 filas de presupuesto, comparables con el gasto |
| D6 (ajustada) `total_documento` omitido | No se carga: el total del documento se calcula en el modelo semántico sumando `TotalLinea` por `DocumentoId`, sin duplicarlo en cada línea |

## 5. Cómo responde cada pregunta

| # | Pregunta | Hecho(s) y dimensiones | Filtro |
|---|---|---|---|
| 1 | Sucursales y conceptos que explican las desviaciones | Gasto y presupuesto por sucursal, artículo (con familia) y mes | Estado Vigente |
| 2 | Gasto neto mensual por región | Gasto por la `Region` de `dim_sucursal` y el `AnioMes` de `dim_fecha` | Vigente |
| 3 | Proveedores que concentran el gasto | Gasto por `dim_tercero` (y su segmento) | Vigente |
| 4 | Partidas a revisar primero y por qué | Desviación por artículo, sucursal y mes; recurrencia; tercero como causa | Vigente |
| 5 | Qué cambió tras el incremental | Gasto por `FechaActualizacion` (lote) y por estado; conteos de `silver.etl_lote` | Vigente para gasto; sin filtro para contar anulados |

Todas se resuelven dentro de la estrella. La tabla de aditividad y el detalle por pregunta están en `hechos.md`.

## 6. Reglas de negocio aplicadas

- **Solo vigentes cuentan:** el filtro es `CuentaEnMetricas = true`; los anulados (2 % de los documentos) se cargan completos y se excluyen solo al medir.
- **Importes decimales con HALF_UP por línea**, sin impuesto en la comparación contra el presupuesto; el perfilado confirmó 0 diferencias de cálculo en las 5,000,000 de líneas.
- **Todo es Gasto:** la excepción de inventario no aplica y no se implementa.
- **Cargas idempotentes** con `MERGE` por `LineaId` (gasto) y por `FechaPresupuesto` + `SucursalSk` + `ArticuloSk` (presupuesto), respaldadas por el hash de cada archivo en `silver.etl_lote`.
- **Convenciones de nombres:** tablas en snake_case, columnas y valores de dominio en PascalCase; el modelo vive en la capa gold y los controles en la silver.

## 7. Limitaciones

- **Sin SCD tipo 2.** Los catálogos no traen historial, así que cada dimensión guarda el valor actual y no se versiona.
- **Noviembre parcial.** El incremental trae solo 5 días de noviembre y el presupuesto de noviembre es mensual completo. El modelo no lo resuelve: el criterio (prorratear el presupuesto o mostrar noviembre aparte) se fija en la medida del tablero y debe dejarse escrito.
- **Sin llaves primarias ni foráneas impuestas.** Delta en Fabric rechazó ambas al probarlas; solo se cumplen `NOT NULL` y `CHECK`. La unicidad y las relaciones las garantizan el `MERGE` y los controles de calidad (tarea 3.5).
- **Llaves IDENTITY con huecos.** Son únicas y crecientes, pero no contiguas; nada debe depender de que no haya huecos.
- **Total del documento fuera del modelo físico.** Al omitir `total_documento` no hay una comparación directa contra el total de la cabecera; el control de "importe inconsistente" se hace recalculando `BaseNeta`, `Impuesto` y `TotalLinea` de cada línea.
- **Gasto muy por encima del presupuesto.** El gasto vigente es del orden de 7 veces el presupuesto (cálculo grueso del perfilado). El modelo lo soporta, pero la pregunta 4 debe ordenar por desviación relativa y recurrencia, no solo por monto.
- **No probado todavía:** la carga real de datos, la lectura desde Power BI (Direct Lake) y la consulta de ejemplo de la pregunta 1.

## 8. Pendientes que se derivan de las decisiones del 2026-11-30

1. **Control "suma de `total_documento`" (tarea 3.5):** la hoja de tareas y la matriz de requisitos lo mencionan; al omitir el campo hay que ajustar esa tarea.
2. **Valores en PascalCase:** la carga debe convertir los valores de dominio del origen (por ejemplo `VIGENTE` → `Vigente`, `GASTO` → `Gasto`) antes de buscarlos en las dimensiones; si no, caerían al miembro -1.
3. **Parámetro `USUARIO`:** las cargas (3.2 y 3.3) deben usar el mismo parámetro para `UsuarioCarga`.
4. **Nombres de columna en consultas y Power BI:** al ser PascalCase, las medidas y consultas deben escribirse con esos nombres.
