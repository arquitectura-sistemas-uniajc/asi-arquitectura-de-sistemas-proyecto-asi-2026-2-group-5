# Despliegue en AWS · SaludCita

Evidencia del despliegue del Hito 1. Las tablas de plan vienen de [arquitectura/red.md](arquitectura/red.md) y deben coincidir con la consola.

## Diagramas

| Diagrama | Fuente editable | Imagen |
|---|---|---|
| Plan de red | [arquitectura/red.drawio](arquitectura/red.drawio) | [arquitectura/red.png](arquitectura/red.png) |
| Despliegue | [arquitectura/despliegue.drawio](arquitectura/despliegue.drawio) | [arquitectura/despliegue.png](arquitectura/despliegue.png) |

## Datos del despliegue

| Dato | Valor |
|---|---|
| Región del despliegue | `us-east-2` (Ohio), la de la VPC `saludcita-vpc` (`vpc-0403c921e5916467d`) |
| Región del plan y de la cotización | `us-east-1` (N. Virginia), según `arquitectura/red.md` y ADR-0008 |
| Fecha del despliegue | 29 de noviembre de 2026 |
| Estado actual de la instancia | Detenida (*Stopped*), no terminada. La VPC `saludcita-vpc` y el grupo de seguridad siguen existiendo. |
| IP pública de la última prueba | `77.114.71.99` (29 de noviembre de 2026; cambia si la instancia se detiene y se reinicia) |

## Diferencia con el plan

La VPC y los demás recursos del despliegue se crearon en `us-east-2` (Ohio), y no en `us-east-1` (N. Virginia) como indican el plan de red, la cotización de AWS y el ADR-0008. La estructura de red (CIDR, subredes, reglas) es la del plan. Los costos reales pueden diferir ligeramente de la estimación, porque esta se calculó con precios de `us-east-1`.

## Recursos

Nombres según el plan de red. Confirmar que coinciden con la consola.

| Recurso | Nombre | Valor del plan | ¿Coincide en AWS? |
|---|---|---|---|
| VPC | `saludcita-vpc` | `10.0.0.0/16` | Sí |
| Subred pública | `saludcita-subnet-public1-us-east-2a` | `10.0.0.0/20`, zona `us-east-2a` | Sí (`10.0.0.0/20` en el mapa de recursos) |
| Subred privada | `saludcita-subnet-private1-us-east-2a` | `10.0.128.0/20`, zona `us-east-2a` | Sí (`10.0.128.0/20` en el mapa de recursos) |
| Internet Gateway | `saludcita-igw` | asociado a la VPC | Sí (visible en el mapa de recursos) |
| Tabla de rutas pública | `saludcita-rtb-public` | `0.0.0.0/0 → saludcita-igw` | Asociada a la subred pública; el mapa indica que el Internet Gateway tiene rutas a 1 subred pública |
| Tabla de rutas privada | `saludcita-rtb-private1-us-east-2a` | sin ruta a internet | Asociada a la subred privada; el mapa indica que 0 subredes privadas salen a internet |
| Endpoint S3 (Gateway) | `saludcita-vpce-s3` | no estaba en el plan | Creado por el asistente de la VPC; es gratuito y no abre acceso desde internet |
| NAT Gateway | ninguno | ninguno | Correcto |
| Instancia EC2 | `saludcita-web` | `t3.micro`, Ubuntu 24.04, 10 GiB gp3 | Sí: `i-05b5ba026fbb120c6`, `t3.micro`, `us-east-2a`, en la subred pública, IP privada `10.0.14.247`. `Ubuntu 24.04 y disco de 10 GiB` |
| Grupo de seguridad | `saludcita-web-sg` | ver tabla siguiente | Sí: `sg-0ee37b56c9faaa81f` en `saludcita-vpc`, con 2 reglas de entrada (80 y 22) |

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
| 1 | `curl -i http://<IP>/api/health` | `200 OK` | `200 OK`, respuesta `{"estado":"ok",...}` servida por nginx | [`despliegue/prueba-health.png`](despliegue/prueba-health.png) |
| 2 | `curl -m 5 http://<IP>:3000/api/health` | timeout | `Connection timed out after 5010 milliseconds` | [`despliegue/prueba-3000.png`](despliegue/prueba-3000.png) |
| 3 | `Test-NetConnection <IP> -Port 5432` | `TcpTestSucceeded : False` | `TcpTestSucceeded : False` | [`despliegue/prueba-5432.png`](despliegue/prueba-5432.png) |

## Capturas

Se guardan en `docs/despliegue/` con estos nombres:

| Archivo | Qué debe mostrar | Estado |
|---|---|---|
| [`resource-map.png`](despliegue/resource-map.png) | Mapa de recursos de la VPC (*Resource map*) | Listo |
| [`compose-ps.png`](despliegue/compose-ps.png) | `docker compose ps` en la instancia, solo el proxy publica puerto | Listo |
| [`prueba-health.png`](despliegue/prueba-health.png) | `curl http://<IP>/api/health` con 200 y la IP visible | Listo |
| [`prueba-3000.png`](despliegue/prueba-3000.png) | `curl <IP>:3000` con timeout | Listo |
| [`prueba-5432.png`](despliegue/prueba-5432.png) | `Test-NetConnection <IP> -Port 5432` con `False` | Listo |
| [`stopped.png`](despliegue/stopped.png) | Instancia en estado *Stopped* (detenida, no terminada) | Listo |

## Costo

| Concepto | Valor |
|---|---|
| Estimación del plan (`t3.micro` + IP pública + disco de 10 GiB, encendida) | ≈ 12 USD al mes, según [arquitectura/red.md](arquitectura/red.md) |
| Estimación con la instancia detenida | ≈ 0,80 USD al mes (el disco), según el mismo plan |
| Techo del RNF de costo (RNF-06) | 100 USD al mes |
| Gasto real acumulado (consola de facturación, 29 de noviembre de 2026) | 0,00 USD en el mes hasta la fecha y 0,00 USD a pagar. La cuenta está en el plan gratuito de AWS, con 120 USD de créditos restantes. El uso se descuenta de esos créditos y los datos de facturación pueden tardar hasta 24 h en reflejar el uso del día. |
| Comparación con RNF-06 | La estimación (≈ 12 USD/mes encendida, ≈ 0,80 USD detenida) está muy por debajo del techo de 100 USD/mes. |
