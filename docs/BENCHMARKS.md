# Benchmark reproducible

`windows/benchmark.ps1 -Model qwen3.5:9b-q4_K_M -Repetitions 1 -Concurrency 1`.
Repite con -Concurrency 2 para medir cola/carga; no cambia el paralelismo del motor. Mismos prompts, temperatura 0, seed 42, num_predict 192 y contexto de configuración. Casos en español: clasificación, priorización, resumen, tareas, planificación, documentación y llamada de herramienta. No se ejecuta la herramienta.

NDJSON streaming mide llegada del primer token de contenido, primer evento y tiempo total. load_duration y eval_count/eval_duration vienen del motor. TTFT nulo en respuesta solo de herramienta. Contexto informado es el configurado, no tokens consumidos. Primera solicitud puede estar caliente; no se presenta como cold start garantizado.

Telemetría cada ~300 ms incluye GPU completa y working sets de procesos Ollama (incluidos externos): no son memoria atribuida exclusivamente al request ni picos exactos. loadedAfter registra size_vram. La muestra puede perder picos breves. Sin sensores el dato falta, nunca se inventa.

JSON/Markdown quedan en .nexus/benchmarks. Validaciones automáticas: sintaxis JSON, categoría, responsables/tareas, salida exacta SEGURIDAD y función/argumento. Calidad de resumen, documentación y plan requiere revisión humana; reviewRequired=true. Resultados no prueban capacidades generales ni seguridad de agentes.

Sin reserva suficiente falla antes de cargar. -AllowLowMemory es explícito para aceptar offload al CPU. No cargar modelos adicionales concurrentes en estación de trabajo sin revisar memoria.
