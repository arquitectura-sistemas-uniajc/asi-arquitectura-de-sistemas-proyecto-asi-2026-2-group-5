# Despliegue en AWS · SaludCita

Evidencia del despliegue del Hito 1. Las secciones marcadas con `[completar]` se llenan con lo que realmente existe en la cuenta de AWS; las tablas de plan vienen de [arquitectura/red.md](arquitectura/red.md) y deben coincidir con la consola.

## Datos del despliegue

| Dato | Valor |
|---|---|
| Región | `us-east-1` (N. Virginia), según el plan de red |
| Fecha del despliegue | `[completar]` |
| Estado actual de la instancia | `[completar]` (debe estar detenida, no terminada, y la VPC debe existir) |
| IP pública de la última prueba | `[completar]` |

## Recursos

Nombres según el plan de red. Confirmar que coinciden con la consola.

| Recurso | Nombre | Valor del plan | ¿Coincide en AWS? |
|---|---|---|---|
| VPC | `saludcita-vpc` | `10.0.0.0/16` | `[completar]` |
| Subred pública | `saludcita-subnet-public` | `10.0.0.0/20`, `us-east-1a` | `[completar]` |
| Subred privada | `saludcita-subnet-private` | `10.0.128.0/20`, `us-east-1a` | `[completar]` |
| Internet Gateway | `saludcita-igw` | asociado a la VPC | `[completar]` |
| Instancia EC2 | `saludcita-web` | `t3.micro`, Ubuntu 24.04, 10 GiB gp3 | `[completar]` |
| Grupo de seguridad | `saludcita-web-sg` | ver tabla siguiente | `[completar]` |

## Grupo de seguridad `saludcita-web-sg`

| Dirección | Tipo | Puerto | Origen | Justificación |
|---|---|---|---|---|
| Entrada | HTTP | 80 | `0.0.0.0/0` | Los usuarios entran por el proxy, el único servicio expuesto |
| Entrada | SSH | 22 | `<IP-admin>/32` | Administración remota, solo desde la IP del equipo del proyecto |
| Salida | Todo | Todos | `0.0.0.0/0` | La instancia descarga imágenes y paquetes |

No hay reglas para 3000 (API) ni 5432 (base de datos): no existen para internet. Detalle en [arquitectura/red.md](arquitectura/red.md).

## Pruebas de aislamiento

Ejecutadas desde el computador del integrante, con la IP pública de la instancia.

| # | Comando | Resultado esperado | Resultado obtenido | Captura |
|---|---|---|---|---|
| 1 | `curl -i http://<IP>/api/health` | `200 OK` | `[completar]` | `despliegue/prueba-health.png` |
| 2 | `curl -m 5 http://<IP>:3000/api/health` | timeout | `[completar]` | `despliegue/prueba-3000.png` |
| 3 | `Test-NetConnection <IP> -Port 5432` | `TcpTestSucceeded : False` | `[completar]` | `despliegue/prueba-5432.png` |

## Capturas

Se guardan en `docs/despliegue/` con estos nombres:

| Archivo | Qué debe mostrar | Estado |
|---|---|---|
| `resource-map.png` | Mapa de recursos de la VPC (*Resource map*) | `[completar]` |
| `compose-ps.png` | `docker compose ps` en la instancia, solo el proxy publica puerto | `[completar]` |
| `prueba-health.png` | `curl http://<IP>/api/health` con 200 y la IP visible | `[completar]` |
| `prueba-3000.png` | `curl <IP>:3000` con timeout | `[completar]` |
| `prueba-5432.png` | `Test-NetConnection <IP> -Port 5432` con `False` | `[completar]` |
| `stopped.png` | Instancia en estado *Stopped* (detenida, no terminada) | `[completar]` |

## Costo

| Concepto | Valor |
|---|---|
| Estimación del plan (`t3.micro` + IP pública + disco de 10 GiB, encendida) | ≈ 12 USD al mes, según [arquitectura/red.md](arquitectura/red.md) |
| Estimación con la instancia detenida | ≈ 0,80 USD al mes (el disco), según el mismo plan |
| Techo del RNF de costo (RNF-06) | 100 USD al mes |
| Gasto real acumulado (*Billing → Bills*) | `[completar]` |
