# Mediciones reales: estación de referencia

Ryzen 7 5800X, 48 GiB RAM, RTX 3060 12 GiB, driver 617.42. Ollama 0.40.18; Qwen3.5 9B Q4_K_M; contexto 2048.

| Concurrencia | Casos | Tokens/s mín–máx | VRAM modelo GiB | Máx. RAM Ollama GiB | Máx. VRAM dispositivo GiB |
|---:|---:|---:|---:|---:|---:|
| 1 | 7 | 44.65–57.52 | 5.16 | 1.81 | 9.61 |
| 2 | 14 | 46.19–57.95 | 5.16 | 1.92 | 9.69 |

Requests: 21; errores: 0. JSON: 6/6; instrucciones: 9/9; herramientas: 3/3.

Datos exactos de carga, TTFT y respuesta por caso en [JSON saneado](reference-2026-11-24.json). Casos abiertos pendientes de revisión semántica. No se ejecutan herramientas.

No son límites duros ni picos exactos: RAM incluye procesos Ollama y llama-server externos; VRAM incluye escritorio. Una muestra cada ~300 ms puede perder picos. Se excluyeron mediciones preliminares que no incluían RAM de llama-server.
