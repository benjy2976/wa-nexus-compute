# Instrucciones persistentes

Objetivo: nodo local real y seguro antes del plano distribuido. Lee README, docs/VALIDATION.md, ROADMAP y ADR antes de editar.
Arquitectura: windows/modules/Nexus.psm1 centraliza inventario, perfiles, propiedad de procesos y adaptador Ollama. Scripts son interfaces. Fases distribuidas son diseño, no servicios operativos.

Convenciones: PowerShell 5.1 compatible y probado también en 7; UTF-8; mensajes de error concretos; JSON válido como subconjunto de YAML en profiles/config para evitar dependencias. Versiones explícitas. No comandos descargados ejecutados mediante iex. Mantener documentación en español.

Seguridad: localhost por defecto; no Funnel; no tocar firewall, credenciales, instalaciones ajenas ni políticas globales. No detener procesos solo por nombre/PID: comprobar ruta e instante de inicio. No publicar .nexus. No descargar modelos en CI. No registrar prompts ni respuestas. No asumir que una etiqueta de modelo es un digest inmutable.

Pruebas: scripts/validate.ps1 para parseo/perfiles/documentación; Invoke-Pester tests; PSScriptAnalyzer; tests/validate.py en CI para YAML/esquemas. Probar idempotencia y ciclo real solo en equipo autorizado. Separar tests con mocks, integración y benchmark real. Datos ausentes son null/pendientes, nunca resultados inventados.

Flujo: inspeccionar, reproducir, cambio mínimo coherente, tests, actualizar VALIDATION/CHANGELOG/ADR, commit local. No publicar sin autorización explícita. Criterio de aceptación: inferencia real, uso GPU comprobado, inicio/detención propios, pruebas y documentación, sin secretos. Si bloqueado documentar evidencia y siguiente paso.

Registrar decisiones de arquitectura numeradas en docs/decisions con contexto, decisión, alternativas, consecuencias y estado. Actualizar pendientes para otro agente sin necesitar historial de conversación.
