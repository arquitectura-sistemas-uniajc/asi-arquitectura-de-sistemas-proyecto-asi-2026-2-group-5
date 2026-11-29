# Requerimientos no funcionales — SaludCita

Cada requerimiento tiene cinco partes: **atributo**, **métrica**, **umbral numérico**, **condición de carga** y **cómo se verifica**. La carga de referencia sale de la hoja de estimación: 25 usuarios concurrentes en la franja pico (≈ 2 peticiones por segundo) y ≈ 17.600 citas al mes.

| ID | Atributo | Resumen |
|---|---|---|
| RNF-01 | Rendimiento | p95 ≤ 0,5 s con 25 usuarios concurrentes |
| RNF-02 | Disponibilidad y recuperación | 99,5 % mensual, RTO ≤ 4 h, RPO ≤ 24 h |
| RNF-03 | Consistencia | 0 citas duplicadas |
| RNF-04 | Seguridad y privacidad | 100 % TLS y acceso por rol y relación |
| RNF-05 | Auditoría | 100 % de accesos registrados, retención de 12 meses |
| RNF-06 | Costo | ≤ 100 USD al mes |
| RNF-07 | Mensajería | Reservar nunca depende del envío del recordatorio |
| RNF-08 | Observabilidad | Alarma en ≤ 5 min ante un 5xx o un mensaje fallido |

## RNF-01 · Rendimiento

> El sistema soporta 25 usuarios concurrentes en la franja pico, con el 95 % de las respuestas en 0,5 s o menos.

- **Atributo:** rendimiento (tiempo de respuesta).
- **Métrica:** percentil 95 del tiempo de respuesta de la API al consultar disponibilidad y al reservar.
- **Umbral:** p95 ≤ 0,5 s.
- **Condición de carga:** 25 usuarios concurrentes en la franja pico (≈ 2 peticiones por segundo).
- **Cómo se verifica:** prueba de carga con 25 usuarios virtuales simultáneos contra la instancia desplegada, repitiendo consulta de disponibilidad y reserva. Se calcula el p95 de los tiempos de respuesta y se compara con 0,5 s. La prueba se hace desde Colombia, porque la latencia de red cuenta.

## RNF-02 · Disponibilidad y recuperación (RTO y RPO)

> 99,5 % mensual en horario de atención (6 a. m. a 8 p. m.). La capa de aplicación no tiene punto único de falla. La base de datos tiene respaldo diario y recuperación en 4 h o menos.

- **Atributo:** disponibilidad y recuperación ante desastres.
- **Métrica:**
  - Disponibilidad mensual dentro del horario de atención.
  - **RTO:** tiempo para restaurar el servicio tras perder la base de datos.
  - **RPO:** antigüedad máxima de los datos que se pueden perder.
- **Umbral:**
  - Disponibilidad ≥ 99,5 % (≈ 2,1 h de caída máxima al mes: 14 h × 30 días × 0,5 %).
  - **RTO ≤ 4 h.**
  - **RPO ≤ 24 h** (respaldo diario).
  - Al menos 2 instancias de aplicación, para que la caída de una no corte el servicio.
- **Condición de carga:** horario de atención con 25 usuarios concurrentes; falla de una instancia de aplicación o pérdida de la base de datos.
- **Cómo se verifica:**
  - Disponibilidad: sondeo periódico de `/api/health` durante el mes y cálculo del porcentaje de respuestas correctas dentro del horario.
  - Punto único de falla: apagar una instancia de aplicación y comprobar que la otra atiende.
  - RTO y RPO: simulacro de restauración desde el respaldo, midiendo el tiempo total y la antigüedad del último dato recuperado.

## RNF-03 · Consistencia

> Cero citas duplicadas para el mismo médico y horario; lo garantiza la base de datos con una restricción única.

- **Atributo:** consistencia de los datos.
- **Métrica:** número de citas activas con el mismo médico y la misma fecha-hora de inicio.
- **Umbral:** 0 duplicados.
- **Condición de carga:** 25 solicitudes simultáneas por el mismo cupo (los usuarios del pico). Resultado esperado: exactamente 1 éxito y 24 respuestas de conflicto (409).
- **Cómo se verifica:** prueba de concurrencia que lanza las 25 solicitudes al mismo tiempo, y una consulta SQL que agrupa por médico y fecha-hora y busca grupos con más de una cita activa. El resultado debe estar vacío.

## RNF-04 · Seguridad y privacidad

> TLS en tránsito, cifrado en reposo, acceso por rol y relación médico-paciente, conforme a la Ley 1581 de 2012.

- **Atributo:** seguridad y privacidad de los datos de salud.
- **Métrica:**
  - Porcentaje de conexiones externas cifradas con TLS.
  - Número de respuestas con datos de un paciente entregadas a quien no tiene el rol y la relación requeridos.
  - Cifrado en reposo activo en el almacenamiento de datos.
- **Umbral:** 100 % de las conexiones externas con TLS; 0 respuestas con datos a usuarios sin rol y relación; cifrado en reposo activo.
- **Condición de carga:** 25 usuarios concurrentes, con los cuatro roles (paciente, médico, administrativo, administrador del sistema).
- **Cómo se verifica:**
  - Comprobar que el acceso por HTTP se rechaza o se redirige a HTTPS y que el certificado es válido.
  - Pruebas de autorización por rol: un paciente pide la cita de otro, un médico pide un paciente que no atiende y un administrador del sistema pide datos de pacientes. Todos deben dar 403.
  - Confirmar en la consola de AWS que el almacenamiento tiene el cifrado activado.

## RNF-05 · Auditoría

> Registro inmutable de cada lectura y escritura de datos de pacientes, con retención de 12 meses.

- **Atributo:** auditoría y trazabilidad.
- **Métrica:**
  - Porcentaje de lecturas y escrituras de datos de pacientes con entrada de auditoría.
  - Número de entradas que el usuario de la aplicación puede modificar o borrar.
  - Meses de retención.
- **Umbral:** 100 % registrado; 0 entradas modificables o borrables; retención ≥ 12 meses.
- **Condición de carga:** 25 usuarios concurrentes, sin pérdida de entradas bajo carga.
- **Cómo se verifica:** ejecutar N operaciones sobre datos de pacientes y contar que existan N entradas, cada una con usuario, rol, paciente, acción, fecha-hora y resultado. Intentar un `UPDATE` y un `DELETE` sobre la tabla de auditoría con el usuario de la aplicación: ambos deben fallar. Revisar que no exista ninguna tarea que borre entradas con menos de 12 meses.

## RNF-06 · Costo

> La infraestructura no supera 100 USD al mes en operación.

- **Atributo:** costo.
- **Métrica:** costo mensual de la infraestructura en operación, en USD.
- **Umbral:** ≤ 100 USD al mes.
- **Condición de carga:** operación continua con la carga de referencia (25 usuarios concurrentes en el pico, ≈ 17.600 citas al mes).
- **Cómo se verifica:** cotización en la calculadora de precios de AWS comparada con el gasto real en la consola de facturación de AWS. Si la cotización supera el umbral, se registra la decisión en un ADR (ver ADR-0004).

## RNF-07 · Mensajería

> Los recordatorios son asíncronos y con reintentos; su falla no bloquea reservar ni cancelar.

- **Atributo:** tolerancia a fallas de la mensajería.
- **Métrica:**
  - Número de reservas o cancelaciones bloqueadas o fallidas por una falla del servicio de mensajería.
  - Reintentos de envío ante un fallo.
  - Retraso de un recordatorio respecto de su hora programada.
- **Umbral:** 0 reservas o cancelaciones bloqueadas; hasta 3 reintentos con espera creciente (1, 5 y 30 min, según el ADR-0006); retraso ≤ 1 min en condiciones normales.
- **Condición de carga:** 25 usuarios concurrentes con el servicio de mensajería caído o lento.
- **Cómo se verifica:** simular la caída del servicio de mensajería y comprobar que las reservas y cancelaciones siguen respondiendo dentro de lo exigido en RNF-01; al restablecerlo, comprobar que los recordatorios pendientes se envían sin duplicar la cita.

## RNF-08 · Observabilidad

> Toda respuesta 5xx y todo mensaje que llega a la cola de mensajes fallidos genera un registro con el identificador de la cita y la hora, y una alarma notifica al equipo en 5 minutos o menos, con 25 usuarios concurrentes en la franja pico.

- **Atributo:** observabilidad (detección de fallas).
- **Métrica:** tiempo entre el error (respuesta 5xx o mensaje en la cola de fallidos) y la notificación al equipo; porcentaje de errores con registro.
- **Umbral:** notificación en ≤ 5 min; 100 % de los errores con registro que incluya el identificador de la cita y la hora.
- **Condición de carga:** 25 usuarios concurrentes en la franja pico.
- **Cómo se verifica:** provocar un error 5xx (por ejemplo, deteniendo la base de datos un momento) y dejar un mensaje en la cola de fallidos. Se compara la hora del registro con la hora de llegada de la alarma, y se comprueba que el registro trae el identificador de la cita.
