# Fuentes oficiales y evaluación

Consultadas el 2026-11-24. Versiones/modelos fijados en configuración y benchmark, no asumir que latest es reproducible.

- [Ollama Windows](https://docs.ollama.com/windows): Windows nativo, ZIP standalone, instalación por usuario y requisitos de driver. Se eligió ZIP versionado solo si no existe instalación.
- [Hardware Ollama](https://docs.ollama.com/gpu): RTX 3060 soportada; se verificó controlador local 617.42. No instalar CUDA Toolkit/WSL para este nodo.
- [FAQ](https://docs.ollama.com/faq): configuración del entorno, contexto, concurrencia y memoria. Keep-alive reduce ocupación ociosa; no constituye cuota rígida de VRAM.
- [Chat](https://docs.ollama.com/api/chat) y [modelos cargados](https://docs.ollama.com/api/ps): métricas del motor y size_vram; [API](https://docs.ollama.com/api) para tags/show/pull/delete.
- [Compatibilidad OpenAI](https://docs.ollama.com/api/openai-compatibility): subconjunto de endpoints; se prueba chat/completions local.
- [Licencia Ollama](https://github.com/ollama/ollama/blob/main/LICENSE): MIT. Ollama local no exige suscripción; cloud es servicio separado y deshabilitado en el proceso administrado.
- [Qwen3.5 9B Q4_K_M](https://ollama.com/library/qwen3.5:9b-q4_K_M): 6.6 GB, Apache-2.0, tools/vision/thinking. Modelo principal local ya instalado; digest registrado.
- [Qwen3 8B](https://ollama.com/library/qwen3:8b): 5.2 GB, Q4_K_M y Apache-2.0. Familia de alternativas por tamaño.
- Etiquetas de perfiles también comprobadas: [1.7B](https://ollama.com/library/qwen3:1.7b), [4B](https://ollama.com/library/qwen3:4b), [14B](https://ollama.com/library/qwen3:14b) y [32B](https://ollama.com/library/qwen3:32b), con tamaños publicados aproximados de 1.4, 2.5, 9.3 y 20 GB respectivamente.
- [MiMo-V2.6 9B](https://ollama.com/library/mimo-v2.6:9b-q4_K_M): MIT, destilado para código/agentes, alternativa a comparar.
- [Nemotron 4B](https://ollama.com/library/nemotron-3-nano:4b-q4_K_M): 2.8 GB, NVIDIA Open Model License Agreement; no confundir licencia de pesos con MIT del motor.
- [Gemma3](https://ollama.com/library/gemma3): visión, términos Gemma; no se elige para tools por defecto.
- [GPT-OSS](https://ollama.com/library/gpt-oss): alternativa 20B/120B; no modelo principal de una estación compartida de 12 GB.
- [LiteLLM routing](https://docs.litellm.ai/docs/routing): routing, balanceo y fallbacks existentes. [Licencia](https://github.com/BerriAI/litellm/blob/main/LICENSE): MIT excepto contenido enterprise con licencia propia. [Edición Enterprise](https://docs.litellm.ai/docs/enterprise): funciones comerciales que no deben asumirse disponibles en OSS. Global Control Plane no es dependencia del diseño inicial.
- [Tailscale Serve](https://tailscale.com/docs/reference/tailscale-cli/serve): proxy privado a loopback con HTTPS. [Access control](https://tailscale.com/docs/features/access-control): permisos de identidad aplicables también a Serve.
- [Tailscale planes](https://tailscale.com/pricing): plan Personal gratuito para uso personal no comercial; planes de negocio y prestaciones avanzadas tienen condiciones distintas. Verificar uso y límites actuales de la cuenta; no se depende de una función empresarial para el prototipo.

Licencia recomendada del repositorio: MIT, por simplicidad y compatibilidad con el código propio y uso de herramientas externas. No se incorporan pesos/binarios. La licencia del repositorio no relicencia modelos, servicios ni componentes externos. Revisar términos de cada artefacto antes de redistribución comercial.
