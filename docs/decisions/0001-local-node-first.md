# ADR 0001: nodo Windows primero

Estado: aceptado, 2026-11-24.
Contexto: estación compartida, Ollama ya instalado, prioridad de validar inferencia.
Decisión: proceso independiente en 11435, reutilizar binario/almacén, estado .nexus excluido, perfil conservador, sin servicio/autostart por defecto. JSON como YAML 1.2 evita librería de parsing para nodo.
Alternativas: reemplazar servicio existente (rechazado por impacto); Docker/WSL (complejidad innecesaria); SDK propio de inferencia (sin valor inicial).
Consecuencias: descarga innecesaria evitada; dos servidores podrían competir por GPU si usuario ejecuta ambos. La memoria es supervisada, no reservada. Apps apuntan a API OpenAI; motor administrado mediante adaptador.
