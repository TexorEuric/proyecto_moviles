-- =============================================
-- MATERIAS DE INGENIERÍA EN SISTEMAS
-- COMPUTACIONALES (ISC)
-- =============================================

INSERT INTO materia (nombre,semestre)
SELECT datos.nombre, datos.semestre
FROM (VALUES
    ('Cálculo',1),
    ('Análisis Vectorial',1),
    ('Matemáticas Discretas',1),
    ('Comunicación Oral y Escrita',1),
    ('Fundamentos de Programación',1),

    ('Algoritmos y Estructuras de Datos',2),
    ('Fundamentos Económicos',2),
    ('Ingeniería, Ética y Sociedad',2),
    ('Mecánica y Electrómagnetismo',2),
    ('Cálculo Aplicado',2),
    ('Álgebra Lineal',2),

    ('Ecuaciones Diferenciales',3),
    ('Circuitos Eléctricos',3),
    ('Fundamentos de Diseño Digital',3),
    ('Bases de Datos',3),
    ('Finanzas Empresariales',3),
    ('Paradigmas de Programación',3),
    ('Análisis y Diseño de Algoritmos',3),

    ('Teoría de la Computación',4),
    ('Sistemas Operativos',4),
    ('Tecnologías para el Desarrollo de Aplicaciones Web',4),
    ('Diseño de Sistemas Digitales',4),
    ('Electrónica Analógica',4),
    ('Matemáticas Avanzadas para la Ingeniería',4),
    ('Probabilidad y Estadística',4),

    ('Procesamiento Digital de Señales',5),
    ('Instrumentación y Control',5),
    ('Arquitectura de Computadoras',5),
    ('Análisis y Diseño de Sistemas',5),
    ('Formulación y Evaluación de Proyectos Informáticos',5),
    ('Compiladores',5),
    ('Redes de Computadoras',5),

    ('Aplicaciones para Comunicaciones en Red',6),
    ('Inteligencia Artificial',6),
    ('Ingeniería de Software',6),
    ('Métodos Cuantitativos para la Toma de Decisiones',6),
    ('Sistemas en Chip',6),

    ('Desarrollo de Aplicaciones Móviles Nativas',7),
    ('Sistemas Distribuidos',7),
    ('Administración de Servicios en Red',7),

    ('Desarrollo de Habilidades Sociales para la Alta Dirección',8),
    ('Gestión Empresarial',8),
    ('Liderazgo Personal',8),
    
    ('Cellular Automata',6),
    ('Complex Systems',7),
    ('Machine Learning',6),
    ('Image Analysis',7),
    ('Introduction to Cryptography',6),
    ('Selected Topics in Cryptography',7),
    ('Computer Graphics',6),
    ('Virtual and Augmented Reality',7),
    ('Software Quality Assurance and Design Patterns',6),
    ('Web Client and Backend Development Frameworks',7),
    ('Computer Security',6),
    ('IT Governance',7),
    ('Genetic Algorithms',6),
    ('Bioinformatics',7),
    ('Statical Tools for Data Analytics',6),
    ('Data Mining',7),
    ('High Technology Enterprise Management',6),
    ('Economic Engineering',7),
    ('Non-Relational Databases',6),
    ('Big Data',7),
    ('Embedded Systems',6),
    ('Internet of Things',7),
    ('Computing Selected Topics I',6),
    ('Computing Selected Topics II',7),
    ('Natural Language Processing',7),
    ('Virtual Instrumentation',6),
    ('Virtual Instrumentation Applications',7)

) AS datos(nombre, semestre)
ON CONFLICT (nombre)
DO UPDATE SET semestre = EXCLUDED.semestre;

-- =============================================
-- RELACIONES ENTRE ACADEMIAS Y MATERIAS
-- Clasificación propuesta para ISC
-- 77 relaciones
-- =============================================

WITH datos (academia, materia) AS (
    VALUES

    -- =========================================
    -- 1. UNIDAD DE TECNOLOGÍA EDUCATIVA Y
    --    CAMPUS VIRTUAL
    -- =========================================

    ('Unidad de Tecnología Educativa y Campus Virtual', 'Desarrollo de Aplicaciones Móviles Nativas'),
    ('Unidad de Tecnología Educativa y Campus Virtual', 'Tecnologías para el Desarrollo de Aplicaciones Web'),
    ('Unidad de Tecnología Educativa y Campus Virtual', 'Virtual and Augmented Reality'),
    ('Unidad de Tecnología Educativa y Campus Virtual', 'Web Client and Backend Development Frameworks'),

    -- =========================================
    -- 2. DEPARTAMENTO DE FORMACIÓN BÁSICA
    -- =========================================

    ('Departamento de Formación Básica', 'Álgebra Lineal'),
    ('Departamento de Formación Básica', 'Análisis Vectorial'),
    ('Departamento de Formación Básica', 'Cálculo'),
    ('Departamento de Formación Básica', 'Cálculo Aplicado'),
    ('Departamento de Formación Básica', 'Ecuaciones Diferenciales'),
    ('Departamento de Formación Básica', 'Matemáticas Avanzadas para la Ingeniería'),
    ('Departamento de Formación Básica', 'Matemáticas Discretas'),
    ('Departamento de Formación Básica', 'Mecánica y Electrómagnetismo'),
    ('Departamento de Formación Básica', 'Probabilidad y Estadística'),

    -- =========================================
    -- 3. DEPARTAMENTO DE INNOVACIÓN EDUCATIVA
    -- =========================================

    ('Departamento de Innovación Educativa', 'Internet of Things'),
    ('Departamento de Innovación Educativa', 'Virtual and Augmented Reality'),
    ('Departamento de Innovación Educativa', 'Virtual Instrumentation'),

    -- =========================================
    -- 4. DEPARTAMENTO DE INGENIERÍA EN
    --    SISTEMAS COMPUTACIONALES
    -- =========================================

    ('Departamento de Ingeniería en Sistemas Computacionales', 'Administración de Servicios en Red'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Algoritmos y Estructuras de Datos'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Análisis y Diseño de Algoritmos'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Análisis y Diseño de Sistemas'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Aplicaciones para Comunicaciones en Red'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Arquitectura de Computadoras'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Bases de Datos'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Circuitos Eléctricos'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Compiladores'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Desarrollo de Aplicaciones Móviles Nativas'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Diseño de Sistemas Digitales'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Electrónica Analógica'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Embedded Systems'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Fundamentos de Diseño Digital'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Fundamentos de Programación'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Ingeniería de Software'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Instrumentación y Control'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Internet of Things'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Non-Relational Databases'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Paradigmas de Programación'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Redes de Computadoras'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Sistemas Distribuidos'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Sistemas en Chip'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Sistemas Operativos'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Tecnologías para el Desarrollo de Aplicaciones Web'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Teoría de la Computación'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Virtual Instrumentation'),
    ('Departamento de Ingeniería en Sistemas Computacionales', 'Virtual Instrumentation Applications'),

    -- =========================================
    -- 5. DEPARTAMENTO DE FORMACIÓN INTEGRAL
    --    E INSTITUCIONAL
    -- =========================================

    ('Departamento de Formación Integral e Institucional', 'Comunicación Oral y Escrita'),
    ('Departamento de Formación Integral e Institucional', 'Desarrollo de Habilidades Sociales para la Alta Dirección'),
    ('Departamento de Formación Integral e Institucional', 'Economic Engineering'),
    ('Departamento de Formación Integral e Institucional', 'Finanzas Empresariales'),
    ('Departamento de Formación Integral e Institucional', 'Formulación y Evaluación de Proyectos Informáticos'),
    ('Departamento de Formación Integral e Institucional', 'Fundamentos Económicos'),
    ('Departamento de Formación Integral e Institucional', 'Gestión Empresarial'),
    ('Departamento de Formación Integral e Institucional', 'High Technology Enterprise Management'),
    ('Departamento de Formación Integral e Institucional', 'Ingeniería, Ética y Sociedad'),
    ('Departamento de Formación Integral e Institucional', 'IT Governance'),
    ('Departamento de Formación Integral e Institucional', 'Liderazgo Personal'),

    -- =========================================
    -- 6. DEPARTAMENTO DE CIENCIAS E INGENIERÍA
    --    DE LA COMPUTACIÓN
    -- =========================================

    ('Departamento de Ciencias e Ingeniería de la Computación', 'Big Data'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Bioinformatics'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Cellular Automata'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Complex Systems'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Computer Graphics'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Computer Security'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Computing Selected Topics I'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Computing Selected Topics II'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Data Mining'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Genetic Algorithms'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Image Analysis'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Inteligencia Artificial'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Introduction to Cryptography'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Machine Learning'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Natural Language Processing'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Procesamiento Digital de Señales'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Selected Topics in Cryptography'),
    ('Departamento de Ciencias e Ingeniería de la Computación', 'Statical Tools for Data Analytics'),

    -- =========================================
    -- 7. DEPARTAMENTO DE EVALUACIÓN Y
    --    SEGUIMIENTO ACADÉMICO
    -- =========================================

    ('Departamento de Evaluación y Seguimiento Académico', 'Formulación y Evaluación de Proyectos Informáticos'),
    ('Departamento de Evaluación y Seguimiento Académico', 'Métodos Cuantitativos para la Toma de Decisiones'),
    ('Departamento de Evaluación y Seguimiento Académico', 'Software Quality Assurance and Design Patterns'),
    ('Departamento de Evaluación y Seguimiento Académico', 'Statical Tools for Data Analytics')
)

INSERT INTO academia_materia (id_academia, id_materia)
SELECT
    a.id_academia,
    m.id_materia
FROM datos d
INNER JOIN academia a
    ON a.nombre = d.academia
INNER JOIN materia m
    ON m.nombre = d.materia
ON CONFLICT (id_academia, id_materia) DO NOTHING;

---------------------------
-- INSERTS PARA HORARIOS --
---------------------------
-- Nota: Los horarios dependen de `public.profesor`, que se inserta en
-- `1_casos_uso_alumno.sql`. Por eso los inserts de horarios (clases y
-- asesorías), cubículos y enlaces con Auth están en:
--   `lib/scripts/5_datos_completos_y_enlaces.sql`
