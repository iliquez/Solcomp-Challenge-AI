"""Prueba de la tarea 3.4 sin Spark: la regla de reglas_calculo.calcular_linea reproduce base_neta, impuesto y
total_linea de TODAS las lineas de 01_inicial y 02_incremental, y detecta el caso de importe_inconsistente.
Uso:  python tests/test_reglas_calculo.py [carpeta con 01_inicial/, 02_incremental/ y 03_pruebas_controladas/]
"""
import csv
import sys
from decimal import Decimal
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "notebooks"))
from reglas_calculo import calcular_linea  # noqa: E402

BASE = Path(sys.argv[1] if len(sys.argv) > 1 else "01_Claude_Gastos/01_Claude_Gastos")


def difiere(f):
    base, imp, total = calcular_linea(f["cantidad"], f["precio_unitario"], f["descuento_pct"])
    return (base, imp, total) != (Decimal(f["base_neta"]), Decimal(f["impuesto"]), Decimal(f["total_linea"]))


for archivo in ["01_inicial/detalle_documentos.csv", "02_incremental/detalle_documentos.csv"]:
    n = malas = 0
    with open(BASE / archivo, newline="", encoding="utf-8") as fh:
        for f in csv.DictReader(fh):
            n += 1
            malas += difiere(f)
    print(f"{archivo}: {n:,} lineas, {malas} con diferencias")
    assert malas == 0, archivo

with open(BASE / "03_pruebas_controladas/importe_inconsistente.csv", newline="", encoding="utf-8") as fh:
    assert all(difiere(f) for f in csv.DictReader(fh)), "importe_inconsistente debe detectarse"
print("importe_inconsistente.csv: detectado")
print("OK")
