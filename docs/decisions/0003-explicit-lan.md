# ADR 0003: acceso LAN solicitado por el operador

Estado: implementado; activación pendiente de privilegios de Administrador.

El operador solicitó consumir inferencia desde otro equipo en la misma LAN. Se añade lan.ps1 optativo: Windows portproxy en una dirección RFC1918 concreta y una regla de firewall restringida a interfaz, dirección, puerto y LocalSubnet o IP cliente. La decisión amplía el transporte Tailscale del ADR 0002, sin alterar el modo local predeterminado.

El motor conserva loopback y su ciclo de vida. La alternativa de bind global se descartó para no alcanzar todas las interfaces ni alterar los scripts locales. El proxy es persistente y se elimina explícitamente o al desinstalar con privilegios. No cambia router, categoría de red ni servicio Ollama ajeno.

Verificado: parseo PowerShell, enlaces de documentación y rechazo sin token de Administrador. La activación falló antes de modificar firewall/proxy porque la sesión no tiene ese token. Pendiente: activar en consola elevada y probar desde el cliente; no se declara acceso remoto operativo.
