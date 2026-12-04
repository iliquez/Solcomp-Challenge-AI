-- Tarea 3.5 - Control 3: total_documento igual a la suma de las lineas (T-SQL, endpoint SQL de lh_gastos).
-- Regla del LEEME: total_documento es la suma de sus cuatro lineas, incluso si el documento esta anulado. gold.fact_gastos
-- no guarda total_documento (se calcula en el modelo semantico), asi que el control compara el valor del origen en
-- bronce contra la suma de total_linea de bronce y contra la suma de TotalLinea cargada en gold. Esperado: 0 diferencias.
-- Los importes del origen son texto: se convierten con TRY_CAST a DECIMAL(18,2); un texto invalido cuenta como diferencia.

-- Diferencias por documento (bronce contra bronce).
SELECT control, esperado, obtenido, CASE WHEN obtenido = esperado THEN 'OK' ELSE 'FALLA' END AS resultado
FROM (
    SELECT 'total_documento distinto de la suma de total_linea (bronce)' AS control, 0 AS esperado,
           (SELECT COUNT_BIG(*)
            FROM bronze.stg_file_documentos AS c
            JOIN (SELECT documento_id, SUM(TRY_CAST(total_linea AS DECIMAL(18,2))) AS suma_lineas,
                         SUM(CASE WHEN TRY_CAST(total_linea AS DECIMAL(18,2)) IS NULL THEN 1 ELSE 0 END) AS lineas_invalidas
                  FROM bronze.stg_file_detalle_documentos GROUP BY documento_id) AS d ON d.documento_id = c.documento_id
            WHERE TRY_CAST(c.total_documento AS DECIMAL(18,2)) IS NULL
               OR d.lineas_invalidas > 0
               OR TRY_CAST(c.total_documento AS DECIMAL(18,2)) <> d.suma_lineas) AS obtenido
    UNION ALL
    -- Diferencias por documento (bronce contra gold: lo que se cargo debe sumar lo mismo que el origen).
    SELECT 'total_documento distinto de la suma de TotalLinea cargada en gold', 0,
           (SELECT COUNT_BIG(*)
            FROM bronze.stg_file_documentos AS c
            JOIN (SELECT DocumentoId, SUM(TotalLinea) AS suma_gold FROM gold.fact_gastos GROUP BY DocumentoId) AS g
              ON g.DocumentoId = TRY_CAST(c.documento_id AS INT)
            WHERE TRY_CAST(c.total_documento AS DECIMAL(18,2)) IS NULL OR TRY_CAST(c.total_documento AS DECIMAL(18,2)) <> g.suma_gold)
    UNION ALL
    -- Documentos del origen que no aparecen en gold (se esperaba que cada documento tuviera sus lineas cargadas).
    SELECT 'documentos de bronce sin lineas en gold', 0,
           (SELECT COUNT_BIG(*) FROM bronze.stg_file_documentos AS c
            WHERE NOT EXISTS (SELECT 1 FROM gold.fact_gastos AS g WHERE g.DocumentoId = TRY_CAST(c.documento_id AS INT)))
) AS c;

-- Totales de referencia para conciliar (GTQ): origen contra gold, todos los documentos y solo los vigentes.
SELECT 'todos los documentos (origen total_documento)' AS concepto,
       (SELECT SUM(TRY_CAST(total_documento AS DECIMAL(18,2))) FROM bronze.stg_file_documentos) AS importe
UNION ALL
SELECT 'todas las lineas (gold TotalLinea)', (SELECT SUM(TotalLinea) FROM gold.fact_gastos)
UNION ALL
SELECT 'base neta vigente (gold)', (SELECT SUM(f.BaseNeta) FROM gold.fact_gastos AS f
                                   JOIN gold.dim_estado_documento AS e ON e.EstadoDocumentoSk = f.EstadoDocumentoSk
                                   WHERE e.EstadoCodigo = 'Vigente')
UNION ALL
SELECT 'base neta con anulados (gold)', (SELECT SUM(BaseNeta) FROM gold.fact_gastos);
