-- Mapa de calor sucursal x mes: gasto vigente contra presupuesto, derivado de gold.vw_desviaciones.
-- Grano: periodo x sucursal. DesviacionPct es fraccion (NULL si Presupuesto = 0). MesParcial: misma regla que vw_desviaciones.
CREATE OR ALTER VIEW gold.vw_calor_sucursal_mes AS
SELECT Periodo, SucursalId, SucursalNombre, Region,
       CAST(SUM(GastoVigente) AS decimal(18,2)) AS GastoVigente,
       CAST(SUM(Presupuesto) AS decimal(18,2)) AS Presupuesto,
       CAST(SUM(GastoVigente) - SUM(Presupuesto) AS decimal(18,2)) AS Desviacion,
       CAST(CASE WHEN SUM(Presupuesto) = 0 THEN NULL
                 ELSE (SUM(GastoVigente) - SUM(Presupuesto)) / SUM(Presupuesto) END AS decimal(18,4)) AS DesviacionPct,
       CAST(MAX(CAST(MesParcial AS int)) AS bit) AS MesParcial
FROM gold.vw_desviaciones
GROUP BY Periodo, SucursalId, SucursalNombre, Region;
