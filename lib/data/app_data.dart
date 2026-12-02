// ignore_for_file: prefer_initializing_formals
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proyecto_moviles/services/supabase_config.dart';
import 'package:proyecto_moviles/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const kAzul = Color(0xFF0369A1);
const kFondo = Color(0xFFF1F5F9);

enum Estado { libre, enClase, asesoria, ocupado }

extension EstadoX on Estado {
  String get label => switch (this) {
        Estado.libre => 'Libre',
        Estado.enClase => 'En clase',
        Estado.asesoria => 'Asesoría',
        Estado.ocupado => 'Ocupado',
      };

  Color get color => switch (this) {
        Estado.libre => const Color(0xFF16A34A),
        Estado.enClase => const Color(0xFFF59E0B),
        Estado.asesoria => const Color(0xFFEA580C),
        Estado.ocupado => const Color(0xFFDC2626),
      };

  String get descripcion => switch (this) {
        Estado.libre => 'Disponible en cubículo para atender alumnos',
        Estado.enClase => 'Impartiendo clase en este momento',
        Estado.asesoria => 'Atendiendo una asesoría',
        Estado.ocupado => 'No disponible por el momento',
      };
}

class Curso {
  final String grupo, materia, lugar;
  final int? idMateria;
  final int? idLugar;

  Curso(
    this.grupo,
    this.materia,
    this.lugar, {
    this.idMateria,
    this.idLugar,
  });
}

enum TipoSlot { clase, libre, sinClase }

class Slot {
  int? idHorario;
  int? idMateria;
  int? idLugar;
  String hora;
  String? horaFin;
  TipoSlot tipo;
  String materia, grupo, lugar;

  Slot(
    this.hora,
    this.tipo, {
    this.materia = '',
    this.grupo = '',
    this.lugar = '',
    this.horaFin,
    this.idHorario,
    this.idMateria,
    this.idLugar,
  });

  Slot copy() => Slot(
        hora,
        tipo,
        materia: materia,
        grupo: grupo,
        lugar: lugar,
        horaFin: horaFin,
        idHorario: idHorario,
        idMateria: idMateria,
        idLugar: idLugar,
      );

  /// Minutos desde medianoche (horas < 7 se toman como tarde: 01:30 => 13:30).
  int get minutos {
    final p = hora.split(':');
    var h = int.tryParse(p[0]) ?? 7;
    final m = p.length > 1 ? (int.tryParse(p[1]) ?? 0) : 0;
    if (h < 7) h += 12;
    return h * 60 + m;
  }

  /// Hora de inicio formateada en 24h `HH:mm:00` para PostgreSQL `TIME`.
  String get horaInicioDb {
    final total = minutos.clamp(0, 23 * 60 + 58);
    final h = total ~/ 60;
    final m = total % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:00';
  }

  /// Hora de fin formateada en 24h `HH:mm:00` para PostgreSQL `TIME`.
  String get horaFinDb {
    if (horaFin != null && horaFin!.trim().isNotEmpty) {
      final p = horaFin!.trim().split(':');
      var h = int.tryParse(p[0]) ?? 8;
      final m = p.length > 1 ? (int.tryParse(p[1]) ?? 30) : 0;
      if (h < 7) h += 12;
      final finMin = (h * 60 + m).clamp(minutos + 1, 23 * 60 + 59);
      return '${(finMin ~/ 60).toString().padLeft(2, '0')}:'
          '${(finMin % 60).toString().padLeft(2, '0')}:00';
    }
    final total = (minutos + 90).clamp(minutos + 1, 23 * 60 + 59);
    final h = total ~/ 60;
    final m = total % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:00';
  }

  /// Fin de la sesión para mostrar en UI (`HH:mm`).
  String get fin {
    if (horaFin != null && horaFin!.trim().isNotEmpty) {
      return SupabaseService.formatearHoraCorta(horaFin!);
    }
    final total = (minutos + 90).clamp(0, 23 * 60 + 59);
    final h = total ~/ 60;
    final m = total % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}

class Profesor {
  final String id, nombre, correo, academia;
  final List<String> materias;
  final int zona; // edificio en el mapa (1-5)
  final double dx, dy; // posición dentro del edificio (-1 a 1)
  final bool demoLive; // si es true, refleja los cambios del portal docente
  final Estado _estado;
  final String _ubicacion;

  Profesor({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.academia,
    required this.materias,
    required this.zona,
    this.dx = 0,
    this.dy = 0,
    this.demoLive = false,
    Estado estado = Estado.libre,
    String ubicacion = '',
  })  : _estado = estado,
        _ubicacion = ubicacion;

  Estado get estado => demoLive ? AppData.docenteEstado.value : _estado;
  String get ubicacion => demoLive ? AppData.docenteCubiculo.value : _ubicacion;
}

/// Estado global de la app. Se hidrata desde Supabase cuando las credenciales
/// están configuradas; de lo contrario opera con los datos locales de respaldo.
class AppData {
  static String alumnoNombre = 'Juancho P.';

  // ---- Estado de sesión y conexión con Supabase ----
  static final usandoSupabase = ValueNotifier<bool>(false);
  static int? idUsuarioActual;
  static int? idProfesorActual;
  static String rolActual = 'alumno';

  static final usuarioUsername = ValueNotifier<String>('');
  static final usuarioCorreo = ValueNotifier<String>('');
  static final usuarioFoto = ValueNotifier<String?>(null);

  static final academias = ValueNotifier<List<Map<String, dynamic>>>([]);
  static final edificios = ValueNotifier<List<Map<String, dynamic>>>([]);
  static final lugares = ValueNotifier<List<Map<String, dynamic>>>([]);
  static final cubiculos = ValueNotifier<List<Map<String, dynamic>>>([]);
  static final materias = ValueNotifier<List<Map<String, dynamic>>>([]);

  static RealtimeChannel? _profesoresChannel;

  // ---- Docente ----
  static final docenteNombre = ValueNotifier<String>('Juan Pérez');
  static final docenteEstado = ValueNotifier<Estado>(Estado.libre);
  static final docenteCubiculo = ValueNotifier<String>('Sala 2103');
  static final docenteIdLugar = ValueNotifier<int?>(null);
  static final docenteIdAcademia = ValueNotifier<int?>(null);
  static final horarioVersion = ValueNotifier<int>(0);

  static final cursos = ValueNotifier<List<Curso>>([
    Curso('2CM2', 'F. Prog.', 'Lab. Cómputo 2'),
    Curso('3CM7', 'E. y Alg.', 'Salón 2105'),
    Curso('4CM1', 'Ing. Soft.', 'Salón 1204'),
  ]);

  static final Map<String, List<Slot>> horario = {
    'LUNES': [
      Slot('10:30', TipoSlot.clase, materia: 'F. Programación', grupo: '2CM2', lugar: 'Lab. Cómputo 2'),
      Slot('12:00', TipoSlot.clase, materia: 'E. y Alg.', grupo: '3CM7', lugar: 'Salón 2105'),
      Slot('13:30', TipoSlot.libre),
      Slot('15:00', TipoSlot.libre),
      Slot('15:30', TipoSlot.sinClase),
      Slot('16:30', TipoSlot.libre),
    ],
    'MARTES': [
      Slot('09:00', TipoSlot.clase, materia: 'Ing. Software', grupo: '4CM1', lugar: 'Salón 1204'),
      Slot('10:30', TipoSlot.libre),
      Slot('12:00', TipoSlot.libre),
    ],
    'MIÉRCOLES': [
      Slot('10:30', TipoSlot.clase, materia: 'F. Programación', grupo: '2CM2', lugar: 'Lab. Cómputo 2'),
      Slot('12:00', TipoSlot.libre),
    ],
    'JUEVES': [
      Slot('09:00', TipoSlot.clase, materia: 'Ing. Software', grupo: '4CM1', lugar: 'Salón 1204'),
      Slot('10:30', TipoSlot.libre),
    ],
    'VIERNES': [
      Slot('12:00', TipoSlot.clase, materia: 'E. y Alg.', grupo: '3CM7', lugar: 'Salón 2105'),
      Slot('13:30', TipoSlot.libre),
    ],
  };

  // ---- Alumno ----
  static final favoritos = ValueNotifier<Set<String>>({});

  static void toggleFavorito(String id) {
    final s = {...favoritos.value};
    final agregando = !s.contains(id);
    if (agregando) {
      s.add(id);
    } else {
      s.remove(id);
    }
    favoritos.value = s;

    // Si hay sesión real en Supabase, sincroniza la tabla `favorito`
    final uid = idUsuarioActual;
    final pid = int.tryParse(id);
    if (SupabaseConfig.isInitialized && uid != null && uid > 0 && pid != null) {
      unawaited(
        (agregando
                ? SupabaseService.agregarFavorito(
                    idUsuario: uid,
                    idProfesor: pid,
                  )
                : SupabaseService.eliminarFavorito(
                    idUsuario: uid,
                    idProfesor: pid,
                  ))
            .catchError((e) {
          debugPrint('[AppData] Error sincronizando favorito: $e');
        }),
      );
    }
  }

  /// Actualiza el estado del docente localmente y en Supabase si está conectado.
  static Future<void> actualizarEstadoDocente(Estado nuevoEstado) async {
    docenteEstado.value = nuevoEstado;
    final pid = idProfesorActual;
    if (SupabaseConfig.isInitialized && pid != null && pid > 0) {
      try {
        await SupabaseService.actualizarDisponibilidad(
          idProfesor: pid,
          estado: nuevoEstado,
        );
        unawaited(refrescarProfesoresDesdeSupabase());
      } catch (e) {
        debugPrint('[AppData] Error sincronizando disponibilidad: $e');
      }
    }
  }

  /// Refresca únicamente la lista de profesores (útil para Realtime o tras ediciones).
  static Future<void> refrescarProfesoresDesdeSupabase() async {
    if (!SupabaseConfig.isInitialized) return;
    try {
      final lista = await SupabaseService.obtenerProfesoresCompletos();
      if (lista.isNotEmpty) {
        profesoresNotifier.value = lista;
      }
    } catch (e) {
      debugPrint('[AppData] Error refrescando profesores: $e');
    }
  }

  /// Hidrata nombre, disponibilidad, cubículo, cursos y horario del docente autenticado.
  static Future<void> hidratarDatosDocente(int idProfesor) async {
    if (!SupabaseConfig.isInitialized || idProfesor <= 0) return;

    try {
      final [detalleRaw, horariosRaw] = await Future.wait([
        SupabaseService.obtenerDetalleProfesor(idProfesor),
        SupabaseService.obtenerHorariosProfesor(idProfesor),
      ]);

      final detalle = detalleRaw as Map<String, dynamic>?;
      if (detalle != null) {
        final nombreComp =
            '${detalle['nombre'] ?? ''} ${detalle['apellidos'] ?? ''}'.trim();
        if (nombreComp.isNotEmpty) {
          docenteNombre.value = nombreComp;
        }
        docenteEstado.value =
            SupabaseService.estadoDesdeDb(detalle['disponibilidad']?.toString());
        docenteIdLugar.value = (detalle['id_lugar'] as num?)?.toInt();
        docenteIdAcademia.value = (detalle['id_academia'] as num?)?.toInt();

        final lugarMap = detalle['lugar'];
        if (lugarMap is Map<String, dynamic>) {
          docenteCubiculo.value = SupabaseService.nombreCortoLugar(lugarMap);
        } else {
          docenteCubiculo.value = 'Sin cubículo';
        }
      }

      final filas = horariosRaw as List<Map<String, dynamic>>;
      final nuevoHorario = <String, List<Slot>>{
        'LUNES': [],
        'MARTES': [],
        'MIÉRCOLES': [],
        'JUEVES': [],
        'VIERNES': [],
      };
      final cursosMap = <String, Curso>{};

      for (final fila in filas) {
        final idHorario = (fila['id_horario'] as num?)?.toInt();
        final diaUi = SupabaseService.diaDesdeDb((fila['dia'] ?? '').toString());
        final horaIni =
            SupabaseService.formatearHoraCorta((fila['hora_inicio'] ?? '').toString());
        final horaFin =
            SupabaseService.formatearHoraCorta((fila['hora_fin'] ?? '').toString());
        final tipoStr = (fila['tipo'] ?? 'clase').toString().toLowerCase();
        final grupo = (fila['grupo'] ?? '').toString();

        final matMap = fila['materia'] is Map<String, dynamic>
            ? fila['materia'] as Map<String, dynamic>
            : null;
        final idMateria = (matMap?['id_materia'] as num?)?.toInt();
        final nombreMateria = (matMap?['nombre'] ?? '').toString();

        final lugMap = fila['lugar'] is Map<String, dynamic>
            ? fila['lugar'] as Map<String, dynamic>
            : null;
        final idLugar = (lugMap?['id_lugar'] as num?)?.toInt();
        final nombreLugar =
            lugMap != null ? SupabaseService.nombreCortoLugar(lugMap) : '';

        final slot = Slot(
          horaIni,
          tipoStr == 'asesoria' ? TipoSlot.libre : TipoSlot.clase,
          materia: nombreMateria,
          grupo: grupo,
          lugar: nombreLugar,
          horaFin: horaFin,
          idHorario: idHorario,
          idMateria: idMateria,
          idLugar: idLugar,
        );

        nuevoHorario.putIfAbsent(diaUi, () => []).add(slot);

        if (tipoStr == 'clase' && nombreMateria.isNotEmpty && grupo.isNotEmpty) {
          final clave = '$grupo|$nombreMateria|$nombreLugar';
          cursosMap.putIfAbsent(
            clave,
            () => Curso(
              grupo,
              nombreMateria,
              nombreLugar,
              idMateria: idMateria,
              idLugar: idLugar,
            ),
          );
        }
      }

      for (final lista in nuevoHorario.values) {
        lista.sort((a, b) => a.minutos.compareTo(b.minutos));
      }

      horario
        ..clear()
        ..addAll(nuevoHorario);
      cursos.value = cursosMap.values.toList();
      horarioVersion.value++;
    } catch (e) {
      debugPrint('[AppData] Error hidratando datos del docente: $e');
    }
  }

  /// Guarda estado, cubículo y bloques de horario del docente en local y en Supabase.
  static Future<void> guardarDatosYHorarioDocente({
    required Estado estado,
    required String textoCubiculo,
    int? idLugarCubiculo,
    required Map<String, List<Slot>> horarioNuevo,
    required Set<int> idsOriginales,
  }) async {
    // 1. Actualización local inmediata
    docenteEstado.value = estado;
    if (textoCubiculo.trim().isNotEmpty) {
      docenteCubiculo.value = textoCubiculo.trim();
    }
    if (idLugarCubiculo != null) {
      docenteIdLugar.value = idLugarCubiculo;
    }

    final pid = idProfesorActual;
    if (!SupabaseConfig.isInitialized || pid == null || pid <= 0) {
      horario
        ..clear()
        ..addAll(horarioNuevo);
      horarioVersion.value++;
      return;
    }

    // 2. Persistencia en Supabase
    await SupabaseService.actualizarDisponibilidad(
      idProfesor: pid,
      estado: estado,
    );

    if (idLugarCubiculo != null) {
      await SupabaseService.actualizarCubiculoProfesor(
        idProfesor: pid,
        idLugar: idLugarCubiculo,
      );
    }

    final idsConservados = <int>{};
    for (final entry in horarioNuevo.entries) {
      final diaUi = entry.key;
      for (final slot in entry.value) {
        if (slot.tipo == TipoSlot.sinClase) continue;

        final esClase = slot.tipo == TipoSlot.clase;
        int? idMateria = slot.idMateria;
        int? idLugar = slot.idLugar;
        String? grupo = slot.grupo.trim().toUpperCase();

        if (esClase) {
          idMateria ??= _buscarIdMateriaPorNombre(slot.materia);
          idLugar ??= _buscarIdLugarPorNombre(slot.lugar);

          if (idMateria == null || idLugar == null || grupo.isEmpty) {
            throw const SupabaseAppException(
              'Para guardar una clase en Supabase, selecciona una materia, un salón válido y un grupo (máx. 5 caracteres).',
            );
          }
          if (grupo.length > 5) {
            grupo = grupo.substring(0, 5);
          }
        } else {
          idMateria = null;
          grupo = null;
          idLugar = idLugarCubiculo ?? docenteIdLugar.value;
        }

        if (slot.idHorario != null) {
          idsConservados.add(slot.idHorario!);
          await SupabaseService.actualizarHorario(
            idHorario: slot.idHorario!,
            dia: diaUi,
            horaInicio: slot.horaInicioDb,
            horaFin: slot.horaFinDb,
            tipo: esClase ? 'clase' : 'asesoria',
            idMateria: idMateria,
            idLugar: idLugar,
            grupo: grupo,
          );
        } else {
          await SupabaseService.crearHorario(
            idProfesor: pid,
            dia: diaUi,
            horaInicio: slot.horaInicioDb,
            horaFin: slot.horaFinDb,
            tipo: esClase ? 'clase' : 'asesoria',
            idMateria: idMateria,
            idLugar: idLugar,
            grupo: grupo,
          );
        }
      }
    }

    // Eliminar en BD los horarios que el docente quitó o marcó como "Sin clase"
    final idsAEliminar = idsOriginales.difference(idsConservados);
    for (final idEliminar in idsAEliminar) {
      await SupabaseService.eliminarHorario(idEliminar);
    }

    // Re-hidratar desde BD para mantener IDs sincronizados y refrescar directorio
    await Future.wait([
      hidratarDatosDocente(pid),
      refrescarProfesoresDesdeSupabase(),
    ]);
  }

  static int? _buscarIdMateriaPorNombre(String nombre) {
    final q = nombre.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final m in materias.value) {
      if ((m['nombre'] ?? '').toString().trim().toLowerCase() == q) {
        return (m['id_materia'] as num?)?.toInt();
      }
    }
    return null;
  }

  static int? _buscarIdLugarPorNombre(String nombre) {
    final q = nombre.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final l in lugares.value) {
      final nom = (l['nombre'] ?? '').toString().trim().toLowerCase();
      final sub = (l['subtipo'] ?? '').toString().trim().toLowerCase();
      if (nom == q || sub == q) {
        return (l['id_lugar'] as num?)?.toInt();
      }
    }
    return null;
  }

  /// Limpia datos de la sesión actual al cerrar sesión.
  static void limpiarSesion() {
    idUsuarioActual = null;
    idProfesorActual = null;
    rolActual = 'alumno';
    alumnoNombre = 'Juancho P.';
    usuarioUsername.value = '';
    usuarioCorreo.value = '';
    usuarioFoto.value = null;
    favoritos.value = {};
    docenteNombre.value = 'Juan Pérez';
    docenteIdLugar.value = null;
    docenteIdAcademia.value = null;
  }

  static void _asegurarRealtimeProfesores() {
    if (_profesoresChannel != null || !SupabaseConfig.isInitialized) return;
    _profesoresChannel = SupabaseService.suscribirseCambiosProfesores(() {
      unawaited(refrescarProfesoresDesdeSupabase());
    });
  }

  /// Hidrata profesores, catálogos, perfil autenticado, favoritos y datos docentes desde Supabase.
  static Future<bool> sincronizarDesdeSupabase() async {
    if (!SupabaseConfig.isInitialized) return false;
    try {
      final [profesRemotos, acads, edifs, lugs, mats] = await Future.wait([
        SupabaseService.obtenerProfesoresCompletos(),
        SupabaseService.obtenerAcademias(),
        SupabaseService.obtenerEdificios(),
        SupabaseService.obtenerLugares(),
        SupabaseService.obtenerMaterias(),
      ]);

      final listaProfes = profesRemotos as List<Profesor>;
      if (listaProfes.isNotEmpty) {
        profesoresNotifier.value = listaProfes;
      }
      academias.value = acads as List<Map<String, dynamic>>;
      edificios.value = edifs as List<Map<String, dynamic>>;
      lugares.value = lugs as List<Map<String, dynamic>>;
      cubiculos.value = lugares.value
          .where((l) => (l['tipo'] ?? '').toString().toLowerCase() == 'cubiculo')
          .toList();
      materias.value = mats as List<Map<String, dynamic>>;

      final perfil = await SupabaseService.obtenerPerfilUsuarioActual();
      if (perfil != null) {
        idUsuarioActual = perfil.idUsuario;
        idProfesorActual = perfil.idProfesor;
        rolActual = perfil.rol;
        alumnoNombre = perfil.nombre;
        usuarioUsername.value = perfil.usuario;
        usuarioCorreo.value = perfil.correo;
        usuarioFoto.value = perfil.foto;
        if (perfil.idUsuario > 0) {
          favoritos.value =
              await SupabaseService.obtenerIdsFavoritos(perfil.idUsuario);
        }
        if (perfil.idProfesor != null && perfil.idProfesor! > 0) {
          await hidratarDatosDocente(perfil.idProfesor!);
        } else {
          docenteNombre.value = perfil.nombre;
        }
      }

      _asegurarRealtimeProfesores();
      usandoSupabase.value = true;
      debugPrint(
        '[AppData] Sincronización completada: ${listaProfes.length} profesores, '
        '${academias.value.length} academias, ${edificios.value.length} edificios, '
        '${lugares.value.length} lugares, ${materias.value.length} materias.',
      );
      return true;
    } catch (e) {
      debugPrint('[AppData] Error al sincronizar desde Supabase: $e');
      return false;
    }
  }

  static final List<Profesor> _profesoresFallback = [
    Profesor(
      id: 'p1',
      nombre: 'Juan Pérez',
      correo: '123@gmail.com',
      academia: 'Ing. Sist. Computacionales',
      materias: ['F. Programación', 'E. y Alg.', 'Ing. Software'],
      zona: 4,
      dx: 0.3,
      dy: -0.2,
      demoLive: true, // este es el profesor del portal docente
    ),
    Profesor(
      id: 'p2',
      nombre: 'Pepe Armendiz',
      correo: 'pepe.armendiz@escuela.mx',
      academia: 'Ciencias Básicas',
      materias: ['Cálculo', 'Álgebra'],
      zona: 2,
      dx: -0.2,
      dy: 0.4,
      estado: Estado.ocupado,
      ubicacion: '2003',
    ),
    Profesor(
      id: 'p3',
      nombre: 'María López',
      correo: 'maria.lopez@escuela.mx',
      academia: 'Ing. Sist. Computacionales',
      materias: ['Bases de Datos', 'Redes'],
      zona: 1,
      dx: 0.1,
      dy: 0,
      estado: Estado.asesoria,
      ubicacion: '1002',
    ),
    Profesor(
      id: 'p4',
      nombre: 'Carlos Ruiz',
      correo: 'carlos.ruiz@escuela.mx',
      academia: 'Ciencias Básicas',
      materias: ['Física', 'Cálculo'],
      zona: 3,
      dx: -0.3,
      dy: 0.1,
      estado: Estado.enClase,
      ubicacion: '3004',
    ),
  ];

  static final profesoresNotifier =
      ValueNotifier<List<Profesor>>(_profesoresFallback);

  static List<Profesor> get profesores => profesoresNotifier.value;
}
