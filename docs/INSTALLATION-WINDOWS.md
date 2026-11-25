# Instalación Windows

1. Revisa código, requisitos y perfil. Windows x64, PowerShell 5.1/7. El controlador GPU se instala por separado con autorización; NEXUS no lo modifica.
2. Ejecuta `windows/install.ps1 -Profile auto -DryRun`. Sin escrituras ni descargas.
3. Ejecuta `windows/install.ps1 -Profile auto -NonInteractive`. Detecta hardware, conserva instalación existente, comprueba disco, crea UUID/configuración, inicia proceso y descarga un solo modelo si falta.
4. Ejecuta status y benchmark. Para detener usa stop.

Parámetros: Profile (auto, cpu-only, gpu-4gb/6gb/8gb/12gb/16gb/24gb/32gb/custom), DryRun, SkipModels, NonInteractive, Version (predeterminado 0.40.18). NonInteractive declara instalación desatendida; el instalador no pregunta en ningún modo. Las autorizaciones del sistema no se eluden.

Sin Ollama: descarga ZIP standalone desde release oficial versionada de GitHub, exige digest SHA256 del asset, verifica y extrae en .nexus/engine. Si la release no proporciona digest, falla de forma segura. Esta ruta debe validarse en Windows limpio; la prueba local reutiliza Ollama. No instala servicios del sistema ni requiere administrador.

Con Ollama: busca PATH y %LOCALAPPDATA%/Programs/Ollama, usa OLLAMA_MODELS del usuario o ~/.ollama/models. Si el servicio existente usa una ruta de modelos personalizada solo en su proceso, revisa modelsPath en .nexus/config.json. Nunca reemplaza su configuración. El proceso NEXUS tiene variables de entorno propias.

La primera instalación persiste perfil; repetir install no reemplaza configuración. Para cambiarla usa configure o edita el JSON privado con el nodo detenido. Directorios de estado/modelos son locales y no deben compartirse entre usuarios no confiables.

Inicio temporal manual; permanente opcional por inicio de sesión con configure -EnableAutoStart. No cambia suspensión ni energía. uninstall pide confirmación y elimina únicamente .nexus y su propia entrada de inicio, conserva almacenes y binarios externos.
