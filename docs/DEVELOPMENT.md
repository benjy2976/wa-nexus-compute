# Desarrollo y publicación

Pruebas sin descarga de modelos:
`powershell -NoProfile -ExecutionPolicy RemoteSigned -File scripts/validate.ps1`.
`Invoke-Pester tests` (CI Pester 5; pruebas compatibles con Pester 3 local).
`Invoke-ScriptAnalyzer -Path windows -Recurse -Severity Error`.
CI instala herramientas solo para tests, no como dependencias del nodo. Python/PyYAML/jsonschema se usan exclusivamente en CI. Gitleaks revisa secretos en historial y enlace Markdown local se valida en validate.ps1.

Integración manual: install dos veces (UUID/PID estables), consulta /v1, benchmark, stop (puerto cerrado y servicio ajeno intacto), start, status, uninstall -WhatIf. Tailscale remoto requiere autorización y comprobación desde NUC/nodo no autorizado.

Antes de publicar: revisar git status, git diff --cached, git ls-files y detección de secretos; confirmar que .nexus no está versionado. Ejecutar CI. Crear remoto y subir solo después de autorización explícita. Configura identidad Git propia local si vas a continuar commits. No publicar direcciones reales ni inventario.

Agregar motor: implementar contrato del adaptador y pruebas con mock; ninguna promesa de compatibilidad sin inferencia real. Registrar decisiones mediante ADR.
