-- Pagina 3 del tablero (orden sin Inicio): "Que cambio con el incremental". Calculo independiente en T-SQL (solo lectura,
-- endpoint SQL de lh_gastos). Cada resultado equivale a una consulta de powerbi/verificacion/pagina3.dax, en el mismo orden,
-- con las llaves primero. Columnas r_ = razones (tolerancia 1e-6); el resto, importes o conteos (0.005); textos, iguales.
-- Mes parcial = mes de la ultima fecha cargada si no esta completo (hoy noviembre 2026, el lote 02_incremental); "dia
-- normal" = dias con gasto de los meses completos del mismo anio (enero a octubre 2026).

DECLARE @corte DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
DECLARE @ini DATE = CASE WHEN @corte < EOMONTH(@corte) THEN DATEFROMPARTS(YEAR(@corte), MONTH(@corte), 1)
                         ELSE DATEADD(DAY, 1, EOMONTH(@corte)) END;
DECLARE @anio INT = YEAR(@corte);
DECLARE @dias INT = DATEDIFF(DAY, @ini, @corte) + 1;

-- 1. Indicadores de las tarjetas
WITH f AS (
    SELECT f.SucursalSk, f.ArticuloSk, f.DocumentoId, f.FechaDocumento, f.BaseNeta, e.EstadoCodigo
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
), par AS (
    SELECT COUNT_BIG(*) AS lineas, COUNT(DISTINCT DocumentoId) AS documentos,
           COUNT(DISTINCT CASE WHEN EstadoCodigo = 'Anulado' THEN DocumentoId END) AS anulados,
           SUM(CASE WHEN EstadoCodigo = 'Vigente' THEN BaseNeta END) AS gasto,
           COUNT(DISTINCT CASE WHEN EstadoCodigo = 'Vigente' THEN DocumentoId END) AS docs_vig
    FROM f WHERE FechaDocumento >= @ini
), nor AS (
    SELECT SUM(CASE WHEN EstadoCodigo = 'Vigente' THEN BaseNeta END) AS gasto,
           COUNT(DISTINCT CASE WHEN EstadoCodigo = 'Vigente' THEN DocumentoId END) AS docs_vig,
           COUNT(DISTINCT FechaDocumento) AS dias
    FROM f WHERE YEAR(FechaDocumento) = @anio AND FechaDocumento < @ini
)
SELECT par.lineas, par.documentos, CAST(par.anulados AS FLOAT) / par.documentos AS r_tasa_anulacion,
       par.gasto AS gasto_parcial, par.gasto / @dias AS gasto_diario_parcial, nor.gasto / nor.dias AS gasto_diario_normal,
       (CAST(par.gasto AS FLOAT) / @dias) / (CAST(nor.gasto AS FLOAT) / nor.dias) AS r_veces_gasto,
       CAST(par.docs_vig AS FLOAT) / @dias AS docs_dia_parcial, CAST(nor.docs_vig AS FLOAT) / nor.dias AS docs_dia_normal,
       (CAST(par.docs_vig AS FLOAT) / @dias) / (CAST(nor.docs_vig AS FLOAT) / nor.dias) AS r_veces_docs,
       CAST(par.gasto AS FLOAT) / par.docs_vig AS ticket_parcial, CAST(nor.gasto AS FLOAT) / nor.docs_vig AS ticket_normal,
       (CAST(par.gasto AS FLOAT) / par.docs_vig) / (CAST(nor.gasto AS FLOAT) / nor.docs_vig) - 1 AS r_cambio_ticket,
       CONVERT(VARCHAR(10), @corte, 23) AS fecha_corte
FROM par CROSS JOIN nor;

-- 2. Participacion de cada sucursal en el gasto vigente: meses completos del anio contra el mes parcial
WITH f AS (
    SELECT f.SucursalSk, f.ArticuloSk, f.DocumentoId, f.FechaDocumento, f.BaseNeta, e.EstadoCodigo
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
), s AS (
    SELECT SucursalSk,
           SUM(CASE WHEN YEAR(FechaDocumento) = @anio AND FechaDocumento < @ini THEN BaseNeta END) AS completos,
           SUM(CASE WHEN FechaDocumento >= @ini THEN BaseNeta END) AS parcial
    FROM f WHERE EstadoCodigo = 'Vigente' GROUP BY SucursalSk
)
SELECT ds.Nombre AS sucursal,
       CAST(s.completos AS FLOAT) / SUM(CAST(s.completos AS FLOAT)) OVER () AS r_completos,
       CAST(s.parcial AS FLOAT) / SUM(CAST(s.parcial AS FLOAT)) OVER () AS r_parcial
FROM s JOIN gold.dim_sucursal AS ds ON ds.SucursalSk = s.SucursalSk;

-- 3. Gasto diario promedio por mes del calendario (todos los anios): gasto vigente entre dias con documentos vigentes
WITH f AS (
    SELECT f.SucursalSk, f.ArticuloSk, f.DocumentoId, f.FechaDocumento, f.BaseNeta, e.EstadoCodigo
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
)
SELECT d.NombreMes AS mes, SUM(f.BaseNeta) / COUNT(DISTINCT f.FechaDocumento) AS gasto_diario
FROM f JOIN gold.dim_fecha AS d ON d.Fecha = f.FechaDocumento
WHERE f.EstadoCodigo = 'Vigente'
GROUP BY d.NombreMes;

-- 4. Gasto vigente por dia en 2026 y dia normal (solo dias con gasto)
WITH f AS (
    SELECT f.SucursalSk, f.ArticuloSk, f.DocumentoId, f.FechaDocumento, f.BaseNeta, e.EstadoCodigo
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
), n AS (
    SELECT SUM(CASE WHEN EstadoCodigo = 'Vigente' THEN BaseNeta END) / COUNT(DISTINCT FechaDocumento) AS diario
    FROM f WHERE YEAR(FechaDocumento) = @anio AND FechaDocumento < @ini
)
SELECT CONVERT(VARCHAR(10), f.FechaDocumento, 23) AS fecha, SUM(f.BaseNeta) AS gasto, MAX(n.diario) AS normal
FROM f CROSS JOIN n
WHERE f.EstadoCodigo = 'Vigente' AND YEAR(f.FechaDocumento) = 2026
GROUP BY f.FechaDocumento;

-- 5. Conclusion en texto del incremental: veces el gasto por dia, parte por mas documentos (logaritmos), cambio del ticket
--    y mayor cambio de participacion de una sucursal
WITH f AS (
    SELECT f.SucursalSk, f.ArticuloSk, f.DocumentoId, f.FechaDocumento, f.BaseNeta, e.EstadoCodigo
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
), par AS (
    SELECT SUM(CASE WHEN EstadoCodigo = 'Vigente' THEN BaseNeta END) AS gasto,
           COUNT(DISTINCT CASE WHEN EstadoCodigo = 'Vigente' THEN DocumentoId END) AS docs
    FROM f WHERE FechaDocumento >= @ini
), nor AS (
    SELECT SUM(CASE WHEN EstadoCodigo = 'Vigente' THEN BaseNeta END) AS gasto,
           COUNT(DISTINCT CASE WHEN EstadoCodigo = 'Vigente' THEN DocumentoId END) AS docs,
           COUNT(DISTINCT FechaDocumento) AS dias
    FROM f WHERE YEAR(FechaDocumento) = @anio AND FechaDocumento < @ini
), s AS (
    SELECT SucursalSk,
           SUM(CASE WHEN YEAR(FechaDocumento) = @anio AND FechaDocumento < @ini THEN BaseNeta END) AS completos,
           SUM(CASE WHEN FechaDocumento >= @ini THEN BaseNeta END) AS parcial
    FROM f WHERE EstadoCodigo = 'Vigente' GROUP BY SucursalSk
), sp AS (
    SELECT ABS(CAST(parcial AS FLOAT) / SUM(CAST(parcial AS FLOAT)) OVER () - CAST(completos AS FLOAT) / SUM(CAST(completos AS FLOAT)) OVER ()) AS d FROM s
), k AS (
    SELECT (CAST(par.gasto AS FLOAT) / @dias) / (CAST(nor.gasto AS FLOAT) / nor.dias) AS veces,
           CAST(par.docs AS FLOAT) / @dias AS docs_nuevo, CAST(nor.docs AS FLOAT) / nor.dias AS docs_base,
           (CAST(par.gasto AS FLOAT) / par.docs) / (CAST(nor.gasto AS FLOAT) / nor.docs) - 1 AS tick,
           (SELECT MAX(d) FROM sp) AS dif
    FROM par CROSS JOIN nor
), c AS (SELECT *, LOG((docs_nuevo) / (docs_base)) / LOG(veces) AS vol FROM k)
SELECT N'Un día del incremental gasta ' + FORMAT(veces, '0.0', 'en-US') + N' veces un día normal. '
       + FORMAT(vol, '0%', 'en-US') + N' de ese aumento viene de más documentos por día (de ' + FORMAT(docs_base, '#,##0', 'en-US')
       + N' a ' + FORMAT(docs_nuevo, '#,##0', 'en-US') + N') y ' + FORMAT(1 - vol, '0%', 'en-US') + N' de un ticket promedio '
       + CASE WHEN tick >= 0 THEN N'más alto (+' ELSE N'más bajo (' END + FORMAT(tick, '0.0%', 'en-US') + N'). '
       + CASE WHEN dif < 0.01 THEN N'El reparto por sucursal casi no cambió (máximo ' + FORMAT(dif * 100, '0.0', 'en-US') + N' puntos): es un aumento de escala, no de composición.'
              ELSE N'El reparto por sucursal sí cambió (hasta ' + FORMAT(dif * 100, '0.0', 'en-US') + N' puntos).' END AS conclusion
FROM c;
