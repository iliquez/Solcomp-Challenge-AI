-- Consulta de IA 1 (tarea 7.2): ¿Que sucursales y conceptos explican las desviaciones del presupuesto?
-- Calculo: desviacion = gasto vigente - presupuesto, de los meses completos; desviacion relativa = desviacion / presupuesto;
-- aporte = desviacion del elemento / desviacion total. Tres resultados: por sucursal (12 filas), por familia de articulo
-- (10 filas) y los 10 articulos con mayor desviacion absoluta. Fuente: gold.fact_gastos, gold.fact_gastos_presupuesto,
-- gold.dim_sucursal, gold.dim_articulo, gold.dim_estado_documento. En el tablero: pagina "Desviaciones del presupuesto".
-- Reglas comunes: gasto = base neta (sin impuesto) de documentos Vigentes; presupuesto de presupuestos.csv (mensual por
-- sucursal y articulo); "meses completos" excluye el mes parcial de la ultima carga (criterio docs/arquitectura/criterio-noviembre.md).
-- Solo lectura sobre el endpoint SQL de lh_gastos; devuelve pocas filas: la IA lee estos resultados, nunca el detalle.

DECLARE @corte DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
DECLARE @ini DATE = CASE WHEN @corte < EOMONTH(@corte) THEN DATEFROMPARTS(YEAR(@corte), MONTH(@corte), 1)
                         ELSE DATEADD(DAY, 1, EOMONTH(@corte)) END;   -- primer dia del mes parcial (criterio 4.4)

-- 1a. Por sucursal, de mayor a menor aporte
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
), s AS (SELECT suc, SUM(gasto) AS gasto, SUM(ppto) AS ppto FROM gp GROUP BY suc)
SELECT ds.Nombre AS sucursal, ds.Region AS region, s.gasto, s.ppto AS presupuesto, s.gasto - s.ppto AS desviacion,
       CAST((s.gasto - s.ppto) / s.ppto AS DECIMAL(10, 4)) AS desviacion_relativa,
       CAST((s.gasto - s.ppto) / SUM(s.gasto - s.ppto) OVER () AS DECIMAL(10, 4)) AS aporte
FROM s JOIN gold.dim_sucursal AS ds ON ds.SucursalSk = s.suc
ORDER BY aporte DESC;

-- 1b. Por familia de articulo (concepto), de mayor a menor aporte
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
), s AS (
    SELECT a.FamiliaNombre AS familia, SUM(gp.gasto) AS gasto, SUM(gp.ppto) AS ppto
    FROM gp JOIN gold.dim_articulo AS a ON a.ArticuloSk = gp.art GROUP BY a.FamiliaNombre
)
SELECT familia, gasto, ppto AS presupuesto, gasto - ppto AS desviacion,
       CAST((gasto - ppto) / ppto AS DECIMAL(10, 4)) AS desviacion_relativa,
       CAST((gasto - ppto) / SUM(gasto - ppto) OVER () AS DECIMAL(10, 4)) AS aporte
FROM s ORDER BY aporte DESC;

-- 1c. Los 10 articulos con mayor desviacion absoluta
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
), s AS (SELECT art, SUM(gasto) AS gasto, SUM(ppto) AS ppto FROM gp GROUP BY art)
SELECT TOP 10 a.Descripcion AS articulo, a.FamiliaNombre AS familia, s.gasto, s.ppto AS presupuesto, s.gasto - s.ppto AS desviacion,
       CAST((s.gasto - s.ppto) / s.ppto AS DECIMAL(10, 4)) AS desviacion_relativa,
       CAST((s.gasto - s.ppto) / SUM(s.gasto - s.ppto) OVER () AS DECIMAL(10, 4)) AS aporte
FROM s JOIN gold.dim_articulo AS a ON a.ArticuloSk = s.art
ORDER BY desviacion DESC;
