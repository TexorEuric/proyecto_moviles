
BEGIN;

-- =============================================
-- 1. ROLES
-- =============================================

INSERT INTO rol (tipo)
SELECT datos.tipo
FROM (VALUES
    ('alumno'),
    ('profesor'),
    ('administrador')
) AS datos(tipo)
WHERE NOT EXISTS (
    SELECT 1
    FROM rol r
    WHERE r.tipo = datos.tipo
);


-- =============================================
-- 2. ACADEMIAS / DEPARTAMENTOS
-- =============================================

INSERT INTO academia (nombre)
SELECT datos.nombre
FROM (VALUES
    ('Departamento de Formación Básica'),
    ('Departamento de Ciencias e Ingeniería de la Computación'),
    ('Departamento de Ingeniería en Sistemas Computacionales'),
    ('Departamento de Formación Integral e Institucional'),
    ('Departamento de Evaluación y Seguimiento Académico'),
    ('Departamento de Innovación Educativa'),
    ('Unidad de Tecnología Educativa y Campus Virtual')
) AS datos(nombre)
WHERE NOT EXISTS (
    SELECT 1
    FROM academia a
    WHERE a.nombre = datos.nombre
);


-- =============================================
-- 3. EDIFICIOS
-- =============================================

INSERT INTO edificio (nombre, num_pisos)
SELECT datos.nombre, datos.num_pisos
FROM (VALUES
    ('Edificio de Gobierno', 2),
    ('Edificio de Laboratorios', 3),
    ('Edificio 1', 3),
    ('Edificio 2', 3),
    ('Edificio 3', 3),
    ('Edificio 4', 3),
    ('Edificio 5', 3)
) AS datos(nombre, num_pisos)
WHERE NOT EXISTS (
    SELECT 1
    FROM edificio e
    WHERE e.nombre = datos.nombre
);

COMMIT;
