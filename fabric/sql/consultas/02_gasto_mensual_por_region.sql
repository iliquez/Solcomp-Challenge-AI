-- Consulta de IA 2 (tarea 7.2): ¿Como evoluciona el gasto neto mensual por region?
-- Calculo: suma mensual de la base neta vigente por region, de 2024-01 al ultimo mes cargado. El mes parcial (hoy 2026-11,
-- 5 de 30 dias) se marca como parcial y se acompana del gasto por dia, que si es comparable entre meses. Una fila por mes
-- (35 filas) con una columna por region. Fuente: gold.fact_gastos, gold.dim_sucursal, gold.dim_estado_documento.
-- En el tablero: grafica "Gasto neto vigente por mes y region" (pagina Desviaciones) y "Evolucion por region".
-- Reglas comunes: gasto = base neta (sin impuesto) de documentos Vigentes; presupuesto de presupuestos.csv (mensual por
-- sucursal y articulo); "meses completos" excluye el mes parcial de la ultima carga (criterio docs/arquitectura/criterio-noviembre.md).
-- Solo lectura sobre el endpoint SQL de lh_gastos; devuelve pocas filas: la IA lee estos resultados, nunca el detalle.

DECLARE @corte DATE = (SELECT MAX(FechaDocumento) FROM gold.fact_gastos);
DECLARE @ini DATE = CASE WHEN @corte < EOMONTH(@corte) THEN DATEFROMPARTS(YEAR(@corte), MONTH(@corte), 1)
                         ELSE DATEADD(DAY, 1, EOMONTH(@corte)) END;   -- primer dia del mes parcial (criterio 4.4)

-- 2a. Gasto vigente por mes y region, con el gasto por dia
WITH f AS (
    SELECT DATEFROMPARTS(YEAR(f.FechaDocumento), MONTH(f.FechaDocumento), 1) AS mes, s.Region AS region, f.FechaDocumento, f.BaseNeta
    FROM gold.fact_gastos AS f
    JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
    JOIN gold.dim_sucursal AS s ON s.SucursalSk = f.SucursalSk
    WHERE e.EstadoCodigo = 'Vigente'
)
SELECT CONVERT(VARCHAR(7), mes, 126) AS anio_mes,
       CASE WHEN mes = @ini THEN 'Parcial' ELSE 'Completo' END AS tipo_mes,
       SUM(CASE WHEN region = 'Metropolitana' THEN BaseNeta END) AS metropolitana,
       SUM(CASE WHEN region = 'Occidente' THEN BaseNeta END) AS occidente,
       SUM(CASE WHEN region = 'Oriente' THEN BaseNeta END) AS oriente,
       SUM(CASE WHEN region = 'Sur' THEN BaseNeta END) AS sur,
       SUM(BaseNeta) AS total,
       CAST(SUM(BaseNeta) / COUNT(DISTINCT FechaDocumento) AS DECIMAL(18, 2)) AS gasto_por_dia
FROM f
GROUP BY mes
ORDER BY mes;
