# ADR 0002: transporte privado y plano central posterior

Estado: diseño aceptado; implementación distribuida pendiente.
Decisión: Tailscale Serve optativo con grants restringidos al NUC, nunca Funnel. LiteLLM OSS como gateway futuro; registry separado sin ejecución remota.
Alternativas: exponer Ollama públicamente (rechazado), distribuir VRAM por LAN (fuera de alcance), credenciales de suscripciones CLI como API (no permitido).
Consecuencias: conectividad no implica registro. TTL retira nuevas solicitudes, no migra streams. Fallback cloud requiere consentimiento; alias privado no sale del entorno local.
