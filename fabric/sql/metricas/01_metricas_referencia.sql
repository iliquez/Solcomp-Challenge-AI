-- Tarea 3.6 - Metricas de referencia de la carga (T-SQL, solo lectura, endpoint SQL de lh_gastos).
-- Linea base para las pruebas 1 y 2: se ejecuta despues de la carga inicial, despues del incremental y despues de repetir
-- el incremental; al repetir el mismo lote nada debe cambiar (conteos, totales y huella).
-- Todo sale de tablas cargadas: nada se calcula sobre los CSV. Importes en GTQ; las comparaciones con el presupuesto usan
-- solo documentos Vigentes y base neta (sin impuesto), como pide el LEEME.

-- 1. Conteos por tabla
SELECT capa, tabla, filas
FROM (
    SELECT 1 AS orden, 'bronze' AS capa, 'stg_file_documentos' AS tabla, COUNT_BIG(*) AS filas FROM bronze.stg_file_documentos
    UNION ALL SELECT 2, 'bronze', 'stg_file_detalle_documentos', COUNT_BIG(*) FROM bronze.stg_file_detalle_documentos
    UNION ALL SELECT 3, 'bronze', 'stg_file_presupuestos', COUNT_BIG(*) FROM bronze.stg_file_presupuestos
    UNION ALL SELECT 4, 'bronze', 'stg_file_sucursales', COUNT_BIG(*) FROM bronze.stg_file_sucursales
    UNION ALL SELECT 5, 'bronze', 'stg_file_operadores', COUNT_BIG(*) FROM bronze.stg_file_operadores
    UNION ALL SELECT 6, 'bronze', 'stg_file_terceros', COUNT_BIG(*) FROM bronze.stg_file_terceros
    UNION ALL SELECT 7, 'bronze', 'stg_file_articulos', COUNT_BIG(*) FROM bronze.stg_file_articulos
    UNION ALL SELECT 8, 'bronze', 'stg_file_familias', COUNT_BIG(*) FROM bronze.stg_file_familias
    UNION ALL SELECT 9, 'gold', 'fact_gastos', COUNT_BIG(*) FROM gold.fact_gastos
    UNION ALL SELECT 10, 'gold', 'fact_gastos_presupuesto', COUNT_BIG(*) FROM gold.fact_gastos_presupuesto
    UNION ALL SELECT 11, 'gold', 'dim_sucursal', COUNT_BIG(*) FROM gold.dim_sucursal
    UNION ALL SELECT 12, 'gold', 'dim_articulo', COUNT_BIG(*) FROM gold.dim_articulo
    UNION ALL SELECT 13, 'gold', 'dim_operador', COUNT_BIG(*) FROM gold.dim_operador
    UNION ALL SELECT 14, 'gold', 'dim_tercero', COUNT_BIG(*) FROM gold.dim_tercero
    UNION ALL SELECT 15, 'gold', 'dim_estado_documento', COUNT_BIG(*) FROM gold.dim_estado_documento
    UNION ALL SELECT 16, 'gold', 'dim_tipo_documento', COUNT_BIG(*) FROM gold.dim_tipo_documento
    UNION ALL SELECT 17, 'gold', 'dim_fecha', COUNT_BIG(*) FROM gold.dim_fecha
    UNION ALL SELECT 18, 'silver', 'dq_rechazos', COUNT_BIG(*) FROM silver.dq_rechazos
) AS t
ORDER BY orden;

-- 2. Gasto por estado del documento y total (Vigente es la base de las metricas de negocio)
SELECT CASE WHEN GROUPING(e.EstadoCodigo) = 1 THEN 'Total' ELSE e.EstadoCodigo END AS estado,
       COUNT_BIG(*) AS lineas,
       COUNT(DISTINCT f.DocumentoId) AS documentos,
       SUM(f.BaseNeta) AS base_neta,
       SUM(f.Impuesto) AS impuesto,
       SUM(f.TotalLinea) AS total_linea
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
GROUP BY ROLLUP (e.EstadoCodigo)
ORDER BY GROUPING(e.EstadoCodigo), estado;

-- 3. Rango y huella de las llaves (la huella cambia si cambia el conjunto de lineas cargadas)
SELECT MIN(FechaDocumento) AS fecha_minima, MAX(FechaDocumento) AS fecha_maxima, COUNT(DISTINCT FechaDocumento) AS dias_con_gasto,
       MIN(LineaId) AS linea_minima, MAX(LineaId) AS linea_maxima, SUM(CAST(LineaId AS BIGINT)) AS huella_suma_lineaid,
       MIN(DocumentoId) AS documento_minimo, MAX(DocumentoId) AS documento_maximo
FROM gold.fact_gastos;

-- 4. Gasto vigente contra presupuesto por anio. presupuesto_de_meses_con_gasto compara solo los meses que ya tienen gasto
--    cargado (noviembre queda fuera hasta que haya gasto: con el incremental trae solo 5 dias contra un mes completo).
WITH gm AS (
    SELECT d.AnioMes, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f
    JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.EstadoCodigo = 'Vigente'
    JOIN gold.dim_fecha AS d ON d.Fecha = f.FechaDocumento
    GROUP BY d.AnioMes
),
pm AS (
    SELECT d.AnioMes, SUM(p.ImportePresupuesto) AS presupuesto
    FROM gold.fact_gastos_presupuesto AS p
    JOIN gold.dim_fecha AS d ON d.Fecha = p.FechaPresupuesto
    GROUP BY d.AnioMes
)
SELECT LEFT(COALESCE(gm.AnioMes, pm.AnioMes), 4) AS anio,
       COUNT(gm.AnioMes) AS meses_con_gasto,
       COUNT(pm.AnioMes) AS meses_con_presupuesto,
       SUM(gm.gasto) AS gasto_vigente_base_neta,
       SUM(pm.presupuesto) AS presupuesto_total,
       SUM(CASE WHEN gm.AnioMes IS NOT NULL THEN pm.presupuesto END) AS presupuesto_de_meses_con_gasto
FROM gm
FULL JOIN pm ON pm.AnioMes = gm.AnioMes
GROUP BY LEFT(COALESCE(gm.AnioMes, pm.AnioMes), 4)
ORDER BY anio;

-- 5. Gasto vigente por region (base neta)
SELECT s.Region AS region, COUNT_BIG(*) AS lineas, SUM(f.BaseNeta) AS gasto_vigente_base_neta
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk AND e.EstadoCodigo = 'Vigente'
JOIN gold.dim_sucursal AS s ON s.SucursalSk = f.SucursalSk
GROUP BY s.Region
ORDER BY s.Region;

-- 6. Lotes exitosos y tiempos de carga (silver.etl_lote)
SELECT *
FROM silver.etl_lote
WHERE Estado = 'Exitoso'
ORDER BY FechaInicio;
