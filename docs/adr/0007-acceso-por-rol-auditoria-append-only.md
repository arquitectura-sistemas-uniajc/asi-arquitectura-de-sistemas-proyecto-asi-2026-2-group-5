# ADR-0007: Acceso por rol y relación, y auditoría append-only

- **Estado:** Aceptado
- **Fecha:** 24 de noviembre de 2026
- **RNF que atiende:** RNF-04, RNF-05

## Contexto

Los datos de salud son sensibles y la Ley 1581 de 2012 los trata como tales. El volumen de auditoría es pequeño: 226.000 peticiones al mes × 200 B ≈ 45 MB/mes, unos 0,5 GB al año (hoja, punto 3 y S-06).

## Decisión

Dos reglas.

*Acceso por rol y por relación.* Los permisos se evalúan en el servidor en cada petición, sin cachear (ADR-0005):

| Rol | Qué puede ver |
| --- | --- |
| Paciente | Solo sus propias citas e historial |
| Médico | Las citas de su agenda y los datos del paciente que atiende; no basta el rol, se exige la relación médico-paciente |
| Administrativo | Agendas con datos mínimos del paciente (nombre, contacto, documento), sin motivo de consulta; ver más exige una acción explícita y registrada |
| Administrador del sistema | Configuración y usuarios; sin acceso a datos de pacientes por defecto |

La cita (cuándo y con quién) se separa del contenido clínico, y el sistema de agendamiento no almacena este último.

*Auditoría.* Cada lectura y escritura de datos de pacientes genera una entrada con usuario, rol, paciente afectado (su ID, no sus datos), acción, recurso, fecha-hora, IP o dispositivo y resultado (permitido o denegado). Se guarda en una tabla `auditoria` de un esquema separado, donde el usuario de la aplicación solo puede insertar (sin UPDATE ni DELETE, con un trigger que los bloquea). Retención: 12 meses. Se revisan alertas por patrones, como un administrativo que consulta cientos de historiales o accesos fuera de horario.

## Alternativas descartadas

- **CloudWatch Logs o S3 con Object Lock:** más inmutable, pero agrega costo y complejidad; queda como endurecimiento posterior.
- **Logs de aplicación sin tabla:** no permiten responder en segundos "¿quién vio el historial de este paciente en los últimos 90 días?".
- **Guardar datos clínicos en el sistema:** amplía la superficie de riesgo sin necesidad para agendar.

## Consecuencias

- La auditoría se consulta con SQL y cabe en los 20 GB reservados (≈ 0,5 GB al año).
- Quien tenga credenciales de propietario de la base de datos podría alterar la tabla. Se mitiga limitando esas credenciales, y una mejora sin costo en la cotización actual sería exportar la auditoría a un almacén versionado.
- Auditar lecturas agrega una escritura por petición: la prueba de carga de S-09 debe incluirla.

## Evento de reversión

[completar: condición medible que haría reabrir esta decisión; el equipo la define]
