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

-- ===== Ampliacion 2026-12-10: medidas de la pagina rediseñada (5.7 y 5.8) =====
-- Cada consulta repite la base "gp": gasto vigente y presupuesto de meses completos por sucursal, articulo y mes. Las
-- consultas siguen lo que dice cada medida en su descripcion (calculo independiente), no copian el DAX.

-- 7. Partidas sobre su presupuesto y fecha de corte (tarjeta), sin filtro de anio y con 2026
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
), ctx AS (SELECT 'Todos' AS contexto, 0 AS anio UNION ALL SELECT '2026', 2026),
art AS (
    SELECT c.contexto, gp.art, SUM(gp.gasto) AS gasto, SUM(gp.ppto) AS ppto
    FROM ctx AS c CROSS JOIN gp WHERE c.anio = 0 OR YEAR(gp.mes) = c.anio GROUP BY c.contexto, gp.art
), res AS (
    SELECT contexto, SUM(CASE WHEN ppto > 0 AND gasto - ppto > 0 THEN 1 ELSE 0 END) AS partidas,
           SUM(CASE WHEN ppto > 0 THEN 1 ELSE 0 END) AS con_presupuesto
    FROM art GROUP BY contexto
)
SELECT contexto, partidas,
       FORMAT(CAST(partidas AS FLOAT) / con_presupuesto, '0%', 'en-US') + N' de ' + FORMAT(con_presupuesto, '#,##0', 'en-US') + N' partidas' AS partidas_txt,
       CONVERT(VARCHAR(10), @corte, 23) AS fecha_corte
FROM res;

-- 8. Comparacion con el anio anterior (tarjeta), con el anio 2026: los meses completos de 2026 con gasto (enero a
--    octubre) contra los mismos meses de 2025.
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
), cur AS (SELECT DISTINCT mes FROM g WHERE YEAR(mes) = 2026),
ant AS (SELECT DATEADD(YEAR, -1, mes) AS mes FROM cur),
v AS (
    SELECT SUM(CASE WHEN YEAR(gp.mes) = 2026 THEN gp.gasto END) AS gasto_cur,
           SUM(CASE WHEN YEAR(gp.mes) = 2026 THEN gp.ppto END) AS ppto_cur,
           SUM(CASE WHEN ant.mes IS NOT NULL THEN gp.gasto END) AS gasto_ant,
           SUM(CASE WHEN ant.mes IS NOT NULL THEN gp.ppto END) AS ppto_ant
    FROM gp LEFT JOIN ant ON ant.mes = gp.mes
), r AS (
    SELECT gasto_ant, ppto_ant,
           CAST(gasto_cur - gasto_ant AS FLOAT) / CAST(gasto_ant AS FLOAT) AS gv,
           CAST(ppto_cur - ppto_ant AS FLOAT) / CAST(ppto_ant AS FLOAT) AS pv,
           CAST(gasto_ant AS FLOAT) / CAST(ppto_ant AS FLOAT) AS ea,
           CAST(gasto_cur AS FLOAT) / CAST(ppto_cur AS FLOAT) - CAST(gasto_ant AS FLOAT) / CAST(ppto_ant AS FLOAT) AS ev
    FROM v
)
SELECT gasto_ant, gv AS r_gasto_var, ppto_ant AS presupuesto_ant, pv AS r_presupuesto_var, ea AS r_ejecucion_ant, ev AS r_ejecucion_var,
       CASE WHEN ABS(gasto_ant) >= 1000000000 THEN FORMAT(gasto_ant / 1000000000, '0.00', 'en-US') + N'bn' ELSE FORMAT(gasto_ant / 1000000, '0.00', 'en-US') + N'M' END
         + N'  ' + CASE WHEN gv >= 0 THEN N'▲ ' ELSE N'▼ ' END + FORMAT(ABS(gv), '0.0%', 'en-US') AS gasto_txt,
       CASE WHEN ABS(ppto_ant) >= 1000000000 THEN FORMAT(ppto_ant / 1000000000, '0.00', 'en-US') + N'bn' ELSE FORMAT(ppto_ant / 1000000, '0.00', 'en-US') + N'M' END
         + N'  ' + CASE WHEN pv >= 0 THEN N'▲ ' ELSE N'▼ ' END + FORMAT(ABS(pv), '0.0%', 'en-US') AS presupuesto_txt,
       FORMAT(ea, '0.00%', 'en-US') + N'  ' + CASE WHEN ev >= 0 THEN N'▲ ' ELSE N'▼ ' END + FORMAT(ABS(ev) * 100, '0.0', 'en-US') + N' pp' AS ejecucion_txt
FROM r;

-- 9. Aporte a la desviacion y desviacion relativa por sucursal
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
), s AS (SELECT suc, SUM(gasto) - SUM(ppto) AS d, SUM(ppto) AS ppto FROM gp GROUP BY suc)
SELECT ds.Nombre AS sucursal, CAST(s.d AS FLOAT) / (SELECT CAST(SUM(d) AS FLOAT) FROM s) AS r_aporte,
       CAST(s.d AS FLOAT) / CAST(s.ppto AS FLOAT) AS r_desviacion_rel
FROM s JOIN gold.dim_sucursal AS ds ON ds.SucursalSk = s.suc;

-- 10. Aporte a la desviacion y desviacion relativa por familia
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
    SELECT a.FamiliaNombre AS familia, SUM(gp.gasto) - SUM(gp.ppto) AS d, SUM(gp.ppto) AS ppto
    FROM gp JOIN gold.dim_articulo AS a ON a.ArticuloSk = gp.art GROUP BY a.FamiliaNombre
)
SELECT familia, CAST(d AS FLOAT) / (SELECT CAST(SUM(d) AS FLOAT) FROM s) AS r_aporte, CAST(d AS FLOAT) / CAST(ppto AS FLOAT) AS r_desviacion_rel
FROM s;

-- 11. Mapa de calor: aporte a la desviacion por familia y sucursal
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
    SELECT a.FamiliaNombre AS familia, ds.Nombre AS sucursal, SUM(gp.gasto) - SUM(gp.ppto) AS d
    FROM gp JOIN gold.dim_articulo AS a ON a.ArticuloSk = gp.art JOIN gold.dim_sucursal AS ds ON ds.SucursalSk = gp.suc
    GROUP BY a.FamiliaNombre, ds.Nombre
)
SELECT familia, sucursal, CAST(d AS FLOAT) / (SELECT CAST(SUM(d) AS FLOAT) FROM s) AS r_aporte FROM s;

-- 12. Cascada del presupuesto al gasto: el presupuesto de meses completos y la desviacion de cada familia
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
)
SELECT N'Presupuesto' AS paso, SUM(ppto) AS valor FROM gp
UNION ALL
SELECT a.FamiliaNombre, SUM(gp.gasto) - SUM(gp.ppto) FROM gp JOIN gold.dim_articulo AS a ON a.ArticuloSk = gp.art GROUP BY a.FamiliaNombre;

-- 13. Partidas a revisar, por articulo. Tendencia: desviacion relativa de los ultimos 3 meses completos con datos menos la
--     de los meses completos anteriores, en puntos porcentuales. Prioridad: posicion por el promedio de las posiciones en
--     desviacion absoluta, relativa y tendencia (de mayor a menor), entre las partidas de la seleccion (los 120 articulos).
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
), meses AS (SELECT mes, ROW_NUMBER() OVER (ORDER BY mes DESC) AS n FROM (SELECT DISTINCT mes FROM gp) AS m),
a AS (
    SELECT gp.art, SUM(gp.gasto) - SUM(gp.ppto) AS d, SUM(gp.ppto) AS ppto,
           SUM(CASE WHEN m.n <= 3 THEN gp.gasto - gp.ppto END) AS d_rec, SUM(CASE WHEN m.n <= 3 THEN gp.ppto END) AS p_rec,
           SUM(CASE WHEN m.n > 3 THEN gp.gasto - gp.ppto END) AS d_prev, SUM(CASE WHEN m.n > 3 THEN gp.ppto END) AS p_prev
    FROM gp JOIN meses AS m ON m.mes = gp.mes GROUP BY gp.art
), b AS (
    SELECT art, d, CAST(d AS FLOAT) / CAST(ppto AS FLOAT) AS rel,
           (CAST(d_rec AS FLOAT) / CAST(p_rec AS FLOAT) - CAST(d_prev AS FLOAT) / CAST(p_prev AS FLOAT)) * 100 AS tend,
           CAST(d AS FLOAT) / SUM(CAST(d AS FLOAT)) OVER () AS aporte
    FROM a
), c AS (
    SELECT *, RANK() OVER (ORDER BY d DESC) AS pa, RANK() OVER (ORDER BY rel DESC) AS pr, RANK() OVER (ORDER BY tend DESC) AS pt,
           COUNT(*) OVER () AS n
    FROM b
), e AS (
    SELECT *, (pa + pr + pt) / 3.0 AS s,
           CASE WHEN pa <= pr AND pa <= pt THEN pa WHEN pr <= pt THEN pr ELSE pt END AS mejor
    FROM c
)
SELECT ar.Descripcion AS articulo, e.d AS desviacion_abs, e.aporte AS r_aporte, e.rel AS r_desviacion_rel, e.tend AS tendencia_pp,
       RANK() OVER (ORDER BY e.s) AS prioridad,
       N'Destaca por ' + CASE WHEN e.mejor = e.pa THEN N'monto' WHEN e.mejor = e.pr THEN N'porcentaje' ELSE N'tendencia' END
         + N' (#' + CAST(e.mejor AS NVARCHAR(10)) + N' de ' + CAST(e.n AS NVARCHAR(10)) + N'); gasta '
         + FORMAT(1 + e.rel, '0.0', 'en-US') + N' veces su presupuesto; '
         + CASE WHEN e.tend >= 0 THEN N'empeora ' ELSE N'mejora ' END + FORMAT(ABS(e.tend), '0', 'en-US') + N' pp.' AS por_que
FROM e JOIN gold.dim_articulo AS ar ON ar.ArticuloSk = e.art;

-- 14. Conclusiones en texto: cascada, aporte por sucursal y desviacion relativa (por sucursal y por familia)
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
), fam AS (
    SELECT a.FamiliaNombre AS nom, CAST(SUM(gp.gasto) - SUM(gp.ppto) AS FLOAT) AS v, CAST(SUM(gp.ppto) AS FLOAT) AS ppto
    FROM gp JOIN gold.dim_articulo AS a ON a.ArticuloSk = gp.art GROUP BY a.FamiliaNombre
), suc AS (
    SELECT ds.Nombre AS nom, CAST(SUM(gp.gasto) - SUM(gp.ppto) AS FLOAT) AS v, CAST(SUM(gp.ppto) AS FLOAT) AS ppto
    FROM gp JOIN gold.dim_sucursal AS ds ON ds.SucursalSk = gp.suc GROUP BY ds.Nombre
), tot AS (SELECT SUM(gasto) AS gasto, SUM(ppto) AS ppto FROM gp),
fa AS (SELECT TOP 1 nom, v FROM fam ORDER BY v DESC), fb AS (SELECT TOP 1 nom, v FROM fam ORDER BY v ASC),
ft AS (SELECT SUM(v) AS t, COUNT(*) AS n FROM fam),
sa AS (SELECT TOP 1 nom, v FROM suc ORDER BY v DESC), sb AS (SELECT TOP 1 nom, v FROM suc ORDER BY v ASC),
st AS (SELECT SUM(v) AS t, COUNT(*) AS n FROM suc),
ra AS (SELECT TOP 1 nom, v / ppto AS r FROM suc ORDER BY v / ppto DESC), rb AS (SELECT TOP 1 nom, v / ppto AS r FROM suc ORDER BY v / ppto ASC),
fra AS (SELECT TOP 1 nom, v / ppto AS r FROM fam ORDER BY v / ppto DESC), frb AS (SELECT TOP 1 nom, v / ppto AS r FROM fam ORDER BY v / ppto ASC)
SELECT
    N'Del presupuesto de ' + FORMAT(tot.ppto / 1000000, '#,##0', 'en-US') + N'M al gasto de ' + FORMAT(tot.gasto / 1000000, '#,##0', 'en-US')
      + N'M hay ' + FORMAT(ft.t / 1000000, '#,##0', 'en-US') + N'M de diferencia. '
      + fa.nom + N' aporta más (' + FORMAT(fa.v / ft.t, '0%', 'en-US') + N') y ' + fb.nom + N' menos (' + FORMAT(fb.v / ft.t, '0%', 'en-US') + N'). '
      + CASE WHEN fa.v / ft.t < 1.5 / ft.n THEN N'La diferencia está repartida entre las familias: ninguna la explica por sí sola.'
             ELSE fa.nom + N' concentra buena parte de la diferencia: conviene revisarla primero.' END AS cascada,
    sa.nom + N' es la que más aporta a la desviación: ' + FORMAT(sa.v / st.t, '0.0%', 'en-US') + N' del total (un reparto parejo entre '
      + CAST(st.n AS NVARCHAR(10)) + N' sucursales sería ' + FORMAT(1.0 / st.n, '0.0%', 'en-US') + N'). '
      + sb.nom + N' es la que menos aporta: ' + FORMAT(sb.v / st.t, '0.0%', 'en-US') + N'. '
      + CASE WHEN sa.v / st.t < (1.0 / st.n) * 1.15 THEN N'El aporte está repartido: ninguna sucursal explica la desviación por sí sola.'
             ELSE N'La desviación se concentra en ' + sa.nom + N': conviene revisarla primero.' END AS aporte,
    N'De ' + FORMAT(rb.r, '0%', 'en-US') + N' (' + rb.nom + N') a ' + FORMAT(ra.r, '0%', 'en-US') + N' (' + ra.nom + N'). '
      + CASE WHEN (ra.r - rb.r) / (1 + rb.r) < 0.15 THEN N'Es pareja: ninguna se separa del resto.'
             ELSE ra.nom + N' gasta ' + FORMAT((ra.r - rb.r) / (1 + rb.r), '0%', 'en-US') + N' más sobre su presupuesto.' END
      + CASE WHEN rb.r > 0 THEN N'' ELSE N'Alguna no supera su presupuesto.' END AS relativa_sucursal,
    N'De ' + FORMAT(frb.r, '0%', 'en-US') + N' (' + frb.nom + N') a ' + FORMAT(fra.r, '0%', 'en-US') + N' (' + fra.nom + N'). '
      + CASE WHEN (fra.r - frb.r) / (1 + frb.r) < 0.15 THEN N'Es pareja: ninguna se separa del resto.'
             ELSE fra.nom + N' gasta ' + FORMAT((fra.r - frb.r) / (1 + frb.r), '0%', 'en-US') + N' más sobre su presupuesto.' END
      + CASE WHEN frb.r > 0 THEN N'' ELSE N'Alguna no supera su presupuesto.' END AS relativa_familia
FROM tot CROSS JOIN ft CROSS JOIN fa CROSS JOIN fb CROSS JOIN st CROSS JOIN sa CROSS JOIN sb CROSS JOIN ra CROSS JOIN rb CROSS JOIN fra CROSS JOIN frb;
