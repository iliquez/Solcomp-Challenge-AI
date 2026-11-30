# Tarea 2.7 - Crea las 7 dimensiones como tablas Delta del Lakehouse lh_gastos (PySpark, idempotente).
#
# Por que Python y no Spark SQL: las llaves sustitutas son columnas IDENTITY de Delta, y en Fabric solo se
# pueden crear con la API DeltaTableBuilder (Spark SQL CREATE TABLE no admite la sintaxis IDENTITY). Requiere
# Fabric Runtime 2.0 y el tipo de la columna debe ser BIGINT. Se usa "BY DEFAULT" para poder escribir el valor
# explicito -1 del miembro "Desconocido"; las cargas no deben enviar la llave: se genera sola (1, 2, 3...).
# createIfNotExists hace que una segunda ejecucion no cambie nada.
# Convenciones: tablas en snake_case, columnas en PascalCase, llaves sustitutas con sufijo Sk (SucursalSk).
from delta.tables import DeltaTable, IdentityGenerator
from pyspark.sql.types import (BooleanType, DateType, DecimalType, IntegerType, LongType, StringType,
                               TimestampType)

SCHEMA = "gold"

INT, BIGINT, STR = IntegerType(), LongType(), StringType()
DEC = DecimalType(18, 2)
DATE, TS, BOOL = DateType(), TimestampType(), BooleanType()

CTRL_DIM = [
    ("UsuarioCreacion", STR, False, "Usuario que creo la fila (parametro del notebook, por defecto trusted-service-user)"),
    ("FechaCreacion", TS, False, "Fecha y hora de creacion de la fila"),
]


def crear_dimension(nombre, comentario, columnas, llave_sustituta=None):
    b = DeltaTable.createIfNotExists(spark).tableName(f"{SCHEMA}.{nombre}").comment(comentario)
    if llave_sustituta:
        b = b.addColumn(llave_sustituta, dataType=BIGINT, nullable=False,
                        generatedByDefaultAs=IdentityGenerator(start=1, step=1),
                        comment="Llave sustituta (identity, inicio 1, incremento 1). -1 = Desconocido")
    for col, tipo, nullable, com in columnas:
        b = b.addColumn(col, dataType=tipo, nullable=nullable, comment=com)
    b.execute()


crear_dimension("dim_sucursal", "Sucursal (sucursales.csv), la region viene del catalogo", [
    ("SucursalId", INT, False, "Llave de negocio: sucursales.sucursal_id"),
    ("Nombre", STR, True, "sucursales.nombre"),
    ("Departamento", STR, True, "sucursales.departamento"),
    ("Region", STR, True, "sucursales.region (Metropolitana, Occidente, Oriente, Sur)"),
    ("Pais", STR, True, "sucursales.pais"),
    ("Moneda", STR, True, "sucursales.moneda (GTQ)"),
] + CTRL_DIM, llave_sustituta="SucursalSk")

crear_dimension("dim_articulo", "Articulo o concepto de gasto, con su familia como campos descriptivos", [
    ("ArticuloId", INT, False, "Llave de negocio: articulos.articulo_id"),
    ("Codigo", STR, True, "articulos.codigo (GAS-00001)"),
    ("Descripcion", STR, True, "articulos.descripcion"),
    ("Unidad", STR, True, "articulos.unidad"),
    ("CostoReferencia", DEC, True, "articulos.costo_referencia en GTQ"),
    ("FamiliaId", INT, True, "articulos.familia_id (descriptivo, no es llave del modelo), NULL si no viene"),
    ("FamiliaNombre", STR, True, "familias.nombre"),
] + CTRL_DIM, llave_sustituta="ArticuloSk")

crear_dimension("dim_operador", "Operador (empleado responsable del documento)", [
    ("OperadorId", INT, False, "Llave de negocio: operadores.operador_id"),
    ("Nombre", STR, True, "operadores.nombre"),
    ("Cargo", STR, True, "operadores.cargo"),
    ("SucursalIdOrigen", INT, True, "operadores.sucursal_id (descriptivo, no es llave del modelo)"),
] + CTRL_DIM, llave_sustituta="OperadorSk")

crear_dimension("dim_tercero", "Tercero (proveedor o contraparte del documento)", [
    ("TerceroId", INT, False, "Llave de negocio: terceros.tercero_id"),
    ("Nombre", STR, True, "terceros.nombre"),
    ("Segmento", STR, True, "terceros.segmento (Corporativo, Mediano, Pequeno)"),
    ("Municipio", STR, True, "terceros.municipio"),
    ("PlazoDias", INT, True, "terceros.plazo_dias"),
] + CTRL_DIM, llave_sustituta="TerceroSk")

crear_dimension("dim_estado_documento", "Estado del documento: solo Vigente produce efecto de negocio", [
    ("EstadoCodigo", STR, False, "Llave de negocio: documentos.estado en PascalCase (Vigente, Anulado)"),
    ("Nombre", STR, True, "Texto legible del estado"),
    ("CuentaEnMetricas", BOOL, False, "Verdadero solo para Vigente (regla R9)"),
] + CTRL_DIM, llave_sustituta="EstadoDocumentoSk")

crear_dimension("dim_tipo_documento", "Tipo de documento (en este paquete solo Gasto)", [
    ("TipoCodigo", STR, False, "Llave de negocio: documentos.tipo en PascalCase (Gasto)"),
    ("Nombre", STR, True, "Texto legible del tipo"),
] + CTRL_DIM, llave_sustituta="TipoDocumentoSk")

# dim_fecha: la llave ES la fecha (columna Fecha); sin llave sustituta ni miembro -1.
crear_dimension("dim_fecha", "Calendario: un dia por fila, la llave es la fecha", [
    ("Fecha", DATE, False, "Llave: la fecha"),
    ("Anio", INT, False, "Anio"),
    ("Mes", INT, False, "Mes (1-12)"),
    ("DiaSemana", INT, False, "Dia de la semana ISO (1 = lunes ... 7 = domingo)"),
    ("NombreDiaSemana", STR, False, "Nombre del dia de la semana"),
    ("SemanaAnio", INT, False, "Semana ISO del anio"),
    ("NombreMes", STR, False, "Nombre del mes"),
    ("NombreMesCorto", STR, False, "Nombre corto del mes"),
    ("Trimestre", INT, False, "Trimestre (1-4)"),
    ("AnioMes", STR, False, "Anio-mes (AAAA-MM)"),
] + CTRL_DIM)
