-- Consulta de IA 4 (tarea 7.2): ¿Que partidas deben revisarse primero y por que?
-- Calculo (igual que la tabla "Partidas a revisar" del tablero): por articulo, desviacion absoluta y relativa de los meses
-- completos y tendencia = desviacion relativa de los ultimos 3 meses completos con datos menos la de los anteriores, en
-- puntos porcentuales. Prioridad = posicion por el promedio de las 3 posiciones (de mayor a menor). La razon dice en que
-- criterio destaca, cuantas veces gasta su presupuesto y si empeora o mejora. Devuelve las 10 primeras.
-- Fuente: gold.fact_gastos, gold.fact_gastos_presupuesto, gold.dim_articulo, gold.dim_estado_documento.
-- Reglas comunes: gasto = base neta (sin impuesto) de documentos Vigentes; presupuesto de presupuestos.csv (mensual por
-- sucursal y articulo); "meses completos" excluye el mes parcial de la ultima carga (criterio docs/arquitectura/criterio-noviembre.md).
-- Solo lectura sobre el endpoint SQL de lh_gastos; devuelve pocas filas: la IA lee estos resultados, nunca el detalle.

DECLARE @corte DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
DECLARE @ini DATE = CASE WHEN @corte < EOMONTH(@corte) THEN DATEFROMPARTS(YEAR(@corte), MONTH(@corte), 1)
                         ELSE DATEADD(DAY, 1, EOMONTH(@corte)) END;   -- primer dia del mes parcial (criterio 4.4)

-- 4a. Las 10 partidas a revisar primero, con su razon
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
           (CAST(d_rec AS FLOAT) / CAST(p_rec AS FLOAT) - CAST(d_prev AS FLOAT) / CAST(p_prev AS FLOAT)) * 100 AS tend
    FROM a
), c AS (
    SELECT *, RANK() OVER (ORDER BY d DESC) AS pa, RANK() OVER (ORDER BY rel DESC) AS pr, RANK() OVER (ORDER BY tend DESC) AS pt,
           COUNT(*) OVER () AS n
    FROM b
), e AS (
    SELECT *, (pa + pr + pt) / 3.0 AS s, CASE WHEN pa <= pr AND pa <= pt THEN pa WHEN pr <= pt THEN pr ELSE pt END AS mejor
    FROM c
), f AS (SELECT *, RANK() OVER (ORDER BY s) AS prioridad FROM e)
SELECT TOP 10 f.prioridad, ar.Descripcion AS articulo, ar.FamiliaNombre AS familia, f.d AS desviacion,
       CAST(f.rel AS DECIMAL(10, 4)) AS desviacion_relativa, CAST(f.tend AS DECIMAL(10, 1)) AS tendencia_pp,
       N'Destaca por ' + CASE WHEN f.mejor = f.pa THEN N'monto' WHEN f.mejor = f.pr THEN N'porcentaje' ELSE N'tendencia' END
         + N' (#' + CAST(f.mejor AS NVARCHAR(10)) + N' de ' + CAST(f.n AS NVARCHAR(10)) + N'); gasta '
         + FORMAT(1 + f.rel, '0.0', 'en-US') + N' veces su presupuesto; '
         + CASE WHEN f.tend >= 0 THEN N'empeora ' ELSE N'mejora ' END + FORMAT(ABS(f.tend), '0', 'en-US') + N' pp.' AS por_que
FROM f JOIN gold.dim_articulo AS ar ON ar.ArticuloSk = f.art
ORDER BY f.prioridad, f.d DESC;
