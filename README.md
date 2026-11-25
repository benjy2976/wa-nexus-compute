# NEXUS Compute

Nodo de inferencia local para Windows x64. Versión 0.1.0: Ollama, perfiles de hardware, administración de procesos, inventario y benchmark. Gateway y registro distribuido están **planificados**, no implementados.

## Arquitectura

Aplicaciones → API compatible OpenAI → Ollama local. En versiones posteriores: aplicaciones → LiteLLM en el NUC → nodos privados. Cada nodo ejecuta modelos independientes; no combina VRAM ni entrena modelos.

## Requisitos e instalación rápida

Windows 10 22H2/11 x64, PowerShell 5.1 o 7, espacio según perfil y conexión para la primera descarga. NVIDIA es opcional; controlador compatible para GPU. No requiere Docker, WSL ni Python.

Clona la URL real cuando publiques el repositorio. Desde su carpeta:

```powershell
.\windows\install.ps1 -Profile auto -DryRun
.\windows\install.ps1 -Profile auto -NonInteractive
.\windows\status.ps1
```

Si Windows bloquea scripts, revisa primero el código y ejecuta `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\windows\install.ps1 -Profile auto`. Esa opción afecta solo al proceso. Una política corporativa puede impedirlo; no intentes eludirla.

El instalador reutiliza el binario y almacén de modelos existentes. Arranca un proceso propio en **127.0.0.1:11435**, sin cambiar el servicio de Ollama en 11434. Descarga solo el modelo principal si falta. Conserva configuración e identificador en reinstalaciones.

## Uso

```powershell
.\windows\start.ps1
.\windows\models.ps1 -Action list
.\windows\benchmark.ps1
.\windows\stop.ps1
```

API: `http://127.0.0.1:11435/v1/chat/completions`. Ejemplo:

```powershell
$body = @{model='qwen3.5:9b-q4_K_M';messages=@(@{role='user';content='Saluda en español'});stream=$false} | ConvertTo-Json -Depth 8
Invoke-RestMethod http://127.0.0.1:11435/v1/chat/completions -Method Post -ContentType application/json -Body ([Text.Encoding]::UTF8.GetBytes($body))
```

## Configuración y administración

`configure.ps1 -Context 2048 -Parallel 1 -KeepAlive 60s -Model modelo:tag`; reinicia para aplicar. Inicio automático desactivado; `-EnableAutoStart` es optativo y crea una entrada visible por usuario al iniciar sesión (no al arrancar sin sesión).
`restart.ps1`, `models.ps1`, `update.ps1` y `uninstall.ps1` administran únicamente componentes propios. Detener cancela peticiones y libera procesos; no hay migración de trabajos.

## Seguridad

No se publica API ni se abre firewall. Tailscale es optativo, con autorización explícita y revisión de grants. Ollama no autentica usuarios locales. Un usuario/proceso local puede acceder a la API administrativa; utiliza el gateway futuro para consumidores no confiables. El directorio privado `.nexus/` queda fuera de Git. No publiques sus inventarios ni logs.

## Documentación y estado

- [Instalación Windows](docs/INSTALLATION-WINDOWS.md), [configuración](docs/CONFIGURATION.md), [perfiles](docs/HARDWARE-PROFILES.md).
- [Modelos](docs/MODEL-SELECTION.md), [API](docs/API.md), [benchmark](docs/BENCHMARKS.md).
- [Red y NUC](docs/NETWORKING.md), [seguridad](docs/SECURITY.md), [arquitectura](docs/ARCHITECTURE.md).
- [Pruebas y desarrollo](docs/DEVELOPMENT.md), [problemas frecuentes](docs/TROUBLESHOOTING.md).
- [Resultados y pendientes](docs/VALIDATION.md), [roadmap](ROADMAP.md), [fuentes](docs/RESEARCH.md).

Licencia MIT para el código propio. Modelos y componentes conservan sus licencias; no se redistribuyen binarios ni pesos.
