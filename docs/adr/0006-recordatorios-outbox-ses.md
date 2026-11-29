# ADR-0006: Recordatorios asíncronos con patrón outbox y Amazon SES

- **Estado:** Aceptado
- **Fecha:** 24 de noviembre de 2026
- **RNF que atiende:** RNF-07

## Contexto

RNF-07 exige que los recordatorios sean asíncronos y reintentables, y que su falla no bloquee reservar ni cancelar. El briefing habla de un servicio de mensajería o correo. Con ≈ 17.600 citas al mes se envían ≈ 18.000 correos, que la cotización ya incluye (SES: 1,80 USD/mes). Con 2 instancias, dos procesos podrían enviar el mismo recordatorio.

## Decisión

Patrón outbox:

1. En la misma transacción que crea la cita se inserta una fila de recordatorio pendiente con su fecha de envío.
2. Un proceso periódico dentro de la aplicación toma las filas vencidas con `FOR UPDATE SKIP LOCKED`, de modo que las 2 instancias nunca toman la misma fila.
3. Cada fila se envía por Amazon SES y se marca como enviada.
4. Si el envío falla, se reintenta con espera creciente (por ejemplo 1, 5 y 30 min) y el fallo queda registrado.
5. Si la cita se cancela, se cancela el recordatorio pendiente.

Si SES cae, las citas no se pierden: al recuperarse se reenvían los pendientes.

## Alternativas descartadas

- **Llamar a SES dentro de la reserva:** ata el éxito de la reserva a un servicio externo e incumple RNF-07.
- **SQS con Lambda:** más piezas y operación para ≈ 18.000 mensajes al mes; se reconsidera si el volumen crece 10 veces.
- **Programar con EventBridge:** otro servicio más sin necesidad con este volumen.

## Consecuencias

- No hay cita sin recordatorio programado ni recordatorio sin cita, porque ambos se escriben juntos.
- No se agregan servicios a la cotización.
- El recordatorio puede llegar con un retraso de hasta el intervalo del proceso periódico (≈ 1 min).
- Puede duplicarse si SES acepta el envío pero la aplicación cae antes de marcarlo: se acepta, porque dos recordatorios son mejor que ninguno.
- SES suele iniciar en modo de pruebas (solo envía a direcciones verificadas): hay que pedir la salida a producción y verificar el remitente antes de escribirle a pacientes. Confirmarlo en la consola de AWS.

## Evento de reversión

Si el volumen de mensajes crece unas 10 veces, se reconsidera SQS con Lambda.
