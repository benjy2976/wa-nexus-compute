# Conectividad privada y NUC

Ollama queda en loopback. El nodo funciona sin Tailscale. No se habilita Funnel. El modo LAN optativo abre solo la regla específica que solicita el operador.

## Acceso LAN explícito

En PowerShell como Administrador: `windows/lan.ps1 -Action Enable -Address IP_LAN_DEL_NODO`. Por defecto permite LocalSubnet únicamente en la interfaz y dirección seleccionadas. Para limitarlo a NEXUS Core, agrega `-AllowedClient IP_LAN_DEL_CORE`. No modifica la categoría de red ni configura el router.

Windows portproxy reenvía `IP_LAN_DEL_NODO:11435` al proceso propio en `127.0.0.1:11435`. URL para clientes OpenAI: `http://IP_LAN_DEL_NODO:11435/v1`; para proveedor Ollama nativo: `http://IP_LAN_DEL_NODO:11435`. El proceso existente de Ollama en 11434 no cambia. API administrativa también accesible a los clientes permitidos: solo equipos de confianza, sin autenticación de Ollama y con HTTP sin cifrado. Para redes no confiables usa Tailscale/gateway.

La regla y el proxy persisten al reiniciar Windows; inferencia solo responde mientras NEXUS esté iniciado. `windows/lan.ps1 -Action Disable` revierte ambos y requiere Administrador. La desinstalación retira primero la configuración LAN propia. DHCP puede cambiar la dirección: reserva la IP en tu router o deshabilita y configura de nuevo. Prueba desde Core con `curl http://IP_LAN_DEL_NODO:11435/v1/models`; una comprobación local no prueba el firewall remoto.

Implementación: [portproxy](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/netsh-interface) y [regla de firewall por dirección/interfaz](https://learn.microsoft.com/en-us/powershell/module/netsecurity/new-netfirewallrule). Usar `-WhatIf` para revisar antes de aplicar.

1. Instala/autentica Tailscale por su procedimiento oficial fuera de NEXUS.
2. En la política de tailnet, permite únicamente la identidad/tag del NUC hacia TCP 8443 del nodo. Revisa también reglas permisivas existentes: añadir un grant restrictivo no elimina permisos anteriores.
3. Ejecuta `windows/connect.ps1 -CentralHost wabot`: prueba reachability, no expone.
4. Solo después de revisar permisos: `windows/connect.ps1 -CentralHost wabot -EnableServe -AclReviewed`. Serve HTTPS privado reenvía a 127.0.0.1:11435. Requiere HTTPS habilitado en tailnet. Falla si existe configuración Serve para evitar sobrescribirla.
5. Desde NUC: consulta /api/version y /v1/models de la URL que muestra tailscale serve status. Prueba desde un nodo no autorizado y exige fallo.
6. `windows/disconnect.ps1` retira solo el listener propio 8443. No resetea toda la configuración de Tailscale.

AclReviewed es declaración explícita del operador, no una verificación automatizada de políticas. El script no tiene acceso al plano de control para probarlas. Solo el gateway confiable debe alcanzar la API: Serve también reenvía la administración de modelos. Filtrado de rutas /v1 para clientes finales se implementará en el gateway.

No hay registro central implementado: conectar significa transporte, no alta en un registry ni disponibilidad automática. No se guardan auth keys ni tokens. La revocación se hace en Tailscale y, después, en el futuro registry. Nunca reutilizar tokens OAuth de Codex/Claude como claves API.
