# Tarea 2.2: Grano y decisiones del modelo

Cifras tomadas de [`docs/contexto/perfilado.md`](../contexto/perfilado.md). Detalle de columnas en `dimensiones.md` y `hechos.md`; scripts en `fabric/sql/`.

## 1. Grano

| Hecho | Frase de grano | Filas esperadas |
|---|---|---|
| `fact_gastos` | Una fila por cada línea de documento (`LineaId`) de `detalle_documentos`, con los datos de su cabecera (`documentos`) ya integrados; incluye documentos vigentes y anulados. | **5,000,000** = 4,900,000 (01_inicial) + 100,000 (02_incremental) |
| `fact_gastos_presupuesto` | Una fila por mes, sucursal y artículo. | **50,400** = 35 meses (2024-01 a 2026-11) × 12 sucursales × 120 artículos |

Desglose del gasto (cada documento tiene 4 líneas): 1,225,129 documentos vigentes (1,200,609 + 24,520) = **4,900,516 líneas vigentes**, y 24,871 anulados (24,391 + 480) = **99,484 líneas anuladas**. Documentos: 1,250,000.

## 2. Dimensiones (R2) y hechos que las usan

| Dimensión | `fact_gastos` | `fact_gastos_presupuesto` | Miembros esperados (sin contar -1) |
|---|---|---|---|
| `dim_sucursal` | Sí | Sí | 12 |
| `dim_articulo` (con su familia como campo descriptivo) | Sí | Sí | 120 artículos; 10 familias |
| `dim_fecha` | Sí (`FechaDocumento`) | Sí (`FechaPresupuesto`) | 1,096 días (2024-01-01 a 2026-12-31) |
| `dim_operador` | Sí | No | 120 |
| `dim_tercero` | Sí | No | 2,000 |
| `dim_estado_documento` | Sí | No | 2 (Vigente, Anulado) |
| `dim_tipo_documento` | Sí | No | 1 (Gasto) |

## 3. Decisiones D1 a D6

| # | Decisión (transcrita) | Razón |
|---|---|---|
| D1 | Se necesitan las métricas y fechas. Se necesita agregar `documento_id` y `linea_id`. | Sin métricas y fechas no hay análisis, y los dos identificadores permiten rastrear cada fila al origen y cargar sin duplicar. |
| D2 | La dimensión de fecha está relacionada con `fecha_documento`; cuando no aplique queda NULL. | Un solo calendario sirve a ambos hechos, y un NULL honesto es mejor que una fecha inventada. |
| D3 | Por el ambiente donde vamos a trabajar es Lakehouse; debes pegarte a su forma de trabajo. | Las tablas son Delta en `lh_gastos`, se crean con Spark y se cargan con notebooks; las llaves se generan con las columnas IDENTITY de Delta. |
| D4 | En lugar de ser dos tablas separadas, integra familia en artículos como campo descriptivo. | Hay solo 10 familias sin atributos propios; una tabla aparte añadiría un join sin aportar análisis. |
| D5 | Grano del hecho de presupuesto: mes × sucursal × artículo (50,400 filas). Fecha = día 1 del mes. | Es el grano del origen (`presupuestos.csv`) y el nivel en que se compara contra el gasto. |
| D6 | No incluirlo en el hecho; usarlo solo en el control de calidad en staging. **Ajustada el 2026-11-30:** se omite el campo `total_documento` de los archivos; se calcula en el modelo semántico. | `total_documento` repite la suma de las 4 líneas: cargarlo duplicaría el total en cada línea, y el modelo semántico lo obtiene sumando `TotalLinea` por `DocumentoId`. |

**Decisiones del equipo del 2026-11-30** (respuestas a las dudas y comentarios de revisión):

| Tema | Decisión |
|---|---|
| Nombres | Tablas en snake_case, columnas en PascalCase; llaves sustitutas con sufijo `Sk` (`SucursalSk`); la llave de `dim_fecha` se llama `Fecha`. Hechos: `fact_gastos` y `fact_gastos_presupuesto`. |
| Valores | Los valores de dominio en los datos van en PascalCase (`Vigente`, `Anulado`, `Gasto`, `Desconocido`); nombres propios y códigos se cargan tal cual. |
| Llaves | `BIGINT`. `FamiliaId` queda NULL cuando no viene la información. |
| Esquemas | El modelo (dimensiones y hechos) en la capa gold; las tablas de control en la capa silver. |
| Fechas | `FechaVencimiento` y `FechaActualizacion` se incluyen en el hecho de gasto sin relacionarlas con `dim_fecha`. |
| Usuario | `UsuarioCreacion` y `UsuarioCarga` salen del parámetro `USUARIO` del notebook; si está vacío, `trusted-service-user`. |

## 4. Llave -1, fecha NULL e idempotencia

**Llave -1.** Los hechos guardan solo llaves sustitutas hacia las dimensiones (R3). Si una llave de negocio no se encuentra en su dimensión, la carga escribe `-1`, que es el miembro "Desconocido" que existe en todas las dimensiones excepto `dim_fecha`, y registra el caso en `silver.dq_rechazos`. Así ninguna fila queda sin llave y no se pierde ninguna línea por una referencia rota (en los datos válidos hay 0 huérfanos).

**Fecha NULL.** `dim_fecha` no tiene miembro -1: si la fecha no aplica o no es válida, la columna de fecha del hecho queda NULL.

**Idempotencia.** Repetir un lote no cambia conteos ni métricas porque la carga hace `MERGE` por la llave natural:

| Hecho | Llave natural del `MERGE` | Respaldo |
|---|---|---|
| `fact_gastos` | `LineaId` (global y estable entre lotes; 0 duplicados y 0 traslapes entre lotes) | `silver.etl_lote` guarda el SHA-256 del archivo y no recarga un lote ya exitoso |
| `fact_gastos_presupuesto` | `FechaPresupuesto` (periodo) + `SucursalSk` + `ArticuloSk` (0 duplicados por esa clave en el origen) | Mismo control por lote |
