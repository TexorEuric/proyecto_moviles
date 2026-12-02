-- =====================================================================
-- App ESCOM · Datos completos de prueba (coordenadas, cubículos,
--             horarios de clase y asesorías) + plantillas de enlace Auth
--
-- ORDEN DE EJECUCIÓN EN SUPABASE -> SQL EDITOR:
--   1) tablas_sistema_academico.sql
--   2) 1_inserts_sistema_academico.sql
--   3) 2_inserts_sistema_academico.sql
--   4) 3_inserts_sistema_academico.sql
--   5) 1_casos_uso_alumno.sql   (solo INSERT de profesores y las 3 funciones)
--   6) 4_supabase_setup.sql     (FK auth.users, trigger, RLS y GRANTs)
--   7) 5_datos_completos_y_enlaces.sql   <-- ESTE ARCHIVO
--
-- Este script es IDEMPOTENTE: puedes ejecutarlo más de una vez sin
-- duplicar registros ni romper restricciones.
-- =====================================================================

BEGIN;

-- =====================================================================
-- 1. COORDENADAS BASE PARA LOS EDIFICIOS EN EL MAPA VIRTUAL
--    (Solo rellena pos_x y pos_y cuando están en NULL)
-- =====================================================================
WITH coords (nombre, pos_x, pos_y) AS (
    VALUES
        ('Edificio de Gobierno',     50.00, 15.00),
        ('Edificio de Laboratorios', 82.00, 52.00),
        ('Edificio 1',               20.00, 38.00),
        ('Edificio 2',               20.00, 68.00),
        ('Edificio 3',               48.00, 38.00),
        ('Edificio 4',               48.00, 68.00),
        ('Edificio 5',               76.00, 26.00)
)
UPDATE public.edificio e
   SET pos_x = COALESCE(e.pos_x, c.pos_x),
       pos_y = COALESCE(e.pos_y, c.pos_y)
  FROM coords c
 WHERE e.nombre = c.nombre
   AND (e.pos_x IS NULL OR e.pos_y IS NULL);

-- =====================================================================
-- 2. ASEGURAR PROFESORES DE PRUEBA (por si no se ejecutó el bloque
--    INSERT de 1_casos_uso_alumno.sql)
-- =====================================================================
WITH academias AS (
    SELECT id_academia,
           ROW_NUMBER() OVER (ORDER BY id_academia) AS pos,
           COUNT(*)     OVER ()                     AS total
      FROM public.academia
),
datos (n, nombre, apellidos, correo, foto, disponibilidad) AS (
    VALUES
        ( 1, 'Juan',     'Pérez Gómez',     'correoejemplo1@gmail.com',  NULL,                     'libre'),
        ( 2, 'Marisol',  'Álvarez Ruiz',    'correoejemplo2@gmail.com',  'profesores/prof_02.jpg', 'en_clase'),
        ( 3, 'Carlos',   'Alvarado Díaz',   'correoejemplo3@gmail.com',  NULL,                     'asesoria'),
        ( 4, 'Lucía',    'Zamora Herrera',  'correoejemplo4@gmail.com',  'profesores/prof_04.jpg', 'ocupado'),
        ( 5, 'Pedro',    'Núñez Castillo',  'correoejemplo5@gmail.com',  NULL,                     'libre'),
        ( 6, 'Ana',      'Ramírez Soto',    'correoejemplo6@gmail.com',  NULL,                     'libre'),
        ( 7, 'Jorge',    'Pérez Gómez',     'correoejemplo7@gmail.com',  'profesores/prof_07.jpg', 'en_clase'),
        ( 8, 'Elena',    'Ávila Mendoza',   'correoejemplo8@gmail.com',  NULL,                     'asesoria'),
        ( 9, 'Roberto',  'Cruz Valdés',     'correoejemplo9@gmail.com',  NULL,                     'libre'),
        (10, 'Sofía',    'Ortega Luna',     'correoejemplo10@gmail.com', 'profesores/prof_10.jpg', 'ocupado'),
        (11, 'Miguel',   'Díaz Navarro',    'correoejemplo11@gmail.com', NULL,                     'libre'),
        (12, 'Patricia', 'Herrera Campos',  'correoejemplo12@gmail.com', NULL,                     'en_clase'),
        (13, 'Fernando', 'Guzmán Ríos',     'correoejemplo13@gmail.com', 'profesores/prof_13.jpg', 'libre'),
        (14, 'Laura',    'Bautista Vega',   'correoejemplo14@gmail.com', NULL,                     'asesoria'),
        (15, 'Daniel',   'Salazar Peña',    'correoejemplo15@gmail.com', NULL,                     'libre'),
        (16, 'Verónica', 'Mejía Aguilar',   'correoejemplo16@gmail.com', 'profesores/prof_16.jpg', 'ocupado'),
        (17, 'Héctor',   'Torres Beltrán',  'correoejemplo17@gmail.com', NULL,                     'libre'),
        (18, 'Gabriela', 'Espinoza León',   'correoejemplo18@gmail.com', NULL,                     'en_clase'),
        (19, 'Andrés',   'Rojas Ibarra',    'correoejemplo19@gmail.com', 'profesores/prof_19.jpg', 'libre'),
        (20, 'Natalia',  'Fuentes Montiel', 'correoejemplo20@gmail.com', NULL,                     'asesoria')
)
INSERT INTO public.profesor (id_academia, nombre, apellidos, correo, foto, disponibilidad)
SELECT a.id_academia, d.nombre, d.apellidos, d.correo, d.foto, d.disponibilidad
  FROM datos d
  JOIN academias a ON a.pos = ((d.n - 1) % a.total) + 1
 ORDER BY d.n
ON CONFLICT (correo) DO NOTHING;

-- =====================================================================
-- 3. ASIGNAR CUBÍCULOS REALES (tipo = 'cubiculo') A LOS 20 PROFESORES
--    Solo actualiza profesores cuyo id_lugar sea NULL.
-- =====================================================================
WITH asignacion_cubiculo (correo, edificio_nombre, lugar_nombre, lugar_subtipo) AS (
    VALUES
        -- Formación Básica -> Edificio 4 (2208) y Lab Cubículos 1
        ('correoejemplo1@gmail.com',  'Edificio 4',               '2208', 'Departamento de Formación Básica'),
        ('correoejemplo8@gmail.com',  'Edificio 4',               '2208', 'Departamento de Formación Básica'),
        ('correoejemplo15@gmail.com', 'Edificio de Laboratorios', NULL,   'Cubículos de profesores 1'),

        -- Ciencias e Ingeniería de la Computación -> Edificio 2 (2101, 2201) y Lab Cubículos 2
        ('correoejemplo2@gmail.com',  'Edificio 2',               '2101', NULL),
        ('correoejemplo9@gmail.com',  'Edificio 2',               '2201', NULL),
        ('correoejemplo16@gmail.com', 'Edificio de Laboratorios', NULL,   'Cubículos de profesores 2'),

        -- Ingeniería en Sistemas Computacionales -> Edificio 4 (2108 DISC) y Edificio 1 (1201)
        ('correoejemplo3@gmail.com',  'Edificio 4',               '2108', 'Cubículo de profesores (DISC)'),
        ('correoejemplo10@gmail.com', 'Edificio 4',               '2108', 'Cubículo de profesores (DISC)'),
        ('correoejemplo17@gmail.com', 'Edificio 1',               '1201', NULL),

        -- Formación Integral e Institucional -> Edificio 1 (1201) y Lab Cubículos 3
        ('correoejemplo4@gmail.com',  'Edificio 1',               '1201', NULL),
        ('correoejemplo11@gmail.com', 'Edificio de Laboratorios', NULL,   'Cubículos de profesores 3'),
        ('correoejemplo18@gmail.com', 'Edificio de Laboratorios', NULL,   'Cubículos de profesores 3'),

        -- Evaluación y Seguimiento Académico -> Edificio 2 (2201) y Lab Cubículos 4
        ('correoejemplo5@gmail.com',  'Edificio 2',               '2201', NULL),
        ('correoejemplo12@gmail.com', 'Edificio de Laboratorios', NULL,   'Cubículos de profesores 4'),
        ('correoejemplo19@gmail.com', 'Edificio de Laboratorios', NULL,   'Cubículos de profesores 4'),

        -- Innovación Educativa -> Edificio 2 (2101) y Lab Cubículos 1
        ('correoejemplo6@gmail.com',  'Edificio 2',               '2101', NULL),
        ('correoejemplo13@gmail.com', 'Edificio de Laboratorios', NULL,   'Cubículos de profesores 1'),
        ('correoejemplo20@gmail.com', 'Edificio de Laboratorios', NULL,   'Cubículos de profesores 2'),

        -- UTEYCV -> Edificio 1 (1201) y Edificio 4 (2108)
        ('correoejemplo7@gmail.com',  'Edificio 1',               '1201', NULL),
        ('correoejemplo14@gmail.com', 'Edificio 4',               '2108', 'Cubículo de profesores (DISC)')
)
UPDATE public.profesor p
   SET id_lugar = l.id_lugar
  FROM asignacion_cubiculo ac
  JOIN public.edificio e
    ON e.nombre = ac.edificio_nombre
  JOIN public.lugar l
    ON l.id_edificio = e.id_edificio
   AND l.tipo = 'cubiculo'
   AND l.nombre IS NOT DISTINCT FROM ac.lugar_nombre
   AND l.subtipo IS NOT DISTINCT FROM ac.lugar_subtipo
 WHERE p.correo = ac.correo
   AND p.id_lugar IS NULL;

-- =====================================================================
-- 4. INSERTS DE HORARIOS DE CLASE (tipo = 'clase')
--    - Bloques ESCOM de 90 min (sin empalmes de salón ni de profesor)
--    - Materias exactas del catálogo 3_inserts_sistema_academico.sql
--    - Salones y laboratorios exactos de 2_inserts_sistema_academico.sql
--    - Salones clave (2002, 2003, 1204, 2105, 1002, 1107) tienen varios
--      bloques al día para probar "Horario Salón" y la línea de tiempo.
-- =====================================================================
WITH clases (
    correo,
    materia_nombre,
    edificio_nombre,
    lugar_nombre,
    lugar_subtipo,
    dia,
    hora_inicio,
    hora_fin,
    grupo
) AS (
    VALUES
        -- Prof 1: Juan Pérez Gómez (Formación Básica)
        ('correoejemplo1@gmail.com',  'Cálculo',                                             'Edificio 2', '2002', NULL, 'lunes',     '07:00', '08:30', '1CM1'),
        ('correoejemplo1@gmail.com',  'Cálculo',                                             'Edificio 2', '2002', NULL, 'miercoles', '07:00', '08:30', '1CM1'),
        ('correoejemplo1@gmail.com',  'Cálculo',                                             'Edificio 2', '2002', NULL, 'viernes',   '07:00', '08:30', '1CM1'),
        ('correoejemplo1@gmail.com',  'Álgebra Lineal',                                      'Edificio 1', '1204', NULL, 'martes',    '08:30', '10:00', '2CM2'),
        ('correoejemplo1@gmail.com',  'Álgebra Lineal',                                      'Edificio 1', '1204', NULL, 'jueves',    '08:30', '10:00', '2CM2'),

        -- Prof 2: Marisol Álvarez Ruiz (CIC)
        ('correoejemplo2@gmail.com',  'Inteligencia Artificial',                             'Edificio 2', '2105', 'Laboratorio de cómputo', 'lunes',     '08:30', '10:00', '6CM1'),
        ('correoejemplo2@gmail.com',  'Inteligencia Artificial',                             'Edificio 2', '2105', 'Laboratorio de cómputo', 'miercoles', '08:30', '10:00', '6CM1'),
        ('correoejemplo2@gmail.com',  'Machine Learning',                                    'Edificio 2', '2106', 'Laboratorio de cómputo', 'martes',    '10:30', '12:00', '6CM2'),
        ('correoejemplo2@gmail.com',  'Machine Learning',                                    'Edificio 2', '2106', 'Laboratorio de cómputo', 'jueves',    '10:30', '12:00', '6CM2'),

        -- Prof 3: Carlos Alvarado Díaz (DISC)
        ('correoejemplo3@gmail.com',  'Fundamentos de Programación',                         'Edificio 2', '2002', NULL, 'lunes',     '08:30', '10:00', '1CM3'),
        ('correoejemplo3@gmail.com',  'Fundamentos de Programación',                         'Edificio 2', '2002', NULL, 'miercoles', '08:30', '10:00', '1CM3'),
        ('correoejemplo3@gmail.com',  'Algoritmos y Estructuras de Datos',                   'Edificio 2', '2105', 'Laboratorio de cómputo', 'lunes',     '10:30', '12:00', '2CM4'),
        ('correoejemplo3@gmail.com',  'Algoritmos y Estructuras de Datos',                   'Edificio 2', '2105', 'Laboratorio de cómputo', 'viernes',   '10:30', '12:00', '2CM4'),

        -- Prof 4: Lucía Zamora Herrera (Formación Integral e Institucional)
        ('correoejemplo4@gmail.com',  'Comunicación Oral y Escrita',                         'Edificio 1', '1002', NULL, 'lunes',     '07:00', '08:30', '1CM2'),
        ('correoejemplo4@gmail.com',  'Comunicación Oral y Escrita',                         'Edificio 1', '1002', NULL, 'miercoles', '07:00', '08:30', '1CM2'),
        ('correoejemplo4@gmail.com',  'Ingeniería, Ética y Sociedad',                        'Edificio 3', '1011', NULL, 'martes',    '12:00', '13:30', '2CM1'),
        ('correoejemplo4@gmail.com',  'Ingeniería, Ética y Sociedad',                        'Edificio 3', '1011', NULL, 'jueves',    '12:00', '13:30', '2CM1'),

        -- Prof 5: Pedro Núñez Castillo (Evaluación y Seguimiento Académico)
        ('correoejemplo5@gmail.com',  'Métodos Cuantitativos para la Toma de Decisiones',    'Edificio 2', '2002', NULL, 'lunes',     '10:30', '12:00', '6CM3'),
        ('correoejemplo5@gmail.com',  'Métodos Cuantitativos para la Toma de Decisiones',    'Edificio 2', '2002', NULL, 'miercoles', '10:30', '12:00', '6CM3'),
        ('correoejemplo5@gmail.com',  'Software Quality Assurance and Design Patterns',      'Edificio 4', '2109', NULL, 'martes',    '07:00', '08:30', '6CV1'),
        ('correoejemplo5@gmail.com',  'Software Quality Assurance and Design Patterns',      'Edificio 4', '2109', NULL, 'jueves',    '07:00', '08:30', '6CV1'),

        -- Prof 6: Ana Ramírez Soto (Innovación Educativa)
        ('correoejemplo6@gmail.com',  'Internet of Things',                                  'Edificio 2', '2103', 'Laboratorio de innovación tecnológica', 'lunes',     '12:00', '13:30', '7CM1'),
        ('correoejemplo6@gmail.com',  'Internet of Things',                                  'Edificio 2', '2103', 'Laboratorio de innovación tecnológica', 'miercoles', '12:00', '13:30', '7CM1'),
        ('correoejemplo6@gmail.com',  'Virtual and Augmented Reality',                       'Edificio 2', '2102', 'Laboratorio de innovación tecnológica', 'martes',    '13:30', '15:00', '7CM2'),

        -- Prof 7: Jorge Pérez Gómez (UTEYCV)
        ('correoejemplo7@gmail.com',  'Tecnologías para el Desarrollo de Aplicaciones Web',  'Edificio 1', '1107', 'Laboratorio de cómputo', 'lunes',     '08:30', '10:00', '4CM1'),
        ('correoejemplo7@gmail.com',  'Tecnologías para el Desarrollo de Aplicaciones Web',  'Edificio 1', '1107', 'Laboratorio de cómputo', 'miercoles', '08:30', '10:00', '4CM1'),
        ('correoejemplo7@gmail.com',  'Desarrollo de Aplicaciones Móviles Nativas',          'Edificio 1', '1107', 'Laboratorio de cómputo', 'martes',    '10:30', '12:00', '7CM3'),
        ('correoejemplo7@gmail.com',  'Desarrollo de Aplicaciones Móviles Nativas',          'Edificio 1', '1107', 'Laboratorio de cómputo', 'jueves',    '10:30', '12:00', '7CM3'),

        -- Prof 8: Elena Ávila Mendoza (Formación Básica)
        ('correoejemplo8@gmail.com',  'Matemáticas Discretas',                               'Edificio 2', '2003', NULL, 'lunes',     '07:00', '08:30', '1CM4'),
        ('correoejemplo8@gmail.com',  'Matemáticas Discretas',                               'Edificio 2', '2003', NULL, 'miercoles', '07:00', '08:30', '1CM4'),
        ('correoejemplo8@gmail.com',  'Probabilidad y Estadística',                          'Edificio 5', '3008', NULL, 'martes',    '08:30', '10:00', '4CM2'),
        ('correoejemplo8@gmail.com',  'Probabilidad y Estadística',                          'Edificio 5', '3008', NULL, 'jueves',    '08:30', '10:00', '4CM2'),

        -- Prof 9: Roberto Cruz Valdés (CIC)
        ('correoejemplo9@gmail.com',  'Computer Security',                                   'Edificio 1', '1106', 'Laboratorio de cómputo', 'lunes',     '10:30', '12:00', '6CV2'),
        ('correoejemplo9@gmail.com',  'Computer Security',                                   'Edificio 1', '1106', 'Laboratorio de cómputo', 'viernes',   '10:30', '12:00', '6CV2'),
        ('correoejemplo9@gmail.com',  'Data Mining',                                         'Edificio 4', '2009', 'Laboratorio de cómputo (Posgrado)', 'martes', '15:00', '16:30', '7CV1'),
        ('correoejemplo9@gmail.com',  'Data Mining',                                         'Edificio 4', '2009', 'Laboratorio de cómputo (Posgrado)', 'jueves', '15:00', '16:30', '7CV1'),

        -- Prof 10: Sofía Ortega Luna (DISC)
        ('correoejemplo10@gmail.com', 'Bases de Datos',                                      'Edificio 1', '1204', NULL, 'lunes',     '10:30', '12:00', '3CM1'),
        ('correoejemplo10@gmail.com', 'Bases de Datos',                                      'Edificio 1', '1204', NULL, 'miercoles', '10:30', '12:00', '3CM1'),
        ('correoejemplo10@gmail.com', 'Ingeniería de Software',                              'Edificio 2', '2002', NULL, 'lunes',     '12:00', '13:30', '6CM4'),
        ('correoejemplo10@gmail.com', 'Ingeniería de Software',                              'Edificio 2', '2002', NULL, 'jueves',    '12:00', '13:30', '6CM4'),

        -- Prof 11: Miguel Díaz Navarro (Formación Integral e Institucional)
        ('correoejemplo11@gmail.com', 'Finanzas Empresariales',                              'Edificio 3', '1110', NULL, 'lunes',     '08:30', '10:00', '3CM2'),
        ('correoejemplo11@gmail.com', 'Finanzas Empresariales',                              'Edificio 3', '1110', NULL, 'miercoles', '08:30', '10:00', '3CM2'),
        ('correoejemplo11@gmail.com', 'Gestión Empresarial',                                 'Edificio 3', '1209', NULL, 'viernes',   '12:00', '13:30', '8CM1'),

        -- Prof 12: Patricia Herrera Campos (Evaluación y Seguimiento Académico)
        ('correoejemplo12@gmail.com', 'Formulación y Evaluación de Proyectos Informáticos',  'Edificio 2', '2003', NULL, 'lunes',     '08:30', '10:00', '5CM1'),
        ('correoejemplo12@gmail.com', 'Formulación y Evaluación de Proyectos Informáticos',  'Edificio 2', '2003', NULL, 'miercoles', '08:30', '10:00', '5CM1'),
        ('correoejemplo12@gmail.com', 'Statical Tools for Data Analytics',                   'Edificio 4', '2209', NULL, 'martes',    '10:30', '12:00', '6CM5'),

        -- Prof 13: Fernando Guzmán Ríos (Innovación Educativa)
        ('correoejemplo13@gmail.com', 'Virtual Instrumentation',                             'Edificio de Laboratorios', NULL, 'Laboratorio de Electrónica Analógica 1', 'lunes',  '13:30', '15:00', '6CV3'),
        ('correoejemplo13@gmail.com', 'Virtual Instrumentation',                             'Edificio de Laboratorios', NULL, 'Laboratorio de Electrónica Analógica 1', 'jueves', '13:30', '15:00', '6CV3'),
        ('correoejemplo13@gmail.com', 'Internet of Things',                                  'Edificio 5', '3108', NULL, 'martes',    '16:30', '18:00', '7CV2'),

        -- Prof 14: Laura Bautista Vega (UTEYCV)
        ('correoejemplo14@gmail.com', 'Web Client and Backend Development Frameworks',       'Edificio 1', '1105', 'Laboratorio de cómputo', 'lunes',     '12:00', '13:30', '7CM4'),
        ('correoejemplo14@gmail.com', 'Web Client and Backend Development Frameworks',       'Edificio 1', '1105', 'Laboratorio de cómputo', 'miercoles', '12:00', '13:30', '7CM4'),
        ('correoejemplo14@gmail.com', 'Tecnologías para el Desarrollo de Aplicaciones Web',  'Edificio 1', '1107', 'Laboratorio de cómputo', 'viernes',   '08:30', '10:00', '4CM3'),

        -- Prof 15: Daniel Salazar Peña (Formación Básica)
        ('correoejemplo15@gmail.com', 'Ecuaciones Diferenciales',                            'Edificio 2', '2003', NULL, 'lunes',     '10:30', '12:00', '3CM3'),
        ('correoejemplo15@gmail.com', 'Ecuaciones Diferenciales',                            'Edificio 2', '2003', NULL, 'miercoles', '10:30', '12:00', '3CM3'),
        ('correoejemplo15@gmail.com', 'Mecánica y Electrómagnetismo',                        'Edificio de Laboratorios', NULL, 'Laboratorio de Física', 'martes', '08:30', '10:00', '2CM3'),
        ('correoejemplo15@gmail.com', 'Mecánica y Electrómagnetismo',                        'Edificio de Laboratorios', NULL, 'Laboratorio de Física', 'jueves', '08:30', '10:00', '2CM3'),

        -- Prof 16: Verónica Mejía Aguilar (CIC)
        ('correoejemplo16@gmail.com', 'Big Data',                                            'Edificio 2', '2104', 'Laboratorio de cómputo', 'lunes',     '15:00', '16:30', '7CV3'),
        ('correoejemplo16@gmail.com', 'Big Data',                                            'Edificio 2', '2104', 'Laboratorio de cómputo', 'miercoles', '15:00', '16:30', '7CV3'),
        ('correoejemplo16@gmail.com', 'Natural Language Processing',                         'Edificio 4', '2110', NULL, 'martes',    '16:30', '18:00', '7CV4'),

        -- Prof 17: Héctor Torres Beltrán (DISC)
        ('correoejemplo17@gmail.com', 'Redes de Computadoras',                               'Edificio 1', '1104', 'Laboratorio de redes', 'lunes',     '07:00', '08:30', '5CM2'),
        ('correoejemplo17@gmail.com', 'Redes de Computadoras',                               'Edificio 1', '1104', 'Laboratorio de redes', 'miercoles', '07:00', '08:30', '5CM2'),
        ('correoejemplo17@gmail.com', 'Sistemas Operativos',                                 'Edificio 1', '1204', NULL, 'lunes',     '12:00', '13:30', '4CM4'),
        ('correoejemplo17@gmail.com', 'Sistemas Operativos',                                 'Edificio 1', '1204', NULL, 'viernes',   '12:00', '13:30', '4CM4'),
        ('correoejemplo17@gmail.com', 'Sistemas Distribuidos',                               'Edificio 5', '4008', NULL, 'martes',    '12:00', '13:30', '7CM5'),

        -- Prof 18: Gabriela Espinoza León (Formación Integral e Institucional)
        ('correoejemplo18@gmail.com', 'Liderazgo Personal',                                  'Edificio 3', '1012', NULL, 'martes',    '10:30', '12:00', '8CM2'),
        ('correoejemplo18@gmail.com', 'Liderazgo Personal',                                  'Edificio 3', '1012', NULL, 'jueves',    '10:30', '12:00', '8CM2'),
        ('correoejemplo18@gmail.com', 'Fundamentos Económicos',                              'Edificio 1', '1002', NULL, 'lunes',     '10:30', '12:00', '2CM5'),

        -- Prof 19: Andrés Rojas Ibarra (Evaluación y Seguimiento Académico)
        ('correoejemplo19@gmail.com', 'Métodos Cuantitativos para la Toma de Decisiones',    'Edificio 2', '2203', NULL, 'martes',    '13:30', '15:00', '6CV4'),
        ('correoejemplo19@gmail.com', 'Métodos Cuantitativos para la Toma de Decisiones',    'Edificio 2', '2203', NULL, 'jueves',    '13:30', '15:00', '6CV4'),
        ('correoejemplo19@gmail.com', 'Software Quality Assurance and Design Patterns',      'Edificio 5', '3208', NULL, 'viernes',   '15:00', '16:30', '6CV5'),

        -- Prof 20: Natalia Fuentes Montiel (Innovación Educativa)
        ('correoejemplo20@gmail.com', 'Virtual and Augmented Reality',                       'Edificio 2', '2105', 'Laboratorio de cómputo', 'martes',    '12:00', '13:30', '7CV5'),
        ('correoejemplo20@gmail.com', 'Virtual and Augmented Reality',                       'Edificio 2', '2105', 'Laboratorio de cómputo', 'jueves',    '12:00', '13:30', '7CV5'),
        ('correoejemplo20@gmail.com', 'Virtual Instrumentation',                             'Edificio de Laboratorios', NULL, 'Laboratorio de Sistemas Digitales 1', 'miercoles', '16:30', '18:00', '6CV6')
)
INSERT INTO public.horario (
    id_profesor,
    id_materia,
    id_lugar,
    dia,
    hora_inicio,
    hora_fin,
    tipo,
    grupo
)
SELECT
    p.id_profesor,
    m.id_materia,
    l.id_lugar,
    c.dia,
    c.hora_inicio::time,
    c.hora_fin::time,
    'clase',
    c.grupo
  FROM clases c
  JOIN public.profesor p
    ON p.correo = c.correo
  JOIN public.materia m
    ON m.nombre = c.materia_nombre
  JOIN public.edificio e
    ON e.nombre = c.edificio_nombre
  JOIN public.lugar l
    ON l.id_edificio = e.id_edificio
   AND l.nombre IS NOT DISTINCT FROM c.lugar_nombre
   AND l.subtipo IS NOT DISTINCT FROM c.lugar_subtipo
 WHERE NOT EXISTS (
     SELECT 1
       FROM public.horario h
      WHERE h.id_profesor = p.id_profesor
        AND h.dia         = c.dia
        AND h.hora_inicio = c.hora_inicio::time
 );

-- =====================================================================
-- 5. INSERTS DE HORARIOS DE ASESORÍA (tipo = 'asesoria')
--    - id_materia = NULL y grupo = NULL (requerido por chk_horario_consistencia)
--    - id_lugar = cubículo asignado del profesor (p.id_lugar)
-- =====================================================================
WITH asesorias (correo, dia, hora_inicio, hora_fin) AS (
    VALUES
        ('correoejemplo1@gmail.com',  'lunes',     '10:30', '12:00'),
        ('correoejemplo1@gmail.com',  'miercoles', '10:30', '12:00'),
        ('correoejemplo2@gmail.com',  'lunes',     '10:30', '12:00'),
        ('correoejemplo3@gmail.com',  'martes',    '10:30', '12:00'),
        ('correoejemplo3@gmail.com',  'jueves',    '10:30', '12:00'),
        ('correoejemplo4@gmail.com',  'miercoles', '10:30', '12:00'),
        ('correoejemplo5@gmail.com',  'viernes',   '10:30', '12:00'),
        ('correoejemplo6@gmail.com',  'jueves',    '12:00', '13:30'),
        ('correoejemplo7@gmail.com',  'lunes',     '12:00', '13:30'),
        ('correoejemplo8@gmail.com',  'martes',    '10:30', '12:00'),
        ('correoejemplo9@gmail.com',  'miercoles', '12:00', '13:30'),
        ('correoejemplo10@gmail.com', 'martes',    '10:30', '12:00'),
        ('correoejemplo11@gmail.com', 'jueves',    '10:30', '12:00'),
        ('correoejemplo12@gmail.com', 'viernes',   '08:30', '10:00'),
        ('correoejemplo13@gmail.com', 'miercoles', '13:30', '15:00'),
        ('correoejemplo14@gmail.com', 'jueves',    '12:00', '13:30'),
        ('correoejemplo15@gmail.com', 'viernes',   '10:30', '12:00'),
        ('correoejemplo16@gmail.com', 'jueves',    '15:00', '16:30'),
        ('correoejemplo17@gmail.com', 'jueves',    '08:30', '10:00'),
        ('correoejemplo18@gmail.com', 'miercoles', '10:30', '12:00'),
        ('correoejemplo19@gmail.com', 'lunes',     '13:30', '15:00'),
        ('correoejemplo20@gmail.com', 'viernes',   '12:00', '13:30')
)
INSERT INTO public.horario (
    id_profesor,
    id_materia,
    id_lugar,
    dia,
    hora_inicio,
    hora_fin,
    tipo,
    grupo
)
SELECT
    p.id_profesor,
    NULL,
    p.id_lugar,
    a.dia,
    a.hora_inicio::time,
    a.hora_fin::time,
    'asesoria',
    NULL
  FROM asesorias a
  JOIN public.profesor p
    ON p.correo = a.correo
 WHERE NOT EXISTS (
     SELECT 1
       FROM public.horario h
      WHERE h.id_profesor = p.id_profesor
        AND h.dia         = a.dia
        AND h.hora_inicio = a.hora_inicio::time
 );

COMMIT;

-- =====================================================================
-- 6. VERIFICACIÓN RÁPIDA (ejecuta esto para confirmar los conteos)
-- =====================================================================
SELECT 'rol'              AS tabla, COUNT(*) AS total FROM public.rol
UNION ALL
SELECT 'academia',                  COUNT(*) FROM public.academia
UNION ALL
SELECT 'edificio',                  COUNT(*) FROM public.edificio
UNION ALL
SELECT 'lugar',                     COUNT(*) FROM public.lugar
UNION ALL
SELECT 'materia',                   COUNT(*) FROM public.materia
UNION ALL
SELECT 'academia_materia',          COUNT(*) FROM public.academia_materia
UNION ALL
SELECT 'profesor',                  COUNT(*) FROM public.profesor
UNION ALL
SELECT 'profesor_con_cubiculo',     COUNT(*) FROM public.profesor WHERE id_lugar IS NOT NULL
UNION ALL
SELECT 'horario_clases',            COUNT(*) FROM public.horario  WHERE tipo = 'clase'
UNION ALL
SELECT 'horario_asesorias',         COUNT(*) FROM public.horario  WHERE tipo = 'asesoria';


-- =====================================================================
-- 7. PLANTILLA PARA ENLAZAR TUS USUARIOS DE SUPABASE AUTH
--    Ejecuta los bloques que necesites DESPUÉS de crear las cuentas en:
--    Supabase Dashboard -> Authentication -> Users -> Add user
-- =====================================================================

/*
-- A) Convertir un usuario ya creado en Auth en DOCENTE y vincularlo
--    con el registro de profesor #1 (Juan Pérez Gómez):
--    Reemplaza 'docente@escom.ipn.mx' por el correo real que creaste en Auth.

DO $$
DECLARE
    v_correo_auth     TEXT := 'docente@escom.ipn.mx';
    v_correo_profesor TEXT := 'correoejemplo1@gmail.com';
    v_id_rol_prof     INTEGER;
    v_id_usuario      INTEGER;
BEGIN
    SELECT id_rol INTO v_id_rol_prof
      FROM public.rol
     WHERE tipo = 'profesor'
     LIMIT 1;

    UPDATE public.usuario
       SET id_rol = v_id_rol_prof
     WHERE lower(correo) = lower(v_correo_auth)
    RETURNING id_usuario INTO v_id_usuario;

    IF v_id_usuario IS NULL THEN
        RAISE EXCEPTION 'No existe usuario con correo %. Créalo primero en Supabase Auth -> Users.', v_correo_auth;
    END IF;

    -- Si ya existe un profesor con ese mismo correo de Auth, lo enlazamos directo;
    -- si no, enlazamos el profesor de prueba (v_correo_profesor) y actualizamos su correo.
    UPDATE public.profesor
       SET id_usuario = v_id_usuario
     WHERE lower(correo) = lower(v_correo_auth);

    IF NOT FOUND THEN
        UPDATE public.profesor
           SET id_usuario = v_id_usuario,
               correo     = v_correo_auth
         WHERE lower(correo) = lower(v_correo_profesor)
            OR id_usuario = v_id_usuario;
    END IF;
END $$;
*/

/*
-- B) Agregar 2 profesores favoritos de prueba a un usuario ALUMNO:
--    Reemplaza 'alumno@escom.ipn.mx' por el correo real del alumno en Auth.

INSERT INTO public.favorito (id_usuario, id_profesor)
SELECT u.id_usuario, p.id_profesor
  FROM public.usuario u
  JOIN public.profesor p
    ON p.correo IN ('correoejemplo1@gmail.com', 'correoejemplo3@gmail.com')
 WHERE lower(u.correo) = lower('alumno@escom.ipn.mx')
ON CONFLICT (id_usuario, id_profesor) DO NOTHING;
*/
