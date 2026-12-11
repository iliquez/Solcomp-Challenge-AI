-- Tarea 3.5 - Control 4: huerfanos y unicidad (T-SQL, endpoint SQL de lh_gastos).
-- Delta en Fabric no impone PRIMARY KEY ni FOREIGN KEY (ver fabric/sql/LEEME.md), asi que este control las sustituye.
-- Huerfano = llave sustituta que no existe en su dimension. Un -1 ("Desconocido") es una referencia inexistente del origen
-- que la carga dejo registrada en silver.dq_rechazos: se cuenta aparte y se espera 0 en datos validos.
-- Esperado: 0 en cada control.
SELECT control, esperado, obtenido, CASE WHEN obtenido = esperado THEN 'OK' ELSE 'FALLA' END AS resultado
FROM (
    -- Huerfanos de fact_gastos contra cada dimension
    SELECT 1 AS orden, 'fact_gastos: SucursalSk sin dim_sucursal' AS control, 0 AS esperado,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos AS f WHERE NOT EXISTS (SELECT 1 FROM gold.dim_sucursal AS d WHERE d.SucursalSk = f.SucursalSk)) AS obtenido
    UNION ALL SELECT 2, 'fact_gastos: ArticuloSk sin dim_articulo', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos AS f WHERE NOT EXISTS (SELECT 1 FROM gold.dim_articulo AS d WHERE d.ArticuloSk = f.ArticuloSk))
    UNION ALL SELECT 3, 'fact_gastos: OperadorSk sin dim_operador', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos AS f WHERE NOT EXISTS (SELECT 1 FROM gold.dim_operador AS d WHERE d.OperadorSk = f.OperadorSk))
    UNION ALL SELECT 4, 'fact_gastos: TerceroSk sin dim_tercero', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos AS f WHERE NOT EXISTS (SELECT 1 FROM gold.dim_tercero AS d WHERE d.TerceroSk = f.TerceroSk))
    UNION ALL SELECT 5, 'fact_gastos: EstadoDocumentoSk sin dim_estado_documento', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos AS f WHERE NOT EXISTS (SELECT 1 FROM gold.dim_estado_documento AS d WHERE d.EstadoDocumentoSk = f.EstadoDocumentoSk))
    UNION ALL SELECT 6, 'fact_gastos: TipoDocumentoSk sin dim_tipo_documento', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos AS f WHERE NOT EXISTS (SELECT 1 FROM gold.dim_tipo_documento AS d WHERE d.TipoDocumentoSk = f.TipoDocumentoSk))
    UNION ALL SELECT 7, 'fact_gastos: FechaDocumento con valor que no esta en dim_fecha', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos AS f WHERE f.FechaDocumento IS NOT NULL AND NOT EXISTS (SELECT 1 FROM gold.dim_fecha AS d WHERE d.Fecha = f.FechaDocumento))
    -- Referencias que la carga resolvio a -1 (Desconocido) o a fecha NULL
    UNION ALL SELECT 8, 'fact_gastos: filas con alguna llave -1 (Desconocido)', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos WHERE SucursalSk = -1 OR ArticuloSk = -1 OR OperadorSk = -1 OR TerceroSk = -1 OR EstadoDocumentoSk = -1 OR TipoDocumentoSk = -1)
    UNION ALL SELECT 9, 'fact_gastos: filas con FechaDocumento NULL', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos WHERE FechaDocumento IS NULL)
    -- Huerfanos de fact_gastos_presupuesto
    UNION ALL SELECT 10, 'fact_gastos_presupuesto: SucursalSk sin dim_sucursal', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos_presupuesto AS f WHERE NOT EXISTS (SELECT 1 FROM gold.dim_sucursal AS d WHERE d.SucursalSk = f.SucursalSk))
    UNION ALL SELECT 11, 'fact_gastos_presupuesto: ArticuloSk sin dim_articulo', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos_presupuesto AS f WHERE NOT EXISTS (SELECT 1 FROM gold.dim_articulo AS d WHERE d.ArticuloSk = f.ArticuloSk))
    UNION ALL SELECT 12, 'fact_gastos_presupuesto: FechaPresupuesto con valor que no esta en dim_fecha', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos_presupuesto AS f WHERE f.FechaPresupuesto IS NOT NULL AND NOT EXISTS (SELECT 1 FROM gold.dim_fecha AS d WHERE d.Fecha = f.FechaPresupuesto))
    UNION ALL SELECT 13, 'fact_gastos_presupuesto: filas con SucursalSk o ArticuloSk -1', 0,
           (SELECT COUNT_BIG(*) FROM gold.fact_gastos_presupuesto WHERE SucursalSk = -1 OR ArticuloSk = -1)
    -- Huerfanos entre las tablas de origen (bronce): detalle sin cabecera y cabecera sin detalle
    UNION ALL SELECT 14, 'bronce: lineas de detalle sin documento', 0,
           (SELECT COUNT_BIG(*) FROM bronze.stg_file_detalle_documentos AS d WHERE NOT EXISTS (SELECT 1 FROM bronze.stg_file_documentos AS c WHERE c.documento_id = d.documento_id))
    UNION ALL SELECT 15, 'bronce: documentos sin lineas de detalle', 0,
           (SELECT COUNT_BIG(*) FROM bronze.stg_file_documentos AS c WHERE NOT EXISTS (SELECT 1 FROM bronze.stg_file_detalle_documentos AS d WHERE d.documento_id = c.documento_id))
    UNION ALL SELECT 16, 'bronce: documentos con sucursal, operador o tercero que no existe en el catalogo', 0,
           (SELECT COUNT_BIG(*) FROM bronze.stg_file_documentos AS c
            WHERE NOT EXISTS (SELECT 1 FROM gold.dim_sucursal AS d WHERE CAST(d.SucursalId AS VARCHAR(20)) = c.sucursal_id)
               OR NOT EXISTS (SELECT 1 FROM gold.dim_operador AS d WHERE CAST(d.OperadorId AS VARCHAR(20)) = c.operador_id)
               OR NOT EXISTS (SELECT 1 FROM gold.dim_tercero AS d WHERE CAST(d.TerceroId AS VARCHAR(20)) = c.tercero_id))
    UNION ALL SELECT 17, 'bronce: lineas con articulo que no existe en el catalogo', 0,
           (SELECT COUNT_BIG(*) FROM bronze.stg_file_detalle_documentos AS l WHERE NOT EXISTS (SELECT 1 FROM gold.dim_articulo AS d WHERE CAST(d.ArticuloId AS VARCHAR(20)) = l.articulo_id))
    -- Unicidad de las llaves naturales (sustituye a la PRIMARY KEY)
    UNION ALL SELECT 18, 'fact_gastos: LineaId repetido', 0,
           (SELECT COUNT_BIG(*) FROM (SELECT LineaId FROM gold.fact_gastos GROUP BY LineaId HAVING COUNT_BIG(*) > 1) AS x)
    UNION ALL SELECT 19, 'fact_gastos_presupuesto: (FechaPresupuesto, SucursalSk, ArticuloSk) repetido', 0,
           (SELECT COUNT_BIG(*) FROM (SELECT FechaPresupuesto, SucursalSk, ArticuloSk FROM gold.fact_gastos_presupuesto
                                      GROUP BY FechaPresupuesto, SucursalSk, ArticuloSk HAVING COUNT_BIG(*) > 1) AS x)
    -- Registros en cuarentena de los lotes de datos validos. Los de lotes de tipo Prueba (03_pruebas_controladas, tareas
    -- 8.3 y 8.4) son esperados y no cuentan: los supervisa el agente de seguimiento (regla R6).
    UNION ALL SELECT 20, 'silver.dq_rechazos: registros en cuarentena (sin lotes de prueba)', 0,
           (SELECT COUNT_BIG(*) FROM silver.dq_rechazos AS r
            WHERE NOT EXISTS (SELECT 1 FROM silver.etl_lote AS l WHERE l.LoteId = r.LoteId AND l.TipoLote = 'Prueba'))
) AS c
ORDER BY orden;
