# ADR-0003: Dos instancias de aplicación detrás de un balanceador

- **Estado:** Aceptado
- **Fecha:** 24 de noviembre de 2026
- **RNF que atiende:** RNF-02, RNF-01

## Contexto

Por capacidad bastaría 1 instancia: el pico es de 2 pet/s y una instancia aporta 3,5 pet/s utilizables con el extremo pesimista de 5 pet/s por núcleo (S-09). La segunda instancia se justifica por RNF-02, que exige que la capa de aplicación no tenga punto único de falla (hoja, punto 8).

## Decisión

Opción B: 2 instancias EC2 `t3.small` (Linux, On-Demand, 20 GB) detrás de 1 Application Load Balancer con verificación de salud. La aplicación no guarda estado: la sesión viaja en un token firmado y no hay archivos locales.

## Alternativas descartadas

- **Opción A, una sola instancia con todo (16,78 USD/mes):** incumple RNF-02.
- **2 × `t3.micro`:** ahorra unos 15 USD/mes en total, pero 1 GiB de RAM es poco para el runtime de la aplicación; queda como plan B si el costo aprieta y las pruebas de memoria lo permiten.
- **Autoescalado:** innecesario con 2 pet/s. Con 10 veces la carga (≈ 20 pet/s) harían falta 6 a 7 instancias y el cuello de botella sería la base de datos, no el cómputo.

## Consecuencias

- El sistema tolera la caída de una instancia y permite desplegar de a una sin cortar el servicio.
- El balanceador cuesta 16,47 USD/mes según la cotización, aunque el tráfico sea bajo.
- Cada instancia tendrá su propia caché (ADR-0005) y su propio proceso de recordatorios (ADR-0006), lo que obliga a diseñarlos para convivir.
- La base de datos sigue siendo un punto único de falla (ADR-0002).
- Con la segunda instancia, la Opción B pasa a 107,86 USD/mes y supera el techo de RNF-06: ver ADR-0004.

## Evento de reversión

Si el costo de la Opción B con 2 instancias supera el techo de RNF-06 (ver ADR-0004), el plan B es 2 × `t3.micro`, siempre que las pruebas de memoria lo permitan. Si la carga sube unas 10 veces (≈ 20 pet/s), se reevalúa el autoescalado.
