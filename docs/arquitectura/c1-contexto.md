# C1 — Contexto

SaludCita es el sistema que permite a pacientes, médicos y personal
administrativo consultar disponibilidad, reservar, cancelar y recordar citas. El
diagrama muestra quién usa el sistema y qué servicio externo participa.

[Fuente draw.io](c1-contexto.drawio) · [PNG](c1-contexto.png)

![C1 — Contexto de SaludCita](c1-contexto.png)

## Actores y sistemas

| Elemento | Tipo | Qué hace |
|---|---|---|
| Paciente | Persona | Consulta disponibilidad, agenda y cancela citas. |
| Médicos | Persona | Define su agenda y consulta su agenda y el historial de sus pacientes. |
| Personal administrativo | Persona | Gestiona agendas, reprograma citas, envía recordatorios y audita. |
| Servicio de mensajería/correo | Sistema externo | Envía los recordatorios por correo. |
| SaludCita | Sistema | Agenda citas, controla la disponibilidad y dispara los recordatorios. |

## Relaciones

| Origen → Destino | Qué viaja |
|---|---|
| Paciente → SaludCita | Consulta, agenda y cancela citas. |
| Médicos → SaludCita | Define su agenda, consulta agenda e historial de pacientes. |
| Personal administrativo → SaludCita | Gestiona agendas, reprograma, envía recordatorios, audita. |
| Servicio de mensajería/correo → SaludCita | Enviar recordatorio. |
