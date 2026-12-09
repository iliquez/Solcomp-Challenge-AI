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
