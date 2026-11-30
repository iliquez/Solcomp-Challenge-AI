# Tarea 2.7 - Inserta el miembro -1 "Desconocido" en cada dimension (salvo dim_fecha) y los valores de las dos
# listas cortas del origen: estado (Vigente, Anulado) y tipo (Gasto), en PascalCase como el resto de los valores
# de dominio. Idempotente: cada miembro se inserta solo si su llave de negocio aun no existe.
# Ejecutar despues de 01_dimensiones.py.
# El -1 se escribe con llave explicita (las columnas identity son "BY DEFAULT"); los demas miembros reciben su
# llave sustituta de la columna IDENTITY.
# Usuario: parametro USUARIO del notebook (lo entrega ejecutar_scripts.py); si esta vacio, trusted-service-user.
from pyspark.sql import functions as F

SCHEMA = "gold"
USUARIO = (globals().get("USUARIO") or "").strip() or "trusted-service-user"


def _sql(v):
    if v is None:
        return "NULL"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    return "'" + str(v).replace("'", "''") + "'"


def sembrar(tabla, col_negocio, valor_negocio, valores, col_llave=None, llave=None):
    t = f"{SCHEMA}.{tabla}"
    if spark.table(t).where(F.col(col_negocio) == F.lit(valor_negocio)).limit(1).count() > 0:
        return
    cols, vals = [], []
    if col_llave:
        cols.append(col_llave)
        vals.append(_sql(llave))
    for c, v in valores.items():
        cols.append(c)
        vals.append(_sql(v))
    cols += ["UsuarioCreacion", "FechaCreacion"]
    vals += [_sql(USUARIO), "current_timestamp()"]
    spark.sql(f"INSERT INTO {t} ({', '.join(cols)}) VALUES ({', '.join(vals)})")


D = "Desconocido"

# Miembro -1 (texto "Desconocido"; numericos en NULL)
sembrar("dim_sucursal", "SucursalId", -1,
        dict(SucursalId=-1, Nombre=D, Departamento=D, Region=D, Pais=D, Moneda=D), "SucursalSk", -1)
sembrar("dim_articulo", "ArticuloId", -1,
        dict(ArticuloId=-1, Codigo=D, Descripcion=D, Unidad=D, CostoReferencia=None, FamiliaId=None,
             FamiliaNombre=D), "ArticuloSk", -1)
sembrar("dim_operador", "OperadorId", -1,
        dict(OperadorId=-1, Nombre=D, Cargo=D, SucursalIdOrigen=None), "OperadorSk", -1)
sembrar("dim_tercero", "TerceroId", -1,
        dict(TerceroId=-1, Nombre=D, Segmento=D, Municipio=D, PlazoDias=None), "TerceroSk", -1)
sembrar("dim_estado_documento", "EstadoCodigo", D,
        dict(EstadoCodigo=D, Nombre=D, CuentaEnMetricas=False), "EstadoDocumentoSk", -1)
sembrar("dim_tipo_documento", "TipoCodigo", D,
        dict(TipoCodigo=D, Nombre=D), "TipoDocumentoSk", -1)

# Valores reales de las listas cortas (llave sustituta generada por IDENTITY)
sembrar("dim_estado_documento", "EstadoCodigo", "Vigente",
        dict(EstadoCodigo="Vigente", Nombre="Vigente", CuentaEnMetricas=True))
sembrar("dim_estado_documento", "EstadoCodigo", "Anulado",
        dict(EstadoCodigo="Anulado", Nombre="Anulado", CuentaEnMetricas=False))
sembrar("dim_tipo_documento", "TipoCodigo", "Gasto", dict(TipoCodigo="Gasto", Nombre="Gasto"))
