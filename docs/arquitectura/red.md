# Plan de red — SaludCita en AWS

[Fuente draw.io](red.drawio) · [PNG](red.png)

Este documento describe la red que se crea en AWS para el Hito 1 de SaludCita:
VPC, subredes, tablas de ruta, grupo de seguridad y **la regla que justifica cada
comunicación**. El objetivo es que la aplicación responda por HTTP y que la base
de datos **no tenga ningún camino desde internet**.

El plan coincide con el despliegue del curso: una VPC con una subred pública para
la instancia que corre Docker Compose y una subred privada reservada para separar
la base más adelante. Los nombres llevan el prefijo `saludcita-`.

## 1. Datos de partida

| Parámetro | Valor |
|---|---|
| Región | `us-east-1` (N. Virginia) |
| VPC | `saludcita-vpc`, `10.0.0.0/16`, dedicada (no la VPC por defecto) |
| Zona de disponibilidad | `us-east-1a` |
| Subred pública | `saludcita-subnet-public`, `10.0.0.0/20` |
| Subred privada | `saludcita-subnet-private`, `10.0.128.0/20` |
| Instancia | `saludcita-web`, `t3.micro`, Ubuntu 24.04, disco 10 GiB gp3 |
| Dirección | privada `10.0.0.10` + IP pública |
| Contenedores | `proxy` (Nginx, 80), `api` (Node, 3000), `worker`, `db` (PostgreSQL, 5432), `redis` (6379) |
| Entrada permitida | TCP 80 desde `0.0.0.0/0`; TCP 22 desde la IP del administrador `/32` |
| Salida | Todo (imágenes, parches, SQS y SES) |
| Base de datos | Contenedor PostgreSQL sin puerto publicado y sin regla en el SG |
| Administración | SSH restringido; SSM Session Manager como alternativa |
| IPv6 | Deshabilitado |

La estructura es la del despliegue del Hito 1: una sola instancia en la subred
pública ejecuta el proxy, la API, el worker, la base y la caché; la subred privada
queda lista para mover la base a RDS cuando el proyecto lo necesite.

## 2. Topología

![Plan de red de SaludCita](red.png)

El diagrama muestra las dos subredes, el Internet Gateway, la tabla de rutas de
cada subred y el grupo de seguridad. La subred privada no tiene ruta por defecto:
esa es la razón por la que nada de ahí puede salir a internet.

La subred pública aloja la instancia; dentro de ella, solo el proxy se publica.
La API, el worker, la base y la caché quedan en redes Docker internas, que son la
traducción local de las subredes privadas.

## 3. Direccionamiento

| Subred | CIDR | AZ | Tipo | Recursos | Ruta por defecto |
|---|---|---|---|---|---|
| `saludcita-subnet-public` | `10.0.0.0/20` | us-east-1a | Pública | EC2 `saludcita-web` | `0.0.0.0/0 → saludcita-igw` |
| `saludcita-subnet-private` | `10.0.128.0/20` | us-east-1a | Privada | Reservada: RDS y caché gestionada | Ninguna (solo `local`) |

Un `/20` deja 4091 direcciones utilizables por subred, suficiente para la
instancia actual y para el crecimiento previsto. Los rangos no se solapan y dejan
libres `10.0.16.0/20` … `10.0.112.0/20` y `10.0.144.0/20` en adelante.

## 4. Tablas de ruta

| Tabla | Destino | Target | Subred asociada |
|---|---|---|---|
| `saludcita-rtb-public` | `10.0.0.0/16` | `local` | `saludcita-subnet-public` |
| `saludcita-rtb-public` | `0.0.0.0/0` | `saludcita-igw` | `saludcita-subnet-public` |
| `saludcita-rtb-private` | `10.0.0.0/16` | `local` | `saludcita-subnet-private` |

La subred es pública **por su tabla de rutas**, no por su nombre: la ruta
`0.0.0.0/0 → igw` es la que le da salida y entrada. La tabla privada solo tiene la
ruta `local`; no apunta al IGW ni a un NAT, así que un recurso de esa subred no
puede alcanzar internet ni ser alcanzado desde allí.

## 5. Grupo de seguridad

| Grupo | Entrada | Salida | Para qué |
|---|---|---|---|
| `saludcita-web-sg` | TCP 80 desde `0.0.0.0/0` | Todo | Los usuarios entran por el proxy; la instancia descarga imágenes, aplica parches y llama a SQS y SES |
| | TCP 22 desde `<IP-admin>/32` | | Administración remota, solo desde la IP del equipo del proyecto |

No hay un grupo de seguridad para la base ni para la caché porque **no son
recursos de red separados**: son contenedores en la misma instancia. El grupo de
seguridad de la instancia no ve el tráfico entre contenedores; ese tráfico lo
controla la red interna de Docker. La protección de la base es no publicar su
puerto, no una regla de SG.

La salida se deja abierta porque la instancia necesita descargar imágenes de
Docker Hub, paquetes del sistema y hablar con SQS y SES por 443 y 587. Es un punto
de endurecimiento pendiente: cuando la imagen esté construida, se puede limitar a
80, 443, 53 y 587.

## 6. Matriz de comunicaciones

Cada comunicación del diagrama tiene una regla y una razón.

| ID | Origen → Destino | Puerto | Regla que lo permite | Por qué |
|---|---|---|---|---|
| F1 | Usuario → EC2 | TCP 80 | `saludcita-web-sg` entrada 80 desde `0.0.0.0/0` | Es el único servicio expuesto; el proxy recibe la aplicación web |
| F2 | Administrador → EC2 | TCP 22 | `saludcita-web-sg` entrada 22 desde `<IP-admin>/32` | Administrar el host y desplegar; no se abre al mundo |
| F3 | proxy → api | TCP 3000 | Red Docker `saludcita-net`; el puerto no se publica | El proxy reenvía al API; el API no es alcanzable desde el host ni desde internet |
| F4 | api → db | TCP 5432 | Red Docker `saludcita-net`; sin `ports` en Compose | Persistencia de citas; la restricción `UNIQUE` evita duplicados (RNF-03) |
| F5 | api → redis | TCP 6379 | Red Docker `saludcita-net`; sin `ports` | Catálogo, plantillas y disponibilidad; nunca decide una reserva |
| F6 | worker → db | TCP 5432 | Red Docker `saludcita-net` | Marcar el recordatorio como enviado |
| F7 | api/worker → SQS | TCP 443 | Salida del SG + ruta `0.0.0.0/0 → igw` | Publicar y consumir eventos sin bloquear la reserva (RNF-07) |
| F8 | worker → SES | TCP 587 | Salida del SG + ruta `0.0.0.0/0 → igw` | Enviar recordatorios por correo |
| F9 | EC2 → Docker Hub / repos | TCP 80 y 443 | Salida del SG + ruta `0.0.0.0/0 → igw` | Descargar imágenes y aplicar actualizaciones |
| F10 | EC2 → DNS | UDP/TCP 53 | Salida del SG; resolver de la VPC `10.0.0.2` | Resolver los nombres de SQS y SES |

F3 a F6 no pasan por el grupo de seguridad: ocurren dentro del host, en la red
interna de Docker. El SG solo filtra lo que entra o sale de la instancia.

### Comunicaciones denegadas a propósito

| ID | Origen → Destino | Por qué no existe la regla |
|---|---|---|
| D1 | Internet → API `:3000` | El SG solo abre 80 y 22; el puerto 3000 no se publica |
| D2 | Internet → PostgreSQL `:5432` | El SG no tiene regla para 5432 y Compose no publica el puerto |
| D3 | Internet → Redis `:6379` | Igual que D2 |
| D4 | Internet → subred privada | `saludcita-rtb-private` no tiene ruta al IGW |
| D5 | Subred privada → internet | No hay ruta `0.0.0.0/0` en la tabla privada |
| D6 | Internet → SSH desde otra IP | La regla 22 es `/32` de la IP del administrador |

## 7. Por qué la base de datos no tiene camino desde internet

La base corre como contenedor en la misma instancia que el proxy, así que la
protección no es la subred: son tres barreras que se suman.

1. **No se publica el puerto.** En `docker-compose.yml` solo el proxy tiene
   `ports: "80:80"`. La base usa `expose: 5432` (visible solo para los otros
   contenedores) y no tiene mapeo al host. Sin mapeo, Docker no abre el puerto en
   la interfaz pública.
2. **El grupo de seguridad no lo permite.** `saludcita-web-sg` solo tiene entrada
   80 y 22. Cualquier otro puerto queda denegado por la regla implícita de
   denegación.
3. **PostgreSQL escucha en la red del contenedor.** No escucha en `0.0.0.0` del
   host; solo en la interfaz del bridge de Docker, a la que no se llega desde
   fuera de la instancia.

Si más adelante la base se mueve a RDS, se agrega una cuarta barrera: la subred
privada sin ruta por defecto, `Publicly accessible = No` y un SG que solo acepte
5432 desde el SG de la aplicación. La subred y la tabla de rutas ya están creadas
para ese paso.

Verificación (la misma prueba del despliegue):

```bash
# Desde el portátil
curl -i http://<IP-PUBLICA>/api/health
# HTTP/1.1 200 OK

curl -m 5 http://<IP-PUBLICA>:3000/api/health
# timeout

Test-NetConnection <IP-PUBLICA> -Port 5432
# TcpTestSucceeded : False

# Dentro de la instancia
docker compose ps
# solo el proxy publica 0.0.0.0:80->80/tcp
```

También se puede comprobar que ningún proceso escucha esos puertos en todas las
interfaces:

```bash
ss -lntp | grep -E ':(3000|5432|6379)'
# no debe mostrar 0.0.0.0
```

### Seis pruebas de aislamiento en local

Con el compose de tres redes (`publica`, `aplicacion` y `datos`, las dos últimas
`internal: true`), las pruebas que se presentan son:

| # | Prueba | Resultado esperado |
|---|---|---|
| 1 | `curl -i http://localhost:8080` | `200 OK` del proxy |
| 2 | `curl -m 5 http://localhost:3000/api/health` | no conecta |
| 3 | `docker compose ps` | la base no muestra puertos publicados |
| 4 | `docker compose exec proxy wget -qO- http://api:3000/health` | responde el API |
| 5 | `docker compose exec proxy wget -qO- http://db:5432` | `bad address 'db'` |
| 6 | `docker compose exec api wget -qO- https://example.com` | `bad address` |

La prueba 5 demuestra que el proxy no comparte red con la base; la 6, que la API
no tiene salida a internet porque su red es interna.

## 8. Orden de creación (simulación en AWS)

1. Crear la VPC con la opción **VPC and more**: `10.0.0.0/16`, 1 zona, 1 subred
   pública (`10.0.0.0/20`), 1 subred privada (`10.0.128.0/20`) y **NAT: None**.
2. Crear `saludcita-web-sg` con entrada 80 desde `0.0.0.0/0` y 22 desde la IP del
   administrador; salida abierta. No abrir 3000 ni 5432.
3. Crear el par de llaves `kp-saludcita` (o el rol de SSM).
4. Lanzar `saludcita-web` en la subred pública, `t3.micro`, Ubuntu 24.04, IP
   pública habilitada, 10 GiB gp3 y el grupo de seguridad anterior.
5. Copiar el proyecto y levantar el stack:
   `cp .env.example .env`, `docker compose up -d --build`.
6. Probar desde internet: el 80 responde; el 3000 y el 5432 no.
7. Detener la instancia (`Instance state → Stop instance`) para no gastar.

```bash
aws ec2 create-vpc --cidr-block 10.0.0.0/16 --region us-east-1
aws ec2 create-subnet --vpc-id <vpc> --cidr-block 10.0.0.0/20 --availability-zone us-east-1a
aws ec2 create-subnet --vpc-id <vpc> --cidr-block 10.0.128.0/20 --availability-zone us-east-1a

aws ec2 create-internet-gateway
aws ec2 attach-internet-gateway --vpc-id <vpc> --internet-gateway-id <igw>

aws ec2 create-route-table --vpc-id <vpc>
aws ec2 create-route --route-table-id <saludcita-rtb-public> \
  --destination-cidr-block 0.0.0.0/0 --gateway-id <igw>

aws ec2 authorize-security-group-ingress --group-id <saludcita-web-sg> \
  --protocol tcp --port 80 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id <saludcita-web-sg> \
  --protocol tcp --port 22 --cidr <IP-admin>/32
```

## 9. Checklist de coincidencia con la consola

| Elemento | Valor esperado | ¿Coincide? |
|---|---|---|
| Región | `us-east-1` | ☐ |
| VPC | `10.0.0.0/16`, no la default | ☐ |
| Subred pública | `10.0.0.0/20` en `us-east-1a` | ☐ |
| Subred privada | `10.0.128.0/20` en `us-east-1a` | ☐ |
| `saludcita-rtb-public` | `0.0.0.0/0 → saludcita-igw` | ☐ |
| `saludcita-rtb-private` | Solo ruta `local` | ☐ |
| `saludcita-web-sg` | 80 desde `0.0.0.0/0`, 22 desde `/32` | ☐ |
| Puertos 3000, 5432 y 6379 abiertos a `0.0.0.0/0` | Ninguno | ☐ |
| EC2 | `t3.micro`, IP privada `10.0.0.10` y IP pública | ☐ |
| `docker compose ps` | Solo el proxy publica 80 | ☐ |
| PostgreSQL desde fuera | No responde | ☐ |
| Instancia al salir | `Stopped` | ☐ |
| Nombres de recursos | Prefijo `saludcita-` | ☐ |

## 10. Costo y decisiones

- **Una instancia `t3.micro`** cuesta ≈7,60 USD/mes; la IP pública ≈3,65 USD/mes
  y el disco de 10 GiB gp3 ≈0,80 USD/mes. Total ≈12 USD/mes encendida; detenida
  queda en ≈0,80 USD/mes (el disco), porque la IP pública se libera.
- **Sin NAT Gateway, ALB ni RDS en esta etapa.** El NAT Gateway cuesta ≈33
  USD/mes, el ALB ≈16 y RDS ≈56; rompen el techo de costo del curso. La base y la
  caché van en contenedor.
- **Compromiso:** una sola AZ y una sola instancia son un punto único de falla.
  El Hito 1 es la base del despliegue; la segmentación se evalúa en el Hito 2 y la
  base gestionada se cotiza para comparar costo y operación.
- **Base en contenedor frente a RDS:** el contenedor es más barato, pero los
  respaldos y las actualizaciones quedan a cargo del equipo. La subred privada ya
  está creada para mover la base a RDS más adelante.
- **TLS (RNF-04):** el despliegue del Hito 1 publica 80 para la demo. En
  producción se agrega 443 con certificado en Nginx y se redirige 80 → 443; es una
  regla más en `saludcita-web-sg`.
- **SSH:** se restringe a la IP del administrador. Si se quiere eliminar el 22,
  se usa SSM Session Manager y se cierra la regla.

## 11. Supuestos

- Una AZ y una instancia, igual que el despliegue del Hito 1.
- La IP del administrador es fija; si cambia, se actualiza la regla 22.
- El `docker-compose.yml` publica solo el 80 del proxy; la base y la caché quedan
  en la red interna.
- Si más adelante se agrega RDS o un ALB, la subred privada y la tabla de rutas ya
  están listas; solo se agregan los grupos de seguridad de la base y del ALB.
- Los identificadores (`vpc-*`, `subnet-*`, `sg-*`) se completan al crear los
  recursos; el plan fija nombres, rangos y reglas.
