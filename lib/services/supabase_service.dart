import 'package:flutter/foundation.dart';
import 'package:proyecto_moviles/data/app_data.dart';
import 'package:proyecto_moviles/services/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Excepción legible para el usuario originada en operaciones con Supabase.
class SupabaseAppException implements Exception {
  final String message;
  final String? code;

  const SupabaseAppException(this.message, {this.code});

  @override
  String toString() => message;
}

/// Perfil del usuario autenticado (tabla `usuario` + `rol` + posible `profesor`).
class PerfilUsuarioDb {
  final int idUsuario;
  final String authId;
  final String nombre;
  final String usuario;
  final String correo;
  final String? foto;
  final String rol; // 'alumno' | 'profesor' | 'administrador'
  final int? idProfesor;

  const PerfilUsuarioDb({
    required this.idUsuario,
    required this.authId,
    required this.nombre,
    required this.usuario,
    required this.correo,
    required this.rol,
    this.foto,
    this.idProfesor,
  });

  bool get esProfesor => rol == 'profesor';
  bool get esAdmin => rol == 'administrador';
}

/// Registro devuelto por la función RPC `listar_profesores`.
class ProfesorListadoDb {
  final int idProfesor;
  final String nombreCompleto;
  final String? foto;
  final String departamento;
  final int totalProfesores;

  const ProfesorListadoDb({
    required this.idProfesor,
    required this.nombreCompleto,
    required this.departamento,
    required this.totalProfesores,
    this.foto,
  });

  factory ProfesorListadoDb.fromMap(Map<String, dynamic> map) {
    return ProfesorListadoDb(
      idProfesor: (map['id_profesor'] as num).toInt(),
      nombreCompleto: (map['nombre_completo'] ?? '').toString(),
      foto: map['foto']?.toString(),
      departamento: (map['departamento'] ?? '').toString(),
      totalProfesores: (map['total_profesores'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Registro devuelto por la función RPC `vista_profesor`.
class VistaProfesorDb {
  final int idProfesor;
  final String nombreCompleto;
  final String contacto;
  final String departamento;
  final Estado disponibilidad;

  const VistaProfesorDb({
    required this.idProfesor,
    required this.nombreCompleto,
    required this.contacto,
    required this.departamento,
    required this.disponibilidad,
  });

  factory VistaProfesorDb.fromMap(Map<String, dynamic> map) {
    return VistaProfesorDb(
      idProfesor: (map['id_profesor'] as num).toInt(),
      nombreCompleto: (map['nombre_completo'] ?? '').toString(),
      contacto: (map['contacto'] ?? '').toString(),
      departamento: (map['departamento'] ?? '').toString(),
      disponibilidad: SupabaseService.estadoDesdeDb(
        map['disponibilidad']?.toString(),
      ),
    );
  }
}

/// Servicio principal para interactuar con la base de datos PostgreSQL en Supabase.
///
/// Alineado con el esquema en:
/// - `lib/scripts/tablas_sistema_academico.sql`
/// - `lib/scripts/1_casos_uso_alumno.sql`
/// - `lib/scripts/4_supabase_setup.sql`
class SupabaseService {
  const SupabaseService._();

  static SupabaseClient get _db => SupabaseConfig.client;

  static bool get disponible => SupabaseConfig.isInitialized;

  // ---------------------------------------------------------------------------
  // Conversores de convenciones de la BD (sin acentos)
  // ---------------------------------------------------------------------------

  static Estado estadoDesdeDb(String? valor) {
    return switch (valor?.toLowerCase().trim()) {
      'en_clase' => Estado.enClase,
      'asesoria' => Estado.asesoria,
      'ocupado' => Estado.ocupado,
      _ => Estado.libre,
    };
  }

  static String estadoADb(Estado estado) {
    return switch (estado) {
      Estado.libre => 'libre',
      Estado.enClase => 'en_clase',
      Estado.asesoria => 'asesoria',
      Estado.ocupado => 'ocupado',
    };
  }

  static String normalizarDiaDb(String dia) {
    return dia
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u');
  }

  /// Convierte el día almacenado en PostgreSQL (sin acentos) a la clave de la UI.
  static String diaDesdeDb(String diaDb) {
    return switch (normalizarDiaDb(diaDb)) {
      'lunes' => 'LUNES',
      'martes' => 'MARTES',
      'miercoles' => 'MIÉRCOLES',
      'jueves' => 'JUEVES',
      'viernes' => 'VIERNES',
      'sabado' => 'SÁBADO',
      'domingo' => 'DOMINGO',
      _ => diaDb.toUpperCase(),
    };
  }

  /// Normaliza una hora PostgreSQL (`HH:mm:ss` o `HH:mm`) al formato `HH:mm`.
  static String formatearHoraCorta(String horaDb) {
    final partes = horaDb.trim().split(':');
    if (partes.length < 2) return horaDb.trim();
    final h = partes[0].padLeft(2, '0');
    final m = partes[1].padLeft(2, '0');
    return '$h:$m';
  }

  /// Devuelve el día de la semana en formato BD (`lunes`..`domingo`).
  static String diaActualDb([DateTime? fecha]) {
    final dt = fecha ?? DateTime.now();
    return switch (dt.weekday) {
      DateTime.monday => 'lunes',
      DateTime.tuesday => 'martes',
      DateTime.wednesday => 'miercoles',
      DateTime.thursday => 'jueves',
      DateTime.friday => 'viernes',
      DateTime.saturday => 'sabado',
      _ => 'domingo',
    };
  }

  /// Convierte una hora `HH:mm` o `HH:mm:ss` a minutos desde medianoche.
  static int minutosDesdeHoraDb(String horaDb) {
    final partes = horaDb.trim().split(':');
    final h = int.tryParse(partes.first) ?? 0;
    final m = partes.length > 1 ? (int.tryParse(partes[1]) ?? 0) : 0;
    return h * 60 + m;
  }

  /// Resuelve el `id_lugar` en `AppData.lugares` a partir de una etiqueta de salón
  /// como `'SALÓN 2002'`, `'2002'` o `'Laboratorio de Física'`.
  static int? buscarIdLugarEnCatalogo(
    String etiqueta,
    List<Map<String, dynamic>> catalogoLugares,
  ) {
    if (catalogoLugares.isEmpty) return null;
    final limpia = etiqueta
        .trim()
        .replaceFirst(RegExp(r'^(SAL[ÓO]N|LAB\.?|CUB[ÍI]CULO)\s+', caseSensitive: false), '')
        .trim()
        .toLowerCase();
    if (limpia.isEmpty) return null;

    for (final l in catalogoLugares) {
      final nom = (l['nombre'] ?? '').toString().trim().toLowerCase();
      final sub = (l['subtipo'] ?? '').toString().trim().toLowerCase();
      if (nom == limpia || sub == limpia) {
        return (l['id_lugar'] as num?)?.toInt();
      }
    }
    return null;
  }

  /// Etiqueta corta legible para un registro de `public.lugar`.
  static String nombreCortoLugar(Map<String, dynamic>? lugarMap) {
    if (lugarMap == null) return 'Sin asignar';
    final nombre = lugarMap['nombre']?.toString().trim();
    if (nombre != null && nombre.isNotEmpty) return nombre;
    final subtipo = lugarMap['subtipo']?.toString().trim();
    if (subtipo != null && subtipo.isNotEmpty) return subtipo;
    return 'Lugar #${lugarMap['id_lugar'] ?? ''}';
  }

  /// Etiqueta descriptiva para selectores (ej. `2108 · Edificio 4 (Piso 1)`).
  static String etiquetaLugar(Map<String, dynamic> lugarMap) {
    final base = nombreCortoLugar(lugarMap);
    final subtipo = lugarMap['subtipo']?.toString().trim();
    final edifMap = lugarMap['edificio'];
    final edif = edifMap is Map<String, dynamic>
        ? edifMap['nombre']?.toString().trim()
        : null;
    final piso = lugarMap['piso'];
    final pisoTexto = piso == 0 ? 'PB' : (piso != null ? 'Piso $piso' : null);

    final partes = <String>[base];
    if (subtipo != null &&
        subtipo.isNotEmpty &&
        subtipo.toLowerCase() != base.toLowerCase()) {
      partes.add(subtipo);
    }
    if (edif != null && edif.isNotEmpty) {
      partes.add(pisoTexto != null ? '$edif ($pisoTexto)' : edif);
    }
    return partes.join(' · ');
  }

  /// Traduce códigos de error PostgreSQL documentados en `tablas_sistema_academico.sql`.
  static SupabaseAppException traducirError(Object error) {
    if (error is SupabaseAppException) return error;

    if (error is PostgrestException) {
      return switch (error.code) {
        '23505' => const SupabaseAppException(
            'El dato ya existe (correo, usuario o registro duplicado).',
            code: '23505',
          ),
        '23503' => const SupabaseAppException(
            'No se puede completar la operación porque el registro depende de otro o tiene elementos asociados.',
            code: '23503',
          ),
        '23514' => const SupabaseAppException(
            'Valor no permitido o bloque de horario incompleto.',
            code: '23514',
          ),
        '42501' => const SupabaseAppException(
            'No tienes permisos para realizar esta acción en la base de datos.',
            code: '42501',
          ),
        _ => SupabaseAppException(
            error.message.isNotEmpty
                ? error.message
                : 'Error de base de datos (${error.code ?? 'desconocido'}).',
            code: error.code,
          ),
      };
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        return const SupabaseAppException('Correo o contraseña incorrectos.');
      }
      if (msg.contains('email not confirmed')) {
        return const SupabaseAppException(
          'Tu correo aún no ha sido confirmado.',
        );
      }
      return SupabaseAppException(error.message, code: error.statusCode);
    }

    return SupabaseAppException(error.toString());
  }

  // ---------------------------------------------------------------------------
  // Diagnóstico de conexión
  // ---------------------------------------------------------------------------

  /// Verifica que la conexión a Supabase responda correctamente.
  static Future<bool> probarConexion() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return false;
    try {
      await client.from('edificio').select('id_edificio').limit(1);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] Error probando conexión: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Autenticación y perfil (`auth.users` + `public.usuario` + `public.rol`)
  // ---------------------------------------------------------------------------

  static User? get usuarioAuthActual =>
      SupabaseConfig.clientOrNull?.auth.currentUser;

  /// Inicia sesión con correo y contraseña en Supabase Auth y obtiene el perfil.
  static Future<PerfilUsuarioDb> iniciarSesion({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _db.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const SupabaseAppException('No se pudo iniciar sesión.');
      }

      final perfil = await obtenerPerfilUsuarioActual();
      if (perfil != null) return perfil;

      // Fallback si la cuenta en Auth todavía no tiene fila en `public.usuario`
      return PerfilUsuarioDb(
        idUsuario: 0,
        authId: user.id,
        nombre: user.userMetadata?['nombre']?.toString() ??
            email.split('@').first,
        usuario: email.split('@').first,
        correo: user.email ?? email,
        rol: 'alumno',
      );
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<void> cerrarSesion() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;
    await client.auth.signOut();
  }

  /// Consulta la tabla `usuario` asociada al `auth.uid()` actual.
  static Future<PerfilUsuarioDb?> obtenerPerfilUsuarioActual() async {
    final client = SupabaseConfig.clientOrNull;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null) return null;

    try {
      final data = await client
          .from('usuario')
          .select('id_usuario, auth_id, nombre, usuario, correo, foto, rol(tipo), profesor(id_profesor)')
          .eq('auth_id', authUser.id)
          .maybeSingle();

      if (data == null) return null;

      final rolMap = data['rol'];
      final rolTipo = rolMap is Map<String, dynamic>
          ? (rolMap['tipo']?.toString() ?? 'alumno')
          : 'alumno';

      int? idProf;
      final profData = data['profesor'];
      if (profData is Map<String, dynamic>) {
        idProf = (profData['id_profesor'] as num?)?.toInt();
      } else if (profData is List && profData.isNotEmpty) {
        final first = profData.first;
        if (first is Map<String, dynamic>) {
          idProf = (first['id_profesor'] as num?)?.toInt();
        }
      }

      return PerfilUsuarioDb(
        idUsuario: (data['id_usuario'] as num).toInt(),
        authId: (data['auth_id'] ?? authUser.id).toString(),
        nombre: (data['nombre'] ?? '').toString(),
        usuario: (data['usuario'] ?? '').toString(),
        correo: (data['correo'] ?? '').toString(),
        foto: data['foto']?.toString(),
        rol: rolTipo,
        idProfesor: idProf,
      );
    } catch (e) {
      debugPrint('[SupabaseService] Error obteniendo perfil actual: $e');
      return null;
    }
  }

  /// Actualiza los datos editables del usuario en `public.usuario`.
  static Future<PerfilUsuarioDb?> actualizarPerfilUsuario({
    required int idUsuario,
    String? nombre,
    String? usuario,
    String? foto,
    bool actualizarFoto = false,
  }) async {
    try {
      final cambios = <String, dynamic>{};
      if (nombre != null && nombre.trim().isNotEmpty) {
        cambios['nombre'] = nombre.trim();
      }
      if (usuario != null && usuario.trim().isNotEmpty) {
        cambios['usuario'] = usuario.trim();
      }
      if (actualizarFoto) {
        cambios['foto'] = foto;
      }

      if (cambios.isNotEmpty) {
        await _db.from('usuario').update(cambios).eq('id_usuario', idUsuario);
      }
      return await obtenerPerfilUsuarioActual();
    } catch (e) {
      throw traducirError(e);
    }
  }

  /// Actualiza la contraseña del usuario autenticado en Supabase Auth.
  static Future<void> actualizarContrasena(String nuevaContrasena) async {
    try {
      await _db.auth.updateUser(
        UserAttributes(password: nuevaContrasena),
      );
    } catch (e) {
      throw traducirError(e);
    }
  }

  /// Obtiene el detalle completo de un profesor (incluyendo su cubículo y academia).
  static Future<Map<String, dynamic>?> obtenerDetalleProfesor(
    int idProfesor,
  ) async {
    try {
      final data = await _db
          .from('profesor')
          .select('''
            id_profesor,
            id_usuario,
            id_academia,
            id_lugar,
            nombre,
            apellidos,
            correo,
            foto,
            disponibilidad,
            academia(id_academia, nombre),
            lugar(id_lugar, id_edificio, nombre, piso, tipo, subtipo, edificio(id_edificio, nombre))
          ''')
          .eq('id_profesor', idProfesor)
          .maybeSingle();
      return data;
    } catch (e) {
      throw traducirError(e);
    }
  }

  /// Actualiza el cubículo asignado (`profesor.id_lugar`) del docente autenticado.
  static Future<void> actualizarCubiculoProfesor({
    required int idProfesor,
    required int? idLugar,
  }) async {
    try {
      await _db
          .from('profesor')
          .update({'id_lugar': idLugar})
          .eq('id_profesor', idProfesor);
    } catch (e) {
      throw traducirError(e);
    }
  }

  /// Obtiene todos los lugares de tipo `cubiculo`.
  static Future<List<Map<String, dynamic>>> obtenerCubiculos() async {
    try {
      final rows = await _db
          .from('lugar')
          .select('id_lugar, id_edificio, nombre, piso, tipo, subtipo, edificio(nombre)')
          .eq('tipo', 'cubiculo')
          .order('id_edificio')
          .order('piso')
          .order('nombre');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw traducirError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Profesores (RPCs de `1_casos_uso_alumno.sql` + consultas completas)
  // ---------------------------------------------------------------------------

  /// Llama a la función PostgreSQL `listar_profesores`.
  static Future<List<ProfesorListadoDb>> listarProfesores({
    int pagina = 1,
    int tamano = 10,
    String? busqueda,
    int? idAcademia,
    int? idMateria,
  }) async {
    try {
      final params = <String, dynamic>{
        'p_pagina': pagina,
        'p_tamano': tamano,
        'p_busqueda': busqueda,
        'p_id_academia': idAcademia,
        'p_id_materia': idMateria,
      };
      final raw = await _db.rpc('listar_profesores', params: params);
      final lista = (raw as List).cast<Map<String, dynamic>>();
      return lista.map(ProfesorListadoDb.fromMap).toList();
    } catch (e) {
      throw traducirError(e);
    }
  }

  /// Llama a la función PostgreSQL `vista_profesor`.
  static Future<VistaProfesorDb?> obtenerVistaProfesor(int idProfesor) async {
    try {
      final raw = await _db.rpc(
        'vista_profesor',
        params: {'p_id_profesor': idProfesor},
      );
      final lista = (raw as List).cast<Map<String, dynamic>>();
      if (lista.isEmpty) return null;
      return VistaProfesorDb.fromMap(lista.first);
    } catch (e) {
      throw traducirError(e);
    }
  }

  /// Actualiza la disponibilidad de un profesor usando la función RPC
  /// `actualizar_disponibilidad` (o `UPDATE` directo si es `en_clase`).
  static Future<bool> actualizarDisponibilidad({
    required int idProfesor,
    required Estado estado,
  }) async {
    try {
      final valorDb = estadoADb(estado);
      if (estado == Estado.enClase) {
        await _db
            .from('profesor')
            .update({'disponibilidad': valorDb})
            .eq('id_profesor', idProfesor);
        return true;
      }

      final result = await _db.rpc(
        'actualizar_disponibilidad',
        params: {
          'p_id_profesor': idProfesor,
          'p_disponibilidad': valorDb,
        },
      );
      return result == true;
    } catch (e) {
      throw traducirError(e);
    }
  }

  /// Obtiene todos los profesores con su academia, cubículo/edificio y materias
  /// activas, mapeados directamente al modelo [Profesor] usado por la UI.
  static Future<List<Profesor>> obtenerProfesoresCompletos() async {
    try {
      final rows = await _db
          .from('profesor')
          .select('''
            id_profesor,
            nombre,
            apellidos,
            correo,
            disponibilidad,
            academia(nombre),
            lugar(nombre, piso, subtipo, edificio(nombre)),
            horario(materia(nombre))
          ''')
          .order('apellidos', ascending: true)
          .order('nombre', ascending: true);

      final result = <Profesor>[];
      for (final row in (rows as List).cast<Map<String, dynamic>>()) {
        final id = row['id_profesor'].toString();
        final nombre =
            '${row['nombre'] ?? ''} ${row['apellidos'] ?? ''}'.trim();
        final correo = (row['correo'] ?? '').toString();

        final acadMap = row['academia'];
        final academia = acadMap is Map<String, dynamic>
            ? (acadMap['nombre'] ?? 'Sin academia').toString()
            : 'Sin academia';

        final lugarMap = row['lugar'];
        String ubicacion = 'Sin cubículo asignado';
        int zona = 1;
        if (lugarMap is Map<String, dynamic>) {
          final nombreLugar = lugarMap['nombre']?.toString();
          final subtipo = lugarMap['subtipo']?.toString();
          ubicacion = (nombreLugar != null && nombreLugar.isNotEmpty)
              ? nombreLugar
              : (subtipo ?? 'Cubículo');

          final edifMap = lugarMap['edificio'];
          if (edifMap is Map<String, dynamic>) {
            final nombreEdif = (edifMap['nombre'] ?? '').toString();
            final match = RegExp(r'(\d+)').firstMatch(nombreEdif);
            if (match != null) {
              zona = int.tryParse(match.group(1)!) ?? 1;
            }
          }
        }

        final materiasSet = <String>{};
        final horariosRaw = row['horario'];
        if (horariosRaw is List) {
          for (final h in horariosRaw) {
            if (h is Map<String, dynamic>) {
              final mat = h['materia'];
              if (mat is Map<String, dynamic> && mat['nombre'] != null) {
                materiasSet.add(mat['nombre'].toString());
              }
            }
          }
        }

        result.add(
          Profesor(
            id: id,
            nombre: nombre,
            correo: correo,
            academia: academia,
            materias: materiasSet.toList(),
            zona: zona.clamp(1, 5),
            estado: estadoDesdeDb(row['disponibilidad']?.toString()),
            ubicacion: ubicacion,
          ),
        );
      }

      return result;
    } catch (e) {
      throw traducirError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Catálogos: academias, edificios, lugares, materias
  // ---------------------------------------------------------------------------

  static Future<List<Map<String, dynamic>>> obtenerAcademias() async {
    try {
      final rows = await _db
          .from('academia')
          .select('id_academia, nombre')
          .order('nombre');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerEdificios() async {
    try {
      final rows = await _db
          .from('edificio')
          .select('id_edificio, nombre, num_pisos, pos_x, pos_y')
          .order('id_edificio');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerLugares({
    int? idEdificio,
    int? piso,
  }) async {
    try {
      var query = _db
          .from('lugar')
          .select('id_lugar, id_edificio, nombre, piso, tipo, subtipo, edificio(nombre)');
      if (idEdificio != null) {
        query = query.eq('id_edificio', idEdificio);
      }
      if (piso != null) {
        query = query.eq('piso', piso);
      }
      final rows = await query.order('piso').order('nombre');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerMaterias({
    int? idAcademia,
  }) async {
    try {
      if (idAcademia != null) {
        final rows = await _db
            .from('academia_materia')
            .select('materia(id_materia, nombre, semestre)')
            .eq('id_academia', idAcademia);
        return (rows as List)
            .cast<Map<String, dynamic>>()
            .map((r) => r['materia'])
            .whereType<Map<String, dynamic>>()
            .toList();
      }
      final rows = await _db
          .from('materia')
          .select('id_materia, nombre, semestre')
          .order('semestre')
          .order('nombre');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw traducirError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Horarios
  // ---------------------------------------------------------------------------

  static Future<List<Map<String, dynamic>>> obtenerHorariosProfesor(
    int idProfesor,
  ) async {
    try {
      final rows = await _db
          .from('horario')
          .select('''
            id_horario, dia, hora_inicio, hora_fin, tipo, grupo,
            materia(id_materia, nombre),
            lugar(id_lugar, nombre, piso, tipo, subtipo, edificio(nombre))
          ''')
          .eq('id_profesor', idProfesor)
          .order('dia')
          .order('hora_inicio');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerHorariosLugar(
    int idLugar, {
    String? dia,
  }) async {
    try {
      var query = _db
          .from('horario')
          .select('''
            id_horario, dia, hora_inicio, hora_fin, tipo, grupo,
            profesor(id_profesor, nombre, apellidos, disponibilidad),
            materia(id_materia, nombre)
          ''')
          .eq('id_lugar', idLugar);

      if (dia != null && dia.trim().isNotEmpty) {
        query = query.eq('dia', normalizarDiaDb(dia));
      }

      final rows = await query.order('hora_inicio');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw traducirError(e);
    }
  }

  /// Obtiene en una sola consulta todos los horarios de un día (para ocupación de edificios).
  static Future<List<Map<String, dynamic>>> obtenerHorariosPorDia(
    String dia,
  ) async {
    try {
      final rows = await _db
          .from('horario')
          .select('''
            id_horario, id_lugar, dia, hora_inicio, hora_fin, tipo, grupo,
            profesor(id_profesor, nombre, apellidos, disponibilidad),
            materia(id_materia, nombre)
          ''')
          .eq('dia', normalizarDiaDb(dia))
          .order('hora_inicio');
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<void> crearHorario({
    required int idProfesor,
    required String dia,
    required String horaInicio,
    required String horaFin,
    required String tipo, // 'clase' | 'asesoria'
    int? idMateria,
    int? idLugar,
    String? grupo,
  }) async {
    try {
      await _db.from('horario').insert({
        'id_profesor': idProfesor,
        'id_materia': tipo == 'clase' ? idMateria : null,
        'id_lugar': idLugar,
        'dia': normalizarDiaDb(dia),
        'hora_inicio': horaInicio,
        'hora_fin': horaFin,
        'tipo': tipo,
        'grupo': tipo == 'clase' ? grupo : null,
      });
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<void> actualizarHorario({
    required int idHorario,
    required String dia,
    required String horaInicio,
    required String horaFin,
    required String tipo, // 'clase' | 'asesoria'
    int? idMateria,
    int? idLugar,
    String? grupo,
  }) async {
    try {
      await _db.from('horario').update({
        'id_materia': tipo == 'clase' ? idMateria : null,
        'id_lugar': idLugar,
        'dia': normalizarDiaDb(dia),
        'hora_inicio': horaInicio,
        'hora_fin': horaFin,
        'tipo': tipo,
        'grupo': tipo == 'clase' ? grupo : null,
      }).eq('id_horario', idHorario);
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<void> eliminarHorario(int idHorario) async {
    try {
      await _db.from('horario').delete().eq('id_horario', idHorario);
    } catch (e) {
      throw traducirError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Realtime (cambios en vivo sobre `public.profesor`)
  // ---------------------------------------------------------------------------

  static RealtimeChannel? suscribirseCambiosProfesores(VoidCallback onCambio) {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return null;
    try {
      return client
          .channel('public:profesor_cambios')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'profesor',
            callback: (_) => onCambio(),
          )
          .subscribe();
    } catch (e) {
      debugPrint('[SupabaseService] No se pudo activar Realtime: $e');
      return null;
    }
  }

  static Future<void> cancelarSuscripcion(RealtimeChannel? channel) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null || channel == null) return;
    try {
      await client.removeChannel(channel);
    } catch (e) {
      debugPrint('[SupabaseService] Error al cerrar canal Realtime: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Favoritos (`public.favorito`)
  // ---------------------------------------------------------------------------

  static Future<Set<String>> obtenerIdsFavoritos(int idUsuario) async {
    try {
      final rows = await _db
          .from('favorito')
          .select('id_profesor')
          .eq('id_usuario', idUsuario);
      return (rows as List)
          .cast<Map<String, dynamic>>()
          .map((r) => r['id_profesor'].toString())
          .toSet();
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<void> agregarFavorito({
    required int idUsuario,
    required int idProfesor,
  }) async {
    try {
      await _db.from('favorito').upsert({
        'id_usuario': idUsuario,
        'id_profesor': idProfesor,
      });
    } catch (e) {
      throw traducirError(e);
    }
  }

  static Future<void> eliminarFavorito({
    required int idUsuario,
    required int idProfesor,
  }) async {
    try {
      await _db
          .from('favorito')
          .delete()
          .eq('id_usuario', idUsuario)
          .eq('id_profesor', idProfesor);
    } catch (e) {
      throw traducirError(e);
    }
  }
}
