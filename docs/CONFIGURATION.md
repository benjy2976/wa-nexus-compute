# Configuración

Los .yaml de profiles y config contienen JSON (subconjunto YAML 1.2), analizable sin dependencias. defaults/config.example son referencias; la fuente operativa se crea en .nexus/config.json. Los perfiles se consumen al instalar.

Campos: engine=ollama; executable=ruta existente; modelsPath=almacén; port=11435; model=etiqueta explícita; profile; context=512..32768; parallel=1..4; keepAlive=segundos/minutos; policy=cpu o auto. No se admite host remoto en la configuración del adaptador.

configure guarda Context/Parallel/KeepAlive y opcional Model; reiniciar aplica variables. Predeterminados conservadores: 2048, 1, 60s, un modelo cargado, cola máxima 4. Una petición directa puede especificar opciones distintas: estos son defaults del motor, no cuotas por consumidor. No hay límite duro de VRAM ni reserva garantizada.

Pausa local: stop (cancela trabajos); reanudar: start. Retirar acceso remoto: disconnect. Draining y pausa sin cancelación dependen del gateway/registro futuro. No hay watchdog ni bucle de reinicios. Los errores se reportan al operador.
