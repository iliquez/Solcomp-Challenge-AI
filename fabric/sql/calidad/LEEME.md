# Controles de calidad (tarea 3.5)

Consultas T-SQL de solo lectura sobre el endpoint SQL del Lakehouse `lh_gastos`. Cada una devuelve una columna `resultado` (`OK`, `FALLA` o `PENDIENTE`); se espera `0` diferencias en datos válidos.

| Archivo | Qué controla |
|---|---|
| `01_conteo_y_hash_vs_manifiesto.sql` | Filas y SHA-256 de cada archivo contra `MANIFIESTO.json` (valores copiados en la consulta), contra las filas leídas en `silver.etl_lote` y las que quedaron en bronce. También que las filas de cada hecho coincidan con lo que reportan los lotes. Un archivo sin lote `Exitoso` sale `PENDIENTE` (por ejemplo, el incremental antes de cargarlo) |
| `02_lineas_por_documento.sql` | Cuatro líneas por documento, sin documentos sin detalle, `numero_linea` de 1 a 4 sin repetir, en bronce y en gold |
| `03_suma_total_documento.sql` | `total_documento` igual a la suma de `total_linea`, en bronce y contra lo cargado en gold (gold no guarda `total_documento`), más totales de referencia en GTQ |
| `04_huerfanos_y_unicidad.sql` | Llaves sustitutas sin dimensión, llaves `-1` y fechas fuera de `dim_fecha`, líneas sin cabecera y cabeceras sin líneas, unicidad de `LineaId` y de la llave del presupuesto, y registros en `silver.dq_rechazos`. Sustituye a las `PRIMARY KEY` y `FOREIGN KEY` que Fabric no admite |

## Cómo ejecutarlas

Desde la raíz del repo, en **Windows PowerShell** (no `pwsh`) y con `az login` hecho:

```powershell
powershell -NoProfile -File .\scripts\ejecutar_calidad.ps1
```

Con `-Archivo 04_huerfanos_y_unicidad.sql` ejecuta un solo control. El script sale con código 1 si algún resultado es `FALLA`. También se pueden pegar los `.sql` en el editor de consultas del endpoint SQL en el portal de Fabric.

## Alcance

- Revisan los datos **válidos** ya cargados. Cada control detecta fallas reales: se comprobó forzando una condición alterada en cada uno (ver `evidence/resultados_pruebas/3.5-controles-de-calidad.md`).
- No inyectan los 4 archivos de `03_pruebas_controladas` ni los cargan. Esa prueba (duplicado, referencia inexistente, cantidad faltante, importe inconsistente) pasa por el notebook de carga y la cuarentena, uno por uno, y se mide después con estos mismos controles.
- Tras la carga incremental, volver a ejecutarlos: el archivo `02_incremental` deja de salir `PENDIENTE` y los conteos deben sumar los 100,000 renglones y 25,000 documentos nuevos.
