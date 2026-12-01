-- Base de datos de SaludCita: Agendamiento de citas médicas.
-- Se ejecuta solo la primera vez que PostgreSQL arranca con el volumen vacio.

-- Agendas
CREATE TABLE IF NOT EXISTS items (
  id        SERIAL PRIMARY KEY,
  nombre    TEXT NOT NULL,          -- Profesional
  detalle   TEXT NOT NULL,          -- Servicio y sede
  categoria TEXT NOT NULL,          -- Especialidad
  cantidad  NUMERIC(14,2) NOT NULL CHECK (cantidad >= 0)  -- Citas disponibles
);

-- Citas
CREATE TABLE IF NOT EXISTS registros (
  id      SERIAL PRIMARY KEY,
  item_id INTEGER REFERENCES items(id),
  persona TEXT NOT NULL,            -- Paciente
  monto   NUMERIC(14,2),
  fecha   TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO items (nombre, detalle, categoria, cantidad) VALUES
  ('Dra. Paula Ríos', 'Consulta externa · Sede Norte', 'Medicina general', 6),
  ('Dr. Andrés Mejía', 'Control prenatal · Sede Sur', 'Ginecología', 4),
  ('Dra. Camila Ortiz', 'Valoración · Sede Norte', 'Pediatría', 5),
  ('Dr. Julián Vargas', 'Consulta · Sede Centro', 'Odontología', 8),
  ('Dra. Sara Lozano', 'Primera vez · Sede Sur', 'Psicología', 3);
