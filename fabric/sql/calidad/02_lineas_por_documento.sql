-- Tarea 3.5 - Control 2: cuatro lineas por documento (T-SQL, endpoint SQL de lh_gastos).
-- El LEEME define documentos de cuatro lineas y el perfilado las encontro en los 1,225,000 documentos. Se mide sobre
-- bronce (todo texto, copia fiel del origen) porque gold no guarda cabeceras. Esperado: 0 en cada control.

-- Distribucion: cuantos documentos tienen 1, 2, 3, 4... lineas (se espera una sola fila: 4 lineas).
SELECT lineas_por_documento, COUNT_BIG(*) AS documentos
FROM (SELECT documento_id, COUNT_BIG(*) AS lineas_por_documento
      FROM bronze.stg_file_detalle_documentos
      GROUP BY documento_id) AS d
GROUP BY lineas_por_documento
ORDER BY lineas_por_documento;

-- Controles puntuales.
SELECT control, esperado, obtenido, CASE WHEN obtenido = esperado THEN 'OK' ELSE 'FALLA' END AS resultado
FROM (
    SELECT 'documentos con lineas distintas de 4' AS control, 0 AS esperado,
           (SELECT COUNT_BIG(*) FROM (SELECT documento_id FROM bronze.stg_file_detalle_documentos
                                      GROUP BY documento_id HAVING COUNT_BIG(*) <> 4) AS x) AS obtenido
    UNION ALL
    SELECT 'documentos sin ninguna linea de detalle', 0,
           (SELECT COUNT_BIG(*) FROM bronze.stg_file_documentos AS c
            WHERE NOT EXISTS (SELECT 1 FROM bronze.stg_file_detalle_documentos AS d WHERE d.documento_id = c.documento_id))
    UNION ALL
    SELECT 'documentos con numero_linea repetido o fuera de 1 a 4', 0,
           (SELECT COUNT_BIG(*) FROM (SELECT documento_id FROM bronze.stg_file_detalle_documentos
                                      GROUP BY documento_id
                                      HAVING COUNT(DISTINCT numero_linea) <> COUNT_BIG(*)
                                          OR MIN(TRY_CAST(numero_linea AS INT)) < 1
                                          OR MAX(TRY_CAST(numero_linea AS INT)) > 4) AS x)
    UNION ALL
    SELECT 'documentos de gold con lineas distintas de 4', 0,
           (SELECT COUNT_BIG(*) FROM (SELECT DocumentoId FROM gold.fact_gastos
                                      GROUP BY DocumentoId HAVING COUNT_BIG(*) <> 4) AS x)
) AS c;
