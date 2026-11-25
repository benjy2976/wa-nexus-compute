# Arquitectura

Implementado: Node Windows → proceso Ollama independiente → almacén local (existente o administrado). Datos privados en .nexus; configuración y UUID persistentes. Separación de scripts operativos, adaptador y contratos.

Diseño futuro: consumidores → NEXUS AI Gateway (LiteLLM) → proveedores locales o comerciales; NEXUS Node Registry mantiene elegibilidad del pool. El NUC es el plano permanente. No existe plano de ejecución remota.

Registry propuesto: POST /api/v1/nodes/register, /heartbeat, /disconnect; GET /nodes y /nodes/{id}. Credencial individual aleatoria hasheada en servidor, rotación/revocación, TLS privado, autorización por nodo y validación de esquema. UUID persistente no es credencial. Heartbeat 30 s, lease 90 s. Transiciones: available/busy/degraded/paused/draining/maintenance/offline. Expiración o revocación retira inmediatamente nuevas asignaciones. Solicitudes en curso pueden fallar; no se migran.

Defensa SSRF: solo endpoint HTTPS de dispositivo tailnet aprobado y ligado al UUID/identidad, puerto autorizado y path /v1 fijo; rechazar redirects, userinfo, fragmentos, localhost, metadata, DNS rebinding y cambios de IP fuera del dispositivo aprobado. Resolver y validar en cada conexión. Registrar modelos/capacidades verificadas, nunca comandos de sistema. El esquema de inventario local permite loopback; el contrato remoto requerirá reglas adicionales y no debe aceptarse sin validación.

Reconciliador futuro actualiza deployments LiteLLM de forma atómica/versionada. Empezar con instancia única en NUC, Postgres para identidad y auditoría; Redis solo cuando distribución/quotas lo requiera. No implementar hasta validar nodo.
