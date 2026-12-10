-- Vista de desviaciones (tarea 6.2): gasto vigente contra presupuesto, por mes x sucursal x articulo.
-- Contrato con la Fabric App: Periodo, SucursalId, SucursalNombre, Region, ArticuloId, ArticuloCodigo,
-- ArticuloDescripcion, FamiliaNombre, GastoVigente, Presupuesto, Desviacion, DesviacionAbs (valor absoluto, para ordenar en el servidor), DesviacionPct, MesParcial.
-- Cada hecho se agrega por separado y luego se unen (full join) para no multiplicar filas.
-- MesParcial usa la misma regla del tablero (medida 'Mes parcial'): el mes de la fecha de corte
-- (maxima FechaDocumento) si esa fecha no es el ultimo dia del mes.
CREATE OR ALTER VIEW gold.vw_desviaciones AS
WITH g AS (
    SELECT CONVERT(char(7), f.FechaDocumento, 120) AS Periodo, f.SucursalSk, f.ArticuloSk,
           CAST(SUM(f.BaseNeta) AS decimal(18,2)) AS GastoVigente
    FROM gold.fact_gastos f
    JOIN gold.dim_estado_documento e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.CuentaEnMetricas = 1
    GROUP BY CONVERT(char(7), f.FechaDocumento, 120), f.SucursalSk, f.ArticuloSk
),
p AS (
    SELECT CONVERT(char(7), FechaPresupuesto, 120) AS Periodo, SucursalSk, ArticuloSk,
           CAST(SUM(ImportePresupuesto) AS decimal(18,2)) AS Presupuesto
    FROM gold.fact_gastos_presupuesto
    GROUP BY CONVERT(char(7), FechaPresupuesto, 120), SucursalSk, ArticuloSk
),
corte AS (
    SELECT MAX(FechaDocumento) AS Fecha FROM gold.fact_gastos
),
x AS (
    SELECT COALESCE(g.Periodo, p.Periodo) AS Periodo,
           COALESCE(g.SucursalSk, p.SucursalSk) AS SucursalSk,
           COALESCE(g.ArticuloSk, p.ArticuloSk) AS ArticuloSk,
           CAST(COALESCE(g.GastoVigente, 0) AS decimal(18,2)) AS GastoVigente,
           CAST(COALESCE(p.Presupuesto, 0) AS decimal(18,2)) AS Presupuesto
    FROM g FULL JOIN p ON p.Periodo = g.Periodo AND p.SucursalSk = g.SucursalSk AND p.ArticuloSk = g.ArticuloSk
)
SELECT x.Periodo,
       s.SucursalId, s.Nombre AS SucursalNombre, s.Region,
       a.ArticuloId, a.Codigo AS ArticuloCodigo, a.Descripcion AS ArticuloDescripcion, a.FamiliaNombre,
       x.GastoVigente, x.Presupuesto,
       CAST(x.GastoVigente - x.Presupuesto AS decimal(18,2)) AS Desviacion,
       CAST(ABS(x.GastoVigente - x.Presupuesto) AS decimal(18,2)) AS DesviacionAbs,
       CAST(CASE WHEN x.Presupuesto = 0 THEN NULL
                 ELSE (x.GastoVigente - x.Presupuesto) / x.Presupuesto END AS decimal(18,4)) AS DesviacionPct,
       CAST(CASE WHEN c.Fecha < EOMONTH(c.Fecha) AND x.Periodo = CONVERT(char(7), c.Fecha, 120) THEN 1 ELSE 0 END AS bit) AS MesParcial
FROM x
JOIN gold.dim_sucursal s ON s.SucursalSk = x.SucursalSk
JOIN gold.dim_articulo a ON a.ArticuloSk = x.ArticuloSk
CROSS JOIN corte c;
