# ADR-0005: Caché en memoria de la aplicación, solo para datos tolerantes

- **Estado:** Aceptado
- **Fecha:** 24 de noviembre de 2026
- **RNF que atiende:** RNF-01

## Contexto

La regla de la caché es cachear lo que puede estar un poco desactualizado sin causar daño y nunca lo que decide una escritura. Con un pico de ≈ 2 pet/s y lecturas simples a la base de datos del orden de decenas de pet/s por núcleo (hoja, punto 8), el rendimiento no exige una caché compartida. RNF-01 pide el 95 % de las respuestas en 0,5 s o menos.

## Decisión

Caché en memoria dentro de cada instancia de la aplicación:

| Dato | Se cachea | TTL |
| --- | --- | --- |
| Catálogo de médicos, especialidades y consultorios | Sí | 10 min |
| Plantillas de horarios de atención | Sí | 10 min |
| Vista de disponibilidad para navegar (orientativa) | Sí | 30 s |
| Verificación de disponibilidad dentro de la reserva | Nunca | Decide la base de datos |
| Resultado de reservar o cancelar | Nunca | n/a |
| Datos clínicos o personales del paciente e historial | Nunca | n/a |
| Permisos y roles | Nunca | Se evalúan en cada petición |

Al reservar o cancelar se invalida la entrada local de esa disponibilidad.

## Alternativas descartadas

- **Redis o ElastiCache:** agrega un servicio y un costo sin un beneficio medible con 2 pet/s, y crearía una caché compartida cerca de datos sensibles.
- **Sin caché:** es viable con esta carga, pero la vista de disponibilidad concentra lecturas repetidas que conviene aliviar.

## Consecuencias

- Costo adicional cero, y ningún dato de pacientes en cachés compartidas.
- Con 2 instancias, cada una tiene su propia caché: una puede mostrar un cupo ya tomado hasta 30 s. Es inofensivo, porque quien intente reservarlo pierde la carrera con un mensaje claro (ADR-0001).
- Si las pruebas no muestran mejora de latencia, se retira. Si la carga sube 10 veces, se reconsidera una caché compartida.

## Evento de reversión

Se retira la caché si las pruebas no muestran mejora de latencia. Si la carga sube unas 10 veces, se reconsidera una caché compartida.
