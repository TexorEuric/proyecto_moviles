------------------------------------------------------
------------------------------------------------------
----------- CASOS DE USO DE LAS INTERFACES -----------  
------------------------------------------------------
------------------------------------------------------

------------------------
-- INSERT'S DE PRUEBA --
------------------------

WITH academias AS (
    SELECT id_academia,
           ROW_NUMBER() OVER (ORDER BY id_academia) AS pos,
           COUNT(*)     OVER ()                     AS total
    FROM academia
),
datos (n, nombre, apellidos, correo, foto, disponibilidad) AS (
    VALUES
    ( 1, 'Juan',     'Pérez Gómez',      'correoejemplo1@gmail.com',  NULL,                       'libre'),
    ( 2, 'Marisol',  'Álvarez Ruiz',     'correoejemplo2@gmail.com',  'profesores/prof_02.jpg',   'en_clase'),
    ( 3, 'Carlos',   'Alvarado Díaz',    'correoejemplo3@gmail.com',  NULL,                       'asesoria'),
    ( 4, 'Lucía',    'Zamora Herrera',   'correoejemplo4@gmail.com',  'profesores/prof_04.jpg',   'ocupado'),
    ( 5, 'Pedro',    'Núñez Castillo',   'correoejemplo5@gmail.com',  NULL,                       'libre'),
    ( 6, 'Ana',      'Ramírez Soto',     'correoejemplo6@gmail.com',  NULL,                       'libre'),
    ( 7, 'Jorge',    'Pérez Gómez',      'correoejemplo7@gmail.com',  'profesores/prof_07.jpg',   'en_clase'),
    ( 8, 'Elena',    'Ávila Mendoza',    'correoejemplo8@gmail.com',  NULL,                       'asesoria'),
    ( 9, 'Roberto',  'Cruz Valdés',      'correoejemplo9@gmail.com',  NULL,                       'libre'),
    (10, 'Sofía',    'Ortega Luna',      'correoejemplo10@gmail.com', 'profesores/prof_10.jpg',   'ocupado'),
    (11, 'Miguel',   'Díaz Navarro',     'correoejemplo11@gmail.com', NULL,                       'libre'),
    (12, 'Patricia', 'Herrera Campos',   'correoejemplo12@gmail.com', NULL,                       'en_clase'),
    (13, 'Fernando', 'Guzmán Ríos',      'correoejemplo13@gmail.com', 'profesores/prof_13.jpg',   'libre'),
    (14, 'Laura',    'Bautista Vega',    'correoejemplo14@gmail.com', NULL,                       'asesoria'),
    (15, 'Daniel',   'Salazar Peña',     'correoejemplo15@gmail.com', NULL,                       'libre'),
    (16, 'Verónica', 'Mejía Aguilar',    'correoejemplo16@gmail.com', 'profesores/prof_16.jpg',   'ocupado'),
    (17, 'Héctor',   'Torres Beltrán',   'correoejemplo17@gmail.com', NULL,                       'libre'),
    (18, 'Gabriela', 'Espinoza León',    'correoejemplo18@gmail.com', NULL,                       'en_clase'),
    (19, 'Andrés',   'Rojas Ibarra',     'correoejemplo19@gmail.com', 'profesores/prof_19.jpg',   'libre'),
    (20, 'Natalia',  'Fuentes Montiel',  'correoejemplo20@gmail.com', NULL,                       'asesoria')
)
INSERT INTO profesor (id_academia, nombre, apellidos, correo, foto, disponibilidad)
SELECT a.id_academia, d.nombre, d.apellidos, d.correo, d.foto, d.disponibilidad
FROM datos d
JOIN academias a ON a.pos = ((d.n - 1) % a.total) + 1
ORDER BY d.n;

------------------------------------------------------------------------------
-- Función para listar 10 profesores en orden alfabetico, filtro por nombre --
------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION listar_profesores(
    p_pagina      integer DEFAULT 1,
    p_tamano      integer DEFAULT 10,
    p_busqueda    text    DEFAULT NULL,
    p_id_academia integer DEFAULT NULL,
    p_id_materia  integer DEFAULT NULL
)
RETURNS TABLE (
    id_profesor      integer,
    nombre_completo  text,
    foto             text,
    departamento     text,
    total_profesores bigint
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        p.id_profesor,
        (p.apellidos || ', ' || p.nombre)::text,
        p.foto,
        a.nombre::text,
        COUNT(*) OVER ()
    FROM profesor p
    JOIN academia a ON a.id_academia = p.id_academia
    WHERE (p_id_academia IS NULL OR p.id_academia = p_id_academia)
      AND (p_id_materia IS NULL OR EXISTS (
              SELECT 1
              FROM horario h
              WHERE h.id_profesor = p.id_profesor
                AND h.id_materia  = p_id_materia
          ))
      AND NOT EXISTS (
          SELECT 1
          FROM regexp_split_to_table(trim(coalesce(p_busqueda, '')), '\s+') AS t(palabra)
          WHERE t.palabra <> ''
            AND strpos(unaccent(lower(p.nombre || ' ' || p.apellidos)),
                       unaccent(lower(t.palabra))) = 0
      )
    ORDER BY unaccent(lower(p.apellidos)),
             unaccent(lower(p.nombre)),
             p.id_profesor
    LIMIT p_tamano
    OFFSET (GREATEST(p_pagina, 1) - 1) * p_tamano;
$$;

--------------------------------------
-- Validación del filtro profesores --
--------------------------------------

SELECT * FROM listar_profesores(1, 10, 'perez');       -- Juan y Jorge Pérez Gómez
SELECT * FROM listar_profesores(1, 10, 'gomez juan');  -- solo Juan, palabras en desorden
SELECT * FROM listar_profesores(1, 10, 'alva');        -- Alvarado y Álvarez (no Ávila)
SELECT * FROM listar_profesores(1, 10, 'xyz');         -- ninguna fila
SELECT * FROM listar_profesores(1, 10, '   ');         -- todos, como sin filtro

-- Mostrar los ids de tus academias
SELECT id_academia, nombre FROM academia ORDER BY id_academia;

-- Filtro por academia (cambia el 1 por un id de la consulta anterior)
SELECT * FROM listar_profesores(p_id_academia => 1);

-- Academia y búsqueda combinadas
SELECT * FROM listar_profesores(p_busqueda => 'perez', p_id_academia => 1);

-- Sin filtros, igual que antes
SELECT * FROM listar_profesores();

--------------------------------------------------------------------
-- Función para mostrar los datos de un profesor en el directorio --
--------------------------------------------------------------------

CREATE OR REPLACE FUNCTION vista_profesor(p_id_profesor INTEGER)
RETURNS TABLE (
    id_profesor INTEGER,
    nombre_completo TEXT,
    contacto VARCHAR(254),
    departamento VARCHAR(100),
    disponibilidad VARCHAR(10)
)
AS $$
BEGIN
    RETURN QUERY
    SELECT
        p.id_profesor,
        CONCAT(p.nombre, ' ', p.apellidos)::TEXT,
        p.correo,
        a.nombre,
        p.disponibilidad
    FROM profesor p
    LEFT JOIN usuario u
        ON p.id_usuario = u.id_usuario
    INNER JOIN academia a
        ON p.id_academia = a.id_academia
    WHERE p.id_profesor = p_id_profesor;
END;
$$ LANGUAGE plpgsql;

---------------------------------------------------
-- Validación del la vista de datos del profesor --
---------------------------------------------------

SELECT * FROM vista_profesor(1);

-----------------------------------------------------------------------
-- Función para actualizar manualmente disponibilidad de un profesor --
-----------------------------------------------------------------------

CREATE OR REPLACE FUNCTION actualizar_disponibilidad(
    p_id_profesor INTEGER,
    p_disponibilidad VARCHAR
)
RETURNS BOOLEAN
AS $$
BEGIN
    -- Validar que el estado sea permitido manualmente
    IF p_disponibilidad NOT IN ('libre', 'asesoria', 'ocupado') THEN
        RAISE EXCEPTION 'Estado de disponibilidad no permitido para actualización manual';
    END IF;

    -- Actualizar disponibilidad del profesor
    UPDATE profesor
    SET disponibilidad = p_disponibilidad
    WHERE id_profesor = p_id_profesor;

    -- Comprobar si se encontró el profesor
    IF NOT FOUND THEN
        RETURN FALSE;
    END IF;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-------------------------------------------------------------------
-- Validación actualización manual de disponibilidad de profesor --
-------------------------------------------------------------------

-- Consultar estado actual

SELECT id_profesor, nombre, disponibilidad
FROM profesor
WHERE id_profesor = 1;

-- Probar tres actualizaciones
SELECT actualizar_disponibilidad(1, 'ocupado');

SELECT actualizar_disponibilidad(1, 'asesoria');

SELECT actualizar_disponibilidad(1, 'libre');