# SaludCita · Manual de ejecución local y despliegue en AWS

**Arquitectura de Sistemas · UNIAJC · Grupo 2**
**Agendamiento de citas médicas.** Una cita, un paciente: nunca dos personas en el mismo turno.

Este paquete trae la aplicación base de su proyecto, ya construida: **frontend, API y base de datos**. En este curso no se califica cuánto código escriben, sino cómo despliegan, aíslan y operan el sistema. Ustedes no van a programar la aplicación: la van a **ejecutar, segmentar en red, desplegar en la nube y defender**.

Al terminar este manual tendrán:

1. La aplicación corriendo en su computador con Docker Compose.
2. La prueba de que la API y la base de datos **no son alcanzables desde afuera**.
3. La misma aplicación publicada en una instancia EC2 dentro de una VPC propia.
4. Los recursos de AWS eliminados y la evidencia de que quedaron en cero.

---

## 1. Qué hay en el paquete

```text
docker-compose.yml        el diagrama de despliegue, ejecutable
.env.example              plantilla de configuración (el .env real nunca se sube)
.gitignore
src/
  web/                    frontend: index.html, estilos.css, app.js
  api/                    API en Node.js + Express (Dockerfile multi-stage, usuario no root)
    src/index.js          endpoints
    src/dominio.json      textos y reglas del dominio de SaludCita
  db/init.sql             tablas y datos iniciales de SaludCita
infra/
  nginx/nginx.conf        proxy: sirve el frontend y reenvía /api/ a la API
  nube/user-data.sh       instala Docker en la instancia EC2
MANUAL.md                 este documento
```

### Qué muestra la aplicación

| Parte de la pantalla | Qué es en SaludCita |
|---|---|
| Tabla principal | Agendas: profesional, servicio y sede, especialidad y citas disponibles |
| Formulario | **Reservar cita**: se elige un elemento y se escribe paciente |
| Lista de la derecha | Las últimas citas guardadas en PostgreSQL |
| Indicador de la cabecera | Qué contenedor de la API respondió (se usa más adelante, con réplicas) |

### Endpoints de la API

| Método y ruta | Para qué |
|---|---|
| `GET /api/health` | Salud: la API y su conexión con la base |
| `GET /api/info` | Textos del dominio (el frontend se dibuja con ellos) |
| `GET /api/items` | Lectura frecuente: agendas |
| `GET /api/resumen` | Consulta de resumen (totales) |
| `GET /api/registros` | Últimas citas |
| `POST /api/registros` | Escritura crítica: reservar cita, dentro de una transacción |

## 2. La arquitectura de red

```text
            Internet / su navegador
                     |
                     |  puerto 8080 (local) o 80 (EC2)  <- el ÚNICO puerto publicado
                     v
   red "publica"  +--------------+
                  |    proxy     |  Nginx: sirve src/web y reenvía /api/
                  +--------------+
                     |
   red "aplicacion"  |  (internal: true, sin salida a internet)
                     v
                  +--------------+
                  |     api      |  Node.js, puerto 3000 SIN publicar
                  +--------------+
                     |
   red "datos"       |  (internal: true)
                     v
                  +--------------+
                  |      db      |  PostgreSQL 17, puerto 5432 SIN publicar, volumen "datos"
                  +--------------+
```

Las tres redes de Docker equivalen a las tres capas de subredes de una VPC: pública, privada de aplicación y privada de datos. El proxy no puede hablar con la base de datos: no comparten red.

---

## Parte A · Preparar el equipo (10 min)

1. Instale **Docker Desktop** y ábralo. Espere a que diga *Engine running*.
2. Use **Git Bash** (Windows) o la terminal (macOS/Linux) para todos los comandos.
3. Verifique:

```bash
docker --version
docker compose version
```

## Parte B · Integrarlo en el repositorio del grupo (10 min)

1. Actualice su repositorio y cree una rama. Nunca se trabaja sobre `main`:

```bash
git switch main
git pull
git switch -c feature/aplicacion-base
```

2. Confirme que la raíz del repositorio tiene `docker-compose.yml`, `.env.example`, `src/`, `infra/`, `docs/`, este `MANUAL.md` y el `README.md`.
3. Confirme que `.env` aparece en `.gitignore`. **El `.env` nunca se sube.**
4. Commit y pull request:

```bash
git add docker-compose.yml .env.example .gitignore src infra docs MANUAL.md README.md
git commit -m "feat: aplicacion base de SaludCita con red segmentada"
git push -u origin feature/aplicacion-base
```

Abran el pull request en GitHub y que otro integrante lo revise antes de fusionarlo.

Para cerrar el hito: el pull request se titula «Hito 1», lo aprueba otro integrante y se fusiona en `main`; la etiqueta `hito-1` queda sobre ese commit fusionado. Lo que no esté en `main` no está entregado.

## Parte C · Ejecutar en local (15 min)

1. Cree el archivo de configuración y cambie la clave:

```bash
cp .env.example .env
```

Abra `.env` y cambie `DB_PASSWORD` por una clave propia. Deje `PUERTO_WEB=8080`.

2. Construya y levante los tres contenedores:

```bash
docker compose up -d --build
```

La primera vez tarda unos minutos, porque descarga las imágenes de Node, Nginx y PostgreSQL.

3. Verifique que los tres estén arriba y **sanos**:

```bash
docker compose ps
```

Deben aparecer `proxy`, `api` y `db`. La API y la base deben decir `(healthy)`. En la instancia de EC2, esta misma salida se guarda como `docs/despliegue/compose-ps.png`.

4. Abra **http://localhost:8080**. Debe ver la página de SaludCita con los datos iniciales.
5. Use el formulario **Reservar cita** y compruebe que el registro aparece en la lista y que el total cambia.

> **Captura 1:** la página funcionando en `localhost:8080`, con al menos un registro hecho por ustedes.

## Parte D · Demostrar el aislamiento (15 min)

Esta es la parte que se califica. La aplicación funciona, pero la API y la base **no deben existir** para nadie fuera de su red.

```bash
# 1) A través del proxy: FUNCIONA
curl -i http://localhost:8080/api/health

# 2) Directo a la API desde su computador: FALLA (no hay puerto publicado)
curl -m 3 http://localhost:3000/api/health

# 3) ¿Docker publicó algún puerto de la API o de la base? NO
docker compose port api 3000
docker compose port db 5432

# 4) Desde DENTRO de la red de aplicación: el proxy sí llega a la API
docker compose exec proxy wget -qO- http://api:3000/api/health

# 5) El proxy NO llega a la base (no comparten red): FALLA
docker compose exec proxy nc -zv -w 3 db 5432

# 6) La API no tiene salida a internet (red interna): FALLA
docker compose exec api wget -qO- -T 5 https://example.com
```

Resultado esperado:

| Prueba | Resultado | Por qué |
|---|---|---|
| 1 | `200 OK` con `"estado":"ok"` | El proxy es el único punto publicado |
| 2 | `Failed to connect` | La API no tiene `ports` en el Compose |
| 3 | `:0` (o un error) | Ningún puerto publicado para `api` ni `db` |
| 4 | `{"estado":"ok",...}` | `proxy` y `api` comparten la red `aplicacion` |
| 5 | Falla al resolver o conectar `db` | `proxy` no está en la red `datos` |
| 6 | Falla | La red `aplicacion` es `internal: true`: no hay ruta hacia afuera |

> **Captura 2:** la terminal con las seis pruebas y sus resultados.

> Si en su computador ya corre otro PostgreSQL en el puerto 5432, la prueba 3 sigue siendo válida: lo que importa es que Docker no publica el de este proyecto.

## Parte E · Desplegar en AWS (45 min)

Todo se hace con el **usuario IAM** del integrante, nunca con el usuario raíz. Región del despliegue: `us-east-2` (Ohio), la región en la que el equipo creó la VPC. El plan de red y la cotización de costos se hicieron para `us-east-1` (N. Virginia); la diferencia está anotada en `docs/despliegue.md`. Etiquete **todo** con `Proyecto = saludcita` y `Owner = <su usuario>`.

### E1. La VPC: su red privada en la nube

1. Consola → **VPC** → *Create VPC* → **VPC and more**.
2. Configure:

| Campo | Valor |
|---|---|
| Name tag auto-generation | `saludcita` |
| IPv4 CIDR block | `10.0.0.0/16` |
| Number of Availability Zones | 1 |
| Number of public subnets | 1 |
| Number of private subnets | 1 |
| Customize subnets CIDR blocks | pública `10.0.0.0/20`, privada `10.0.128.0/20` |
| NAT gateways | **None** (cobra por hora; hoy no se necesita) |
| VPC endpoints | None (el asistente puede proponer un *S3 Gateway*; es gratuito y no estorba, pero no se necesita) |

3. *Create VPC*. El asistente crea la VPC, las dos subredes, el **Internet Gateway** y las **tablas de rutas**.
4. Abra la tabla de rutas de la subred pública y busque la ruta `0.0.0.0/0 → igw-…`. **Esa ruta es lo que hace pública a la subred.** La tabla de la privada no la tiene.
5. El asistente nombra los recursos solo, a partir de `saludcita` (por ejemplo `saludcita-subnet-public1-us-east-2a`, `saludcita-rtb-public` y `saludcita-igw`). Deje esos nombres y úselos tal cual en `docs/despliegue.md`.

> **Captura 3:** el mapa de recursos de la VPC (pestaña *Resource map*). Se guarda como `docs/despliegue/resource-map.png`.

### E2. El grupo de seguridad: qué puertos se abren

EC2 → **Security Groups** → *Create security group*:

| Campo | Valor |
|---|---|
| Name | `saludcita-web-sg` |
| VPC | la VPC `saludcita-vpc` |

Reglas de entrada:

| Tipo | Puerto | Origen | Justificación |
|---|---|---|---|
| HTTP | 80 | `0.0.0.0/0` | Los usuarios entran a la aplicación |
| SSH | 22 | **My IP** | Solo su equipo administra el servidor |

**No abra 3000 ni 5432.** Si la base de datos no tiene regla, no existe para internet, aunque alguien conozca la clave.

### E3. La llave y la instancia

1. EC2 → **Key pairs** → *Create key pair*: nombre `kp-saludcita`, tipo RSA, formato `.pem`. Guárdela fuera del repositorio.
2. EC2 → **Launch instance**:

| Campo | Valor |
|---|---|
| Name | `saludcita-web` |
| AMI | Ubuntu Server 24.04 LTS |
| Instance type | `t3.micro` (o el que el plan gratuito marque como elegible) |
| Key pair | `kp-saludcita` |
| Network settings → Edit | VPC `saludcita-vpc`, subred **pública**, *Auto-assign public IP*: **Enable**, grupo `saludcita-web-sg` |
| Advanced network configuration → Primary IP | `10.0.0.10`, la del plan de red (opcional) |
| Storage | 10 GiB gp3 |
| Advanced details → User data | pegue el contenido de `infra/nube/user-data.sh` |

3. *Launch instance* y espere a que diga *Running* y *2/2 checks passed*. Copie la **IPv4 pública**.

### E4. Copiar el proyecto al servidor

Desde la raíz del repositorio, en Git Bash (cambie `IP` y la ruta de la llave):

```bash
tar -czf app.tgz docker-compose.yml .env.example src infra
scp -i ~/kp-saludcita.pem app.tgz ubuntu@IP:~
ssh -i ~/kp-saludcita.pem ubuntu@IP
```

Si `ssh` dice *Permissions are too open*, ejecute `chmod 400 ~/kp-saludcita.pem`. Si la red de la universidad bloquea el puerto 22, use **EC2 Instance Connect** desde la consola y copie los archivos con `git clone`.

### E5. Levantar la aplicación en EC2

Ya dentro del servidor:

```bash
docker --version                 # si dice "command not found", espere 1 minuto: user data sigue instalando
mkdir -p saludcita && tar -xzf app.tgz -C saludcita && cd saludcita
cp .env.example .env
nano .env                        # DB_PASSWORD=<otra clave>   PUERTO_WEB=80
docker compose up -d --build
docker compose ps
```

Abra en el navegador **http://IP-PUBLICA**. Es la misma aplicación, con la misma imagen y el mismo Compose que en su computador.

> **Captura 4:** la aplicación funcionando con la IP pública en la barra de direcciones.

### E6. Probar el aislamiento en la nube

Desde **su computador** (no desde el servidor):

```bash
curl -i http://IP-PUBLICA/api/health          # 200: entra por el proxy
curl -m 5 http://IP-PUBLICA:3000/api/health   # falla: sin regla y sin puerto publicado
curl -m 5 telnet://IP-PUBLICA:5432            # falla: la base no existe para internet
```

En PowerShell también sirve `Test-NetConnection IP-PUBLICA -Port 5432` (debe decir `TcpTestSucceeded : False`).

Hay **dos barreras**: el grupo de seguridad no abre el puerto, y Docker tampoco lo publica. Expliquen en el informe qué pasaría si se quitara solo una de las dos.

> **Captura 5:** las tres pruebas desde su computador, una por archivo: `docs/despliegue/prueba-health.png` (con la IP visible), `docs/despliegue/prueba-3000.png` y `docs/despliegue/prueba-5432.png`.

## Parte F · Detener la instancia (10 min, obligatorio)

Una instancia encendida sigue cobrando. Para la entrega la instancia debe quedar **detenida, no terminada**, y la VPC debe seguir existiendo: el sistema se vuelve a encender para presentarlo.

1. EC2 → *Instances* → seleccione `saludcita-web` → **Instance state → Stop instance**. No use *Terminate*: terminar borra la instancia y su disco.
2. Espere a que diga *Stopped*. La VPC, las subredes, el grupo de seguridad y el par de llaves se conservan.
3. Compruebe que se puede volver a encender: *Start instance*, abra la aplicación con la **IP pública nueva** (cambia cada vez que se reinicia la instancia) y deténgala otra vez.
4. Anote cuánto lleva gastado la cuenta (*Billing → Bills*).

> **Captura 6:** el panel de EC2 con la instancia en estado *Stopped*. Se guarda como `docs/despliegue/stopped.png`.

Costo de referencia (`docs/arquitectura/red.md`): ≈ 12 USD al mes con la instancia encendida (`t3.micro` ≈ 7,60 + IP pública ≈ 3,65 + disco ≈ 0,80); detenida queda en ≈ 0,80 USD al mes, porque la IP pública se libera.

Cuando el sistema ya no se necesite, se elimina todo para no dejar recursos olvidados: *Instance state → Terminate*, y después VPC → *Your VPCs* → `saludcita-vpc` → **Actions → Delete VPC**.

## Parte G · Apagar en local

```bash
docker compose down        # apaga y borra contenedores; los datos quedan en el volumen
docker compose down -v     # además borra el volumen: la base vuelve a los datos iniciales
```

`down -v` borra la base de datos. En producción, esa letra es un incidente.

---

## Evidencias para entregar

Las capturas viven en `docs/despliegue/` y se enlazan desde `docs/despliegue.md`, que es donde las busca el revisor:

| Archivo | Qué debe mostrar |
|---|---|
| `resource-map.png` | El mapa de recursos de la VPC |
| `compose-ps.png` | `docker compose ps` en la instancia |
| `prueba-health.png` | `curl http://IP/api/health` con 200 y la IP visible |
| `prueba-3000.png` | `curl IP:3000` con timeout |
| `prueba-5432.png` | `Test-NetConnection IP -Port 5432` con `False` |
| `stopped.png` | La instancia detenida (no terminada) |

Además, la tabla de reglas del grupo de seguridad con la justificación de cada regla va en `docs/despliegue.md`. Las capturas 1, 2 y 4 de este manual (aplicación en local, seis pruebas locales y aplicación en la IP pública) son de apoyo; si las guardan, también van en `docs/despliegue/`.

## Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `Defina DB_PASSWORD en el archivo .env` | No existe el `.env`. Ejecute `cp .env.example .env` |
| `port is already allocated` en 8080 | Otro programa usa el puerto. Cambie `PUERTO_WEB=8081` en `.env` y abra `localhost:8081` |
| La página dice "La API no responde" | `docker compose ps`: la API debe estar `healthy`. Revise `docker compose logs api` |
| `api` queda `unhealthy` | Casi siempre la clave: cambió `DB_PASSWORD` después del primer arranque. Ejecute `docker compose down -v` y vuelva a levantar |
| Los datos no cambian aunque edité `init.sql` | `init.sql` solo corre con el volumen vacío. `docker compose down -v` y `up -d` |
| La IP pública no abre | Revise que el grupo de seguridad tenga HTTP 80, que la subred sea la pública y que `PUERTO_WEB=80` en el `.env` del servidor |
| `ssh: connect … timed out` | La regla SSH quedó con otra IP (cambió de red). Edite la regla a *My IP* otra vez |
| `docker: command not found` en EC2 | El user data aún instala Docker. Espere y vuelva a entrar; o ejecute el contenido de `infra/nube/user-data.sh` con `sudo bash` |
| `permission denied … docker.sock` | Salga y vuelva a entrar por SSH (el grupo `docker` se aplica al iniciar sesión) |

## Para la siguiente

Esta aplicación es la base sobre la que se construye el resto del semestre: caché, réplicas detrás del proxy, respaldo de la base, observabilidad y pruebas de carga. La red que segmentan hoy es la que se audita en la revisión del sistema funcionando.
