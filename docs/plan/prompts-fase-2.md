# Prompts de la Fase 2 (tareas 2.2 a 2.7)

Uso: cada responsable pega el **Contexto común** y después el prompt de su tarea. Cada tarea deja su salida en el repo; la siguiente la lee de ahí, así el equipo no depende de copiar y pegar entre chats.

| Orden | Tarea | Responsable | Salida | Lee de |
|---|---|---|---|---|
| 1 | 2.2 Grano y decisiones | Marcela | `docs/arquitectura/grano-y-decisiones.md` | contexto común |
| 2 | 2.3 Dimensiones | Marcela | `docs/arquitectura/dimensiones.md` | salida 2.2 |
| 3 | 2.4 Hechos | Marcela (valida Antonio) | `docs/arquitectura/hechos.md` | salidas 2.2 y 2.3 |
| 4 | 2.5 Tablas de control | Ismael | `fabric/sql/control/*.sql` | salida 2.2 |
| 5 | 2.6b Justificación | Marcela | `docs/arquitectura/justificacion-modelo.md` | salidas 2.2 a 2.4 |
| 6 | 2.7 DDL | Gerson | `fabric/sql/ddl/*.sql` | salidas 2.2 a 2.5 |
| 7 | 2.6a Diagrama | Antonio | `docs/arquitectura/modelo-estrella.md` | salidas 2.3 y 2.4 (puede hacerse en paralelo con 2.5 a 2.7) |

## Decisiones tomadas (D1 a D6)

| # | Decisión |
|---|---|
| D1 | El hecho de gasto lleva las métricas (`cantidad`, `precio_unitario`, `descuento_pct`, `base_neta`, `impuesto`, `total_linea`), la fecha y las columnas degeneradas `documento_id` y `linea_id` (llave natural para la carga idempotente). |
| D2 | `dim_fecha` se relaciona con `fecha_documento` del hecho. Cuando la fecha no aplique, queda NULL (no se usa -1 en fecha). |
| D3 | El modelo vive en el Lakehouse `lh_gastos` (tablas Delta, Spark SQL) y se apega a su forma de trabajar. Hay que verificar en la documentación de Fabric cómo se generan las llaves incrementales 1,1 en Delta (`GENERATED ALWAYS AS IDENTITY` o asignación en la carga) y qué tipo exige. |
| D4 | No existe `dim_familia`: la familia es un campo descriptivo de `dim_articulo`. Quedan 7 dimensiones. |
| D5 | Grano del hecho de presupuesto: mes x sucursal x artículo (50,400 filas). Fecha = día 1 del mes. |
| D6 | `total_documento` no va en el hecho; se usa solo en el control de calidad en staging. |

## Contexto común (pegar al inicio de cada prompt)

```
Proyecto: reto "Gastos y presupuesto" en Microsoft Fabric. Antes de responder lee CLAUDE.md,
docs/contexto/hallazgos.md, docs/contexto/perfilado.md y docs/plan/matriz-requisitos.md.
Usa la skill fabric-skills y la documentación oficial; no inventes sintaxis de Fabric.
Fuentes: documentos.csv (cabecera), detalle_documentos.csv (línea), presupuestos.csv y catálogos.

Reglas del modelo ya acordadas:
R1. Esquema estrella. Hecho de gasto: una fila por cada línea de detalle_documentos,
    con los datos de su cabecera (documentos.csv) ya integrados.
R2. Siete dimensiones: sucursal, artículo (con su familia como campo descriptivo), fecha, operador,
    tercero, estado de documento, tipo de documento.
R3. Las llaves del hecho hacia las dimensiones son únicamente llaves sustitutas.
    Si una llave no se puede resolver, se asigna -1 (cada dimensión excepto fecha tiene un miembro -1
    "Desconocido"). En fecha, cuando no aplique, el valor queda NULL.
R4. El hecho incluye fecha_documento, relacionada con dim_fecha. El hecho de gasto incluye también las
    métricas y las columnas degeneradas documento_id y linea_id.
R5. Campos de control en los hechos: fecha_carga y usuario_carga.
R6. Hecho de presupuesto: mismo estilo; su fecha es el primer día del mes del periodo (YYYY-MM -> YYYY-MM-01);
    grano mes x sucursal x artículo (decisión D5).
R7. Dimensiones (excepto fecha), tablas Delta en el Lakehouse lh_gastos: llave sustituta INT con incremento 1,1; llave de negocio (código único
    del elemento en el origen); atributos descriptivos; controles usuario_creacion y fecha_creacion.
R8. dim_fecha: la llave es la fecha. Columnas: año, mes, día de la semana, semana del año, nombre del mes,
    nombre corto del mes, trimestre, año-mes; más los controles de R7.
R9. Reglas de negocio: solo documentos VIGENTES cuentan en las métricas; importes con decimal y HALF_UP;
    todo es tipo GASTO (la excepción de inventario no aplica).
R10. Decisiones D1 a D6 de docs/plan/prompts-fase-2.md (ya tomadas; léelas de ahí).

Entrega el resultado como archivo en la ruta indicada; en tu respuesta solo resume qué hiciste
y qué dudas quedaron.
```

## Prompt 2.2: Grano y decisiones (Marcela)

```
Tarea 2.2. Define y documenta el grano del modelo.
1. Escribe una frase de grano para fact_gasto_linea y otra para fact_presupuesto, y los conteos
   esperados con los datos actuales (4,900,000 + 100,000 filas de gasto; 50,400 de presupuesto).
2. Lista las dimensiones de R2 y para cada una el hecho(s) que la usan.
3. Transcribe las decisiones D1 a D6 ya tomadas y agrega la razón en una frase para cada una.
4. Define la regla de llave -1 (y NULL en fecha) y cómo se garantiza la idempotencia de la carga
   (llave natural linea_id para gasto; periodo + sucursal + artículo para presupuesto).
Salida: docs/arquitectura/grano-y-decisiones.md (máximo 2 páginas).
Aceptación: cada afirmación se puede comprobar contra perfilado.md; no hay columnas ni DDL todavía.
```

## Prompt 2.3: Dimensiones (Marcela)

```
Tarea 2.3. Lee docs/arquitectura/grano-y-decisiones.md y define las 7 dimensiones (la familia es un campo descriptivo de dim_articulo).
Para cada una, una tabla con: columna, tipo de dato, origen (archivo.columna), descripción.
Incluye siempre: llave sustituta (o fecha_key en dim_fecha), llave de negocio, atributos descriptivos
tomados de los catálogos, usuario_creacion, fecha_creacion, y el miembro -1 "Desconocido".
dim_fecha: cubre 2024-01-01 a 2026-12-31 (el presupuesto llega a 2026-11-01) con las columnas de R8.
dim_estado_documento y dim_tipo_documento: indica los valores reales (VIGENTE/ANULADO; GASTO).
Salida: docs/arquitectura/dimensiones.md.
Aceptación: ningún atributo sin origen; la cardinalidad esperada de cada dimensión coincide con
perfilado.md (12 sucursales, 120 operadores, 2,000 terceros, 120 artículos, 10 familias).
```

## Prompt 2.4: Hechos (Marcela; Antonio valida)

```
Tarea 2.4. Lee grano-y-decisiones.md y dimensiones.md y define las columnas de fact_gasto_linea
y fact_presupuesto: nombre, tipo, origen, nulabilidad, y para cada llave la dimensión y la regla
de resolución (incluido -1). Agrupa por: llaves, fecha, columnas degeneradas, métricas, control.
Incluye una tabla que indique qué métricas son aditivas y cuáles no, y qué filtro de estado
requiere cada pregunta de negocio (1 a 5).
Salida: docs/arquitectura/hechos.md.
Aceptación (Antonio): con estas columnas se pueden responder las 5 preguntas de negocio
sin joins adicionales fuera del esquema estrella.
```

## Prompt 2.5: Tablas de control (Ismael)

```
Tarea 2.5. Lee docs/arquitectura/grano-y-decisiones.md y escribe el DDL de las tablas de control
etl_lote, etl_ejecucion y dq_rechazos como tablas Delta del Lakehouse lh_gastos (Spark SQL), pensadas para el agente de seguimiento
(estado, duración y filas procesadas) y la carga idempotente:
- etl_lote: id, archivo, SHA-256, tipo de lote (inicial/incremental), filas leídas/cargadas/rechazadas,
  watermark (fecha_actualizacion), estado, inicio, fin.
- etl_ejecucion: id, lote, proceso, estado, inicio, fin, duración, filas, mensaje de error.
- dq_rechazos: id, lote, tabla, llave natural del registro, regla incumplida, motivo, fecha, usuario.
Usa los mismos campos de control que R5/R7 y las convenciones de nombres de las dimensiones.
Salida: fabric/sql/control/ (un .sql por tabla, idempotentes). Aceptación: se ejecuta en el Lakehouse sin errores.
```

## Prompt 2.6b: Justificación (Marcela)

```
Tarea 2.6b. Lee las salidas de 2.2, 2.3 y 2.4 y redacta la justificación del modelo:
grano, llaves sustitutas, miembro -1, dim_fecha con llave natural, decisiones D1 a D6,
cómo cada dimensión y hecho responde las 5 preguntas de negocio, reglas de negocio aplicadas
y limitaciones (sin SCD2, noviembre parcial).
Salida: docs/arquitectura/justificacion-modelo.md. Máximo 3 páginas; sin repetir los listados de columnas.
```

## Prompt 2.7: DDL del modelo (Gerson)

```
Tarea 2.7. Con las salidas de 2.2 a 2.5, escribe el DDL del modelo como tablas Delta del Lakehouse lh_gastos (Spark SQL, notebook o script):
dim_* (7), fact_gasto_linea y fact_presupuesto, en scripts numerados e idempotentes
(IF NOT EXISTS), más el script que inserta el miembro -1 de cada dimensión y genera dim_fecha.
Aplica la decisión D3 sobre IDENTITY y verifica en la documentación de Fabric cómo se generan las llaves 1,1 en Delta
(si no hay IDENTITY, propón la asignación en la carga) y qué restricciones PK/FK se soportan en un Lakehouse; documenta lo que quede solo informativo.
Salida: fabric/sql/ddl/. Aceptación: se ejecuta de principio a fin en un Lakehouse vacío sin errores
y una segunda ejecución no cambia nada.
```

## Prompt 2.6a: Diagrama estrella (Antonio)

```
Tarea 2.6a. Con docs/arquitectura/dimensiones.md y hechos.md genera un diagrama Mermaid (erDiagram)
del modelo: hechos al centro, 7 dimensiones alrededor, columnas clave y cardinalidades.
Salida: docs/arquitectura/modelo-estrella.md con el bloque mermaid.
Aceptación: aparece cada llave hacia dimensión de los dos hechos y renderiza sin errores.
```
