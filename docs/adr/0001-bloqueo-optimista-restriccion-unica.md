# ADR-0001: Bloqueo optimista con restricción única para reservar citas

- **Estado:** Aceptado
- **Fecha:** 24 de noviembre de 2026
- **RNF que atiende:** RNF-03

## Contexto

Dos pacientes pueden pedir el mismo cupo en el mismo instante, y hoy el teléfono produce citas duplicadas. En el uso real hay muchísimas consultas de disponibilidad y pocos intentos de reservar el mismo cupo a la vez: con 17.600 citas al mes (22 días de 14 h) son ≈ 57 citas por hora, una por minuto.

## Decisión

Se usa bloqueo optimista respaldado por la base de datos: un índice único parcial sobre (médico, fecha-hora de inicio) que solo cuenta las citas no canceladas.

1. La aplicación intenta insertar la cita. Si la base de datos acepta, el cupo es del paciente.
2. Si viola el índice, la API responde 409 con "Ese horario acaba de ser reservado" y alternativas: el mismo médico en otros horarios del día u otros médicos a esa hora.
3. Cada intento lleva una clave de idempotencia, para que un doble clic o un reintento por red lenta no cree dos citas ni le diga al paciente que perdió contra sí mismo.
4. No hay reintento automático ante un 409: el cupo ya no existe.

La consulta de disponibilidad previa en la aplicación es solo una cortesía; la que decide es la base de datos.

## Alternativas descartadas

- **Bloqueo pesimista:** retiene cupos que quizá nadie confirme, y si el paciente abandona la pantalla el cupo queda bloqueado hasta que expire.
- **Lock distribuido (Redis):** agrega un servicio y un costo, cuando la base de datos ya garantiza la unicidad.
- **Validar solo en la aplicación:** con 2 instancias de aplicación (ADR-0003) no es segura.

## Consecuencias

- Se cumple RNF-03 sin importar cuántas instancias haya, y sin servicios adicionales.
- Quien pierde la carrera tiene que elegir otro horario a mano.
- La cancelación libera el cupo porque el índice solo cubre citas activas.
- El error de unicidad es un resultado normal, no una falla: no debe disparar alertas.
- Se verifica con una prueba de concurrencia (N solicitudes simultáneas por el mismo cupo, exactamente 1 éxito) en la sesión 2, junto con la medición de S-09.

## Evento de reversión

[completar: condición medible que haría reabrir esta decisión; el equipo la define]
