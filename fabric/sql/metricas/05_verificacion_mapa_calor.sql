-- Mapa de calor de la pagina 1 (aporte a la desviacion por sucursal y familia) - calculo independiente en T-SQL, solo lectura.
-- Año 2026, solo meses completos (hasta el 31 de octubre; noviembre es el mes parcial, criterio 4.4). Gasto = base neta vigente.
-- Desviacion de la celda = gasto vigente - presupuesto; aporte = desviacion de la celda / desviacion total. Equivale a la medida
-- [Aporte a la desviacion] del modelo con el segmentador Año = 2026.
DECLARE @corte DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
DECLARE @ini DATE = CASE WHEN @corte < EOMONTH(@corte) THEN DATEFROMPARTS(YEAR(@corte), MONTH(@corte), 1)
                         ELSE DATEADD(DAY, 1, EOMONTH(@corte)) END;
WITH g AS (
    SELECT f.SucursalSk, a.FamiliaNombre AS familia, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f
    JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    JOIN gold.dim_articulo AS a ON a.ArticuloSk = f.ArticuloSk
    WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento >= '2026-01-01' AND f.FechaDocumento < @ini
    GROUP BY f.SucursalSk, a.FamiliaNombre
), p AS (
    SELECT b.SucursalSk, a.FamiliaNombre AS familia, SUM(b.ImportePresupuesto) AS presupuesto
    FROM gold.fact_gastos_presupuesto AS b
    JOIN gold.dim_articulo AS a ON a.ArticuloSk = b.ArticuloSk
    WHERE b.FechaPresupuesto >= '2026-01-01' AND b.FechaPresupuesto < @ini
    GROUP BY b.SucursalSk, a.FamiliaNombre
), c AS (
    SELECT COALESCE(g.SucursalSk, p.SucursalSk) AS SucursalSk, COALESCE(g.familia, p.familia) AS familia,
           ISNULL(g.gasto, 0) - ISNULL(p.presupuesto, 0) AS desviacion
    FROM g FULL JOIN p ON p.SucursalSk = g.SucursalSk AND p.familia = g.familia
)
SELECT s.Nombre AS sucursal, c.familia, c.desviacion,
       CAST(c.desviacion AS FLOAT) / SUM(CAST(c.desviacion AS FLOAT)) OVER () AS r_aporte
FROM c JOIN gold.dim_sucursal AS s ON s.SucursalSk = c.SucursalSk
ORDER BY s.Nombre, c.familia;
