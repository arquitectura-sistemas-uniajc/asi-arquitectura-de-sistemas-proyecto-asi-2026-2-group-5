# SaludCita — Agendamiento de citas médicas

## El caso

**El problema.** Una red de consultorios necesita agendar citas evitando que dos
pacientes reserven el mismo horario con el mismo médico. Hoy lo hacen por
teléfono y hay duplicados constantes.

**Usuarios.** Pacientes, médicos, personal administrativo.

**Funcionalidad mínima.** Consultar disponibilidad. Reservar una cita. Cancelar. Ver historial de citas. Enviar recordatorio.

**Sistemas externos probables.** Servicio de mensajería o correo para recordatorios.

**El reto arquitectónico.** La condición de carrera en la reserva: dos pacientes
pidiendo el mismo cupo en el mismo instante. Es el mejor caso del semestre para
entender consistencia y por qué la caché es peligrosa en escrituras.

**Preguntas que deberán responder.**

- ¿Bloqueo optimista o pesimista? ¿Qué pasa con el que pierde la carrera?
- ¿Qué se cachea y qué jamás se cachea en este sistema?
- Los datos de salud son sensibles. ¿Quién puede ver qué, y cómo se audita quién consultó qué?

Las respuestas a estas preguntas están en el [análisis y requisitos](../contexto.md).

## Diagramas C4

| Nivel | Qué muestra | Fuente editable | Markdown | Imagen |
|---|---|---|---|---|
| 1 — Contexto | El sistema SaludCita, sus actores y el servicio de mensajería externo. | [c1-contexto.drawio](c1-contexto.drawio) | [c1-contexto.md](c1-contexto.md) | [PNG](c1-contexto.png) |
| 2 — Contenedores | Portales, API, worker, cola de eventos, caché, base de datos y mensajería. | [c2-contenedores.drawio](c2-contenedores.drawio) | [c2-contenedores.md](c2-contenedores.md) | [PNG](c2-contenedores.png) |
| 3 — Componentes | Descomposición del contenedor API: enrutamiento, seguridad, citas, reserva, disponibilidad, catálogo, auditoría y outbox. | [c3-componentes.drawio](c3-componentes.drawio) | [c3-componentes.md](c3-componentes.md) | [PNG](c3-componentes.png) |

Los diagramas C4 se editan en draw.io: cada nivel tiene su `.drawio` y su `.png`
exportado con la opción **Include a copy of my diagram**, así que la imagen también
se puede abrir y editar. Los `.md` describen los actores, contenedores,
componentes y relaciones de cada nivel.

El plan de red se entrega como imagen (`red.png`) y sus tablas de reglas viven en
`red.md`.

## Plan de red (AWS)

| Documento | Contenido |
|---|---|
| [red.md](red.md) | VPC `10.0.0.0/16`, subred pública `10.0.0.0/20` y privada `10.0.128.0/20`, rutas, grupo de seguridad y la regla justificada de cada comunicación. |
| [red.png](red.png) | Diagrama de topología: IGW, EC2 con Docker (proxy, API, worker, DB y Redis) y subred privada reservada. |

La base de datos corre como contenedor sin puerto publicado y sin regla en el
grupo de seguridad; la subred privada queda reservada para separarla más adelante.

## Decisiones clave reflejadas en los diagramas

- **Reserva con bloqueo optimista.** El cupo se decide con un `INSERT` protegido
  por una restricción `UNIQUE (médico, franja)`; el que pierde la carrera recibe
  un conflicto y alternativas, no una espera.
- **La caché nunca decide una escritura.** Redis solo sirve catálogo, plantillas
  y la vista de disponibilidad para navegar; la verificación final va contra la
  base de datos.
- **Recordatorios desacoplados.** La API publica `cita.creada` / `cita.cancelada`
  en una cola; si el worker o la mensajería fallan, el evento queda persistido
  (outbox) y se reintenta.
- **Datos de salud con acceso por rol y auditoría.** Cada consulta o cambio
  queda registrado con usuario, hora, acción y resultado.
