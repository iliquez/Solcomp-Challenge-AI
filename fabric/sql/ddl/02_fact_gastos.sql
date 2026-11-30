-- Tarea 2.7 - fact_gastos: una fila por linea de detalle_documentos, con su cabecera integrada (Spark SQL, idempotente).
-- Las llaves a dimensiones son solo sustitutas (sufijo Sk); -1 = "Desconocido". Delta no impone llaves foraneas ni
-- unicidad: la carga hace MERGE por LineaId y los controles de calidad verifican unicidad y llaves huerfanas.
-- total_documento del origen no se carga: se calcula en el modelo semantico.
CREATE TABLE IF NOT EXISTS gold.fact_gastos (
    SucursalSk BIGINT NOT NULL COMMENT '-> dim_sucursal.SucursalSk (-1 = Desconocido)',
    ArticuloSk BIGINT NOT NULL COMMENT '-> dim_articulo.ArticuloSk (-1 = Desconocido)',
    OperadorSk BIGINT NOT NULL COMMENT '-> dim_operador.OperadorSk (-1 = Desconocido)',
    TerceroSk BIGINT NOT NULL COMMENT '-> dim_tercero.TerceroSk (-1 = Desconocido)',
    EstadoDocumentoSk BIGINT NOT NULL COMMENT '-> dim_estado_documento.EstadoDocumentoSk (-1 = Desconocido)',
    TipoDocumentoSk BIGINT NOT NULL COMMENT '-> dim_tipo_documento.TipoDocumentoSk (-1 = Desconocido)',
    FechaDocumento DATE COMMENT '-> dim_fecha.Fecha, NULL cuando no aplica',
    FechaVencimiento DATE COMMENT 'Fecha de vencimiento del origen, informativa: no se relaciona con dim_fecha',
    FechaActualizacion TIMESTAMP NOT NULL COMMENT 'Marca del lote de extraccion del origen (identifica inicial o incremental), no se relaciona con dim_fecha',
    DocumentoId INT NOT NULL COMMENT 'Columna degenerada: documento del origen',
    LineaId INT NOT NULL COMMENT 'Columna degenerada: linea del origen, llave natural del MERGE',
    Cantidad INT NOT NULL COMMENT 'Cantidad',
    PrecioUnitario DECIMAL(18,2) NOT NULL COMMENT 'Precio unitario en GTQ, antes de descuento e impuesto',
    DescuentoPct INT NOT NULL COMMENT 'Porcentaje de descuento (0, 5 o 10)',
    BaseNeta DECIMAL(18,2) NOT NULL COMMENT 'cantidad x precio x (1 - descuento/100), HALF_UP a 2 decimales, sin impuesto',
    Impuesto DECIMAL(18,2) NOT NULL COMMENT 'BaseNeta x 12 %, HALF_UP a 2 decimales',
    TotalLinea DECIMAL(18,2) NOT NULL COMMENT 'BaseNeta + Impuesto',
    FechaCarga TIMESTAMP NOT NULL COMMENT 'Fecha y hora de la carga que escribio la fila',
    UsuarioCarga STRING NOT NULL COMMENT 'Usuario que ejecuto la carga (parametro del notebook, por defecto trusted-service-user)'
) USING DELTA
COMMENT 'Gasto: una fila por linea de documento (vigentes y anulados), las metricas filtran por estado'
