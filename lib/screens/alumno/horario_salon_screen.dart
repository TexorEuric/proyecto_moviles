import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proyecto_moviles/data/app_data.dart';
import 'package:proyecto_moviles/screens/alumno/horarios_screen.dart';
import 'package:proyecto_moviles/screens/profesor/directorio_screen.dart';
import 'package:proyecto_moviles/services/supabase_config.dart';
import 'package:proyecto_moviles/services/supabase_service.dart';

/// ============================================================================
/// INTERFAZ 1: HORARIO SALÓN
/// ============================================================================

class HorarioSalonScreen extends StatefulWidget {
  final int? idLugar;
  final String salon;
  final List<String> salonesDisponibles;
  final String? horaReloj;
  final String? segundosReloj;
  final bool salonLibre;
  final String profesor;
  final String horario;
  final String materia;
  final ValueChanged<String>? onSalonChanged;
  final ValueChanged<bool>? onToggleSalonLibre;
  final void Function({
    required String profesor,
    required String horario,
    required String materia,
  })? onActualizarDatosSalon;
  final VoidCallback? onVerHorariosTimeline;
  final VoidCallback? onVerDirectorio;

  const HorarioSalonScreen({
    super.key,
    this.idLugar,
    this.salon = 'SALÓN 2001',
    this.salonesDisponibles = const [
      'SALÓN 1001',
      'SALÓN 1101',
      'SALÓN 1201',
      'SALÓN 2001',
      'SALÓN 2101',
      'SALÓN 2201',
      'SALÓN 3001',
      'SALÓN 4001',
    ],
    this.horaReloj,
    this.segundosReloj,
    this.salonLibre = false,
    this.profesor = 'Juan Pérez',
    this.horario = '10:30 - 12:00',
    this.materia = 'Fundamentos de programación',
    this.onSalonChanged,
    this.onToggleSalonLibre,
    this.onActualizarDatosSalon,
    this.onVerHorariosTimeline,
    this.onVerDirectorio,
  });

  @override
  State<HorarioSalonScreen> createState() => _HorarioSalonScreenState();
}

class _HorarioSalonScreenState extends State<HorarioSalonScreen> {
  late String _salonSeleccionado;
  late bool _salonEstaLibre;
  late String _profesorActual;
  late String _horarioActual;
  late String _materiaActual;

  int? _idLugarActual;
  Map<String, int> _etiquetaAIdLugar = {};
  bool _cargandoRemoto = false;
  String? _infoAdicionalRemota;

  Timer? _relojTimer;
  late DateTime _fechaHora;

  @override
  void initState() {
    super.initState();
    _salonSeleccionado = widget.salon;
    _salonEstaLibre = widget.salonLibre;
    _profesorActual = widget.profesor;
    _horarioActual = widget.horario;
    _materiaActual = widget.materia;
    _idLugarActual = widget.idLugar;

    _fechaHora = DateTime.now();
    if (widget.horaReloj == null) {
      _relojTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() {
            _fechaHora = DateTime.now();
          });
        }
      });
    }

    if (SupabaseConfig.isInitialized) {
      AppData.lugares.addListener(_onLugaresCatalogoActualizado);
      _sincronizarCatalogoYCargarHorario();
    }
  }

  void _onLugaresCatalogoActualizado() {
    if (!mounted) return;
    _sincronizarCatalogoYCargarHorario();
  }

  String _formatearEtiquetaLugar(Map<String, dynamic> l) {
    final tipo = (l['tipo'] ?? '').toString().toLowerCase();
    final base = SupabaseService.nombreCortoLugar(l);
    if (tipo == 'salon' && !base.toUpperCase().startsWith('SAL')) {
      return 'SALÓN $base';
    }
    if (tipo == 'laboratorio' &&
        !base.toUpperCase().startsWith('LAB') &&
        RegExp(r'^\d').hasMatch(base)) {
      return 'LAB. $base';
    }
    return base;
  }

  void _sincronizarCatalogoYCargarHorario() {
    final lugs = AppData.lugares.value;
    if (lugs.isEmpty) return;

    final mapa = <String, int>{};
    for (final l in lugs) {
      final tipo = (l['tipo'] ?? '').toString().toLowerCase();
      if (tipo != 'salon' && tipo != 'laboratorio') continue;
      final id = (l['id_lugar'] as num?)?.toInt();
      if (id == null) continue;
      final etq = _formatearEtiquetaLugar(l);
      mapa.putIfAbsent(etq, () => id);
    }

    if (mapa.isEmpty) return;

    int? idResuelto = _idLugarActual ??
        SupabaseService.buscarIdLugarEnCatalogo(_salonSeleccionado, lugs);
    String etiquetaResuelta = _salonSeleccionado;

    if (idResuelto != null) {
      final match = mapa.entries.where((e) => e.value == idResuelto).firstOrNull;
      if (match != null) {
        etiquetaResuelta = match.key;
      }
    } else {
      // Si el salón por defecto no existe en BD, selecciona el primero disponible (ej. SALÓN 2002)
      final preferido = mapa.entries
              .where((e) => e.key.contains('2002'))
              .firstOrNull ??
          mapa.entries.first;
      etiquetaResuelta = preferido.key;
      idResuelto = preferido.value;
    }

    setState(() {
      _etiquetaAIdLugar = mapa;
      _salonSeleccionado = etiquetaResuelta;
      _idLugarActual = idResuelto;
    });

    unawaited(_cargarHorarioLugarRemoto(idResuelto));
  }

  Future<void> _cargarHorarioLugarRemoto(int idLugar) async {
    if (!SupabaseConfig.isInitialized) return;
    if (mounted) setState(() => _cargandoRemoto = true);

    try {
      final ahora = DateTime.now();
      final diaHoy = SupabaseService.diaActualDb(ahora);
      final diaConsulta =
          (diaHoy == 'sabado' || diaHoy == 'domingo') ? 'lunes' : diaHoy;
      final filas = await SupabaseService.obtenerHorariosLugar(
        idLugar,
        dia: diaConsulta,
      );

      if (!mounted) return;

      final minAhora = ahora.hour * 60 + ahora.minute;
      Map<String, dynamic>? enCurso;
      Map<String, dynamic>? proximo;

      for (final f in filas) {
        final ini = SupabaseService.minutosDesdeHoraDb(
          (f['hora_inicio'] ?? '').toString(),
        );
        final fin = SupabaseService.minutosDesdeHoraDb(
          (f['hora_fin'] ?? '').toString(),
        );
        if (diaConsulta == diaHoy && minAhora >= ini && minAhora < fin) {
          enCurso = f;
          break;
        }
        if (proximo == null && (diaConsulta != diaHoy || ini > minAhora)) {
          proximo = f;
        }
      }

      if (enCurso != null) {
        final profMap = enCurso['profesor'] as Map<String, dynamic>?;
        final matMap = enCurso['materia'] as Map<String, dynamic>?;
        final nomProf = profMap != null
            ? '${profMap['nombre'] ?? ''} ${profMap['apellidos'] ?? ''}'.trim()
            : 'Profesor asignado';
        final iniStr = SupabaseService.formatearHoraCorta(
          (enCurso['hora_inicio'] ?? '').toString(),
        );
        final finStr = SupabaseService.formatearHoraCorta(
          (enCurso['hora_fin'] ?? '').toString(),
        );
        final grupo = (enCurso['grupo'] ?? '').toString();
        final nomMat = matMap?['nombre']?.toString() ?? 'Asesoría';

        setState(() {
          _salonEstaLibre = false;
          _profesorActual = nomProf;
          _horarioActual = '$iniStr - $finStr';
          _materiaActual = grupo.isNotEmpty ? '$nomMat ($grupo)' : nomMat;
          _infoAdicionalRemota =
              'En curso · ${SupabaseService.diaDesdeDb(diaConsulta)}';
        });
      } else {
        String info = filas.isEmpty
            ? 'Sin clases registradas (${SupabaseService.diaDesdeDb(diaConsulta)})'
            : 'Libre en este momento';
        if (proximo != null) {
          final iniStr = SupabaseService.formatearHoraCorta(
            (proximo['hora_inicio'] ?? '').toString(),
          );
          final finStr = SupabaseService.formatearHoraCorta(
            (proximo['hora_fin'] ?? '').toString(),
          );
          final matMap = proximo['materia'] as Map<String, dynamic>?;
          final nomMat = matMap?['nombre']?.toString() ?? 'Asesoría';
          final prefijo = diaConsulta == diaHoy
              ? 'Próxima clase'
              : 'Próxima (${SupabaseService.diaDesdeDb(diaConsulta)})';
          info = '$prefijo: $iniStr - $finStr · $nomMat';
        }

        setState(() {
          _salonEstaLibre = true;
          _infoAdicionalRemota = info;
        });
      }
    } catch (e) {
      debugPrint('[HorarioSalonScreen] Error cargando horario de lugar: $e');
    } finally {
      if (mounted) setState(() => _cargandoRemoto = false);
    }
  }

  @override
  void didUpdateWidget(covariant HorarioSalonScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.salon != oldWidget.salon) {
      _salonSeleccionado = widget.salon;
    }
    if (widget.salonLibre != oldWidget.salonLibre) {
      _salonEstaLibre = widget.salonLibre;
    }
    if (widget.profesor != oldWidget.profesor) {
      _profesorActual = widget.profesor;
    }
    if (widget.horario != oldWidget.horario) {
      _horarioActual = widget.horario;
    }
    if (widget.materia != oldWidget.materia) {
      _materiaActual = widget.materia;
    }
  }

  @override
  void dispose() {
    if (SupabaseConfig.isInitialized) {
      AppData.lugares.removeListener(_onLugaresCatalogoActualizado);
    }
    _relojTimer?.cancel();
    super.dispose();
  }

  String get _horaDisplay {
    if (widget.horaReloj != null) return widget.horaReloj!;
    final h = _fechaHora.hour.toString().padLeft(2, '0');
    final m = _fechaHora.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get _segundosDisplay {
    if (widget.segundosReloj != null) return widget.segundosReloj!;
    return _fechaHora.second.toString().padLeft(2, '0');
  }

  List<String> get _salonesOpciones {
    final base = _etiquetaAIdLugar.isNotEmpty
        ? _etiquetaAIdLugar.keys.toList()
        : widget.salonesDisponibles;
    if (!base.contains(_salonSeleccionado)) {
      return [_salonSeleccionado, ...base];
    }
    return base;
  }

  void _mostrarDialogoEditar(BuildContext context) {
    final profCtrl = TextEditingController(text: _profesorActual);
    final horCtrl = TextEditingController(text: _horarioActual);
    final matCtrl = TextEditingController(text: _materiaActual);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Editar datos del salón'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: profCtrl,
                decoration: const InputDecoration(
                  labelText: 'Profesor',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: horCtrl,
                decoration: const InputDecoration(
                  labelText: 'Horario (ej. 10:30 - 12:00)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: matCtrl,
                decoration: const InputDecoration(
                  labelText: 'Materia',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final nuevoProf = profCtrl.text.trim().isEmpty
                  ? _profesorActual
                  : profCtrl.text.trim();
              final nuevoHor = horCtrl.text.trim().isEmpty
                  ? _horarioActual
                  : horCtrl.text.trim();
              final nuevaMat = matCtrl.text.trim().isEmpty
                  ? _materiaActual
                  : matCtrl.text.trim();

              setState(() {
                _profesorActual = nuevoProf;
                _horarioActual = nuevoHor;
                _materiaActual = nuevaMat;
                _salonEstaLibre = false;
              });

              widget.onActualizarDatosSalon?.call(
                profesor: nuevoProf,
                horario: nuevoHor,
                materia: nuevaMat,
              );

              Navigator.pop(context);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _abrirHorariosTimeline() {
    if (widget.onVerHorariosTimeline != null) {
      widget.onVerHorariosTimeline!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HorariosScreen(
            salon: _salonSeleccionado,
            idLugar: _idLugarActual,
          ),
        ),
      );
    }
  }

  void _abrirDirectorio() {
    if (widget.onVerDirectorio != null) {
      widget.onVerDirectorio!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const DirectorioScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF0F172A),
          ),
          onPressed: () {
            if (widget.onVerHorariosTimeline != null) {
              widget.onVerHorariosTimeline!();
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              _abrirHorariosTimeline();
            }
          },
        ),
        title: const Text(
          'HORARIO SALÓN',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w800,
            fontSize: 18,
            letterSpacing: 0.6,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Línea de tiempo de horarios',
            icon: const Icon(Icons.timeline_rounded, color: Color(0xFF0F172A)),
            onPressed: _abrirHorariosTimeline,
          ),
          IconButton(
            tooltip: 'Directorio departamental',
            icon: const Icon(Icons.badge_outlined, color: Color(0xFF0F172A)),
            onPressed: _abrirDirectorio,
          ),
          IconButton(
            tooltip: 'Editar información',
            onPressed: () => _mostrarDialogoEditar(context),
            icon: const Icon(Icons.edit_note_rounded, color: Color(0xFF026AA7)),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Reloj vinculado a la hora oficial del dispositivo + SALÓN 2001
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          _horaDisplay,
                          style: const TextStyle(
                            fontSize: 54,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 2.0,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          ':$_segundosDisplay',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _salonSeleccionado,
                          dropdownColor: const Color(0xFF0F172A),
                          isDense: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white,
                          ),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: Colors.white,
                          ),
                          onChanged: (nuevo) {
                            if (nuevo != null) {
                              final nuevoId = _etiquetaAIdLugar[nuevo];
                              setState(() {
                                _salonSeleccionado = nuevo;
                                _idLugarActual = nuevoId;
                              });
                              widget.onSalonChanged?.call(nuevo);
                              if (nuevoId != null) {
                                unawaited(_cargarHorarioLugarRemoto(nuevoId));
                              }
                            }
                          },
                          items: _salonesOpciones.map((s) {
                            return DropdownMenuItem(
                              value: s,
                              child: Text(s),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _salonEstaLibre
                              ? 'Estado: Salón Libre'
                              : 'Estado: Ocupado (En clase)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Switch.adaptive(
                          value: _salonEstaLibre,
                          activeThumbColor: const Color(0xFF4ADE80),
                          onChanged: (libre) {
                            setState(() {
                              _salonEstaLibre = libre;
                            });
                            widget.onToggleSalonLibre?.call(libre);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_cargandoRemoto) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(minHeight: 3),
              ] else if (_infoAdicionalRemota != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.schedule_rounded, size: 18, color: Color(0xFF1D4ED8)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _infoAdicionalRemota!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),

              // 2. Recuadro de PROFESOR, HORARIO y MATERIA (como en el boceto)
              if (_salonEstaLibre)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF16A34A)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 46,
                        color: Color(0xFF16A34A),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$_salonSeleccionado está LIBRE en este momento',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'SESIÓN ACTUAL',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF026AA7),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _salonEstaLibre = true;
                              });
                              widget.onToggleSalonLibre?.call(true);
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFEF4444),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Liberar salón'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Recuadro con borde: "PROFESOR: Juan Pérez"
                      InkWell(
                        onTap: _abrirDirectorio,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFF0F172A),
                              width: 1.8,
                            ),
                          ),
                          child: Text(
                            'PROFESOR: $_profesorActual',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // HORARIO: 10:30 - 12:00
                      Text(
                        'HORARIO: $_horarioActual',
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // MATERIA: Fundamentos de programación
                      Text(
                        'MATERIA: $_materiaActual',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
