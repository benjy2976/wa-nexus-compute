# Solución de problemas

- Scripts bloqueados: revisar código y usar RemoteSigned solo en el proceso, conforme a política de la organización. No cambiar LocalMachine.
- CIM acceso denegado: ejecutar en PowerShell normal fuera del aislamiento del agente; no requiere admin normalmente. Auto falla si no puede verificar RAM.
- Puerto ocupado: no detener el dueño ajeno; elegir otro puerto en config privada con el nodo detenido.
- Modelo ausente: models -Action list/show; revisar modelsPath y etiqueta exacta. pull requiere espacio para pesos y margen.
- Memoria insuficiente: cerrar otras cargas, reducir contexto, descargar modelo de memoria o elegir uno menor. No hay cuota estricta de VRAM.
- Propiedad de proceso no coincide: inspeccionar process.json y proceso real; nunca matar PID a ciegas.
- Inicio fallido: revisar .nexus/server.err.log localmente; no publicar el log sin sanear.
- Tailscale: revisar sesión, grants, DNS/HTTPS y reachability. connect sin EnableServe es diagnóstico.
- Detener cancela peticiones en curso; clientes deben manejar desconexiones. No hay reinicio automático.
