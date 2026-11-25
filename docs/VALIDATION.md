# Validación y continuidad

Fecha: 2026-11-24. Este archivo distingue implementación y pruebas. Los detalles privados y resultados completos se guardan en .nexus, excluido de Git. El resumen publicable se actualiza al terminar la sesión.

## Evidencia inicial

Windows 11 x64, Ryzen 7 5800X (8 núcleos/16 hilos), RAM instalada 48 GiB, RTX 3060 12 GiB, driver 617.42, almacenamiento ~2.27 TiB. CIM y nvidia-smi consultados realmente. Ollama 0.40.18 y tres modelos ya existentes; no se descargaron pesos adicionales. Perfil auto: gpu-12gb.

El aislamiento inicial bloqueaba CIM y acceso al binario; se autorizó ejecución fuera del aislamiento. Scripts bloqueados por política de ejecución: se usó RemoteSigned únicamente en proceso separado, sin cambio global. Se corrigió acceso a propiedad de colección vacía detectado en el primer intento de benchmark.

API independiente en loopback 11435 operativa. Primer benchmark completo: Qwen3.5 9B Q4_K_M, contexto 2048, 7 casos, sin errores, JSON e instrucción exacta y llamada de herramienta correctos. /api/ps informa size_vram > 0; uso GPU confirmado. Revisión semántica de los casos abiertos pendiente.

## Pendientes explícitos

- Instalación limpia del ZIP y hash, descarga real de un modelo, update/rollback y desinstalación efectiva: no ejecutados sobre la instalación preexistente para no reemplazar ni eliminar componentes ajenos. Validar en VM/usuario aislado.
- Autostart: código optativo; no se habilita en esta sesión.
- Acceso HTTPS desde NUC y prueba de denegación de otro nodo: requieren revisar grants; no se expone API automáticamente.
- Windows 10, CPU-only, AMD/Intel y equipos de otros tamaños no certificados.
- CI remoto no ejecutado; workflow preparado. No se creó repositorio remoto.
- Registro, heartbeat, gateway, Compose y Linux son fases posteriores documentadas.

La primera versión funciona localmente pero no se declara todo el alcance distribuido ni todas las rutas del instalador verificadas. Consultar benchmarks/ para resumen medido.

## Cierre de validación

| Comprobación | Resultado real |
|---|---|
| Perfil auto | gpu-12gb |
| Reinstalación | UUID y PID conservados; sin duplicación |
| API OpenAI /v1/chat/completions | Respuesta no vacía con reasoning_effort=none |
| Parada/reinicio | Puerto propio cerrado y reabierto; servicio existente conservado |
| Procesos auxiliares | llama-server propio termina al parar |
| Desinstalación | Solo simulación -WhatIf; no se eliminaron modelos |
| Pester 3 / PowerShell 5.1 | 14/14 aprobadas |
| Pester 5.7.1 / PowerShell 7 | 14/14 aprobadas |
| PSScriptAnalyzer 1.24.0 | Cero diagnósticos de severidad Error; no se afirma cero advertencias |
| YAML / JSON Schema | Fixtures válidos e inválidos y el inventario real verificados |
| Tailscale | NUC alcanzable por ping privado; sin activar Serve |
| Benchmarks finales | 21 requests, dos cargas (1 y 2), cero errores |
| Comprobaciones de salida | JSON 6/6, instrucciones 9/9, herramientas 3/3 |
| GPU | /api/ps: 5.16 GiB asignados al modelo |

Resultados finales: 44.65–57.52 tokens/s en carga individual; 46.19–57.95 en solicitudes concurrentes con motor limitado a uno. Primera carga individual 3211.02 ms, TTFT 3468.78 ms; TTFT caliente individual 189.45–229.68 ms. Máximo RAM muestreada de Ollama/llama-server: 1.81 y 1.92 GiB; incluye procesos externos. Véase [resultados saneados](../benchmarks/README.md).

Problemas corregidos: colección vacía en StrictMode; respuesta OpenAI sin contenido por presupuesto de razonamiento; ruta transitoriamente vacía en el objeto Start-Process (ahora se registra la ruta lanzada); runner llama-server omitido en RAM/parada (ahora incluido). Se descartaron los resúmenes preliminares de RAM. El mecanismo de propiedad rechazó la ruta ausente antes de detener procesos; se reparó el registro solo después de comprobar PID, ruta real e instante de inicio exacto.

Herramientas de prueba descargadas únicamente en .nexus. PyYAML 6.0.2 no tenía rueda para Python 3.14; se usó 6.0.3 sin instalar compiladores. Pester 5 necesitó salir del aislamiento para su fixture temporal de registro. No se cambiaron políticas globales ni autostart.

Publicación: escaneo complementario de patrones y lista de archivos revisados; .nexus excluido. Gitleaks preparado en CI, pendiente de ejecución remota. Commits locales usan identidad genérica de automatización porque no había identidad Git configurada; no se altera la identidad global del usuario. No hay remoto ni publicación.
