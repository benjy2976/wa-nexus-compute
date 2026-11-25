# Perfiles de hardware

Auto usa la VRAM de la mayor GPU NVIDIA individual con driver compatible y la RAM del sistema; no suma GPUs. CIM aporta CPU, RAM, sistema, adaptadores y discos. nvidia-smi aporta VRAM libre/total, driver, temperatura y utilización. La RAM del adaptador CIM no se usa como VRAM (puede truncarse). Sin NVIDIA se selecciona cpu-only; AMD/Intel requieren validación posterior.

| Perfil | RAM mínima GiB | Modelo principal |
|---|---:|---|
| cpu-only / gpu-4gb | 8 | qwen3:1.7b |
| gpu-6gb | 12 | qwen3:4b |
| gpu-8gb | 16 | qwen3:4b |
| gpu-12gb | 16 | qwen3.5:9b-q4_K_M |
| gpu-16gb | 24 | qwen3:14b |
| gpu-24gb | 32 | qwen3:14b |
| gpu-32gb | 48 | qwen3:32b |

Perfiles superiores conservadores, no maximizan tamaño. Capacidad total selecciona perfil; memoria libre determina si conviene cargar ahora. Benchmark bloquea carga con reserva orientativa de 2 GiB, salvo -AllowLowMemory. Ese override permite offload/medición, no garantiza ausencia de OOM. CPU-only es fallback; su rendimiento no está certificado en este equipo.

Copia custom.example.yaml como custom.yaml, cambia candidatos y límites y usa -Profile custom. Revisa tamaño y licencia. Capacidades esperadas son hipótesis, se contrastan con /api/show y pruebas. La cuantización exacta se obtiene del modelo, no del nombre del perfil.
