# Consulta con IA: capacidad de Fabric y decisión (tarea 7.1)

Responsable: Gerson Cifuentes · Apoyo: Ismael Liquez · Fase 7 · 2026-12-11.

**Decisión: la consulta con IA de la Fase 7 se hace con Claude.** Claude ejecuta las consultas agregadas de la 7.2 contra el endpoint SQL de `lh_gastos` o el modelo semántico publicado, responde con las cifras y cita la consulta de la que sale cada una. No se usan Copilot ni el Data agent de Fabric.

Motivo: el proyecto corre en una capacidad de prueba de Fabric (FTL64), que no admite Copilot ni las experiencias de IA como el Data agent ([capacidad de prueba de Fabric](https://learn.microsoft.com/en-us/fabric/fundamentals/fabric-trial)). Esas funciones requieren una capacidad pagada F2 o superior. La única capacidad pagada del tenant, `solcomp`, es F8 y está inactiva. No es necesaria: el reto pide consultas con IA, no la IA de Fabric en particular.

> sí, redúcelo y marca la 7.1 como hecha
