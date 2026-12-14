# Índice de prompts por tarea

- **Proyecto:** Control de gastos y presupuesto (caso 01), Reto de productividad con IA 2026 de Solcomp
- **Equipo:** Claude
- **Actualizado:** 14 de diciembre de 2026

## Propósito

Todo el proyecto se construyó dando instrucciones escritas (*prompts*) a Claude, el asistente de IA. Cada integrante guardó su conversación completa en un archivo de historial.

Este índice indica, para cada tarea del plan de trabajo, **quién la ejecutó y en qué parte de su historial están las instrucciones que dio a la IA**. Sirve como evidencia de que los entregables se generaron con IA, y permite revisar cualquier tarea sin leer los historiales completos.

## Cómo usar este índice

1. Busque la fase y la tarea que le interesa. El [resumen por fase](#resumen-por-fase) lleva directo a cada sección.
2. En la columna **Instrucciones a la IA**, cada número es una línea del historial de esa persona. Por ejemplo, [Gerson, línea 209](prompt-gerson.md?plain=1#L209) abre el historial de Gerson en el mensaje que empieza en la línea 209.
3. Junto al enlace va, entre comillas, el inicio del mensaje tal como se escribió (con su ortografía original). La respuesta de Claude aparece justo debajo de ese mensaje en el historial.

Las confirmaciones breves ("Sí", "commit y push", "pull") no se listan una a una: forman parte del rango indicado.

## Historiales del equipo

| Integrante | Rol en el reto | Historial | Mensajes |
|---|---|---|---|
| Gerson Cifuentes | Ingeniería de datos (líder) | [prompt-gerson.md](prompt-gerson.md) · resumen por tarea en [prompts-gerson.md](prompts-gerson.md) | 119 |
| Marcela Ambrosio | Arquitectura de datos y documentación técnica | [prompt-marcela.md](prompt-marcela.md) | 64 |
| Antonio (Tono) Lagunas | Visualización (líder) | [prompt-tono.md](prompt-tono.md) | 236 |
| Ismael Liquez | Claude Code, código a la medida e IA | [prompt-ismael.md](prompt-ismael.md) | 52 |
| Mirna Arbaiza | Documentación comercial y evidencia | Sin historial propio: sus tareas las ejecutaron otros integrantes (ver nota) | — |
| Javier Escobar | — | Quedó fuera de la distribución de tareas | — |

**Nota sobre las tareas de Mirna.** Las tareas asignadas a Mirna las ejecutaron con IA otros integrantes del equipo. En las tablas aparecen marcadas como *(tarea de Mirna)*, y la columna **Ejecutó** indica quién lo hizo y en qué historial están sus instrucciones.

**Documentos relacionados.** La [bitácora de IA](bitacora-ia.md) resume el resultado y el commit de cada tarea; la [hoja de evidencia](hoja-evidencia.md) reúne los tiempos medidos y las pruebas.

## Resumen por fase

| Fase | Nombre | Ejecutaron |
|---|---|---|
| — | [Arranque y planificación del equipo](#arranque-y-planificación-del-equipo) | Todos |
| 0 | [Preparación](#fase-0-preparación) | Gerson, Antonio, Ismael, Marcela |
| 1 | [Lectura, planeación y propuesta comercial](#fase-1-lectura-planeación-y-propuesta-comercial) | Marcela, Ismael |
| 2 | [Perfilado y modelo dimensional](#fase-2-perfilado-y-modelo-dimensional) | Gerson, Ismael, Antonio, Marcela |
| 3 | [Carga inicial y calidad de datos](#fase-3-carga-inicial-y-calidad-de-datos) | Gerson, Ismael, Antonio, Marcela |
| 4 | [Carga incremental y pruebas 2 y 3](#fase-4-carga-incremental-y-pruebas-2-y-3) | Gerson, Antonio, Marcela |
| 5 | [Tablero en Power BI](#fase-5-tablero-en-power-bi) | Antonio, Gerson |
| 6 | [Registro de observaciones](#fase-6-registro-de-observaciones) | Ismael, Antonio, Marcela, Gerson |
| 7 | [Consulta con IA](#fase-7-consulta-con-ia) | Gerson |
| 8 | [Agente, pruebas controladas y cierre](#fase-8-agente-pruebas-controladas-y-cierre) | Gerson, Antonio, Ismael, Marcela |

---

## Arranque y planificación del equipo

| Actividad | Ejecutó | Instrucciones a la IA |
|---|---|---|
| Abrir el proyecto compartido de claude.ai para que la IA lea el reto | Todos | Gerson [7](prompt-gerson.md?plain=1#L7) · Marcela [9](prompt-marcela.md?plain=1#L9) · Antonio [7](prompt-tono.md?plain=1#L7) · Ismael [27](prompt-ismael.md?plain=1#L27): "Quiero que abras el projecto… con la extension de claude…" |
| Revisar la hoja de asignación de tareas | Todos | Gerson [128](prompt-gerson.md?plain=1#L128) · Marcela [137](prompt-marcela.md?plain=1#L137) · Antonio [121](prompt-tono.md?plain=1#L121) · Ismael [55](prompt-ismael.md?plain=1#L55): "En el project hay un artifact de asignacion de tareas…" |
| Actualizar la asignación de las Fases 0 a 3 | Ismael | Ismael [97](prompt-ismael.md?plain=1#L97) |
| Consultar las tareas pendientes de cada quien | Gerson, Marcela | Gerson [421](prompt-gerson.md?plain=1#L421), [499](prompt-gerson.md?plain=1#L499) · Marcela [293](prompt-marcela.md?plain=1#L293) "puedes validar que tareas tengo pendientes de ejecutar yo" |
| Agregar al plan las Fases 4 a 8 con responsables | Gerson | Gerson [1516](prompt-gerson.md?plain=1#L1516) "Quiero que actualices el artefacto de la planificacion…", [1558](prompt-gerson.md?plain=1#L1558) |
| Revisar el avance general del plan | Ismael | Ismael [395](prompt-ismael.md?plain=1#L395), [483](prompt-ismael.md?plain=1#L483), [543](prompt-ismael.md?plain=1#L543) |
| Recopilar el contexto del proyecto en un documento | Gerson | Gerson [1638](prompt-gerson.md?plain=1#L1638) |
| Actualizar el proyecto de claude.ai con los avances | Ismael | Ismael [292](prompt-ismael.md?plain=1#L292) |

## Fase 0: Preparación

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| 0.1 Reunión de arranque *(tarea de Mirna)* | Reunión grabada en Teams | Equipo | No aplica: la evidencia es la grabación |
| 0.2 Espacio de trabajo en Fabric | Tenant, capacidad, workspace y Lakehouse | Gerson | Gerson [209](prompt-gerson.md?plain=1#L209) "ya me conecte con azure_cli…", [253](prompt-gerson.md?plain=1#L253) "el workspace que utilizaré…", [269](prompt-gerson.md?plain=1#L269) |
| 0.3 y 0.4 Accesos | Verificar Claude Code, Azure CLI y permisos | Antonio | Antonio [180](prompt-tono.md?plain=1#L180) "Sí, verifica" |
| 0.5 Prueba de humo | Listar el workspace y consultar el endpoint SQL | Antonio, Gerson | Antonio [236](prompt-tono.md?plain=1#L236) a [296](prompt-tono.md?plain=1#L296) · Gerson [468](prompt-gerson.md?plain=1#L468) "explicame que es la prueba de humo" |
| 0.6 Repositorio | Crear el repositorio y sincronizar las carpetas | Ismael, Gerson, Marcela | Ismael [194](prompt-ismael.md?plain=1#L194) "Quiero que crees una skill…", [215](prompt-ismael.md?plain=1#L215), [250](prompt-ismael.md?plain=1#L250) · Gerson [42](prompt-gerson.md?plain=1#L42) · Marcela [59](prompt-marcela.md?plain=1#L59) "conecta la carpeta al repositorio y descarga los cambios", [84](prompt-marcela.md?plain=1#L84) |
| 0.7 Integridad y carga de archivos | Verificar SHA-256 contra el manifiesto y subir a OneLake | Gerson, Antonio, Ismael, Marcela | Gerson [107](prompt-gerson.md?plain=1#L107), [290](prompt-gerson.md?plain=1#L290) · Antonio [96](prompt-tono.md?plain=1#L96), [296](prompt-tono.md?plain=1#L296) a [351](prompt-tono.md?plain=1#L351) · Ismael [168](prompt-ismael.md?plain=1#L168), [182](prompt-ismael.md?plain=1#L182) · Marcela [104](prompt-marcela.md?plain=1#L104) "verifica los hashes SHA-256 contra el manifiesto" |
| 0.8 Bitácora y hoja de evidencia *(tarea de Mirna)* | Crear la bitácora de IA y la hoja de evidencia | Marcela | Marcela [408](prompt-marcela.md?plain=1#L408) "puedes iniciar la construcción de la parte de las bitacoras que tengo a mi cargo seria el 0.8, el 1.E y 2.E", [468](prompt-marcela.md?plain=1#L468) |

## Fase 1: Lectura, planeación y propuesta comercial

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| 1.1 Lectura guiada | Leer LEEME, DICCIONARIO y MANIFIESTO; verificar reglas y supuestos | Marcela | Marcela [187](prompt-marcela.md?plain=1#L187) "Sí, empieza" |
| 1.2 Matriz de requisitos | Cruzar preguntas de negocio, datos, entregables y responsables | Marcela | Marcela [222](prompt-marcela.md?plain=1#L222) "Marca 1.1 y 1.2 como Hechas, y avanza con el 1.3" |
| 1.3 Alcance y exclusiones *(tarea de Mirna)* | Borrador de alcance para la propuesta | Marcela | Marcela [222](prompt-marcela.md?plain=1#L222), [251](prompt-marcela.md?plain=1#L251) "marca las tareas 1.1,1.2 y 1.3 como completadas…" |
| 1.4 Propuesta y cotización *(tarea de Mirna)* | Cotización en PDF con el sistema de diseño de Solcomp, a partir del proyecto de Mirna | Ismael | Ismael [584](prompt-ismael.md?plain=1#L584) "analicemos las tareas administrativas que estan a cargo de mirna…", [625](prompt-ismael.md?plain=1#L625) "Empieza con la 1.4…", [686](prompt-ismael.md?plain=1#L686), [706](prompt-ismael.md?plain=1#L706) "genera un documento pdf formal con solcomp desing system…" |
| 1.5 Presentación comercial *(tarea de Mirna)* | Presentación de 5 diapositivas | Ismael | Ismael [792](prompt-ismael.md?plain=1#L792) "commitea y sube el pdf y la presentacion del proyecto", [807](prompt-ismael.md?plain=1#L807) |
| 1.E Bitácora de la Fase 1 *(tarea de Mirna)* | Consolidar la bitácora y el registro de Teams | Marcela | Marcela [408](prompt-marcela.md?plain=1#L408), [508](prompt-marcela.md?plain=1#L508) "puedes validar el estado de las tareas 1.e, 2.e y 3.e", [540](prompt-marcela.md?plain=1#L540) (enlace a las grabaciones) |

## Fase 2: Perfilado y modelo dimensional

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| 2.1 Perfilado | Nulos, tipos, estados, fechas y cardinalidades | Gerson | Gerson [327](prompt-gerson.md?plain=1#L327) "Sí, perfilado" |
| Contexto común de la fase | Prompt base y decisiones abiertas D1 a D6 | Ismael, Gerson | Ismael [314](prompt-ismael.md?plain=1#L314) "Estoy construyendo un prompt para realizar la tarea 2.2…", [348](prompt-ismael.md?plain=1#L348) · Gerson [546](prompt-gerson.md?plain=1#L546), [592](prompt-gerson.md?plain=1#L592) |
| 2.2 a 2.5 y 2.7 Modelo | Grano, dimensiones, hechos, tablas de control y DDL | Gerson | Gerson [640](prompt-gerson.md?plain=1#L640) "quiero continuar con las tareas planificadas…", [698](prompt-gerson.md?plain=1#L698), [726](prompt-gerson.md?plain=1#L726), [751](prompt-gerson.md?plain=1#L751), [844](prompt-gerson.md?plain=1#L844) "marca como completadas las tareas 2.2 a la 2.7…" |
| 2.6a Diagrama estrella | Diagrama del modelo en Mermaid | Antonio | Antonio [395](prompt-tono.md?plain=1#L395) "Ya valide la tarea 2.6a…", [418](prompt-tono.md?plain=1#L418), [458](prompt-tono.md?plain=1#L458), [649](prompt-tono.md?plain=1#L649) a [768](prompt-tono.md?plain=1#L768) |
| 2.E Bitácora de la Fase 2 *(tarea de Mirna)* | Consolidar bitácora y evidencia | Marcela | Marcela [408](prompt-marcela.md?plain=1#L408), [508](prompt-marcela.md?plain=1#L508) |

## Fase 3: Carga inicial y calidad de datos

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| 3.1 Capas | Capas bronce, plata y oro, y nomenclatura | Gerson | Gerson [883](prompt-gerson.md?plain=1#L883) a [1026](prompt-gerson.md?plain=1#L1026); [1112](prompt-gerson.md?plain=1#L1112) "snake_case (recomendado)" |
| 3.2 Catálogos | Carga única de sucursales, operadores, terceros y artículos | Ismael, Gerson | Ismael [438](prompt-ismael.md?plain=1#L438) "Sí, la 3.2", [467](prompt-ismael.md?plain=1#L467) · Gerson [1075](prompt-gerson.md?plain=1#L1075), [1173](prompt-gerson.md?plain=1#L1173), [1204](prompt-gerson.md?plain=1#L1204) |
| 3.3 Carga inicial | 4.9 millones de líneas a staging y a hechos, con tiempos reales | Gerson | Gerson [1229](prompt-gerson.md?plain=1#L1229) "…comencemos con la tarea 3.3" a [1321](prompt-gerson.md?plain=1#L1321); [1455](prompt-gerson.md?plain=1#L1455) "agrega los tiempos de la carga inicial a la hoja de evidencia" · Antonio [476](prompt-tono.md?plain=1#L476), [620](prompt-tono.md?plain=1#L620) |
| 3.4 Reglas de cálculo | Base neta, impuesto y total con redondeo HALF_UP | Ismael, Marcela, Gerson | Ismael [395](prompt-ismael.md?plain=1#L395) · Marcela [377](prompt-marcela.md?plain=1#L377) "sí, revisa reglas_calculo.py", [398](prompt-marcela.md?plain=1#L398) "no apliques ningun ajuste y dalo por aprobado" · Gerson [1299](prompt-gerson.md?plain=1#L1299) |
| 3.5 Controles de calidad | Validaciones y cuarentena de registros | Antonio | Antonio [813](prompt-tono.md?plain=1#L813) "comencemos con mi siguiente tarea que es la 3.5" a [869](prompt-tono.md?plain=1#L869) |
| 3.6 Métricas de referencia | Línea base de conteos y totales | Antonio | Antonio [884](prompt-tono.md?plain=1#L884) "Continuemos con la tarea 3.6", [911](prompt-tono.md?plain=1#L911) |
| 3.E Bitácora de la Fase 3 *(tarea de Mirna)* | Consolidar bitácora y evidencia de todo el equipo | Marcela, Gerson, Antonio | Marcela [551](prompt-marcela.md?plain=1#L551) "actualiza los archivos de bitacora de todo el equipo…", [597](prompt-marcela.md?plain=1#L597), [632](prompt-marcela.md?plain=1#L632) · Gerson [1374](prompt-gerson.md?plain=1#L1374) "Puedes agregar el listado de prompts…" · Antonio [785](prompt-tono.md?plain=1#L785), [801](prompt-tono.md?plain=1#L801) |

## Fase 4: Carga incremental y pruebas 2 y 3

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| 4.1 Carga incremental (prueba 2) | Cargar 100 mil líneas nuevas con controles de calidad | Gerson | Gerson [1603](prompt-gerson.md?plain=1#L1603) "Quiero continuar con la tarea 4.1", [1674](prompt-gerson.md?plain=1#L1674), [1693](prompt-gerson.md?plain=1#L1693) |
| 4.2 Variaciones del incremental | Explicar qué cambió contra la línea base | Antonio | Antonio [965](prompt-tono.md?plain=1#L965), [991](prompt-tono.md?plain=1#L991) "si arranca con la 4.2", [1020](prompt-tono.md?plain=1#L1020) |
| 4.3 Repetición del incremental (prueba 3) | Comprobar que repetir la carga no duplica datos | Gerson | Gerson [1745](prompt-gerson.md?plain=1#L1745), [1773](prompt-gerson.md?plain=1#L1773), [1805](prompt-gerson.md?plain=1#L1805) "Quiero continuar con la tarea 4.3", [1831](prompt-gerson.md?plain=1#L1831) |
| 4.4 Criterio de noviembre parcial | Cómo comparar un mes con solo 5 días cargados | Antonio | Antonio [1047](prompt-tono.md?plain=1#L1047), [1072](prompt-tono.md?plain=1#L1072) "yo sere el responsable de la tarea 4.4…", [1089](prompt-tono.md?plain=1#L1089), [1107](prompt-tono.md?plain=1#L1107) |
| 4.E Bitácora de la Fase 4 *(tarea de Mirna)* | Tiempos del incremental y prompts de la fase | Gerson, Marcela | Gerson [1709](prompt-gerson.md?plain=1#L1709) "traslada los tiempos de la carga incremental a la hoja de evidencia", [2026](prompt-gerson.md?plain=1#L2026) · Marcela [685](prompt-marcela.md?plain=1#L685) "Sí, valida el estado de 3.E, 4.E y 5.E" |

## Fase 5: Tablero en Power BI

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| Reasignación de tareas | Antonio asume las tareas de apoyo de Marcela en la fase | Antonio | Antonio [1123](prompt-tono.md?plain=1#L1123) "antes de iniciar con la 5.1, voy a asumir las tareas de Marcela de la fase 5…" |
| 5.1 Modelo semántico | Relaciones del modelo estrella sobre la capa oro | Antonio | Antonio [1141](prompt-tono.md?plain=1#L1141) "Sí, empecemos con la 5.1" a [1269](prompt-tono.md?plain=1#L1269) |
| 5.2 Medidas DAX | Gasto, presupuesto, desviación y participación | Antonio | Antonio [1286](prompt-tono.md?plain=1#L1286), [1333](prompt-tono.md?plain=1#L1333) "haz una tabla de 'Medidas' con dax…", [1360](prompt-tono.md?plain=1#L1360) |
| 5.3 Página 1 del tablero | Desviaciones y evolución mensual por región | Antonio | Antonio [1375](prompt-tono.md?plain=1#L1375) "Sí, empecemos con la 5.3" a [1479](prompt-tono.md?plain=1#L1479) |
| 5.4 Página 2 del tablero | Proveedores y cambio tras el incremental | Gerson | Gerson [1868](prompt-gerson.md?plain=1#L1868) "Quiero continuar con la tarea 5.4", [1908](prompt-gerson.md?plain=1#L1908), [1984](prompt-gerson.md?plain=1#L1984), [2016](prompt-gerson.md?plain=1#L2016) |
| 5.5 Verificación del tablero | Indicadores contra la línea base | Antonio, Gerson | Antonio [1504](prompt-tono.md?plain=1#L1504), [1546](prompt-tono.md?plain=1#L1546) · Gerson [2126](prompt-gerson.md?plain=1#L2126) "verifica la pagina 2 con verificar_tablero", [2154](prompt-gerson.md?plain=1#L2154), [2231](prompt-gerson.md?plain=1#L2231), [2258](prompt-gerson.md?plain=1#L2258), [2292](prompt-gerson.md?plain=1#L2292), [2337](prompt-gerson.md?plain=1#L2337) |
| 5.6 Interacción y publicación | Filtros cruzados y publicación del reporte | Antonio | Antonio [1575](prompt-tono.md?plain=1#L1575) "Sí, empecemos con la 5.6…", [1616](prompt-tono.md?plain=1#L1616) |
| 5.7 Rediseño del tablero | Navegación, sistema de diseño de Solcomp y validación | Antonio | Antonio [1626](prompt-tono.md?plain=1#L1626) a [2680](prompt-tono.md?plain=1#L2680). Hitos: [1656](prompt-tono.md?plain=1#L1656), [1794](prompt-tono.md?plain=1#L1794) "Aplica el sistema de diseño de Solcomp al tablero", [1969](prompt-tono.md?plain=1#L1969), [2092](prompt-tono.md?plain=1#L2092), [2326](prompt-tono.md?plain=1#L2326), [2579](prompt-tono.md?plain=1#L2579) |
| 5.8 Revisión contra las 5 preguntas | Ajustes para responder cada pregunta de negocio | Antonio | Antonio [2782](prompt-tono.md?plain=1#L2782) a [4450](prompt-tono.md?plain=1#L4450). Por pregunta: 1 y 2 [2848](prompt-tono.md?plain=1#L2848); 3 [3565](prompt-tono.md?plain=1#L3565); 4 [3902](prompt-tono.md?plain=1#L3902); 5 [4034](prompt-tono.md?plain=1#L4034); ajustes finales [4271](prompt-tono.md?plain=1#L4271), [4386](prompt-tono.md?plain=1#L4386) |
| 5.E Bitácora de la Fase 5 *(tarea de Mirna)* | Evidencia del tablero y prompts de la fase | Antonio, Gerson | Antonio [2680](prompt-tono.md?plain=1#L2680) "Sí, marca la 5.7 y prepara la evidencia", [4245](prompt-tono.md?plain=1#L4245), [4486](prompt-tono.md?plain=1#L4486) · Gerson [2026](prompt-gerson.md?plain=1#L2026) |

## Fase 6: Registro de observaciones

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| 6.1 y 6.2 Aplicación de observaciones | Decidir la tecnología y construir la app en Fabric | Ismael, Marcela | Ismael [865](prompt-ismael.md?plain=1#L865) "Empezaremos a crear la aplicación a la medida…", [924](prompt-ismael.md?plain=1#L924), [1200](prompt-ismael.md?plain=1#L1200), [1310](prompt-ismael.md?plain=1#L1310), [1339](prompt-ismael.md?plain=1#L1339), [1458](prompt-ismael.md?plain=1#L1458), [1487](prompt-ismael.md?plain=1#L1487) · Marcela [771](prompt-marcela.md?plain=1#L771) "avancemos con la 6.1", [803](prompt-marcela.md?plain=1#L803), [895](prompt-marcela.md?plain=1#L895) (su borrador se retiró al adoptar la app de Ismael) |
| 6.3 Observaciones en el tablero | Mostrar las observaciones en Power BI | Antonio | Antonio [4544](prompt-tono.md?plain=1#L4544) "vamos con la 6.3…", [4567](prompt-tono.md?plain=1#L4567), [4614](prompt-tono.md?plain=1#L4614), [4637](prompt-tono.md?plain=1#L4637), [4681](prompt-tono.md?plain=1#L4681), [4702](prompt-tono.md?plain=1#L4702) |
| 6.4 Prueba de la aplicación *(tarea de Mirna)* | Registrar y consultar una observación fuera de los CSV | Ismael | Ismael [965](prompt-ismael.md?plain=1#L965) "el navegador se abrio e hice login", [1104](prompt-ismael.md?plain=1#L1104), [1144](prompt-ismael.md?plain=1#L1144) "Integrar y probar" |
| 6.E Bitácora de la Fase 6 *(tarea de Mirna)* | Historiales y prompts de la fase | Antonio, Gerson | Antonio [4811](prompt-tono.md?plain=1#L4811) "actualiza mis prompts en prompt-tono.md" · Gerson [2884](prompt-gerson.md?plain=1#L2884) "Sí, actualizar" |

## Fase 7: Consulta con IA

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| Reasignación de tareas | Gerson asume la 7.2 a la 7.4 | Gerson | Gerson [2386](prompt-gerson.md?plain=1#L2386), [2508](prompt-gerson.md?plain=1#L2508), [2527](prompt-gerson.md?plain=1#L2527) "voy a tomar como responsable las tareas de la 7.2 a la 7.4" |
| 7.1 Capacidad y decisión | Alternativa a Copilot con herramientas de consulta | Gerson | Gerson [2429](prompt-gerson.md?plain=1#L2429) "Sí, la 7.1", [2464](prompt-gerson.md?plain=1#L2464), [2484](prompt-gerson.md?plain=1#L2484) |
| 7.2 Consultas agregadas | Una consulta SQL por pregunta de negocio | Gerson | Gerson [2551](prompt-gerson.md?plain=1#L2551) "Sí, la 7.2", [2576](prompt-gerson.md?plain=1#L2576) |
| 7.3 Consulta con IA | Claude responde las 5 preguntas citando su consulta | Gerson | Gerson [2589](prompt-gerson.md?plain=1#L2589) "Quiero continuar con la tarea 7.3", [2615](prompt-gerson.md?plain=1#L2615), [2636](prompt-gerson.md?plain=1#L2636) |
| 7.4 Verificación de la IA | Respuestas de la IA contra las consultas SQL | Gerson | Gerson [2649](prompt-gerson.md?plain=1#L2649) "Sí, la 7.4", [2673](prompt-gerson.md?plain=1#L2673) |
| 7.E Bitácora de la Fase 7 *(tarea de Mirna)* | Prompts de la fase en la bitácora | Gerson | Gerson [2859](prompt-gerson.md?plain=1#L2859) "que esta pendiente?", [2884](prompt-gerson.md?plain=1#L2884) "Sí, actualizar" |

## Fase 8: Agente, pruebas controladas y cierre

| Tarea | Qué se hizo | Ejecutó | Instrucciones a la IA |
|---|---|---|---|
| Reasignación de tareas | Gerson asume la 8.1 a la 8.3 | Gerson | Gerson [2686](prompt-gerson.md?plain=1#L2686) "quiero tomar la responsabilidad de las tareas 8.1, 8.2 y 8.3" |
| 8.1 Diseño del agente | Qué lee, cuándo alerta y qué resumen emite | Gerson | Gerson [2709](prompt-gerson.md?plain=1#L2709) "Sí, la 8.1", [2741](prompt-gerson.md?plain=1#L2741) |
| 8.2 Agente de seguimiento | Revisión del estado, duración y filas de cada carga | Gerson | Gerson [2754](prompt-gerson.md?plain=1#L2754) "Sí, la 8.2", [2787](prompt-gerson.md?plain=1#L2787) |
| 8.3 Fallo controlado (prueba 5) | Provocar un fallo y demostrar la alerta | Gerson | Gerson [2800](prompt-gerson.md?plain=1#L2800) "Sí, la 8.3", [2830](prompt-gerson.md?plain=1#L2830) |
| 8.4 Pruebas controladas (prueba 4) | Duplicado, referencia inexistente, cantidad faltante e importe inconsistente | Antonio | Antonio [4746](prompt-tono.md?plain=1#L4746) "Sí, haz pull primero luego empieza con la 8.4", [4782](prompt-tono.md?plain=1#L4782) |
| 8.5 Documentación técnica | Documento Word con la plantilla de Solcomp y versión en PDF | Marcela, Ismael | Marcela [907](prompt-marcela.md?plain=1#L907) "valida el estado de la actividad 8.5", [938](prompt-marcela.md?plain=1#L938) "utilizando la plantilla adjunta inicia la construcción del paso 8.5…", [969](prompt-marcela.md?plain=1#L969) · Ismael [1667](prompt-ismael.md?plain=1#L1667) "Realiza un documento sobre la documentacion tecnica del proyecto…" |
| 8.5 Pruebas de formato (descartadas) | Versiones con el sistema de diseño que no se conservaron | Marcela | Marcela [1004](prompt-marcela.md?plain=1#L1004) a [1204](prompt-marcela.md?plain=1#L1204), [1230](prompt-marcela.md?plain=1#L1230) "descarta los cambios sin commit" |
| 8.6 Propuesta y presentación finales *(tarea de Mirna)* | Corregir la cotización y la presentación: la IA del proyecto es Claude | Ismael | Ismael [823](prompt-ismael.md?plain=1#L823) "veo que en la seccion de supuestos… se menciona copilot…", [840](prompt-ismael.md?plain=1#L840), [855](prompt-ismael.md?plain=1#L855) |
| 8.7 Demostración final y video *(tarea de Mirna)* | Video comercial del proyecto; la demostración queda grabada en Teams | Antonio | Antonio [4867](prompt-tono.md?plain=1#L4867), [4888](prompt-tono.md?plain=1#L4888) "/brag crea un video corto…", [4954](prompt-tono.md?plain=1#L4954) |
| Revisión de pendientes de cierre | Qué faltaba a cada integrante | Gerson, Antonio | Gerson [2859](prompt-gerson.md?plain=1#L2859) · Antonio [4466](prompt-tono.md?plain=1#L4466), [4989](prompt-tono.md?plain=1#L4989) |
| 8.E Bitácora de cierre *(tarea de Mirna)* | Historiales completos de cada integrante y este índice | Marcela, Antonio, Ismael, Gerson | Marcela [1262](prompt-marcela.md?plain=1#L1262) "Para las tareas de consolidación de bitácora y evidencia genera un archivo .md…", [1283](prompt-marcela.md?plain=1#L1283), [1318](prompt-marcela.md?plain=1#L1318) · Antonio [5006](prompt-tono.md?plain=1#L5006) · Ismael [1719](prompt-ismael.md?plain=1#L1719) "Quiero que puedas extraer el historial de chats…" · Gerson [2073](prompt-gerson.md?plain=1#L2073) |
