# Hoja de ruta

- Fase 0: diagnóstico y documentación oficial consultados; ver VALIDATION.
- Fase 1: nodo Windows implementado; pruebas reales y límites documentados en VALIDATION. Instalación limpia/download y desinstalación destructiva requieren VM de prueba.
- Fase 2: scripts privados optativos; revisión ACL y prueba NUC/cliente denegado pendientes. No exposición automática.
- Fase 3: LiteLLM en NUC, Compose reproducible con imagen/digest probados, alias, auth y política de privacidad.
- Fase 4: registry autenticado, revocación, heartbeats, leases, reconciliador.
- Fase 5: Linux, AMD/Intel y otros motores; instaladores firmados y releases.
- Fase 6: métricas, dashboard, historial, OpenClaw y plataforma NEXUS.

Prioridad siguiente: completar matriz Windows limpio con ZIP verificado, proceso caído, OOM y reversión de update; validar grants y conectividad real NUC antes de declarar fase 2 completa.
