-- Pagina 5 del tablero (orden sin Inicio): "TT Tendencia", pagina oculta que sirve de tooltip. Calculo independiente en
-- T-SQL; cada resultado equivale a una consulta de powerbi/verificacion/pagina5.dax, en el mismo orden. Gasto vigente y
-- presupuesto de meses completos (sin el mes parcial), sumados por mes del calendario de todos los anios.

DECLARE @corte DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
DECLARE @ini DATE = CASE WHEN @corte < EOMONTH(@corte) THEN DATEFROMPARTS(YEAR(@corte), MONTH(@corte), 1)
                         ELSE DATEADD(DAY, 1, EOMONTH(@corte)) END;
DECLARE @anio INT = YEAR(@corte);
DECLARE @dias INT = DATEDIFF(DAY, @ini, @corte) + 1;

-- 1. Gasto y presupuesto por mes del calendario
WITH g AS (
    SELECT f.SucursalSk, f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1) AS mes, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini
    GROUP BY f.SucursalSk, f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1)
), p AS (
    SELECT SucursalSk, ArticuloSk, FechaPresupuesto AS mes, SUM(ImportePresupuesto) AS ppto
    FROM gold.fact_gastos_presupuesto WHERE FechaPresupuesto < @ini GROUP BY SucursalSk, ArticuloSk, FechaPresupuesto
), gp AS (
    SELECT COALESCE(g.SucursalSk, p.SucursalSk) AS suc, COALESCE(g.ArticuloSk, p.ArticuloSk) AS art, COALESCE(g.mes, p.mes) AS mes,
           ISNULL(g.gasto, 0) AS gasto, ISNULL(p.ppto, 0) AS ppto
    FROM g FULL JOIN p ON p.SucursalSk = g.SucursalSk AND p.ArticuloSk = g.ArticuloSk AND p.mes = g.mes
), mc AS (SELECT DISTINCT Mes, NombreMesCorto FROM gold.dim_fecha)
SELECT mc.NombreMesCorto AS mes, SUM(gp.gasto) AS gasto, SUM(gp.ppto) AS presupuesto
FROM gp JOIN mc ON mc.Mes = MONTH(gp.mes) GROUP BY mc.NombreMesCorto;

-- 2. Por sucursal y mes del calendario
WITH g AS (
    SELECT f.SucursalSk, f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1) AS mes, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini
    GROUP BY f.SucursalSk, f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1)
), p AS (
    SELECT SucursalSk, ArticuloSk, FechaPresupuesto AS mes, SUM(ImportePresupuesto) AS ppto
    FROM gold.fact_gastos_presupuesto WHERE FechaPresupuesto < @ini GROUP BY SucursalSk, ArticuloSk, FechaPresupuesto
), gp AS (
    SELECT COALESCE(g.SucursalSk, p.SucursalSk) AS suc, COALESCE(g.ArticuloSk, p.ArticuloSk) AS art, COALESCE(g.mes, p.mes) AS mes,
           ISNULL(g.gasto, 0) AS gasto, ISNULL(p.ppto, 0) AS ppto
    FROM g FULL JOIN p ON p.SucursalSk = g.SucursalSk AND p.ArticuloSk = g.ArticuloSk AND p.mes = g.mes
), mc AS (SELECT DISTINCT Mes, NombreMesCorto FROM gold.dim_fecha)
SELECT ds.Nombre AS sucursal, mc.NombreMesCorto AS mes, SUM(gp.gasto) AS gasto, SUM(gp.ppto) AS presupuesto
FROM gp JOIN mc ON mc.Mes = MONTH(gp.mes) JOIN gold.dim_sucursal AS ds ON ds.SucursalSk = gp.suc
GROUP BY ds.Nombre, mc.NombreMesCorto;

-- 3. Por familia y mes del calendario
WITH g AS (
    SELECT f.SucursalSk, f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1) AS mes, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini
    GROUP BY f.SucursalSk, f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1)
), p AS (
    SELECT SucursalSk, ArticuloSk, FechaPresupuesto AS mes, SUM(ImportePresupuesto) AS ppto
    FROM gold.fact_gastos_presupuesto WHERE FechaPresupuesto < @ini GROUP BY SucursalSk, ArticuloSk, FechaPresupuesto
), gp AS (
    SELECT COALESCE(g.SucursalSk, p.SucursalSk) AS suc, COALESCE(g.ArticuloSk, p.ArticuloSk) AS art, COALESCE(g.mes, p.mes) AS mes,
           ISNULL(g.gasto, 0) AS gasto, ISNULL(p.ppto, 0) AS ppto
    FROM g FULL JOIN p ON p.SucursalSk = g.SucursalSk AND p.ArticuloSk = g.ArticuloSk AND p.mes = g.mes
), mc AS (SELECT DISTINCT Mes, NombreMesCorto FROM gold.dim_fecha)
SELECT a.FamiliaNombre AS familia, mc.NombreMesCorto AS mes, SUM(gp.gasto) AS gasto, SUM(gp.ppto) AS presupuesto
FROM gp JOIN mc ON mc.Mes = MONTH(gp.mes) JOIN gold.dim_articulo AS a ON a.ArticuloSk = gp.art
GROUP BY a.FamiliaNombre, mc.NombreMesCorto;

-- 4. Aporte a la desviacion por sucursal y por familia
WITH g AS (
    SELECT f.SucursalSk, f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1) AS mes, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini
    GROUP BY f.SucursalSk, f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1)
), p AS (
    SELECT SucursalSk, ArticuloSk, FechaPresupuesto AS mes, SUM(ImportePresupuesto) AS ppto
    FROM gold.fact_gastos_presupuesto WHERE FechaPresupuesto < @ini GROUP BY SucursalSk, ArticuloSk, FechaPresupuesto
), gp AS (
    SELECT COALESCE(g.SucursalSk, p.SucursalSk) AS suc, COALESCE(g.ArticuloSk, p.ArticuloSk) AS art, COALESCE(g.mes, p.mes) AS mes,
           ISNULL(g.gasto, 0) AS gasto, ISNULL(p.ppto, 0) AS ppto
    FROM g FULL JOIN p ON p.SucursalSk = g.SucursalSk AND p.ArticuloSk = g.ArticuloSk AND p.mes = g.mes
), mc AS (SELECT DISTINCT Mes, NombreMesCorto FROM gold.dim_fecha), t AS (SELECT CAST(SUM(gasto) - SUM(ppto) AS FLOAT) AS total FROM gp)
SELECT N'Sucursal: ' + ds.Nombre AS elemento, CAST(SUM(gp.gasto) - SUM(gp.ppto) AS FLOAT) / MAX(t.total) AS r_aporte
FROM gp JOIN gold.dim_sucursal AS ds ON ds.SucursalSk = gp.suc CROSS JOIN t GROUP BY ds.Nombre
UNION ALL
SELECT N'Familia: ' + a.FamiliaNombre, CAST(SUM(gp.gasto) - SUM(gp.ppto) AS FLOAT) / MAX(t.total)
FROM gp JOIN gold.dim_articulo AS a ON a.ArticuloSk = gp.art CROSS JOIN t GROUP BY a.FamiliaNombre;
