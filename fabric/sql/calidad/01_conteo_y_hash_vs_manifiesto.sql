-- Tarea 3.5 - Control 1: conteo de filas y hash SHA-256 contra MANIFIESTO.json (T-SQL, endpoint SQL de lh_gastos).
-- Compara, por archivo de datos: filas del manifiesto, filas leidas por la carga (silver.etl_lote), filas que quedaron en
-- bronce y el SHA-256 calculado por la carga contra el del manifiesto. Los valores del manifiesto se copiaron de
-- 01_Claude_Gastos/01_Claude_Gastos/MANIFIESTO.json; los archivos de 03_pruebas_controladas no se cargan y no se listan.
-- Resultado: OK, FALLA o PENDIENTE (el archivo aun no tiene un lote Exitoso, por ejemplo el incremental sin cargar).
WITH manifiesto AS (
    SELECT archivo, filas_manifiesto, sha256_manifiesto
    FROM (VALUES
        ('01_inicial/articulos.csv', 120, 'a32a22fad8a3d9f5d1bf616cc5ff15fb3630d0d13b18247dee35d0044793a29f'),
        ('01_inicial/detalle_documentos.csv', 4900000, '932aed207e1613de72625e5ff751f973a6dea5f7a69ce180c94dc4f8170a3b1a'),
        ('01_inicial/documentos.csv', 1225000, '29c56812ea1aa3f976dc532e187bcb9ee698478d864b146a0cc6df704ed5ab4e'),
        ('01_inicial/familias.csv', 10, '4c5d8a0777203907b61f40972cc31f4589fae24dd5f8c193727b0af9344a8ee2'),
        ('01_inicial/operadores.csv', 120, 'e7cd9eb257eb4f5c55acf80f3e06141aaef7d8cec97cf145d65eaf6ddfa8829a'),
        ('01_inicial/presupuestos.csv', 50400, 'b9c2413fc196b21397b5a223ba19878b2aa716f933d60f8e5fe834b1e3825a2a'),
        ('01_inicial/sucursales.csv', 12, 'bbe8a61c42fcce6b7de577ce3a9d9c8a9d5093536491c99829a508a7de32562f'),
        ('01_inicial/terceros.csv', 2000, 'e679ef07a726cdc5d365f203f46dde7d632e7db1e2b8f911ee287b84a3c5cbe9'),
        ('02_incremental/detalle_documentos.csv', 100000, '7b18dcfab556df54dccfc549bbaa72657b2d85e629c9f5398d7c2ee7c86e0bd6'),
        ('02_incremental/documentos.csv', 25000, 'b2c0bb3ac355fe7e22fc10d0a75329ea076b44d75db454242d03d4939dd98722')
    ) AS m(archivo, filas_manifiesto, sha256_manifiesto)
),
lote AS (
    SELECT Archivo, LoteId, Sha256, FilasLeidas, FilasCargadas, FilasRechazadas,
           ROW_NUMBER() OVER (PARTITION BY Archivo ORDER BY FechaFin DESC) AS rn
    FROM silver.etl_lote
    WHERE Estado = 'Exitoso'
),
bronce AS (
        SELECT 'documentos' AS fuente, LoteId, COUNT_BIG(*) AS filas FROM bronze.stg_file_documentos GROUP BY LoteId
        UNION ALL
        SELECT 'detalle_documentos' AS fuente, LoteId, COUNT_BIG(*) AS filas FROM bronze.stg_file_detalle_documentos GROUP BY LoteId
        UNION ALL
        SELECT 'presupuestos' AS fuente, LoteId, COUNT_BIG(*) AS filas FROM bronze.stg_file_presupuestos GROUP BY LoteId
        UNION ALL
        SELECT 'articulos' AS fuente, LoteId, COUNT_BIG(*) AS filas FROM bronze.stg_file_articulos GROUP BY LoteId
        UNION ALL
        SELECT 'familias' AS fuente, LoteId, COUNT_BIG(*) AS filas FROM bronze.stg_file_familias GROUP BY LoteId
        UNION ALL
        SELECT 'operadores' AS fuente, LoteId, COUNT_BIG(*) AS filas FROM bronze.stg_file_operadores GROUP BY LoteId
        UNION ALL
        SELECT 'sucursales' AS fuente, LoteId, COUNT_BIG(*) AS filas FROM bronze.stg_file_sucursales GROUP BY LoteId
        UNION ALL
        SELECT 'terceros' AS fuente, LoteId, COUNT_BIG(*) AS filas FROM bronze.stg_file_terceros GROUP BY LoteId
)
SELECT m.archivo,
       m.filas_manifiesto,
       l.FilasLeidas AS filas_leidas_lote,
       b.filas AS filas_bronce,
       CASE WHEN l.Sha256 IS NULL THEN NULL WHEN l.Sha256 = m.sha256_manifiesto THEN 'coincide' ELSE 'DIFERENTE' END AS hash,
       CASE WHEN l.LoteId IS NULL THEN 'PENDIENTE'
            WHEN l.Sha256 = m.sha256_manifiesto AND l.FilasLeidas = m.filas_manifiesto AND b.filas = m.filas_manifiesto THEN 'OK'
            ELSE 'FALLA' END AS resultado
FROM manifiesto AS m
LEFT JOIN lote AS l ON l.Archivo = m.archivo AND l.rn = 1
LEFT JOIN bronce AS b ON b.LoteId = l.LoteId
                     AND b.fuente = REPLACE(SUBSTRING(m.archivo, CHARINDEX('/', m.archivo) + 1, 100), '.csv', '')
ORDER BY m.archivo;

-- Cargadas a gold contra lo que reporta cada lote: una fila de hecho por linea cargada o presupuesto cargado.
SELECT 'fact_gastos' AS hecho,
       (SELECT COALESCE(SUM(FilasCargadas), 0) FROM silver.etl_lote WHERE Estado = 'Exitoso' AND Archivo LIKE '%/detalle_documentos.csv') AS cargadas_segun_lotes,
       (SELECT COUNT_BIG(*) FROM gold.fact_gastos) AS filas_en_gold,
       CASE WHEN (SELECT COALESCE(SUM(FilasCargadas), 0) FROM silver.etl_lote WHERE Estado = 'Exitoso' AND Archivo LIKE '%/detalle_documentos.csv')
                 = (SELECT COUNT_BIG(*) FROM gold.fact_gastos) THEN 'OK' ELSE 'FALLA' END AS resultado
UNION ALL
SELECT 'fact_gastos_presupuesto',
       (SELECT COALESCE(SUM(FilasCargadas), 0) FROM silver.etl_lote WHERE Estado = 'Exitoso' AND Archivo LIKE '%/presupuestos.csv'),
       (SELECT COUNT_BIG(*) FROM gold.fact_gastos_presupuesto),
       CASE WHEN (SELECT COALESCE(SUM(FilasCargadas), 0) FROM silver.etl_lote WHERE Estado = 'Exitoso' AND Archivo LIKE '%/presupuestos.csv')
                 = (SELECT COUNT_BIG(*) FROM gold.fact_gastos_presupuesto) THEN 'OK' ELSE 'FALLA' END;
