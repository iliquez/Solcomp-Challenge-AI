-- Tarea 5.5 - Calculo independiente de los indicadores del tablero (T-SQL, solo lectura, endpoint SQL de lh_gastos).
-- Cada resultado equivale a una consulta DAX de powerbi/verificacion/pagina1.dax, en el mismo orden, con las llaves primero
-- y los valores despues. scripts/verificar_tablero.ps1 ejecuta las dos y compara fila por fila. Las columnas que empiezan con
-- r_ son razones (se comparan con tolerancia de 1e-6); el resto son importes en GTQ (tolerancia de 0.005).
-- Gasto = base neta de documentos Vigentes. El mes parcial es el mes de la ultima fecha cargada si no esta completo
-- (criterio de docs/arquitectura/criterio-noviembre.md); "meses completos" lo excluye.

DECLARE @corte DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
DECLARE @ini DATE = CASE WHEN @corte < EOMONTH(@corte) THEN DATEFROMPARTS(YEAR(@corte), MONTH(@corte), 1)
                         ELSE DATEADD(DAY, 1, EOMONTH(@corte)) END;
DECLARE @dias_cargados FLOAT = CASE WHEN @corte < EOMONTH(@corte) THEN DAY(@corte) END;
DECLARE @dias_mes FLOAT = DAY(EOMONTH(@corte));

-- 1. Indicadores de las tarjetas (una fila)
DECLARE @gc DECIMAL(18,2) = (SELECT SUM(f.BaseNeta) FROM gold.fact_gastos AS f
    JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini);
DECLARE @pc DECIMAL(18,2) = (SELECT SUM(ImportePresupuesto) FROM gold.fact_gastos_presupuesto WHERE FechaPresupuesto < @ini);
DECLARE @gp DECIMAL(18,2) = (SELECT SUM(f.BaseNeta) FROM gold.fact_gastos AS f
    JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento >= @ini);
DECLARE @pp DECIMAL(18,2) = (SELECT CAST(SUM(ImportePresupuesto) * @dias_cargados / @dias_mes AS DECIMAL(18,2))
    FROM gold.fact_gastos_presupuesto WHERE FechaPresupuesto = @ini);
WITH gm AS (
    SELECT DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1) AS mes, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' GROUP BY DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1)
), pm AS (
    SELECT FechaPresupuesto AS mes, SUM(ImportePresupuesto) AS pres FROM gold.fact_gastos_presupuesto
    WHERE FechaPresupuesto < @ini GROUP BY FechaPresupuesto
), rec AS (
    SELECT SUM(CASE WHEN gm.gasto > pm.pres THEN 1 ELSE 0 END) AS sobre, COUNT(*) AS con
    FROM pm LEFT JOIN gm ON gm.mes = pm.mes
)
SELECT @gc AS gasto_completos, @pc AS presupuesto_completos, @gc - @pc AS desviacion_abs,
       CAST((@gc - @pc) AS FLOAT) / @pc AS r_desviacion_rel, CAST(@gc AS FLOAT) / @pc AS r_ejecucion,
       rec.sobre AS meses_sobre, rec.con AS meses_con_presupuesto, CAST(rec.sobre AS FLOAT) / rec.con AS r_recurrencia,
       @gp AS gasto_parcial, @pp AS presupuesto_prorrateado, @gp - @pp AS desviacion_abs_parcial,
       CAST((@gp - @pp) AS FLOAT) / @pp AS r_desviacion_rel_parcial
FROM rec;

-- 2. Gasto mensual por region (grafica de lineas): llaves anio-mes y region
SELECT d.AnioMes AS anio_mes, s.Region AS region, SUM(f.BaseNeta) AS gasto
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
JOIN gold.dim_fecha AS d ON d.Fecha = f.FechaDocumento
JOIN gold.dim_sucursal AS s ON s.SucursalSk = f.SucursalSk
WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini
GROUP BY d.AnioMes, s.Region;

-- 3. Desviacion absoluta por sucursal (columnas): llave sucursal
SELECT s.Nombre AS sucursal, ISNULL(g.v, 0) - ISNULL(p.v, 0) AS desviacion_abs
FROM gold.dim_sucursal AS s
LEFT JOIN (SELECT f.SucursalSk, SUM(f.BaseNeta) AS v FROM gold.fact_gastos AS f
           JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
           WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini GROUP BY f.SucursalSk) AS g ON g.SucursalSk = s.SucursalSk
LEFT JOIN (SELECT SucursalSk, SUM(ImportePresupuesto) AS v FROM gold.fact_gastos_presupuesto
           WHERE FechaPresupuesto < @ini GROUP BY SucursalSk) AS p ON p.SucursalSk = s.SucursalSk
WHERE g.v IS NOT NULL OR p.v IS NOT NULL;

-- 4. Matriz de articulos: gasto, presupuesto, desviacion absoluta y relativa, recurrencia (llave articulo)
WITH ga AS (
    SELECT f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1) AS mes, SUM(f.BaseNeta) AS gasto
    FROM gold.fact_gastos AS f JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini
    GROUP BY f.ArticuloSk, DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1)
), pa AS (
    SELECT ArticuloSk, FechaPresupuesto AS mes, SUM(ImportePresupuesto) AS pres FROM gold.fact_gastos_presupuesto
    WHERE FechaPresupuesto < @ini GROUP BY ArticuloSk, FechaPresupuesto
), rec AS (
    SELECT pa.ArticuloSk, SUM(CASE WHEN ga.gasto > pa.pres THEN 1 ELSE 0 END) AS sobre, COUNT(*) AS con
    FROM pa LEFT JOIN ga ON ga.ArticuloSk = pa.ArticuloSk AND ga.mes = pa.mes GROUP BY pa.ArticuloSk
), tot AS (
    SELECT a.ArticuloSk, (SELECT SUM(gasto) FROM ga WHERE ga.ArticuloSk = a.ArticuloSk) AS g,
                         (SELECT SUM(pres) FROM pa WHERE pa.ArticuloSk = a.ArticuloSk) AS p
    FROM gold.dim_articulo AS a
)
SELECT a.Descripcion AS articulo, t.g AS gasto, t.p AS presupuesto, ISNULL(t.g, 0) - ISNULL(t.p, 0) AS desviacion_abs,
       (ISNULL(t.g, 0) - ISNULL(t.p, 0)) / NULLIF(CAST(t.p AS FLOAT), 0) AS r_desviacion_rel,
       CAST(r.sobre AS FLOAT) / NULLIF(r.con, 0) AS r_recurrencia
FROM gold.dim_articulo AS a
JOIN tot AS t ON t.ArticuloSk = a.ArticuloSk
LEFT JOIN rec AS r ON r.ArticuloSk = a.ArticuloSk
WHERE t.g IS NOT NULL OR t.p IS NOT NULL;

-- 5. Gasto vigente y presupuesto de meses completos por anio (se compara ademas con la linea base 3.6)
SELECT d.Anio AS anio, SUM(f.BaseNeta) AS gasto,
       (SELECT SUM(p.ImportePresupuesto) FROM gold.fact_gastos_presupuesto AS p
        JOIN gold.dim_fecha AS dp ON dp.Fecha = p.FechaPresupuesto
        WHERE dp.Anio = d.Anio AND p.FechaPresupuesto < @ini) AS presupuesto
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
JOIN gold.dim_fecha AS d ON d.Fecha = f.FechaDocumento
WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini
GROUP BY d.Anio;

-- 6. Gasto vigente de meses completos por region (se compara ademas con la linea base 3.6)
SELECT s.Region AS region, SUM(f.BaseNeta) AS gasto
FROM gold.fact_gastos AS f
JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
JOIN gold.dim_sucursal AS s ON s.SucursalSk = f.SucursalSk
WHERE e.EstadoCodigo = 'Vigente' AND f.FechaDocumento < @ini
GROUP BY s.Region;
