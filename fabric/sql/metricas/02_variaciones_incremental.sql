-- Tarea 4.2 - Variaciones tras la carga incremental (T-SQL, solo lectura, endpoint SQL de lh_gastos).
-- Responde la pregunta 5 de negocio: que cambio tras el incremental. Compara el lote incremental (documentos del
-- 2026-11-01 al 2026-11-05) contra la carga inicial (hasta 2026-10-31), cuya linea base esta en 3.6.
-- Los dos lotes no comparten fechas, asi que la fecha del documento separa lo inicial de lo incremental.
-- Como el incremental tiene 5 dias y la carga inicial 10 meses de 2026, las comparaciones por grupo usan gasto por
-- dia (base neta vigente, sin impuesto), no totales. Importes en GTQ. Solo cuentan los documentos Vigentes salvo
-- donde se dice otra cosa.

DECLARE @corte DATE = '2026-10-31';
DECLARE @dias_inicial_2026 INT = (SELECT COUNT(DISTINCT FechaDocumento) FROM gold.fact_gastos
                                  WHERE FechaDocumento BETWEEN '2026-01-01' AND @corte);
DECLARE @dias_incremental INT = (SELECT COUNT(DISTINCT FechaDocumento) FROM gold.fact_gastos WHERE FechaDocumento > @corte);

-- 1. Lineas, documentos y gasto por estado: carga inicial contra incremental, y tasa de anulacion
SELECT e.EstadoCodigo AS estado,
       SUM(CASE WHEN f.FechaDocumento <= @corte THEN 1 ELSE 0 END) AS lineas_inicial,
       SUM(CASE WHEN f.FechaDocumento >  @corte THEN 1 ELSE 0 END) AS lineas_incremental,
       COUNT(DISTINCT CASE WHEN f.FechaDocumento >  @corte THEN f.DocumentoId END) AS documentos_incremental,
       SUM(CASE WHEN f.FechaDocumento >  @corte THEN f.BaseNeta ELSE 0 END) AS base_neta_incremental,
       CAST(100.0 * SUM(CASE WHEN f.FechaDocumento >  @corte THEN 1 ELSE 0 END)
            / SUM(SUM(CASE WHEN f.FechaDocumento >  @corte THEN 1 ELSE 0 END)) OVER () AS DECIMAL(6, 2)) AS pct_lineas_incremental,
       CAST(100.0 * SUM(CASE WHEN f.FechaDocumento <= @corte THEN 1 ELSE 0 END)
            / SUM(SUM(CASE WHEN f.FechaDocumento <= @corte THEN 1 ELSE 0 END)) OVER () AS DECIMAL(6, 2)) AS pct_lineas_inicial
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
GROUP BY e.EstadoCodigo
ORDER BY e.EstadoCodigo;

-- 2. Gasto vigente por dia: cada dia del incremental contra el promedio diario de 2026 en la carga inicial
SELECT f.FechaDocumento AS fecha,
       COUNT(DISTINCT f.DocumentoId) AS documentos,
       COUNT_BIG(*) AS lineas,
       SUM(f.BaseNeta) AS base_neta_vigente,
       CAST(SUM(f.BaseNeta) / (SELECT SUM(x.BaseNeta) / @dias_inicial_2026
                               FROM gold.fact_gastos AS x
                               JOIN gold.dim_estado_documento AS ex ON ex.EstadoDocumentoSk = x.EstadoDocumentoSk AND ex.EstadoCodigo = 'Vigente'
                               WHERE x.FechaDocumento BETWEEN '2026-01-01' AND @corte) AS DECIMAL(10, 2)) AS veces_promedio_diario_2026
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.EstadoCodigo = 'Vigente'
WHERE f.FechaDocumento > @corte
GROUP BY f.FechaDocumento
ORDER BY f.FechaDocumento;

-- 3. Gasto vigente por dia, por region: incremental contra 2026 inicial
SELECT s.Region AS region,
       CAST(SUM(CASE WHEN f.FechaDocumento >  @corte THEN f.BaseNeta ELSE 0 END) / @dias_incremental AS DECIMAL(18, 2)) AS gasto_dia_incremental,
       CAST(SUM(CASE WHEN f.FechaDocumento <= @corte THEN f.BaseNeta ELSE 0 END) / @dias_inicial_2026 AS DECIMAL(18, 2)) AS gasto_dia_2026_inicial,
       CAST((SUM(CASE WHEN f.FechaDocumento > @corte THEN f.BaseNeta ELSE 0 END) / @dias_incremental)
            / (SUM(CASE WHEN f.FechaDocumento <= @corte THEN f.BaseNeta ELSE 0 END) / @dias_inicial_2026) AS DECIMAL(10, 2)) AS veces,
       CAST(100.0 * SUM(CASE WHEN f.FechaDocumento > @corte THEN f.BaseNeta ELSE 0 END)
            / SUM(SUM(CASE WHEN f.FechaDocumento > @corte THEN f.BaseNeta ELSE 0 END)) OVER () AS DECIMAL(6, 2)) AS pct_del_incremental
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.EstadoCodigo = 'Vigente'
JOIN gold.dim_sucursal AS s ON s.SucursalSk = f.SucursalSk
WHERE f.FechaDocumento >= '2026-01-01'
GROUP BY s.Region
ORDER BY s.Region;

-- 4. Gasto vigente por dia, por sucursal (las 12): incremental contra 2026 inicial, de mayor a menor aumento
SELECT s.SucursalId AS sucursal_id, s.Nombre AS sucursal, s.Region AS region,
       CAST(SUM(CASE WHEN f.FechaDocumento >  @corte THEN f.BaseNeta ELSE 0 END) / @dias_incremental AS DECIMAL(18, 2)) AS gasto_dia_incremental,
       CAST(SUM(CASE WHEN f.FechaDocumento <= @corte THEN f.BaseNeta ELSE 0 END) / @dias_inicial_2026 AS DECIMAL(18, 2)) AS gasto_dia_2026_inicial,
       CAST((SUM(CASE WHEN f.FechaDocumento > @corte THEN f.BaseNeta ELSE 0 END) / @dias_incremental)
            / (SUM(CASE WHEN f.FechaDocumento <= @corte THEN f.BaseNeta ELSE 0 END) / @dias_inicial_2026) AS DECIMAL(10, 2)) AS veces
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.EstadoCodigo = 'Vigente'
JOIN gold.dim_sucursal AS s ON s.SucursalSk = f.SucursalSk
WHERE f.FechaDocumento >= '2026-01-01'
GROUP BY s.SucursalId, s.Nombre, s.Region
ORDER BY veces DESC;

-- 5. Gasto vigente por dia, por familia de articulo: incremental contra 2026 inicial
SELECT a.FamiliaNombre AS familia,
       CAST(SUM(CASE WHEN f.FechaDocumento >  @corte THEN f.BaseNeta ELSE 0 END) / @dias_incremental AS DECIMAL(18, 2)) AS gasto_dia_incremental,
       CAST(SUM(CASE WHEN f.FechaDocumento <= @corte THEN f.BaseNeta ELSE 0 END) / @dias_inicial_2026 AS DECIMAL(18, 2)) AS gasto_dia_2026_inicial,
       CAST((SUM(CASE WHEN f.FechaDocumento > @corte THEN f.BaseNeta ELSE 0 END) / @dias_incremental)
            / (SUM(CASE WHEN f.FechaDocumento <= @corte THEN f.BaseNeta ELSE 0 END) / @dias_inicial_2026) AS DECIMAL(10, 2)) AS veces,
       CAST(100.0 * SUM(CASE WHEN f.FechaDocumento > @corte THEN f.BaseNeta ELSE 0 END)
            / SUM(SUM(CASE WHEN f.FechaDocumento > @corte THEN f.BaseNeta ELSE 0 END)) OVER () AS DECIMAL(6, 2)) AS pct_del_incremental,
       CAST(100.0 * SUM(CASE WHEN f.FechaDocumento <= @corte AND f.FechaDocumento >= '2026-01-01' THEN f.BaseNeta ELSE 0 END)
            / SUM(SUM(CASE WHEN f.FechaDocumento <= @corte AND f.FechaDocumento >= '2026-01-01' THEN f.BaseNeta ELSE 0 END)) OVER () AS DECIMAL(6, 2)) AS pct_de_2026_inicial
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.EstadoCodigo = 'Vigente'
JOIN gold.dim_articulo AS a ON a.ArticuloSk = f.ArticuloSk
WHERE f.FechaDocumento >= '2026-01-01'
GROUP BY a.FamiliaNombre
ORDER BY veces DESC;

-- 6. Calidad del dato del lote: ticket promedio por documento y lineas por documento, inicial contra incremental
SELECT CASE WHEN f.FechaDocumento <= @corte THEN 'Inicial' ELSE 'Incremental' END AS lote,
       COUNT_BIG(*) AS lineas,
       COUNT(DISTINCT f.DocumentoId) AS documentos,
       CAST(SUM(f.BaseNeta) / COUNT(DISTINCT f.DocumentoId) AS DECIMAL(18, 2)) AS base_neta_por_documento,
       CAST(SUM(f.BaseNeta) / COUNT_BIG(*) AS DECIMAL(18, 2)) AS base_neta_por_linea
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.EstadoCodigo = 'Vigente'
GROUP BY CASE WHEN f.FechaDocumento <= @corte THEN 'Inicial' ELSE 'Incremental' END
ORDER BY lote DESC;

-- 7. Noviembre contra el presupuesto: gasto vigente de los 5 dias cargados, presupuesto mensual y presupuesto prorrateado.
--    Muestra las tres lecturas posibles sin decidir el criterio (tarea 4.4).
SELECT SUM(g.gasto) AS gasto_vigente_1_al_5_nov,
       MAX(p.presupuesto) AS presupuesto_noviembre_completo,
       CAST(MAX(p.presupuesto) * @dias_incremental / 30.0 AS DECIMAL(18, 2)) AS presupuesto_prorrateado_5_de_30_dias,
       CAST(SUM(g.gasto) / MAX(p.presupuesto) AS DECIMAL(10, 2)) AS veces_vs_mes_completo,
       CAST(SUM(g.gasto) / (MAX(p.presupuesto) * @dias_incremental / 30.0) AS DECIMAL(10, 2)) AS veces_vs_prorrateo
FROM (SELECT SUM(f.BaseNeta) AS gasto
      FROM gold.fact_gastos AS f
      JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.EstadoCodigo = 'Vigente'
      WHERE f.FechaDocumento > @corte) AS g
CROSS JOIN (SELECT SUM(ImportePresupuesto) AS presupuesto FROM gold.fact_gastos_presupuesto
            WHERE FechaPresupuesto >= '2026-11-01' AND FechaPresupuesto < '2026-12-01') AS p;
