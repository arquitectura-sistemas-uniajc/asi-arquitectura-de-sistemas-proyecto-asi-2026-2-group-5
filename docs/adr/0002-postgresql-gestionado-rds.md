# ADR-0002: PostgreSQL gestionado (Amazon RDS) como única fuente de verdad

- **Estado:** Aceptado
- **Fecha:** 24 de noviembre de 2026
- **RNF que atiende:** RNF-03, RNF-02

## Contexto

RNF-03 necesita una restricción única transaccional, y RNF-02 pide respaldo diario. El volumen es pequeño: ≈ 0,25 GB en el primer año y ≈ 2 pet/s de pico (hoja, puntos 5 y 6). Los datos son relacionales: citas, médicos, pacientes y consultorios.

## Decisión

Amazon RDS for PostgreSQL, instancia `db.t4g.micro`, Single-AZ, 20 GB y respaldos automáticos. Esta base de datos es la única fuente de verdad de las citas, los permisos y la auditoría; cualquier otra copia (caché, cliente) es solo una pista.

## Alternativas descartadas

- **PostgreSQL en la misma EC2 (Opción A, 16,78 USD/mes):** respaldo y recuperación quedan a mano, y una falla de la instancia tumba datos y aplicación a la vez.
- **DynamoDB:** las escrituras condicionales sirven para la unicidad, pero el historial, los filtros por paciente y fecha, y la auditoría exigirían diseñar claves a medida; no se justifica con este volumen.
- **Aurora:** más cara y sin necesidad con ≈ 2 pet/s.
- **Multi-AZ:** duplica el costo de la instancia (≈ 12 USD/mes más según precio de lista); se pospone por costo (ADR-0004).

## Consecuencias

- AWS se encarga de parches y respaldos, y la restricción única vive donde corresponde.
- Single-AZ deja la base de datos como punto único de falla: si cae la zona, se restaura desde el respaldo. Ver el pendiente sobre RNF-02 al final.
- La línea de RDS de la cotización (56,03 USD/mes) está muy por encima del precio de lista de la instancia (≈ 11,68 USD/mes): ver ADR-0004.

## Evento de reversión

Se reabre si, al restaurar desde el respaldo, no se cumple la recuperación en 4 h o menos de RNF-02, o si el costo (ADR-0004) obliga a revisar la línea de RDS. La opción Multi-AZ queda pospuesta por costo.
