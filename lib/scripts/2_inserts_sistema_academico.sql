
BEGIN;

-- =============================================
-- INSERTAR LUGARES DE TODOS LOS EDIFICIOS
-- =============================================

WITH datos (
    edificio,
    nombre,
    piso,
    tipo,
    subtipo
) AS (
    VALUES

    -- =========================================
    -- EDIFICIO DE GOBIERNO
    -- =========================================

    ('Edificio de Gobierno', NULL, 0, 'departamento', 'Departamento de Gestión Escolar'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Departamento de Extensión y apoyos educativos'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Unidad politécnica de integración social'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Departamento de Innovación educativa'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Coordinación de equidad de género'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Subdirección de servicios educativos e integración social'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Subdirección académica'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Dirección'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Coordinación de Enlace y Gestión Técnica'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Departamento de Recursos financieros'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Departamento de capital humano'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Subdirección administrativa'),
    ('Edificio de Gobierno', NULL, 1, 'departamento', 'Departamento de servicios estudiantiles'),

    -- =========================================
    -- EDIFICIO 1
    -- =========================================

    ('Edificio 1', '1007', 0, 'salon', NULL),
    ('Edificio 1', '1006', 0, 'salon', NULL),
    ('Edificio 1', '1005', 0, 'otro', 'CELEX'),
    ('Edificio 1', '1004', 0, 'otro', 'Artificial life robotic lab computer science laboratory'),
    ('Edificio 1', '1003', 0, 'otro', 'Artificial life robotic lab computer science laboratory'),
    ('Edificio 1', '1002', 0, 'salon', NULL),
    ('Edificio 1', '1001', 0, 'otro', 'UTEYCV'),
    ('Edificio 1', '1107', 1, 'laboratorio', 'Laboratorio de cómputo'),
    ('Edificio 1', '1106', 1, 'laboratorio', 'Laboratorio de cómputo'),
    ('Edificio 1', '1105', 1, 'laboratorio', 'Laboratorio de cómputo'),
    ('Edificio 1', '1104', 1, 'laboratorio', 'Laboratorio de redes'),
    ('Edificio 1', '1103', 1, 'salon', 'Sala de impresiones'),
    ('Edificio 1', '1102', 1, 'salon', NULL),
    ('Edificio 1', '1101', 1, 'departamento', 'Unidad de informática'),
    ('Edificio 1', '1207', 2, 'salon', NULL),
    ('Edificio 1', '1206', 2, 'salon', NULL),
    ('Edificio 1', '1205', 2, 'salon', NULL),
    ('Edificio 1', '1204', 2, 'salon', NULL),
    ('Edificio 1', '1203', 2, 'salon', NULL),
    ('Edificio 1', '1202', 2, 'salon', NULL),
    ('Edificio 1', '1201', 2, 'cubiculo', NULL),

    -- =========================================
    -- EDIFICIO 2
    -- =========================================

    ('Edificio 2', '2007', 0, 'salon', NULL),
    ('Edificio 2', '2006', 0, 'salon', NULL),
    ('Edificio 2', '2005', 0, 'salon', NULL),
    ('Edificio 2', '2004', 0, 'salon', NULL),
    ('Edificio 2', '2003', 0, 'salon', NULL),
    ('Edificio 2', '2002', 0, 'salon', NULL),
    ('Edificio 2', '2001', 0, 'otro', 'Almacén'),
    ('Edificio 2', '2107', 1, 'laboratorio', 'Laboratorio de cómputo'),
    ('Edificio 2', '2106', 1, 'laboratorio', 'Laboratorio de cómputo'),
    ('Edificio 2', '2105', 1, 'laboratorio', 'Laboratorio de cómputo'),
    ('Edificio 2', '2104', 1, 'laboratorio', 'Laboratorio de cómputo'),
    ('Edificio 2', '2103', 1, 'laboratorio', 'Laboratorio de innovación tecnológica'),
    ('Edificio 2', '2102', 1, 'laboratorio', 'Laboratorio de innovación tecnológica'),
    ('Edificio 2', '2101', 1, 'cubiculo', NULL),
    ('Edificio 2', '2207', 2, 'salon', NULL),
    ('Edificio 2', '2206', 2, 'salon', NULL),
    ('Edificio 2', '2205', 2, 'salon', NULL),
    ('Edificio 2', '2204', 2, 'salon', NULL),
    ('Edificio 2', '2203', 2, 'salon', NULL),
    ('Edificio 2', '2202', 2, 'salon', NULL),
    ('Edificio 2', '2201', 2, 'cubiculo', NULL),

    -- =========================================
    -- EDIFICIO 3
    -- =========================================

    ('Edificio 3', '1008', 0, 'otro', 'Club de Biorobótica'),
    ('Edificio 3', '1009', 0, 'otro', 'Sala de TT'),
    ('Edificio 3', '1010', 0, 'otro', 'Almacén'),
    ('Edificio 3', '1011', 0, 'salon', NULL),
    ('Edificio 3', '1012', 0, 'salon', NULL),
    ('Edificio 3', '1013', 0, 'salon', NULL),
    ('Edificio 3', '1014', 0, 'salon', NULL),
    ('Edificio 3', '1108', 1, 'otro', 'Decanato'),
    ('Edificio 3', '1109', 1, 'laboratorio', NULL),
    ('Edificio 3', '1110', 1, 'salon', NULL),
    ('Edificio 3', '1111', 1, 'salon', NULL),
    ('Edificio 3', '1112', 1, 'salon', NULL),
    ('Edificio 3', '1113', 1, 'salon', NULL),
    ('Edificio 3', '1114', 1, 'salon', NULL),
    ('Edificio 3', '1208', 2, 'otro', 'club de programación'),
    ('Edificio 3', '1209', 2, 'salon', NULL),
    ('Edificio 3', '1210', 2, 'salon', NULL),
    ('Edificio 3', '1211', 2, 'salon', NULL),
    ('Edificio 3', '1212', 2, 'salon', NULL),
    ('Edificio 3', '1213', 2, 'salon', NULL),
    ('Edificio 3', '1214', 2, 'salon', NULL),

    -- =========================================
    -- EDIFICIO 4
    -- =========================================

    ('Edificio 4', '2008', 0, 'otro', 'Sección de estudios de posgrado e investigación'),
    ('Edificio 4', '2009', 0, 'laboratorio', 'Laboratorio de cómputo (Posgrado)'),
    ('Edificio 4', '2010', 0, 'laboratorio', 'Laboratorio de cómputo (Posgrado)'),
    ('Edificio 4', '2011', 0, 'laboratorio', 'Laboratorio (Posgrado)'),
    ('Edificio 4', '2012', 0, 'laboratorio', 'Laboratorio de ISISA'),
    ('Edificio 4', '2108', 1, 'cubiculo', 'Cubículo de profesores (DISC)'),
    ('Edificio 4', '2109', 1, 'salon', NULL),
    ('Edificio 4', '2110', 1, 'salon', NULL),
    ('Edificio 4', '2111', 1, 'salon', NULL),
    ('Edificio 4', '2112', 1, 'salon', NULL),
    ('Edificio 4', '2113', 1, 'salon', NULL),
    ('Edificio 4', '2208', 2, 'cubiculo', 'Departamento de Formación Básica'),
    ('Edificio 4', '2209', 2, 'salon', NULL),
    ('Edificio 4', '2210', 2, 'salon', NULL),
    ('Edificio 4', '2211', 2, 'salon', NULL),
    ('Edificio 4', '2212', 2, 'salon', NULL),
    ('Edificio 4', '2213', 2, 'salon', NULL),

    -- =========================================
    -- EDIFICIO 5
    -- =========================================

    ('Edificio 5', '3008', 0, 'salon', NULL),
    ('Edificio 5', '3009', 0, 'salon', NULL),
    ('Edificio 5', '3010', 0, 'salon', NULL),
    ('Edificio 5', '3011', 0, 'salon', NULL),
    ('Edificio 5', '3012', 0, 'laboratorio', NULL),
    ('Edificio 5', '3013', 0, 'laboratorio', NULL),
    ('Edificio 5', '4008', 0, 'salon', NULL),
    ('Edificio 5', '4009', 0, 'salon', NULL),
    ('Edificio 5', '4010', 0, 'salon', NULL),
    ('Edificio 5', '4011', 0, 'salon', NULL),
    ('Edificio 5', '4012', 0, 'laboratorio', NULL),
    ('Edificio 5', '4013', 0, 'laboratorio', NULL),
    ('Edificio 5', '3108', 1, 'salon', NULL),
    ('Edificio 5', '3109', 1, 'salon', NULL),
    ('Edificio 5', '3110', 1, 'salon', NULL),
    ('Edificio 5', '3111', 1, 'salon', NULL),
    ('Edificio 5', '3112', 1, 'salon', NULL),
    ('Edificio 5', '3113', 1, 'salon', NULL),
    ('Edificio 5', '4108', 1, 'salon', NULL),
    ('Edificio 5', '4109', 1, 'salon', NULL),
    ('Edificio 5', '4110', 1, 'salon', NULL),
    ('Edificio 5', '4111', 1, 'salon', NULL),
    ('Edificio 5', '4112', 1, 'salon', NULL),
    ('Edificio 5', '4113', 1, 'salon', NULL),
    ('Edificio 5', '3208', 2, 'salon', NULL),
    ('Edificio 5', '3209', 2, 'salon', NULL),
    ('Edificio 5', '3210', 2, 'salon', NULL),
    ('Edificio 5', '3211', 2, 'salon', NULL),
    ('Edificio 5', '3212', 2, 'salon', NULL),
    ('Edificio 5', '3213', 2, 'salon', NULL),
    ('Edificio 5', '4208', 2, 'salon', NULL),
    ('Edificio 5', '4209', 2, 'salon', NULL),
    ('Edificio 5', '4210', 2, 'salon', NULL),
    ('Edificio 5', '4211', 2, 'salon', NULL),
    ('Edificio 5', '4212', 2, 'salon', NULL),
    ('Edificio 5', '4213', 2, 'salon', NULL),

    -- =========================================
    -- EDIFICIO DE LABORATORIOS
    -- =========================================

    ('Edificio de Laboratorios', NULL, 0, 'otro', 'Subestación eléctrica'),
    ('Edificio de Laboratorios', NULL, 0, 'otro', 'Club de minirobótica'),
    ('Edificio de Laboratorios', NULL, 0, 'laboratorio', 'Laboratorio de Electrónica Analógica 1'),
    ('Edificio de Laboratorios', NULL, 0, 'laboratorio', 'Laboratorio de Electrónica Analógica 2'),
    ('Edificio de Laboratorios', NULL, 0, 'laboratorio', 'Laboratorio de Sistemas Digitales 1'),
    ('Edificio de Laboratorios', NULL, 0, 'laboratorio', 'Laboratorio de Sistemas Digitales 2'),
    ('Edificio de Laboratorios', NULL, 0, 'laboratorio', NULL),
    ('Edificio de Laboratorios', NULL, 0, 'otro', 'Sindicato PAAE/DOCENTE'),
    ('Edificio de Laboratorios', NULL, 0, 'laboratorio', 'Laboratorio de Física'),
    ('Edificio de Laboratorios', NULL, 1, 'otro', 'Coordinación de educación continua'),
    ('Edificio de Laboratorios', NULL, 1, 'otro', 'Sala de TT'),
    ('Edificio de Laboratorios', NULL, 1, 'departamento', 'Departamento de ingeniería en sistemas computacionales'),
    ('Edificio de Laboratorios', NULL, 1, 'departamento', 'Departamento de ciencias e ingeniería de la computación'),
    ('Edificio de Laboratorios', NULL, 1, 'laboratorio', 'Laboratorio 1'),
    ('Edificio de Laboratorios', NULL, 1, 'laboratorio', 'Laboratorio 2'),
    ('Edificio de Laboratorios', NULL, 1, 'departamento', 'Departamento de Formación integral e institucional'),
    ('Edificio de Laboratorios', NULL, 1, 'otro', 'Sala "Eduardo Torrijos Ocadiz"'),
    ('Edificio de Laboratorios', NULL, 1, 'departamento', 'Departamento de formación integral e institucional (CATT)'),
    ('Edificio de Laboratorios', NULL, 2, 'otro', 'CRUD'),
    ('Edificio de Laboratorios', NULL, 2, 'otro', 'Sala de TT 1'),
    ('Edificio de Laboratorios', NULL, 2, 'otro', 'Sala de TT 2'),
    ('Edificio de Laboratorios', NULL, 2, 'otro', 'Sala de TT 3'),
    ('Edificio de Laboratorios', NULL, 2, 'otro', 'Sala de TT 4'),
    ('Edificio de Laboratorios', NULL, 2, 'cubiculo', 'Cubículos de profesores 1'),
    ('Edificio de Laboratorios', NULL, 2, 'cubiculo', 'Cubículos de profesores 2'),
    ('Edificio de Laboratorios', NULL, 2, 'cubiculo', 'Cubículos de profesores 3'),
    ('Edificio de Laboratorios', NULL, 2, 'cubiculo', 'Cubículos de profesores 4'),
    ('Edificio de Laboratorios', NULL, 2, 'otro', 'Sala de TT 5'),
    ('Edificio de Laboratorios', NULL, 2, 'otro', 'Sala de TT 6'),
    ('Edificio de Laboratorios', NULL, 2, 'departamento', 'Departamento de Formación Básica'),
    ('Edificio de Laboratorios', NULL, 2, 'otro', 'Departamento de evaluación y seguimiento académico | Tutorías | Prefectura')
)

INSERT INTO lugar (
    id_edificio,
    nombre,
    piso,
    tipo,
    subtipo
)
SELECT
    e.id_edificio,
    d.nombre,
    d.piso,
    d.tipo,
    d.subtipo
FROM datos d
JOIN edificio e
    ON e.nombre = d.edificio
WHERE NOT EXISTS (
    SELECT 1
    FROM lugar l
    WHERE l.id_edificio = e.id_edificio
      AND l.nombre IS NOT DISTINCT FROM d.nombre
      AND l.piso = d.piso
      AND l.tipo = d.tipo
      AND l.subtipo IS NOT DISTINCT FROM d.subtipo
);

COMMIT;
