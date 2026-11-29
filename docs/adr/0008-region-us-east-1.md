# ADR-0008: Región us-east-1 (N. Virginia) para todo el sistema

- **Estado:** Propuesto
- **Fecha:** 24 de noviembre de 2026
- **RNF que atiende:** RNF-06, RNF-04

## Contexto

La hoja exige usar una sola región en todas las opciones, y la cotización ya está hecha en us-east-1. Una `db.t4g.micro` con PostgreSQL cuesta ≈ 12 USD/mes en us-east-1 y ≈ 25 USD/mes en São Paulo (sa-east-1) ([Bytebase](https://www.bytebase.com/dbcost/rds/instance/db.t4g.micro/)); en EC2 la diferencia ronda el 60 % (aproximado, verificar en la calculadora). Los datos de salud son datos personales sensibles, y alojarlos fuera de Colombia puede ser una transferencia internacional de datos bajo la Ley 1581 de 2012.

## Decisión

Usar us-east-1 para todos los servicios, la región más barata y la de la cotización. La decisión queda sujeta a confirmar con el profesor o con una asesoría jurídica que alojar los datos en Estados Unidos es admisible según la normativa vigente de transferencia internacional (incluida la reglamentación de la Superintendencia de Industria y Comercio) y qué autorización del titular se necesita.

## Alternativas descartadas

- **sa-east-1 (São Paulo):** encarece el cómputo ≈ 60 % y RDS ≈ 2 veces, lo que empujaría la Opción B más lejos del techo de RNF-06.
- **mx-central-1 (México):** su precio de RDS es igual al de us-east-1 (≈ 12 USD/mes), pero no se cotizó en la calculadora; vale la pena revisarla si el aspecto legal lo pide.

## Consecuencias

- La región más barata y coherente con la cotización entregada.
- La latencia desde Cali no se midió: RNF-01 (0,5 s) debe verificarse con pruebas desde Colombia.
- Si la revisión legal dice que no, hay que re-cotizar todo en otra región y este ADR queda reemplazado.

## Evento de reversión

Si la revisión legal indica que alojar los datos en Estados Unidos no es admisible, se re-cotiza todo en otra región y este ADR queda reemplazado.
