-- Tarea 2.7 - fact_gastos_presupuesto: una fila por mes x sucursal x articulo (Spark SQL, idempotente).
-- La carga hace MERGE por FechaPresupuesto + SucursalSk + ArticuloSk.
CREATE TABLE IF NOT EXISTS gold.fact_gastos_presupuesto (
    SucursalSk BIGINT NOT NULL COMMENT '-> dim_sucursal.SucursalSk (-1 = Desconocido)',
    ArticuloSk BIGINT NOT NULL COMMENT '-> dim_articulo.ArticuloSk (-1 = Desconocido)',
    FechaPresupuesto DATE COMMENT '-> dim_fecha.Fecha, primer dia del mes del periodo (AAAA-MM -> AAAA-MM-01), NULL cuando no aplica',
    ImportePresupuesto DECIMAL(18,2) NOT NULL COMMENT 'Presupuesto mensual en GTQ, antes de impuesto',
    FechaCarga TIMESTAMP NOT NULL COMMENT 'Fecha y hora de la carga que escribio la fila',
    UsuarioCarga STRING NOT NULL COMMENT 'Usuario que ejecuto la carga (parametro del notebook, por defecto trusted-service-user)'
) USING DELTA
COMMENT 'Presupuesto mensual: grano mes x sucursal x articulo'
