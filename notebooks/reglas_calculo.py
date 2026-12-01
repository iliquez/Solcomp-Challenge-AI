"""Tarea 3.4: reglas de calculo de importes de una linea (HALF_UP), reutilizables por la carga (3.3).

Reglas (LEEME y docs/arquitectura/hechos.md):
  BaseNeta   = round_HALF_UP(Cantidad x PrecioUnitario x (1 - DescuentoPct/100), 2)
  Impuesto   = round_HALF_UP(BaseNeta x 12 %, 2)
  TotalLinea = BaseNeta + Impuesto
La excepcion de inventario (impuesto 0) NO se implementa: todos los documentos son tipo GASTO (perfilado.md).

Uso en el notebook de carga: pegar o `%run` este archivo y llamar `validar_importes(df_detalle)`.
Las filas con ReglaIncumplida distinta de NULL van a silver.dq_rechazos; las demas pasan a fact_gastos.
"""
from decimal import Decimal, ROUND_HALF_UP

CENT = Decimal("0.01")


def calcular_linea(cantidad, precio, descuento_pct):
    """Referencia en Python puro (Decimal exacto). Devuelve (base_neta, impuesto, total_linea). Se usa en tests/."""
    base = (Decimal(cantidad) * Decimal(precio) * (100 - Decimal(descuento_pct)) / 100).quantize(CENT, ROUND_HALF_UP)
    impuesto = (base * Decimal("0.12")).quantize(CENT, ROUND_HALF_UP)
    return base, impuesto, base + impuesto


def validar_importes(df):
    """Spark. `df` trae las columnas de detalle_documentos con su nombre de origen (snake_case).
    Agrega BaseNetaCalc, ImpuestoCalc, TotalLineaCalc y ReglaIncumplida:
      CampoObligatorio     falta cantidad, precio_unitario o descuento_pct (no se puede calcular)
      ImporteInconsistente base_neta, impuesto o total_linea del origen no coinciden con el calculo
      NULL                 la linea es valida
    Misma expresion que el perfilado (round sobre decimal(30,6)), que dio 0 diferencias en los 5 M de lineas."""
    from pyspark.sql import functions as F

    d = lambda c: F.col(c).cast("decimal(18,2)")
    base = F.round((d("cantidad") * d("precio_unitario") * (F.lit(100) - d("descuento_pct")) / F.lit(100)).cast("decimal(30,6)"), 2)
    df = df.withColumn("BaseNetaCalc", base.cast("decimal(18,2)"))
    df = df.withColumn("ImpuestoCalc", F.round((F.col("BaseNetaCalc") * F.lit(0.12)).cast("decimal(30,6)"), 2).cast("decimal(18,2)"))
    df = df.withColumn("TotalLineaCalc", (F.col("BaseNetaCalc") + F.col("ImpuestoCalc")).cast("decimal(18,2)"))

    falta = F.col("cantidad").isNull() | F.col("precio_unitario").isNull() | F.col("descuento_pct").isNull()
    difiere = (
        F.col("base_neta").isNull() | F.col("impuesto").isNull() | F.col("total_linea").isNull()
        | (d("base_neta") != F.col("BaseNetaCalc"))
        | (d("impuesto") != F.col("ImpuestoCalc"))
        | (d("total_linea") != F.col("TotalLineaCalc"))
    )
    return df.withColumn(
        "ReglaIncumplida",
        F.when(falta, F.lit("CampoObligatorio")).when(difiere, F.lit("ImporteInconsistente")),
    )
