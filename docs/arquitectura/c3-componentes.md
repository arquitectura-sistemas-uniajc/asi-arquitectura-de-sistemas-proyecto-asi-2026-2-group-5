# C3 — Componentes

Descomposición del contenedor **API de Gestión de Citas**: el enrutamiento, la
seguridad, el dominio de citas, las consultas, la auditoría y el outbox. El
diagrama muestra también los contenedores de apoyo con los que habla la API.

[Fuente draw.io](c3-componentes.drawio) · [PNG](c3-componentes.png)

![C3 — Componentes del API de SaludCita](c3-componentes.png)

## Actores

| Actor | Descripción |
|---|---|
| Paciente | Consulta, agenda y cancela sus citas. |
| Personal administrativo | Gestiona agendas, reprograma citas y audita. |
| Médico | Define su agenda y consulta el historial de sus pacientes. |

## Contenedores cliente

| Contenedor | Tecnología |
|---|---|
| Aplicación Web / Portal del Paciente | SPA |
| Panel de Administración | Aplicación web |
| Portal Médico / App Móvil | Aplicación |

## Componentes del API

| Componente | Tipo | Responsabilidad |
|---|---|---|
| API Gateway / Enrutador | API REST | Expone endpoints, valida JWT, limita peticiones y enruta. |
| Gestor de Citas | Dominio | Crea, reprograma y cancela; aplica reglas de negocio. |
| Servicio de Disponibilidad | Consulta | Calcula cupos libres; la vista se cachea, la decisión no. |
| Servicio de Catálogo | Consulta | Médicos, especialidades, consultorios y plantillas. |
| Autenticación y Autorización | Seguridad | Valida identidad y aplica permisos por rol. |
| Servicio de Reserva | Dominio | Transacción con bloqueo optimista y restricción `UNIQUE (médico, franja)`. |
| Publicador de Eventos (Outbox) | Mensajería | Publica `cita.creada` y `cita.cancelada`. |
| Servicio de Auditoría | Transversal | Registra quién consultó o modificó qué, cuándo y con qué resultado. |

## Contenedores de apoyo

| Contenedor | Tecnología | Responsabilidad |
|---|---|---|
| Base de Datos de Citas y Usuarios | BD relacional | Citas, perfiles, plantillas y log de auditoría. |
| Caché de Lectura | Redis | Catálogo, plantillas y vista de disponibilidad. |
| Cola de Eventos | Broker de mensajes | Desacopla la reserva del envío. |
| Servicio de Recordatorios | Worker / cola (externo al API) | Consume eventos y envía recordatorios. |

## Relaciones

| Origen → Destino | Qué viaja | Protocolo |
|---|---|---|
| Paciente → Aplicación Web | Consulta, agenda y cancela | HTTPS |
| Personal administrativo → Panel de Administración | Gestiona agendas, reprograma, audita | HTTPS |
| Médico → Portal Médico | Define agenda, consulta historial | HTTPS |
| Aplicación Web → API Gateway | Solicitudes | JSON/HTTPS |
| Panel de Administración → API Gateway | Solicitudes de gestión | JSON/HTTPS |
| Portal Médico → API Gateway | Solicitudes clínicas | JSON/HTTPS |
| API Gateway → Gestor de Citas | Enruta `/citas` | HTTP |
| API Gateway → Servicio de Disponibilidad | Enruta `/disponibilidad` | HTTP |
| API Gateway → Servicio de Catálogo | Enruta `/catalogo` | HTTP |
| API Gateway → Autenticación | Valida token y rol | JWT |
| Gestor de Citas → Servicio de Reserva | Solicita reserva | Transacción |
| Servicio de Reserva → Base de Datos | `INSERT` de la cita y decisión del cupo | SQL / `UNIQUE` |
| Gestor de Citas → Base de Datos | Lee y actualiza citas | SQL |
| Gestor de Citas → Outbox | Emite evento | — |
| Gestor de Citas → Auditoría | Registra cambio | — |
| Servicio de Disponibilidad → Caché | Lee vista de disponibilidad | Redis |
| Servicio de Disponibilidad → Base de Datos | Consulta citas confirmadas | SQL |
| Servicio de Catálogo → Caché | Lee catálogo y plantillas | Redis |
| Servicio de Catálogo → Base de Datos | Lee y escribe | SQL |
| Autenticación → Auditoría | Registra intento de acceso | — |
| API Gateway → Auditoría | Registra acceso | — |
| Auditoría → Base de Datos | `INSERT` del log | SQL |
| Outbox → Base de Datos | Persiste evento | SQL |
| Outbox → Cola de Eventos | Publica `cita.creada` / `cita.cancelada` | Evento |
| Cola de Eventos → Servicio de Recordatorios | Entrega evento | Evento |
| Servicio de Recordatorios → Base de Datos | Actualiza estado de envío | SQL |
