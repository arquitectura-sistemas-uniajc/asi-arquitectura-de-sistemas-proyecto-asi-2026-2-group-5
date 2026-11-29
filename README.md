# ASI-2026-Repo SaludCita

**SaludCita** es un sistema de agendamiento de citas médicas para una red de consultorios. Resuelve un problema concreto: hoy las citas se piden por teléfono y hay duplicados, es decir, dos pacientes con el mismo médico en el mismo horario. El paciente consulta la disponibilidad, reserva, cancela, ve su historial y recibe un recordatorio, y la base de datos garantiza que un cupo no se asigne dos veces.

Proyecto del curso de Arquitectura de Sistemas (UNIAJC, grupo 641A).

## Integrantes

| Nombre | Usuario de GitHub |
|---|---|
| Cesar Andres Fernandez Leal | `[completar]` |
| Oswaldo Andres Cuello Victoria | `[completar]` |
| Jhan Carlos Ordoñez Olaya | `[completar]` |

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
| Red | pendiente (`red.drawio`) | [red.png](docs/arquitectura/red.png) |
| Despliegue | pendiente (`despliegue.drawio`) | pendiente (`despliegue.png`) |

### Decisiones de arquitectura (ADR)

Pendiente: los ADR irán en `docs/adr/` (`0001-…`, `0002-…`, `0003-…`) y se enlazarán aquí.
