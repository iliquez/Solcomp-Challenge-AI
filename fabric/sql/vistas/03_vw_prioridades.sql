-- Partidas a revisar primero (sucursal x articulo) en el ULTIMO MES COMPLETO (ultimo Periodo con MesParcial = 0),
-- solo las que superan el presupuesto en ese mes (Desviacion > 0). Fuente: gold.vw_desviaciones; proveedor: fact_gastos vigentes.
-- MesesConsecutivosSobre: meses completos seguidos, terminando en el ultimo mes, con Desviacion > 0 (minimo 1).
-- DesviacionAcum12m: suma de Desviacion de los ultimos 12 meses completos.
-- ProveedorTop*: tercero con mayor BaseNeta vigente de la partida en ese mes y su fraccion (0-1) del GastoVigente.
-- Puntaje (0-100) = 100 * (0.40*PERCENT_RANK(Desviacion) + 0.25*PERCENT_RANK(DesviacionPct, NULL=0)
--                        + 0.20*PERCENT_RANK(MesesConsecutivosSobre) + 0.15*PERCENT_RANK(ProveedorTopParticipacion, NULL=0)),
-- con PERCENT_RANK calculado sobre las filas de esta vista (0 = la menor, 1 = la mayor).
CREATE OR ALTER VIEW gold.vw_prioridades AS
WITH ult AS (
    SELECT MAX(Periodo) AS Periodo FROM gold.vw_desviaciones WHERE MesParcial = 0
),
h AS (  -- historia de meses completos por partida, con orden descendente desde el ultimo mes
    SELECT d.*, ROW_NUMBER() OVER (PARTITION BY d.SucursalId, d.ArticuloId ORDER BY d.Periodo DESC) AS rn
    FROM gold.vw_desviaciones d JOIN ult ON d.Periodo <= ult.Periodo AND d.MesParcial = 0
),
r AS (
    SELECT SucursalId, ArticuloId,
           ISNULL(MIN(CASE WHEN Desviacion <= 0 THEN rn END) - 1, MAX(rn)) AS MesesConsecutivosSobre,
           CAST(SUM(CASE WHEN rn <= 12 THEN Desviacion END) AS decimal(18,2)) AS DesviacionAcum12m
    FROM h GROUP BY SucursalId, ArticuloId
),
t AS (  -- BaseNeta vigente por tercero en el ultimo mes (agregado antes de unir)
    SELECT f.SucursalSk, f.ArticuloSk, f.TerceroSk, SUM(f.BaseNeta) AS Base,
           ROW_NUMBER() OVER (PARTITION BY f.SucursalSk, f.ArticuloSk ORDER BY SUM(f.BaseNeta) DESC, f.TerceroSk) AS rk
    FROM gold.fact_gastos f
    JOIN gold.dim_estado_documento e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.CuentaEnMetricas = 1
    JOIN ult ON CONVERT(char(7), f.FechaDocumento, 120) = ult.Periodo
    GROUP BY f.SucursalSk, f.ArticuloSk, f.TerceroSk
),
b AS (
    SELECT d.Periodo, d.SucursalId, d.SucursalNombre, d.Region, d.ArticuloId, d.ArticuloCodigo, d.ArticuloDescripcion, d.FamiliaNombre,
           d.GastoVigente, d.Presupuesto, d.Desviacion, d.DesviacionPct,
           r.MesesConsecutivosSobre, r.DesviacionAcum12m,
           tt.Nombre AS ProveedorTopNombre,
           CAST(CASE WHEN d.GastoVigente = 0 THEN NULL ELSE t.Base / d.GastoVigente END AS decimal(9,4)) AS ProveedorTopParticipacion
    FROM gold.vw_desviaciones d
    JOIN ult ON d.Periodo = ult.Periodo
    JOIN r ON r.SucursalId = d.SucursalId AND r.ArticuloId = d.ArticuloId
    JOIN gold.dim_sucursal s ON s.SucursalId = d.SucursalId
    JOIN gold.dim_articulo a ON a.ArticuloId = d.ArticuloId
    LEFT JOIN t ON t.SucursalSk = s.SucursalSk AND t.ArticuloSk = a.ArticuloSk AND t.rk = 1
    LEFT JOIN gold.dim_tercero tt ON tt.TerceroSk = t.TerceroSk
    WHERE d.Desviacion > 0
)
SELECT b.*,
       CAST(100 * (0.40 * PERCENT_RANK() OVER (ORDER BY Desviacion)
                 + 0.25 * PERCENT_RANK() OVER (ORDER BY ISNULL(DesviacionPct, 0))
                 + 0.20 * PERCENT_RANK() OVER (ORDER BY MesesConsecutivosSobre)
                 + 0.15 * PERCENT_RANK() OVER (ORDER BY ISNULL(ProveedorTopParticipacion, 0))) AS decimal(5,1)) AS Puntaje
FROM b;
