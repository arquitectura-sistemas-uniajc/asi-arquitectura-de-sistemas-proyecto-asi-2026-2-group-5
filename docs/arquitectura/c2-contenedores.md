# C2 — Contenedores

Vista de contenedores: los portales, la API, el worker, la cola, la caché, la base
de datos y el servicio de mensajería. El límite del sistema encierra los
contenedores que el equipo construye y opera.

[Fuente draw.io](c2-contenedores.drawio) · [PNG](c2-contenedores.png)

![C2 — Contenedores de SaludCita](c2-contenedores.png)

## Actores

| Actor | Descripción |
|---|---|
| Paciente | Consulta, agenda y cancela sus citas. |
| Personal administrativo | Gestiona agendas, reprograma citas y audita. |
| Médico | Define su agenda y consulta el historial de sus pacientes. |

## Contenedores

| Contenedor | Tecnología | Responsabilidad |
|---|---|---|
| Aplicación Web / Portal del Paciente | SPA o Server-Side | Permite a los pacientes agendar y cancelar citas. |
| Panel de Administración | Aplicación web | Permite al personal gestionar agendas y auditar. |
| Portal Médico / App Móvil | Aplicación | Permite a los médicos definir su agenda y ver el historial. |
| API de Gestión de Citas (Backend) | Servicio API | Lógica de negocio, validaciones y seguridad. |
| Servicio de Recordatorios | Worker / microservicio | Procesa eventos y dispara recordatorios. |
| Cola de Eventos | Broker de mensajes | Desacopla la reserva del envío de recordatorios. |
| Caché de Lectura | Redis | Catálogo, plantillas y vista de disponibilidad. |
| Base de Datos de Citas y Usuarios | Base de datos relacional | Almacena citas, perfiles y auditoría. |

## Sistemas externos

| Sistema | Responsabilidad |
|---|---|
| Servicio de Mensajería / Correo | Envía los correos electrónicos de recordatorio. |

## Relaciones

| Origen → Destino | Qué viaja | Protocolo |
|---|---|---|
| Paciente → Aplicación Web | Consulta, agenda y cancela citas | HTTPS |
| Personal administrativo → Panel de Administración | Gestiona agendas, reprograma, audita | HTTPS |
| Médico → Portal Médico | Define agenda, consulta historial | HTTPS |
| Aplicación Web → API | Envía solicitudes | JSON/HTTPS |
| Panel de Administración → API | Envía solicitudes de gestión | JSON/HTTPS |
| Portal Médico → API | Envía solicitudes clínicas | JSON/HTTPS |
| API → Cola de Eventos | Publica evento `cita.creada` / `cita.cancelada` | Evento |
| API → Caché de Lectura | Lee y escribe caché | Redis |
| API → Base de Datos | Lee y escribe datos | SQL/TCP |
| Cola de Eventos → Servicio de Recordatorios | Entrega evento | Evento |
| Servicio de Recordatorios → Base de Datos | Actualiza estado de envío | SQL/TCP |
| Servicio de Recordatorios → Mensajería / Correo | Solicita envío de mensaje | API/HTTPS |
