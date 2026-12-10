-- Tarea 5.4 - Calculo independiente de los indicadores de la pagina 2 del tablero (T-SQL, solo lectura, endpoint SQL de
-- lh_gastos). Cada resultado equivale a una consulta DAX de powerbi/verificacion/pagina2.dax, en el mismo orden, con las
-- llaves primero y los valores despues. Columnas r_ = razones (tolerancia 1e-6); el resto, importes o conteos (0.005).
-- Gasto = base neta de documentos Vigentes. El mes parcial es el mes de la ultima fecha cargada si no esta completo
-- (docs/arquitectura/criterio-noviembre.md); hoy coincide con el lote 02_incremental.

DECLARE @corte DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
DECLARE @ini DATE = CASE WHEN @corte < EOMONTH(@corte) THEN DATEFROMPARTS(YEAR(@corte), MONTH(@corte), 1)
                         ELSE DATEADD(DAY, 1, EOMONTH(@corte)) END;
DECLARE @anio INT = YEAR(@corte);

-- 1. Indicadores de las tarjetas (una fila)
WITH prov AS (
    SELECT f.TerceroSk, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' GROUP BY f.TerceroSk
), rk AS (SELECT gasto, ROW_NUMBER() OVER (ORDER BY gasto DESC) AS n, SUM(gasto) OVER () AS total FROM prov),
parcial AS (
    SELECT COUNT_BIG(*) AS lineas, COUNT(DISTINCT f.DocumentoId) AS documentos,
           COUNT(DISTINCT CASE WHEN e.EstadoCodigo = 'Anulado' THEN f.DocumentoId END) AS anulados,
           SUM(CASE WHEN e.EstadoCodigo = 'Vigente' THEN f.BaseNeta END) AS gasto,
           DATEDIFF(DAY, @ini, @corte) + 1 AS dias
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE f.FechaDocumento >= @ini
), normal AS (
    SELECT SUM(f.BaseNeta) / COUNT(DISTINCT f.FechaDocumento) AS diario
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND YEAR(f.FechaDocumento) = @anio AND f.FechaDocumento < @ini
)
SELECT (SELECT COUNT(*) FROM prov WHERE gasto > 0) AS proveedores,
       (SELECT CAST(SUM(CASE WHEN n <= 10 THEN gasto END) / MAX(total) AS FLOAT) FROM rk) AS r_top10,
       (SELECT CAST(SUM(CASE WHEN n <= 100 THEN gasto END) / MAX(total) AS FLOAT) FROM rk) AS r_top100,
       p.lineas, p.documentos, CAST(p.anulados AS FLOAT) / p.documentos AS r_tasa_anulacion,
       p.gasto AS gasto_parcial, p.gasto / p.dias AS gasto_diario_parcial,
       nm.diario AS gasto_diario_normal, CAST((p.gasto / p.dias) / nm.diario AS FLOAT) AS r_veces
FROM parcial AS p CROSS JOIN normal AS nm;

-- 2. Los 15 proveedores con mas gasto neto vigente
SELECT TOP 15 t.Nombre AS proveedor, SUM(f.BaseNeta) AS gasto
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
JOIN gold.dim_tercero AS t ON t.TerceroSk = f.TerceroSk
WHERE e.EstadoCodigo = 'Vigente'
GROUP BY t.TerceroSk, t.Nombre
ORDER BY gasto DESC;

-- 3. Participacion del gasto por segmento
SELECT t.Segmento AS segmento, CAST(SUM(f.BaseNeta) / SUM(SUM(f.BaseNeta)) OVER () AS FLOAT) AS r_participacion
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
JOIN gold.dim_tercero AS t ON t.TerceroSk = f.TerceroSk
WHERE e.EstadoCodigo = 'Vigente'
GROUP BY t.Segmento;

-- 4. Gasto vigente por dia en 2026 y dia normal (solo dias con gasto)
WITH n AS (
    SELECT SUM(f.BaseNeta) / COUNT(DISTINCT f.FechaDocumento) AS diario
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND YEAR(f.FechaDocumento) = @anio AND f.FechaDocumento < @ini
)
SELECT CONVERT(VARCHAR(10), f.FechaDocumento, 23) AS fecha, SUM(f.BaseNeta) AS gasto, MAX(n.diario) AS normal
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
CROSS JOIN n
WHERE e.EstadoCodigo = 'Vigente' AND YEAR(f.FechaDocumento) = 2026
GROUP BY f.FechaDocumento;

-- 5. Curva de Pareto (5.8): para cada porcentaje de proveedores p (1 a 100), el gasto acumulado de los k proveedores con
--    mas gasto (k = techo de n x p / 100), el gasto del grupo (acumulado de p menos el de p - 1), separado en "hasta el 80%"
--    (el acumulado anterior es menor a 80%) y "despues del 80%", y la referencia constante de 80%.
WITH prov AS (
    SELECT f.TerceroSk, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' GROUP BY f.TerceroSk HAVING SUM(f.BaseNeta) > 0
), tot AS (SELECT COUNT(*) AS np, SUM(gasto) AS total FROM prov),
cum AS (SELECT ROW_NUMBER() OVER (ORDER BY gasto DESC) AS n, gasto FROM prov),
acu AS (SELECT n, SUM(gasto) OVER (ORDER BY n ROWS UNBOUNDED PRECEDING) AS acum FROM cum),
dig AS (SELECT d FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) AS v(d)),
pct AS (SELECT a.d * 10 + b.d + 1 AS p FROM dig AS a CROSS JOIN dig AS b),
pk AS (
    SELECT pct.p, a.acum, tot.total
    FROM pct CROSS JOIN tot
    JOIN acu AS a ON a.n = CASE WHEN CEILING(tot.np * pct.p / 100.0) < 1 THEN 1 ELSE CEILING(tot.np * pct.p / 100.0) END
), g AS (
    SELECT p, acum, total, COALESCE(LAG(acum) OVER (ORDER BY p), 0) AS ant FROM pk
)
SELECT p AS porcentaje,
       CAST(acum / total AS FLOAT) AS r_acumulado,
       CASE WHEN ant / total < 0.8 THEN acum - ant END AS hasta_80,
       CASE WHEN ant / total >= 0.8 THEN acum - ant END AS despues_80,
       CAST(0.8 AS FLOAT) AS r_referencia
FROM g;

-- 6. Ejecucion del presupuesto (meses completos), fecha de corte y textos de apoyo de las tarjetas y la conclusion de la
--    curva de Pareto, armados con el mismo formato (cultura en-US del modelo).
WITH prov AS (
    SELECT f.TerceroSk, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' GROUP BY f.TerceroSk HAVING SUM(f.BaseNeta) > 0
), tot AS (SELECT COUNT(*) AS np, SUM(gasto) AS total FROM prov),
cum AS (SELECT ROW_NUMBER() OVER (ORDER BY gasto DESC) AS n, gasto FROM prov),
acu AS (SELECT n, SUM(gasto) OVER (ORDER BY n ROWS UNBOUNDED PRECEDING) AS acum FROM cum),
dig AS (SELECT d FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) AS v(d)),
pct AS (SELECT a.d * 10 + b.d + 1 AS p FROM dig AS a CROSS JOIN dig AS b),
par AS (
    SELECT pct.p, CAST(a.acum / tot.total AS FLOAT) AS r
    FROM pct CROSS JOIN tot
    JOIN acu AS a ON a.n = CASE WHEN CEILING(tot.np * pct.p / 100.0) < 1 THEN 1 ELSE CEILING(tot.np * pct.p / 100.0) END
), r AS (
    SELECT tot.np, tot.total,
           CAST((SELECT SUM(gasto) FROM cum WHERE n <= 10) / tot.total AS FLOAT) AS top10,
           CAST((SELECT SUM(gasto) FROM cum WHERE n <= 100) / tot.total AS FLOAT) AS top100,
           (SELECT MIN(p) FROM par WHERE r >= 0.8) AS p80,
           (SELECT r FROM par WHERE p = 20) AS a20
    FROM tot
), ej AS (
    SELECT (SELECT SUM(f.BaseNeta) FROM gold.fact_gastos AS f
              JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
             WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini) AS gasto,
           (SELECT SUM(ImportePresupuesto) FROM gold.fact_gastos_presupuesto WHERE FechaPresupuesto < @ini) AS presupuesto
)
SELECT CAST(ej.gasto / ej.presupuesto AS FLOAT) AS r_ejecucion,
       CONVERT(VARCHAR(10), @corte, 23) AS fecha_corte,
       FORMAT(CAST(r.total / r.np / 1000000 AS FLOAT), '0.00', 'en-US') + N'M por proveedor' AS promedio,
       FORMAT(10.0 / r.np, '0.00%', 'en-US') + N' (el real es ' + FORMAT(r.top10 / (10.0 / r.np), '0.0', 'en-US') + N' veces mayor)' AS top10,
       FORMAT(100.0 / r.np, '0.00%', 'en-US') + N' (el real es ' + FORMAT(r.top100 / (100.0 / r.np), '0.0', 'en-US') + N' veces mayor)' AS top100,
       N'Regla 80/20: en muchos negocios, el 20% de los proveedores explica el 80% del gasto. '
       + N'Aquí el 20% con más gasto explica solo el ' + FORMAT(r.a20, '0%', 'en-US') + N'. '
       + N'Para llegar al 80% del gasto hacen falta ' + FORMAT(CEILING(r.np * r.p80 / 100.0), '#,##0', 'en-US')
       + N' de ' + FORMAT(r.np, '#,##0', 'en-US') + N' proveedores (el ' + CAST(r.p80 AS NVARCHAR(3)) + N'%). '
       + CASE WHEN r.a20 >= 0.7 THEN N'Hay concentración: conviene vigilar primero a ese grupo pequeño.'
              ELSE N'Conclusión: el gasto está repartido y ningún grupo pequeño de proveedores domina.' END AS conclusion
FROM r CROSS JOIN ej;
