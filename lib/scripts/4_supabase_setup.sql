-- =====================================================================
-- App ESCOM · Configuración específica para Supabase
-- Ejecutar en Supabase -> SQL Editor DESPUÉS de:
--   1) tablas_sistema_academico.sql
--   2) 1_inserts_sistema_academico.sql
--   3) 2_inserts_sistema_academico.sql
--   4) 3_inserts_sistema_academico.sql
--   5) 1_casos_uso_alumno.sql (solo la sección de inserts y funciones)
-- Y DESPUÉS de este archivo ejecutar:
--   7) 5_datos_completos_y_enlaces.sql (coordenadas, cubículos y horarios)
-- =====================================================================

BEGIN;

-- 1. Asegurar extensión unaccent (usada por listar_profesores)
CREATE EXTENSION IF NOT EXISTS unaccent;

-- 2. Vincular usuario.auth_id con auth.users(id) de Supabase Auth
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_usuario_auth'
    ) THEN
        ALTER TABLE public.usuario
            ADD CONSTRAINT fk_usuario_auth
            FOREIGN KEY (auth_id) REFERENCES auth.users (id)
            ON DELETE CASCADE;
    END IF;
END $$;

-- 3. Función trigger para enlazar o crear el registro en public.usuario
--    automáticamente cuando un usuario se registra en Supabase Auth.
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_id_rol_alumno INTEGER;
    v_username      VARCHAR(60);
    v_nombre        VARCHAR(100);
BEGIN
    -- Si ya existe un usuario precargado con el mismo correo, solo enlaza su auth_id
    UPDATE public.usuario
       SET auth_id = NEW.id
     WHERE lower(correo) = lower(NEW.email)
       AND auth_id IS NULL;

    IF FOUND THEN
        RETURN NEW;
    END IF;

    SELECT id_rol INTO v_id_rol_alumno
      FROM public.rol
     WHERE tipo = 'alumno'
     LIMIT 1;

    IF v_id_rol_alumno IS NOT NULL THEN
        v_nombre := COALESCE(
            NULLIF(TRIM(NEW.raw_user_meta_data ->> 'nombre'), ''),
            split_part(COALESCE(NEW.email, 'usuario'), '@', 1)
        );
        v_username := LEFT(
            COALESCE(
                NULLIF(TRIM(NEW.raw_user_meta_data ->> 'usuario'), ''),
                split_part(COALESCE(NEW.email, 'user'), '@', 1) || '_' || LEFT(NEW.id::text, 6)
            ),
            60
        );

        INSERT INTO public.usuario (id_rol, auth_id, nombre, usuario, correo)
        VALUES (v_id_rol_alumno, NEW.id, v_nombre, v_username, NEW.email)
        ON CONFLICT (correo) DO UPDATE SET auth_id = EXCLUDED.auth_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

-- 4. Row Level Security (RLS)
ALTER TABLE public.rol              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usuario          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academia         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.edificio         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lugar            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profesor         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.materia          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academia_materia ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.horario          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorito         ENABLE ROW LEVEL SECURITY;

-- Lectura de catálogos públicos y directorio para anon / authenticated
DROP POLICY IF EXISTS "Lectura publica rol" ON public.rol;
CREATE POLICY "Lectura publica rol" ON public.rol
    FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "Lectura publica academia" ON public.academia;
CREATE POLICY "Lectura publica academia" ON public.academia
    FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "Lectura publica edificio" ON public.edificio;
CREATE POLICY "Lectura publica edificio" ON public.edificio
    FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "Lectura publica lugar" ON public.lugar;
CREATE POLICY "Lectura publica lugar" ON public.lugar
    FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "Lectura publica materia" ON public.materia;
CREATE POLICY "Lectura publica materia" ON public.materia
    FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "Lectura publica academia_materia" ON public.academia_materia;
CREATE POLICY "Lectura publica academia_materia" ON public.academia_materia
    FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "Lectura publica profesor" ON public.profesor;
CREATE POLICY "Lectura publica profesor" ON public.profesor
    FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "Lectura publica horario" ON public.horario;
CREATE POLICY "Lectura publica horario" ON public.horario
    FOR SELECT TO anon, authenticated USING (true);

-- Usuario: cada usuario autenticado puede ver y editar su propio perfil
DROP POLICY IF EXISTS "Usuario ve su perfil" ON public.usuario;
CREATE POLICY "Usuario ve su perfil" ON public.usuario
    FOR SELECT TO authenticated
    USING (auth.uid() = auth_id);

DROP POLICY IF EXISTS "Usuario actualiza su perfil" ON public.usuario;
CREATE POLICY "Usuario actualiza su perfil" ON public.usuario
    FOR UPDATE TO authenticated
    USING (auth.uid() = auth_id)
    WITH CHECK (auth.uid() = auth_id);

-- Favoritos: cada usuario autenticado gestiona solo sus favoritos
DROP POLICY IF EXISTS "Usuario ve sus favoritos" ON public.favorito;
CREATE POLICY "Usuario ve sus favoritos" ON public.favorito
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.usuario u
             WHERE u.id_usuario = favorito.id_usuario
               AND u.auth_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "Usuario agrega favoritos" ON public.favorito;
CREATE POLICY "Usuario agrega favoritos" ON public.favorito
    FOR INSERT TO authenticated
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.usuario u
             WHERE u.id_usuario = favorito.id_usuario
               AND u.auth_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "Usuario elimina favoritos" ON public.favorito;
CREATE POLICY "Usuario elimina favoritos" ON public.favorito
    FOR DELETE TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.usuario u
             WHERE u.id_usuario = favorito.id_usuario
               AND u.auth_id = auth.uid()
        )
    );

-- Profesor: el profesor autenticado puede actualizar su propia disponibilidad/ubicación
DROP POLICY IF EXISTS "Profesor actualiza su perfil" ON public.profesor;
CREATE POLICY "Profesor actualiza su perfil" ON public.profesor
    FOR UPDATE TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.usuario u
             WHERE u.id_usuario = profesor.id_usuario
               AND u.auth_id = auth.uid()
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.usuario u
             WHERE u.id_usuario = profesor.id_usuario
               AND u.auth_id = auth.uid()
        )
    );

-- Horario: el profesor autenticado puede gestionar sus propios horarios
DROP POLICY IF EXISTS "Profesor gestiona sus horarios" ON public.horario;
CREATE POLICY "Profesor gestiona sus horarios" ON public.horario
    FOR ALL TO authenticated
    USING (
        EXISTS (
            SELECT 1
              FROM public.profesor p
              JOIN public.usuario u ON u.id_usuario = p.id_usuario
             WHERE p.id_profesor = horario.id_profesor
               AND u.auth_id = auth.uid()
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1
              FROM public.profesor p
              JOIN public.usuario u ON u.id_usuario = p.id_usuario
             WHERE p.id_profesor = horario.id_profesor
               AND u.auth_id = auth.uid()
        )
    );

-- 5. Permisos de ejecución sobre las funciones RPC (si ya existen)
DO $$
BEGIN
    IF to_regprocedure('public.listar_profesores(integer,integer,text,integer,integer)') IS NOT NULL THEN
        GRANT EXECUTE ON FUNCTION public.listar_profesores(integer, integer, text, integer, integer)
            TO anon, authenticated;
    END IF;

    IF to_regprocedure('public.vista_profesor(integer)') IS NOT NULL THEN
        GRANT EXECUTE ON FUNCTION public.vista_profesor(integer)
            TO anon, authenticated;
    END IF;

    IF to_regprocedure('public.actualizar_disponibilidad(integer,character varying)') IS NOT NULL THEN
        GRANT EXECUTE ON FUNCTION public.actualizar_disponibilidad(integer, varchar)
            TO authenticated;
    END IF;
END $$;

COMMIT;
