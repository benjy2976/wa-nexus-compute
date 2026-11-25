# Seguridad

Modelo de confianza: operador local y gateway autenticado. El nodo no es un sandbox multiusuario; procesos locales pueden acceder a Ollama. No ejecutar herramientas propuestas por modelos sin autorización de la aplicación.

ZIP desde release oficial con SHA256 publicado en GitHub; verificación protege integridad, no una cuenta upstream comprometida. Binario preexistente se reutiliza; su procedencia/version deben revisarse. No descargar controladores ni scripts arbitrarios.

Tokens, configuración de equipo, UUID, hostname, rutas, inventario y logs en .nexus excluido. Benchmark no guarda prompts/respuestas pero sí telemetría privada; publicar solo resumen saneado. Logs del motor pueden contener datos operativos: revisión manual antes de compartir.

Permisos normales de usuario. No firewall/Defender/políticas globales ni autorun oculto. Las APIs de administración no se ofrecen a consumidores no confiables. Tailscale limita identidades, no sustituye autorización por modelo/ruta. No uso automático de nube ni credenciales de suscripciones.

Desinstalación valida ruta y marker y rechaza reparse points. PID acompañado de ruta y fecha de inicio. No borrar almacenes preexistentes. Residuos de logs o modelos externos se gestionan explícitamente por su propietario.
