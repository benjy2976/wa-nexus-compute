# API y adaptador

Base local: http://127.0.0.1:11435/v1. Compatibilidad parcial OpenAI: GET /v1/models y POST /v1/chat/completions, incluyendo stream según motor/modelo. No prometer compatibilidad total. Las aplicaciones usan esta interfaz; las funciones internas Invoke-NexusApi encapsulan la administración Ollama.

Administración: GET /api/version, /api/tags, /api/ps; POST /api/show, /api/pull, /api/chat, /api/generate; DELETE /api/delete. models.ps1 expone list/show/pull/remove/unload. `keep_alive:0` descarga de memoria; no elimina pesos. Eliminar modelos compartidos es una acción explícita del operador.

Inventario privado: .nexus/inventory.json; esquema en node/schemas. activeRequests=null: Ollama no ofrece contador fiable; no inventar cero. Estado available indica proceso y API saludables, no admisión garantizada. loadedModels permite comprobar size_vram.

Adaptadores futuros deberán implementar health, list/show/pull, start/stop y streaming de métricas. El módulo actual admite solo engine=ollama y rechaza otros motores, sin simular soporte.
