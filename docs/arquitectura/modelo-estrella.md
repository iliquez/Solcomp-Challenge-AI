# Tarea 2.6a: Modelo estrella

Diagrama del modelo definido en [`dimensiones.md`](dimensiones.md) y [`hechos.md`](hechos.md). Los dos hechos están al centro y las siete dimensiones alrededor. Cada línea es una relación de uno a muchos: una fila de la dimensión se usa en muchas filas del hecho. Las llaves sustitutas llevan el sufijo `Sk`.

```mermaid
erDiagram
    dim_sucursal ||--o{ fact_gastos : "SucursalSk"
    dim_articulo ||--o{ fact_gastos : "ArticuloSk"
    dim_operador ||--o{ fact_gastos : "OperadorSk"
    dim_tercero ||--o{ fact_gastos : "TerceroSk"
    dim_estado_documento ||--o{ fact_gastos : "EstadoDocumentoSk"
    dim_tipo_documento ||--o{ fact_gastos : "TipoDocumentoSk"
    dim_fecha |o--o{ fact_gastos : "FechaDocumento"
    dim_sucursal ||--o{ fact_gastos_presupuesto : "SucursalSk"
    dim_articulo ||--o{ fact_gastos_presupuesto : "ArticuloSk"
    dim_fecha |o--o{ fact_gastos_presupuesto : "FechaPresupuesto"

    fact_gastos {
        BIGINT SucursalSk FK
        BIGINT ArticuloSk FK
        BIGINT OperadorSk FK
        BIGINT TerceroSk FK
        BIGINT EstadoDocumentoSk FK
        BIGINT TipoDocumentoSk FK
        DATE FechaDocumento FK
        DATE FechaVencimiento "sin relacion"
        TIMESTAMP FechaActualizacion "lote, sin relacion"
        INT DocumentoId "degenerada"
        INT LineaId UK "llave natural"
        DECIMAL BaseNeta "metrica"
        DECIMAL Impuesto "metrica"
        DECIMAL TotalLinea "metrica"
    }

    fact_gastos_presupuesto {
        BIGINT SucursalSk FK
        BIGINT ArticuloSk FK
        DATE FechaPresupuesto FK
        DECIMAL ImportePresupuesto "metrica"
    }

    dim_sucursal {
        BIGINT SucursalSk PK
        INT SucursalId UK "llave de negocio"
        STRING Region
    }

    dim_articulo {
        BIGINT ArticuloSk PK
        INT ArticuloId UK "llave de negocio"
        STRING FamiliaNombre
    }

    dim_operador {
        BIGINT OperadorSk PK
        INT OperadorId UK "llave de negocio"
    }

    dim_tercero {
        BIGINT TerceroSk PK
        INT TerceroId UK "llave de negocio"
        STRING Segmento
    }

    dim_estado_documento {
        BIGINT EstadoDocumentoSk PK
        STRING EstadoCodigo UK "Vigente, Anulado"
    }

    dim_tipo_documento {
        BIGINT TipoDocumentoSk PK
        STRING TipoCodigo UK "Gasto"
    }

    dim_fecha {
        DATE Fecha PK "la fecha"
        STRING AnioMes
    }
```

## Cómo leerlo

| Relación | Cardinalidad | Nota |
|---|---|---|
| Dimensión → `fact_gastos` por las 6 llaves sustitutas | Uno a muchos | Cada fila del hecho apunta a exactamente una fila de la dimensión; si la llave no se resuelve, apunta al miembro -1 |
| `dim_fecha` → `fact_gastos` por `FechaDocumento` | Cero o uno a muchos | La fecha puede ser NULL cuando no aplica |
| `dim_sucursal`, `dim_articulo` → `fact_gastos_presupuesto` | Uno a muchos | Mismas dimensiones que el gasto |
| `dim_fecha` → `fact_gastos_presupuesto` por `FechaPresupuesto` | Cero o uno a muchos | Primer día del mes del periodo |

`FechaVencimiento` y `FechaActualizacion` son columnas informativas de `fact_gastos` y no se relacionan con `dim_fecha`. `fact_gastos_presupuesto` no tiene operador, tercero, estado ni tipo porque el presupuesto no se define a ese nivel. Los dos hechos se combinan por sucursal, artículo y fecha (mes).
