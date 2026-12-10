# Plan B: cada laptop es un nodo (modo red, sin Azure)

Complementa a [`DESPLIEGUE_RED.md`](DESPLIEGUE_RED.md), que es la hoja de montaje con casillas. Esta página es la guía corta.

## Límite importante

Los comandos de **falla** (`aislar`, `apagar`, `encender`, `latencia`, `vender`, consola SQL) sobre un nodo que **no** está en su equipo se ejecutan por SSH en `vm-xx` con `iptables`. Esa conexión solo existe en las VMs Linux de Azure. En Plan B:

- Las fallas se ejecutan **en la laptop que aloja el nodo**.
- Desde la consola solo corren las pruebas que no inyectan fallas remotas: **P0, P7, P9, P10, P11**.

## Asignación

| Equipo | Nodo | `NODOS_LOCALES` | Puerto |
|---|---|---|---|
| E1 | La Paz (central) | `lp` | 15431 |
| E2 | Santa Cruz | `sc` | 15432 |
| E3 | Cochabamba (registro 2PC) | `cb` | 15433 |
| E4 | Tarija | `tj` | 15434 |
| E5 | Oruro | `or` | 15435 |
| E6 | Beni | `be` | 15436 |
| E7 | Consola: panel, pruebas | *(vacío)* | — |

## Pasos

1. **Todas las laptops:** Docker Desktop abierto, Python 3.12+, `pip install -r requirements.txt` en un `.venv`, `git pull`, Tailscale conectado con la **cuenta del grupo** (misma tailnet). Suspensión en «Nunca».
2. **E1 a E6:** en PowerShell como administrador, desde la raíz del proyecto:
   ```powershell
   .\docker\laptop\preparar_nodo.ps1 sc   # cambie por su código
   ```
   El script fija `MODO=red`, `BIND_IP=0.0.0.0` y `NODOS_LOCALES` en `.env`, abre el puerto solo para `100.64.0.0/10` (Tailscale) y muestra la IP a anotar.
3. Anotar la IP de cada equipo en la tabla de [`DESPLIEGUE_RED.md`](DESPLIEGUE_RED.md) y completar `HOST_*` en `.env`. Copiar el mismo `.env` (contraseñas incluidas) a los 7 equipos por un medio privado. Plantilla: [`.env.red.example`](../.env.red.example).
4. **E1 a E6:** `python gestion.py levantar` → `✔ nodoN_xx listo`.
5. **Los 7:** `python gestion.py verificar` → «Conectividad completa». No continuar con un ✖.
6. **E2 a E6:** `python gestion.py configurar`. **E1 al final:** `python gestion.py configurar`.
7. **E7:** `python gestion.py estado` (6 en línea) y `python -m pruebas.ejecutar_pruebas P0 P7 P9 P10 P11`.
8. Fallas manuales: en la laptop dueña del nodo, `python gestion.py aislar|apagar|encender xx`; observar desde E7 con `estado`.

## Si algo falla

| Síntoma | Causa probable |
|---|---|
| ✖ en `verificar` | IP o puerto mal en `.env`, firewall, nodo sin levantar, laptop suspendida o Tailscale desconectado |
| `no se alcanza su servidor (vm-xx)` | Esperado en Plan B al ejecutar una falla remota desde la consola: ejecútela en la laptop del nodo |
| Nodo SIN CONEXIÓN en `estado` | Contenedor apagado o Tailscale caído en esa laptop |

## Dónde puede no funcionar (pendiente de comprobar)

- `aislar` en modo red corta la WAN con reglas de `iptables` en el servidor Linux. En una laptop Windows esas reglas no existen; el comando puede fallar o no cortar el tráfico. Hasta verificarlo, use `apagar` para simular una caída total.
- No se ha probado en las laptops reales: el resultado de cada prueba se anota en [`DESPLIEGUE_RED.md`](DESPLIEGUE_RED.md) sección 3.
