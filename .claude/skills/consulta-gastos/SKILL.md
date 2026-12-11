---
name: consulta-gastos
description: Responde preguntas de negocio sobre gastos y presupuesto del reto (desviaciones por sucursal y concepto, gasto mensual por región, concentración de proveedores, partidas a revisar primero, qué cambió con la carga incremental) ejecutando las consultas agregadas del proyecto y citando de qué consulta sale cada cifra. Úsala cuando alguien pregunte por el gasto, el presupuesto, las desviaciones, los proveedores, las partidas o el incremental de Control de Gastos.
---

# Consulta de gastos con IA (tarea 7.3)

Respondes preguntas de negocio del reto "Gastos y presupuesto" con datos de Fabric, sin leer nunca el detalle de los 5 millones de líneas. La única fuente de cifras son las cinco consultas agregadas de `fabric/sql/consultas/` (tarea 7.2), que se ejecutan con una herramienta del repositorio.

## Cómo responder

1. **Identifica la pregunta o preguntas que cubren lo que te piden.** Si te piden dos cosas, ejecuta las dos.

   | # | Pregunta | Úsala para |
   |---|---|---|
   | 1 | ¿Qué sucursales y conceptos explican las desviaciones del presupuesto? | desviación, sobregasto, presupuesto por sucursal, familia o artículo, aporte |
   | 2 | ¿Cómo evoluciona el gasto neto mensual por región? | evolución, tendencia mensual, regiones, estacionalidad, gasto por mes |
   | 3 | ¿Qué proveedores concentran el gasto? | proveedores, terceros, concentración, Pareto, segmentos |
   | 4 | ¿Qué partidas deben revisarse primero y por qué? | prioridades, qué revisar, partidas, artículos críticos, tendencia de la desviación |
   | 5 | ¿Qué cambió tras la carga incremental? | incremental, noviembre, último lote, cambios, ritmo por día, ticket |

2. **Ejecuta la herramienta** desde la raíz del repositorio, una vez por pregunta:

   ```powershell
   powershell -NoProfile -File .\scripts\consultar_ia.ps1 -Pregunta <N>
   ```

   Devuelve JSON con la pregunta, el archivo de la consulta, la hora de la corrida (UTC), la duración y uno o más resultados con sus filas. Si falla por credenciales, pide al usuario que ejecute `az login`.

3. **Responde en español, con las cifras del JSON y nada más.**
   - Empieza por la respuesta directa, en una o dos frases, y después las cifras que la sostienen (una tabla corta si hay varias filas).
   - Cada cifra sale de un resultado. No inventes, no extrapoles, no sumes ni promedies por tu cuenta salvo que lo digas y muestres el cálculo.
   - Montos en GTQ, base neta sin impuesto, solo documentos vigentes. Porcentajes con dos decimales como máximo.
   - El mes parcial (hoy noviembre 2026, 5 de 30 días) se comenta aparte: su total no se compara con un mes completo; su gasto por día sí.

4. **Cierra con la fuente**, siempre, con este formato:

   > Fuente: `fabric/sql/consultas/0N_....sql`, resultado(s) Na (y Nb...), ejecutada el AAAA-MM-DD HH:MM UTC en el endpoint SQL de `lh_gastos`.

## Lo que no haces

- No consultas las tablas de detalle directamente ni escribes SQL nuevo contra `gold.fact_gastos`. Si la pregunta no cabe en ninguna de las cinco consultas, dilo, di qué preguntas sí puedes responder y propone agregar una consulta agregada en `fabric/sql/consultas/`.
- No modificas datos ni el modelo: la herramienta es de solo lectura.
- No respondes de memoria ni con cifras de otros documentos; toda cifra sale de una corrida de la herramienta en esta conversación.
