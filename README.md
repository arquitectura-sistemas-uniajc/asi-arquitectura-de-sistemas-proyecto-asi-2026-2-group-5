# ASI-2026-Repo SaludCita

**SaludCita** es un sistema de agendamiento de citas médicas para una red de consultorios. Resuelve un problema concreto: hoy las citas se piden por teléfono y hay duplicados, es decir, dos pacientes con el mismo médico en el mismo horario. El paciente consulta la disponibilidad, reserva, cancela, ve su historial y recibe un recordatorio, y la base de datos garantiza que un cupo no se asigne dos veces.

Proyecto del curso de Arquitectura de Sistemas (UNIAJC, grupo 641A).

## Integrantes

| Nombre | Usuario de GitHub |
|---|---|
| Cesar Andres Fernandez Leal | `cfernandezuniajc` |
| Oswaldo Andres Cuello Victoria | `OCuello-Uniaja` |
| Jhan Carlos Ordoñez Olaya | `jcordonezo` |

## Cómo ejecutarlo

Con Docker Desktop abierto:

```bash
cp .env.example .env      # y cambie DB_PASSWORD
docker compose up -d --build
```

La aplicación queda en http://localhost:8080. El paso a paso, las pruebas de aislamiento de red y el despliegue en AWS están en [MANUAL.md](MANUAL.md).

## Documentación

| Documento | Contenido |
|---|---|
| [docs/rnf.md](docs/rnf.md) | Requerimientos no funcionales (RNF-01 a RNF-08) |
| [docs/contexto.md](docs/contexto.md) | Análisis y requisitos del caso |
| [docs/arquitectura/readme.md](docs/arquitectura/readme.md) | El caso, los diagramas C4 y las decisiones clave |
| [docs/arquitectura/red.md](docs/arquitectura/red.md) | Plan de red en AWS: VPC, subredes, rutas y la regla justificada de cada comunicación |
| [docs/despliegue.md](docs/despliegue.md) | Evidencia del despliegue en AWS |

### Diagramas (draw.io)

| Diagrama | Fuente editable | Imagen |
|---|---|---|
| C1 · Contexto | [c1-contexto.drawio](docs/arquitectura/c1-contexto.drawio) | [c1-contexto.png](docs/arquitectura/c1-contexto.png) |
| C2 · Contenedores | [c2-contenedores.drawio](docs/arquitectura/c2-contenedores.drawio) | [c2-contenedores.png](docs/arquitectura/c2-contenedores.png) |
| C3 · Componentes de la API | [c3-componentes.drawio](docs/arquitectura/c3-componentes.drawio) | [c3-componentes.png](docs/arquitectura/c3-componentes.png) |
| Red | [red.drawio](docs/arquitectura/red.drawio) | [red.png](docs/arquitectura/red.png) |
| Despliegue | [despliegue.drawio](docs/arquitectura/despliegue.drawio) | [despliegue.png](docs/arquitectura/despliegue.png) |

### Decisiones de arquitectura (ADR)

| ADR | Decisión |
|---|---|
| [0001](docs/adr/0001-bloqueo-optimista-restriccion-unica.md) | Bloqueo optimista con restricción única (el reto del proyecto) |
| [0002](docs/adr/0002-postgresql-gestionado-rds.md) | PostgreSQL gestionado (RDS) como fuente de verdad |
| [0003](docs/adr/0003-dos-instancias-balanceador.md) | Dos instancias de aplicación detrás de un balanceador |
| [0004](docs/adr/0004-techo-100-usd-recotizar-rds.md) | Techo de 100 USD y re-cotización de RDS |
| [0005](docs/adr/0005-cache-en-memoria.md) | Caché en memoria solo para datos tolerantes |
| [0006](docs/adr/0006-recordatorios-outbox-ses.md) | Recordatorios asíncronos con outbox y SES |
| [0007](docs/adr/0007-acceso-por-rol-auditoria-append-only.md) | Acceso por rol y auditoría append-only |
| [0008](docs/adr/0008-region-us-east-1.md) | Región us-east-1 |
