-- Consulta de IA 5 (tarea 7.2): ¿Que cambio tras la carga incremental?
-- Calculo: separa el lote incremental del inicial con las tablas de control (silver.etl_lote: marca de agua del lote
-- Inicial de documentos) y compara conteos, gasto vigente, anulados, ritmo por dia, ticket promedio y desviacion contra
-- el presupuesto (el incremental contra su presupuesto prorrateado por dias cargados, criterio 4.4). Dos resultados: la
-- comparacion lote contra lote (2 filas) y el cambio de participacion de cada sucursal (12 filas).
-- Fuente: silver.etl_lote, gold.fact_gastos, gold.fact_gastos_presupuesto, gold.dim_sucursal, gold.dim_estado_documento.
-- En el tablero: pagina "Que cambio con el incremental".
-- Reglas comunes: gasto = base neta (sin impuesto) de documentos Vigentes; presupuesto de presupuestos.csv (mensual por
-- sucursal y articulo); "meses completos" excluye el mes parcial de la ultima carga (criterio docs/arquitectura/criterio-noviembre.md).
-- Solo lectura sobre el endpoint SQL de lh_gastos; devuelve pocas filas: la IA lee estos resultados, nunca el detalle.

DECLARE @wm_inicial DATE = (SELECT MAX(CAST(WatermarkFechaActualizacion AS DATE)) FROM silver.etl_lote
                            WHERE TipoLote = 'Inicial' AND Archivo LIKE '%/documentos.csv' AND Estado = 'Exitoso');
DECLARE @hasta_inc DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
-- Presupuesto comparable: los meses de 2026 del lote inicial completos; el mes del incremental prorrateado por dias cargados.
DECLARE @ppto_inicial_2026 DECIMAL(18, 2) = (SELECT SUM(ImportePresupuesto) FROM gold.fact_gastos_presupuesto
                                             WHERE YEAR(FechaPresupuesto) = 2026 AND FechaPresupuesto <= @wm_inicial);
DECLARE @ppto_incremental DECIMAL(18, 2) = (SELECT SUM(ImportePresupuesto) * DAY(@hasta_inc) / DAY(EOMONTH(@hasta_inc))
                                            FROM gold.fact_gastos_presupuesto
                                            WHERE FechaPresupuesto = DATEFROMPARTS(YEAR(@hasta_inc), MONTH(@hasta_inc), 1));

-- 5a. Lote inicial contra lote incremental
WITH f AS (
    SELECT CASE WHEN f.FechaDocumento <= @wm_inicial THEN '01_inicial' ELSE '02_incremental' END AS lote,
           f.FechaDocumento, f.DocumentoId, f.BaseNeta, e.EstadoCodigo
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
), l AS (
    SELECT lote, MIN(FechaDocumento) AS desde, MAX(FechaDocumento) AS hasta, COUNT(DISTINCT FechaDocumento) AS dias,
           COUNT_BIG(*) AS lineas, COUNT(DISTINCT DocumentoId) AS documentos,
           COUNT(DISTINCT CASE WHEN EstadoCodigo = 'Anulado' THEN DocumentoId END) AS documentos_anulados,
           COUNT(DISTINCT CASE WHEN EstadoCodigo = 'Vigente' THEN DocumentoId END) AS documentos_vigentes,
           SUM(CASE WHEN EstadoCodigo = 'Vigente' THEN BaseNeta END) AS gasto_vigente,
           SUM(CASE WHEN EstadoCodigo = 'Anulado' THEN BaseNeta END) AS gasto_anulado,
           SUM(CASE WHEN EstadoCodigo = 'Vigente' AND YEAR(FechaDocumento) = 2026 THEN BaseNeta END) AS gasto_vigente_2026,
           COUNT(DISTINCT CASE WHEN YEAR(FechaDocumento) = 2026 THEN FechaDocumento END) AS dias_2026,
           COUNT(DISTINCT CASE WHEN EstadoCodigo = 'Vigente' AND YEAR(FechaDocumento) = 2026 THEN DocumentoId END) AS docs_vigentes_2026
    FROM f GROUP BY lote
)
SELECT l.lote, CONVERT(VARCHAR(10), l.desde, 23) AS desde, CONVERT(VARCHAR(10), l.hasta, 23) AS hasta, l.dias, l.lineas, l.documentos,
       l.documentos_anulados, CAST(CAST(l.documentos_anulados AS FLOAT) / l.documentos AS DECIMAL(10, 4)) AS tasa_anulacion,
       l.gasto_vigente, l.gasto_anulado,
       CAST(l.gasto_vigente_2026 / l.dias_2026 AS DECIMAL(18, 2)) AS gasto_por_dia_2026,
       CAST(CAST(l.docs_vigentes_2026 AS FLOAT) / l.dias_2026 AS DECIMAL(10, 1)) AS documentos_por_dia_2026,
       CAST(l.gasto_vigente_2026 / l.docs_vigentes_2026 AS DECIMAL(18, 2)) AS ticket_promedio_2026,
       CAST(l.gasto_vigente_2026 / CASE WHEN l.lote = '01_inicial' THEN @ppto_inicial_2026 ELSE @ppto_incremental END AS DECIMAL(10, 2)) AS veces_el_presupuesto_2026
FROM l
ORDER BY l.lote;

-- 5b. Participacion de cada sucursal en el gasto vigente: 2026 del lote inicial contra el lote incremental
WITH s AS (
    SELECT f.SucursalSk,
           SUM(CASE WHEN f.FechaDocumento <= @wm_inicial AND YEAR(f.FechaDocumento) = 2026 THEN f.BaseNeta END) AS inicial_2026,
           SUM(CASE WHEN f.FechaDocumento > @wm_inicial THEN f.BaseNeta END) AS incremental
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' GROUP BY f.SucursalSk
)
SELECT ds.Nombre AS sucursal, ds.Region AS region,
       CAST(s.inicial_2026 / SUM(s.inicial_2026) OVER () AS DECIMAL(10, 4)) AS participacion_inicial_2026,
       CAST(s.incremental / SUM(s.incremental) OVER () AS DECIMAL(10, 4)) AS participacion_incremental,
       CAST((s.incremental / SUM(s.incremental) OVER () - s.inicial_2026 / SUM(s.inicial_2026) OVER ()) * 100 AS DECIMAL(10, 2)) AS cambio_puntos
FROM s JOIN gold.dim_sucursal AS ds ON ds.SucursalSk = s.SucursalSk
ORDER BY ABS(s.incremental / SUM(s.incremental) OVER () - s.inicial_2026 / SUM(s.inicial_2026) OVER ()) DESC;
