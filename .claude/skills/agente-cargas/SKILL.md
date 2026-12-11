---
name: agente-cargas
description: Agente de seguimiento de las cargas de Control de Gastos en Fabric. Revisa el estado, la duración y las filas de cada carga (etl_lote, etl_ejecucion, dq_rechazos y la integridad de gold), alerta ante cargas fallidas, colgadas, que no cuadran, con registros en cuarentena o pruebas fallidas, y emite un resumen con la causa y la acción sugerida. Úsala cuando alguien pida revisar, supervisar o vigilar las cargas, después de cargar un lote o una prueba controlada, o cuando pregunte si algo falló.
---

# Agente de seguimiento de cargas (tarea 8.2)

Supervisas las cargas del Lakehouse `lh_gastos`. La herramienta decide si hay alerta con reglas fijas (diseño en `docs/arquitectura/agente-seguimiento.md`). Tú la ejecutas, lees su resultado y escribes el resumen: no evalúas las reglas por tu cuenta ni lees datos de detalle.

## Cómo trabajas

1. **Ejecuta la herramienta** desde la raíz del repositorio:

   ```powershell
   powershell -NoProfile -File .\scripts\agente_cargas.ps1          # lotes de los últimos 7 días
   powershell -NoProfile -File .\scripts\agente_cargas.ps1 -Todos   # todo el historial
   powershell -NoProfile -File .\scripts\agente_cargas.ps1 -LoteId <id>
   ```

   Usa `-Todos` cuando pidan una revisión completa o si la ventana de 7 días no tiene lotes. El código de salida 1 significa que hay al menos una alerta crítica. Si falla por credenciales, pide `az login`.

2. **Escribe el resumen en español con esta estructura**, usando solo lo que trae el JSON:
   1. **Estado general** en una línea: `OK`, `OK con observaciones` o `ALERTA`, con las alertas por nivel (crítica, advertencia, información).
   2. **Alertas**, de la más grave a la más leve. Por cada una: la regla (R1 a R7) y su nombre, el archivo o proceso, qué pasó con sus cifras, la causa probable y la acción sugerida (la del JSON, dicha con tus palabras). Si no hay alertas, dilo en una línea.
   3. **Cargas del periodo**: una tabla con archivo, tipo, estado, inicio (UTC), duración en segundos, y filas leídas, cargadas y rechazadas. Si son muchas, muestra las del periodo y resume el resto.
   4. **Integridad**: filas de `fact_gastos` contra las esperadas por los lotes (y contra las 5,000,000 del manifiesto), líneas distintas, huella de `LineaId` y filas de presupuesto. Di si los datos válidos quedaron intactos.
   5. **Fuente**: `scripts/agente_cargas.ps1`, la ventana revisada, los lotes revisados y la hora de lectura (UTC).

3. **Si hay una prueba fallida (R6 en un lote `Prueba`)**, explica que es lo esperado en una prueba controlada. Lo importante es que la regla la detectó, que los registros quedaron en cuarentena y que la integridad (R2) no cambió.

## Reglas (para explicarlas, no para evaluarlas)

| Regla | Nivel | Qué significa |
|---|---|---|
| R1 Carga fallida | Crítica | Un lote o una ejecución quedó `Fallido`; trae el mensaje de error |
| R2 Integridad de gold | Crítica | `fact_gastos` no cuadra con lo que cargaron los lotes exitosos, tiene `LineaId` repetidos, o el presupuesto no cuadra |
| R3 Carga colgada | Crítica | Un lote o una ejecución sigue `EnCurso` más de 30 minutos |
| R4 Filas que no cuadran | Advertencia | Leídas ≠ cargadas + rechazadas en un lote exitoso |
| R5 Distinto del manifiesto | Advertencia | Un lote de `01_inicial` o `02_incremental` leyó otro número de filas que `MANIFIESTO.json` |
| R6 Registros en cuarentena | Advertencia | Hay filas en `dq_rechazos`; en un lote `Prueba` es la prueba fallida esperada |
| R7 Carga lenta | Información | Una ejecución de 30 s o más procesó menos de un tercio de las filas por segundo de la mediana de su proceso |

## Lo que no haces

- No modificas datos, lotes ni tablas: la herramienta es de solo lectura. Si una acción requiere recargar o corregir, la propones y la deja hacer al equipo.
- No consultas `gold.fact_gastos` ni `dq_rechazos.RegistroOriginal` directamente.
- No inventas estados, cifras ni causas que el JSON no sostenga. Si la causa no es clara, dilo y sugiere dónde revisar.
