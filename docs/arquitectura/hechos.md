# Tarea 2.4: Hechos

Parte de [`grano-y-decisiones.md`](grano-y-decisiones.md) y [`dimensiones.md`](dimensiones.md). Tablas Delta en el esquema `gold` del Lakehouse `lh_gastos`. Columnas en PascalCase; en "Origen" se conservan los nombres de la fuente.
**Regla de resolución de llaves** (todas las llaves a dimensiones, sufijo `Sk`): se busca la llave de negocio del origen en la dimensión y se toma su llave sustituta; si no existe, se escribe `-1` ("Desconocido") y el caso va a `silver.dq_rechazos`. La llave nunca queda nula. La fecha no tiene -1: si no aplica queda NULL.

## fact_gastos (grano: una línea de documento; 5,000,000 filas)

### Llaves

| Columna | Tipo | Nulo | Origen | Dimensión y resolución |
|---|---|---|---|---|
| `SucursalSk` | BIGINT | No | `documentos.sucursal_id` | `dim_sucursal.SucursalId`; si no existe, -1 |
| `ArticuloSk` | BIGINT | No | `detalle_documentos.articulo_id` | `dim_articulo.ArticuloId`; si no existe, -1 |
| `OperadorSk` | BIGINT | No | `documentos.operador_id` | `dim_operador.OperadorId`; si no existe, -1 |
| `TerceroSk` | BIGINT | No | `documentos.tercero_id` | `dim_tercero.TerceroId`; si no existe, -1 |
| `EstadoDocumentoSk` | BIGINT | No | `documentos.estado` | `dim_estado_documento.EstadoCodigo` (valor en PascalCase); si no existe, -1 |
| `TipoDocumentoSk` | BIGINT | No | `documentos.tipo` | `dim_tipo_documento.TipoCodigo` (valor en PascalCase); si no existe, -1 |

### Fecha

| Columna | Tipo | Nulo | Origen | Regla |
|---|---|---|---|---|
| `FechaDocumento` | DATE | Sí | `documentos.fecha_documento` | Se relaciona con `dim_fecha.Fecha`; NULL si no aplica o no es válida |
| `FechaVencimiento` | DATE | Sí | `documentos.fecha_vencimiento` | Informativa; no se relaciona con `dim_fecha` |
| `FechaActualizacion` | TIMESTAMP | No | `documentos.fecha_actualizacion` | Marca del lote de extracción: `2026-10-31 23:59:59` (inicial) o `2026-11-05 23:59:59` (incremental). Identifica el lote sin unir `etl_lote`; no se relaciona con `dim_fecha` |

### Columnas degeneradas

| Columna | Tipo | Nulo | Origen | Regla |
|---|---|---|---|---|
| `DocumentoId` | INT | No | `detalle_documentos.documento_id` | Identifica el documento; no tiene dimensión |
| `LineaId` | INT | No | `detalle_documentos.linea_id` | Llave natural del `MERGE`: una fila por `LineaId` |

### Métricas

| Columna | Tipo | Nulo | Origen |
|---|---|---|---|
| `Cantidad` | INT | No | `detalle_documentos.cantidad` |
| `PrecioUnitario` | DECIMAL(18,2) | No | `detalle_documentos.precio_unitario` |
| `DescuentoPct` | INT | No | `detalle_documentos.descuento_pct` (0, 5 o 10) |
| `BaseNeta` | DECIMAL(18,2) | No | `detalle_documentos.base_neta`: cantidad × precio × (1 − descuento/100), HALF_UP; sin impuesto |
| `Impuesto` | DECIMAL(18,2) | No | `detalle_documentos.impuesto`: BaseNeta × 12 %, HALF_UP |
| `TotalLinea` | DECIMAL(18,2) | No | `detalle_documentos.total_linea`: BaseNeta + Impuesto |

Las filas con una métrica faltante no llegan al hecho: se rechazan a `silver.dq_rechazos`. **El campo `total_documento` del origen no se carga**: el total del documento se calcula en el modelo semántico (suma de `TotalLinea` por `DocumentoId`).

### Control

| Columna | Tipo | Nulo | Origen |
|---|---|---|---|
| `FechaCarga` | TIMESTAMP | No | `current_timestamp()` de la carga |
| `UsuarioCarga` | STRING | No | Parámetro `USUARIO` del notebook; si viene vacío, `trusted-service-user` |

## fact_gastos_presupuesto (grano: mes × sucursal × artículo; 50,400 filas)

| Grupo | Columna | Tipo | Nulo | Origen | Dimensión y resolución |
|---|---|---|---|---|---|
| Llave | `SucursalSk` | BIGINT | No | `presupuestos.sucursal_id` | `dim_sucursal.SucursalId`; si no existe, -1 |
| Llave | `ArticuloSk` | BIGINT | No | `presupuestos.articulo_id` | `dim_articulo.ArticuloId`; si no existe, -1 |
| Fecha | `FechaPresupuesto` | DATE | Sí | `presupuestos.periodo` | `AAAA-MM` → `AAAA-MM-01`; relaciona con `dim_fecha.Fecha`; NULL si no aplica |
| Métrica | `ImportePresupuesto` | DECIMAL(18,2) | No | `presupuestos.importe_presupuesto` | Presupuesto mensual antes de impuesto |
| Control | `FechaCarga`, `UsuarioCarga` | TIMESTAMP, STRING | No | Generadas | Igual que en el gasto |

## Aditividad

| Medida | Aditiva | Cómo se agrega |
|---|---|---|
| `BaseNeta`, `Impuesto`, `TotalLinea` | Sí, en todas las dimensiones y en el tiempo | `SUM` |
| `ImportePresupuesto` | Sí, entre sucursales, artículos y meses | `SUM` (es un valor mensual) |
| `Cantidad` | Sí, dentro de un mismo artículo (o artículos de la misma unidad) | `SUM` |
| `PrecioUnitario` | No | Precio medio ponderado = `SUM(BaseNeta) / SUM(Cantidad)` |
| `DescuentoPct` | No | Ponderar por importe; no promediar |
| `DocumentoId` | No es medida | `COUNT(DISTINCT DocumentoId)` para contar documentos |
| `LineaId` | No es medida | `COUNT(*)` para contar líneas |
| Total del documento | Se calcula en el modelo semántico | `SUM(TotalLinea)` agrupado por `DocumentoId` |
| Desviación | Sí, si ambos lados tienen el mismo grano | Se calcula: gasto vigente − presupuesto; no se almacena |

## Filtro de estado y tablas que necesita cada pregunta

El filtro es `dim_estado_documento.CuentaEnMetricas = true` (equivale a Vigente) sobre `fact_gastos`. `fact_gastos_presupuesto` no tiene estado.

| # | Pregunta | Filtro de estado | Medidas | Tablas del esquema estrella |
|---|---|---|---|---|
| 1 | ¿Qué sucursales y conceptos explican las desviaciones del presupuesto? | Vigente | `BaseNeta` contra `ImportePresupuesto` | Ambos hechos, `dim_sucursal`, `dim_articulo` (con familia), `dim_fecha`, `dim_estado_documento` |
| 2 | ¿Cómo evoluciona el gasto neto mensual por región? | Vigente | `BaseNeta` | `fact_gastos`, `dim_sucursal` (`Region`), `dim_fecha` (`AnioMes`), `dim_estado_documento` |
| 3 | ¿Qué proveedores concentran el gasto? | Vigente | `BaseNeta` (acumulado y participación) | `fact_gastos`, `dim_tercero` (`Segmento`), `dim_estado_documento` |
| 4 | ¿Qué partidas deben revisarse primero y por qué? | Vigente | Desviación absoluta y relativa, recurrencia por mes | Ambos hechos, `dim_articulo`, `dim_sucursal`, `dim_fecha`, `dim_tercero` (causa), `dim_estado_documento` |
| 5 | ¿Qué cambió tras la carga incremental? | Vigente para gasto y desviación; sin filtro para contar líneas y anulados por estado | Conteos, `BaseNeta`, anulados, desviación por lote | `fact_gastos` (lote por `FechaActualizacion`), `fact_gastos_presupuesto`, `dim_estado_documento`, `dim_fecha` |

Todas se resuelven con las columnas de estos dos hechos y sus dimensiones, sin joins fuera del esquema estrella. Dos advertencias: noviembre solo tiene 5 días de gasto frente a un presupuesto mensual completo (hay que fijar el criterio en la medida), y para unir los dos hechos se agrega cada uno por sucursal, artículo y mes antes de combinarlos, para no multiplicar filas.
