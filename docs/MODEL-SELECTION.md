# Selección de modelos

Consulta realizada el 2026-11-24; etiquetas y licencias enlazadas en RESEARCH. No se descargan modelos secundarios automáticamente.

| Familia / candidato | Evaluación |
|---|---|
| Qwen3.5 9B Q4_K_M | Principal 12 GB: 6.6 GB de pesos; visión, tools y thinking publicados. Contexto inicial 2048 para escritorio compartido. Apache-2.0 según ficha. |
| MiMo-V2.6 9B Q4_K_M | Alternativa de código/agentes, 6.6 GB. Ya presente localmente; no asumir superioridad sin benchmark. MIT según ficha oficial; revisar también procedencia del destilado. |
| Nemotron-3-Nano 4B Q4_K_M | Alternativa ligera de agentes, ~2.8 GB. Tools y thinking; licencia NVIDIA específica, revisar términos de la ficha antes de redistribuir. |
| Gemma3 4B | Alternativa de visión; no es principal para tools. Licencia Gemma con condiciones propias; tools no aparece como capacidad publicada. |
| GPT-OSS 20B | Candidato para más memoria; no principal en escritorio de 12 GB por margen reducido. Apache-2.0; validar contexto y offload. |
| Qwen3 1.7B/4B/14B/32B | Perfiles conservadores; Apache-2.0 según cada ficha. Validar capacidades y velocidad por equipo. |

JSON válido no prueba razonamiento correcto. Las pruebas separan sintaxis, instrucciones exactas, llamada con argumentos y revisión semántica humana. No seleccionar solo por parámetros. Etiquetas son mutables: guardar digest en resultados; para reproducir exactamente conservar el mismo modelo/digest. No usar etiquetas cloud.
