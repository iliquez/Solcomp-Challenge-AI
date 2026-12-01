# Tarea 3.1: Capas y nomenclatura del Lakehouse

Todo vive en un solo Lakehouse, `lh_gastos`, con esquemas habilitados. **No se crea ningún Warehouse** (decisión del equipo del 2026-12-01). Las capas son esquemas del Lakehouse.

## 1. Capas

| Capa | Esquema | Qué contiene | Quién lo crea |
|---|---|---|---|
| Bronce (staging) | `bronze` | Copia fiel de cada fuente, tal como llega | Cargas a staging (3.2 y 3.3); el esquema lo crea `fabric/sql/bronze/` |
| Plata | `silver` | Tablas de control: `etl_lote`, `etl_ejecucion`, `dq_rechazos` | `fabric/sql/control/` |
| Oro | `gold` | Modelo dimensional: 7 dimensiones y 2 hechos | `fabric/sql/ddl/` |

Los prefijos `core` y `mart_` que menciona la hoja de tareas no se usan: la plata y el oro se nombran por el tipo de tabla (`etl_`, `dq_`, `dim_`, `fact_`).

## 2. Nomenclatura de la capa bronce

Cada tabla de staging se llama (todo en minúsculas y snake_case):

```
stg_<origen>_<nombre_fuente>
```

| Parte | Regla | Ejemplo |
|---|---|---|
| `stg_` | Prefijo fijo de staging | `stg_` |
| `<origen>` | Origen de los datos, en minúsculas: `file` para archivos CSV; para una base de datos, el nombre de la base | `file` |
| `<nombre_fuente>` | Nombre de la fuente (archivo sin extensión), tal cual en snake_case | `detalle_documentos.csv` → `detalle_documentos` |

El nombre de la fuente no se transforma: se usa el del archivo sin extensión.

```python
def nombre_staging(origen, fuente):
    return f"stg_{origen}_{fuente}".lower()
```

**Decisión (2026-12-01):** el nombre físico va todo en minúsculas y snake_case (`stg_file_detalle_documentos`). Se probó en Fabric que el catálogo de Spark guarda los nombres de tabla en minúsculas: `stg_file_Articulos` quedó como `stg_file_articulos`, y un nombre en PascalCase de varias palabras perdería su separación (`stg_file_detalledocumentos`). Además, el endpoint SQL distingue mayúsculas de minúsculas (collation `Latin1_General_100_BIN2_UTF8`), así que el nombre debe generarse siempre con la función y no escribirse a mano. El PascalCase se mantiene en las columnas y en los valores de dominio, no en los nombres de tabla.

### Tablas de bronce que resultan de las fuentes actuales

| Fuente (archivo) | Lotes donde aparece | Tabla de bronce |
|---|---|---|
| `documentos.csv` | 01_inicial, 02_incremental | `bronze.stg_file_documentos` |
| `detalle_documentos.csv` | 01_inicial, 02_incremental | `bronze.stg_file_detalle_documentos` |
| `presupuestos.csv` | 01_inicial | `bronze.stg_file_presupuestos` |
| `sucursales.csv` | 01_inicial | `bronze.stg_file_sucursales` |
| `operadores.csv` | 01_inicial | `bronze.stg_file_operadores` |
| `terceros.csv` | 01_inicial | `bronze.stg_file_terceros` |
| `articulos.csv` | 01_inicial | `bronze.stg_file_articulos` |
| `familias.csv` | 01_inicial | `bronze.stg_file_familias` |

El nombre depende solo de la fuente: los dos lotes de `documentos.csv` y de `detalle_documentos.csv` caen en la misma tabla, y cada fila queda identificada por su lote (`silver.etl_lote`). Los 4 archivos de `03_pruebas_controladas` no tienen tabla propia: se inyectan de a uno y sus rechazos van a `silver.dq_rechazos`.

## 3. Resto de convenciones del Lakehouse

- **Tablas** en snake_case (minúsculas); **columnas** y **valores de dominio** en PascalCase.
- **Silver:** `etl_lote`, `etl_ejecucion`, `dq_rechazos`.
- **Gold:** `dim_sucursal`, `dim_articulo`, `dim_operador`, `dim_tercero`, `dim_estado_documento`, `dim_tipo_documento`, `dim_fecha`, `fact_gastos`, `fact_gastos_presupuesto`.
- **Llaves sustitutas** con sufijo `Sk` (`SucursalSk`), tipo `BIGINT`.
- **Usuario** de los controles: parámetro `USUARIO` del notebook; vacío = `trusted-service-user`.

## 4. Cómo se crean los esquemas

El notebook `nb_crear_modelo` ejecuta, en orden, `bronze/`, `control/` y `ddl/` desde `Files/scripts/` (ver [`fabric/sql/LEEME.md`](../../fabric/sql/LEEME.md)). Es idempotente.

## 5. Por definir en la carga (3.2 y 3.3)

1. **Columnas de las tablas de bronce:** su nombre y tipo (propuesta: todo como texto y con los nombres de la fuente en PascalCase, más las columnas de lote y de carga).
2. **Qué más va en silver:** hoy solo guarda las tablas de control; si se quiere una capa de datos limpios intermedios, hay que definirla.
