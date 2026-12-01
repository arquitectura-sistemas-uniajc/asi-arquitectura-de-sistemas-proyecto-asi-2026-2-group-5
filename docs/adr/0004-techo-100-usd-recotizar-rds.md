# ADR-0004: Mantener el techo de 100 USD y re-cotizar la línea de RDS

- **Estado:** Propuesto
- **Fecha:** 24 de noviembre de 2026
- **RNF que atiende:** RNF-06

## Contexto

Con la segunda instancia de ADR-0003, la Opción B cotizada sube a 107,86 USD/mes (1.294,32 al año), por encima del techo de RNF-06. Pero la línea de RDS cotizada (56,03 USD/mes) es unos 40 USD mayor de lo esperable: el precio de lista de una `db.t4g.micro` con PostgreSQL en us-east-1 es ≈ 11,68 USD/mes ([Holori](https://calculator.holori.com/aws/rds/db.t4g.micro), [Bytebase](https://www.bytebase.com/dbcost/rds/instance/db.t4g.micro/)), más unos 4 USD de almacenamiento y respaldo (aproximado). La cotización tampoco incluye las IPv4 públicas (≈ 3,65 USD/mes cada una, aproximado).

| Línea | Cotizado (USD/mes) | Con RDS corregido (estimado) |
| --- | --- | --- |
| Application Load Balancer | 16,47 | 16,47 |
| RDS for PostgreSQL | 56,03 | ≈ 16 |
| SES (18.000 correos) | 1,80 | 1,80 |
| EC2 `t3.small` × 2 | 33,56 | 33,56 |
| **Total** | **107,86** | **≈ 68** |

Con 4 IPv4 públicas (2 del balanceador y 2 de las instancias), el total corregido sería ≈ 83 USD/mes.

## Decisión

Se mantiene el techo de 100 USD/mes y no se recorta la disponibilidad. Antes de dar la cotización por buena se revisa la línea de RDS en la calculadora (motor, tipo de instancia, almacenamiento y respaldo). Si tras corregirla la Opción B con 2 instancias sigue por encima de 100 USD, se abre un ADR nuevo para subir RNF-06 (techo propuesto: 130 USD), en lugar de volver a una sola instancia.

## Alternativas descartadas

- **Subir el techo ya a ≈ 130 USD:** se descarta hasta confirmar la línea de RDS, porque se estaría aceptando un sobrecosto que puede ser un error de la cotización.
- **Volver a la Opción A (16,78 USD/mes):** cumple el costo pero incumple RNF-02.
- **2 × `t3.micro`:** baja ≈ 15 USD/mes, con el riesgo de memoria descrito en ADR-0003.

## Consecuencias

- La arquitectura se protege con los requisitos, y el costo se decide con un dato verificable.
- Este ADR sigue en estado Propuesto hasta registrar el total real de la nueva cotización.
- El crédito del curso (100 USD) no alcanza para mucho más de un mes con la Opción B completa: en la demostración conviene destruir o apagar el entorno cuando no se use.

## Evento de reversión

Si tras corregir la línea de RDS la Opción B con 2 instancias sigue por encima de 100 USD/mes, se abre un ADR nuevo para subir el techo de RNF-06 (propuesto: 130 USD) en lugar de volver a una sola instancia.
