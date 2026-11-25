# Gateway — planificado

Evaluación: LiteLLM OSS es preferido por routing, retries/fallbacks, compatibilidad de proveedores, autenticación con claves virtuales y métricas. No depender de SSO, auditoría avanzada, RBAC empresarial ni Global Control Plane comercial. Revisar licencia exacta de versión e imagen antes de despliegue; módulos enterprise son comerciales.

Aliases propuestos: nexus-fast (modelo pequeño tools), nexus-assistant (general), nexus-reasoning (razonamiento probado), nexus-coding (código probado), nexus-vision (visión verificada), nexus-embedding (requiere modelo embedding independiente), nexus-private (solo local). Un alias no debe anunciar capacidades inexistentes.

Política: nodo saludable, capacidad, prioridad, presupuesto. Reintentos limitados (máximo 1 alternativo antes de emitir bytes) solo ante indisponibilidad, no reintentar automáticamente una llamada con efectos secundarios ya ejecutada. Streaming iniciado no tiene migración transparente. Fallback comercial deshabilitado salvo consentimiento por solicitud/política; nexus-private nunca incluye proveedor comercial.

Despliegue Ubuntu propuesto: Docker Compose con imagen LiteLLM fijada por versión y digest, config de solo lectura, master key desde secret externo, puerto limitado a loopback detrás de proxy privado; healthchecks, volumen DB si se habilitan claves virtuales persistentes, logs sin prompts. Probar auth, quotas, caída de nodo, timeout, revocación y no-egreso privado antes de integrar OpenClaw. Compose ejecutable queda pendiente: no se entrega un despliegue sin probar.
