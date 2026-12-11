-- Consulta de IA 3 (tarea 7.2): ¿Que proveedores concentran el gasto?
-- Calculo: gasto vigente por proveedor (tercero), ordenado de mayor a menor; participacion acumulada (Pareto). Tres
-- resultados: resumen de concentracion (1 fila), participacion por segmento (3 filas) y los 10 proveedores con mas gasto.
-- Fuente: gold.fact_gastos, gold.dim_tercero, gold.dim_estado_documento. En el tablero: pagina "Gasto de Proveedores".
-- Reglas comunes: gasto = base neta (sin impuesto) de documentos Vigentes; presupuesto de presupuestos.csv (mensual por
-- sucursal y articulo); "meses completos" excluye el mes parcial de la ultima carga (criterio docs/arquitectura/criterio-noviembre.md).
-- Solo lectura sobre el endpoint SQL de lh_gastos; devuelve pocas filas: la IA lee estos resultados, nunca el detalle.

WITH prov AS (
    SELECT f.TerceroSk, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' GROUP BY f.TerceroSk
), r AS (
    SELECT gasto, ROW_NUMBER() OVER (ORDER BY gasto DESC) AS n, COUNT(*) OVER () AS np, SUM(gasto) OVER () AS total,
           SUM(gasto) OVER (ORDER BY gasto DESC ROWS UNBOUNDED PRECEDING) AS acum
    FROM prov
)
-- 3a. Resumen de concentracion
SELECT MAX(np) AS proveedores, MAX(total) AS gasto_total,
       CAST(SUM(CASE WHEN n <= 10 THEN gasto END) / MAX(total) AS DECIMAL(10, 4)) AS participacion_top_10,
       CAST(SUM(CASE WHEN n <= 100 THEN gasto END) / MAX(total) AS DECIMAL(10, 4)) AS participacion_top_100,
       CAST(SUM(CASE WHEN n <= np * 0.2 THEN gasto END) / MAX(total) AS DECIMAL(10, 4)) AS participacion_20_por_ciento,
       MIN(CASE WHEN acum >= total * 0.8 THEN n END) AS proveedores_para_80_por_ciento,
       MAX(gasto) AS gasto_maximo, MIN(gasto) AS gasto_minimo
FROM r;

-- 3b. Participacion por segmento del proveedor
SELECT t.Segmento AS segmento, COUNT(DISTINCT t.TerceroSk) AS proveedores, SUM(f.BaseNeta) AS gasto,
       CAST(SUM(f.BaseNeta) / SUM(SUM(f.BaseNeta)) OVER () AS DECIMAL(10, 4)) AS participacion
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
JOIN gold.dim_tercero AS t ON t.TerceroSk = f.TerceroSk
WHERE e.EstadoCodigo = 'Vigente'
GROUP BY t.Segmento
ORDER BY gasto DESC;

-- 3c. Los 10 proveedores con mas gasto
SELECT TOP 10 t.Nombre AS proveedor, t.Segmento AS segmento, SUM(f.BaseNeta) AS gasto,
       CAST(CAST(SUM(f.BaseNeta) AS FLOAT) / (SELECT CAST(SUM(f2.BaseNeta) AS FLOAT) FROM gold.fact_gastos AS f2
                                 JOIN gold.dim_estado_documento AS e2 ON e2.EstadoDocumentoSk = f2.EstadoDocumentoSk
                                WHERE e2.EstadoCodigo = 'Vigente') AS DECIMAL(10, 6)) AS participacion
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
JOIN gold.dim_tercero AS t ON t.TerceroSk = f.TerceroSk
WHERE e.EstadoCodigo = 'Vigente'
GROUP BY t.TerceroSk, t.Nombre, t.Segmento
ORDER BY gasto DESC;
