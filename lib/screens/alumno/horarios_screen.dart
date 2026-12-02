import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proyecto_moviles/data/app_data.dart';
import 'package:proyecto_moviles/data/horario_salon_models.dart';
import 'package:proyecto_moviles/services/supabase_config.dart';
import 'package:proyecto_moviles/services/supabase_service.dart';

/// ============================================================================
/// INTERFAZ 2: HORARIOS (Línea de tiempo con puntos y RECESO)
/// ============================================================================

class HorariosScreen extends StatefulWidget {
  final int? idLugar;
  final String? diaInicial;
  final String salon;
  final List<BloqueTimelineSalon>? bloques;
  final VoidCallback? onBack;
  final ValueChanged<BloqueTimelineSalon>? onAgregarBloque;
  final void Function(int index, BloqueTimelineSalon actualizado)?
      onActualizarBloque;
  final ValueChanged<int>? onEliminarBloque;

  const HorariosScreen({
    super.key,
    this.idLugar,
    this.diaInicial,
    this.salon = 'SALÓN 2001',
    this.bloques,
    this.onBack,
    this.onAgregarBloque,
    this.onActualizarBloque,
    this.onEliminarBloque,
  });

  @override
  State<HorariosScreen> createState() => _HorariosScreenState();
}

class _HorariosScreenState extends State<HorariosScreen> {
  static const _diasSemana = <(String db, String corto)>[
    ('lunes', 'LUN'),
    ('martes', 'MAR'),
    ('miercoles', 'MIÉ'),
    ('jueves', 'JUE'),
    ('viernes', 'VIE'),
  ];

  late List<BloqueTimelineSalon> _bloques;
  late String _diaSeleccionado;
  int? _idLugarActual;
  bool _cargandoRemoto = false;

  @override
  void initState() {
    super.initState();
    final hoy = SupabaseService.diaActualDb();
    _diaSeleccionado = widget.diaInicial != null
        ? SupabaseService.normalizarDiaDb(widget.diaInicial!)
        : ((hoy == 'sabado' || hoy == 'domingo') ? 'lunes' : hoy);

    _inicializarBloques();

    if (widget.bloques == null && SupabaseConfig.isInitialized) {
      _idLugarActual = widget.idLugar ??
          SupabaseService.buscarIdLugarEnCatalogo(
            widget.salon,
            AppData.lugares.value,
          );
      if (_idLugarActual != null) {
        unawaited(_cargarDesdeSupabase());
      }
    }
  }

  Future<void> _cargarDesdeSupabase() async {
    final idLug = _idLugarActual;
    if (idLug == null || !SupabaseConfig.isInitialized) return;
    if (mounted) setState(() => _cargandoRemoto = true);

    try {
      final filas = await SupabaseService.obtenerHorariosLugar(
        idLug,
        dia: _diaSeleccionado,
      );
      if (!mounted) return;

      final nuevos = <BloqueTimelineSalon>[];
      bool recesoInsertado = false;

      for (final f in filas) {
        final ini = SupabaseService.formatearHoraCorta(
          (f['hora_inicio'] ?? '').toString(),
        );
        final fin = SupabaseService.formatearHoraCorta(
          (f['hora_fin'] ?? '').toString(),
        );
        final iniMin = SupabaseService.minutosDesdeHoraDb(ini);

        if (!recesoInsertado && nuevos.isNotEmpty && iniMin >= 10 * 60 + 30) {
          final prevFinMin = SupabaseService.minutosDesdeHoraDb(nuevos.last.horaFin);
          if (prevFinMin <= 10 * 60) {
            nuevos.add(
              const BloqueTimelineSalon(
                id: 'receso_auto',
                horaInicio: '10:00',
                horaFin: '10:30',
                titulo: 'RECESO',
                esReceso: true,
              ),
            );
            recesoInsertado = true;
          }
        }

        final tipo = (f['tipo'] ?? 'clase').toString().toLowerCase();
        final matMap = f['materia'] as Map<String, dynamic>?;
        final profMap = f['profesor'] as Map<String, dynamic>?;
        final grupo = (f['grupo'] ?? '').toString();
        final nomProf = profMap != null
            ? 'Prof. ${profMap['nombre'] ?? ''} ${profMap['apellidos'] ?? ''}'.trim()
            : null;
        final nomMat = matMap?['nombre']?.toString() ?? 'Asesoría';

        nuevos.add(
          BloqueTimelineSalon(
            id: (f['id_horario'] ?? '').toString(),
            horaInicio: ini,
            horaFin: fin,
            titulo: tipo == 'asesoria'
                ? 'Asesoría'
                : (grupo.isNotEmpty ? '$nomMat · $grupo' : nomMat),
            profesor: nomProf,
            esHoraLibre: tipo == 'asesoria',
          ),
        );
      }

      setState(() => _bloques = nuevos);
    } catch (e) {
      debugPrint('[HorariosScreen] Error cargando horarios del lugar: $e');
    } finally {
      if (mounted) setState(() => _cargandoRemoto = false);
    }
  }

  @override
  void didUpdateWidget(covariant HorariosScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bloques != null && widget.bloques != oldWidget.bloques) {
      _bloques = List.from(widget.bloques!);
    }
  }

  void _inicializarBloques() {
    if (widget.bloques != null) {
      _bloques = List.from(widget.bloques!);
    } else {
      _bloques = [
        const BloqueTimelineSalon(
          id: 'b1',
          horaInicio: '7:00',
          horaFin: '8:30',
          titulo: 'Materia 1',
          profesor: 'Prof. Alexis Pérez',
        ),
        const BloqueTimelineSalon(
          id: 'b2',
          horaInicio: '8:30',
          horaFin: '10:00',
          titulo: 'Materia 1',
          profesor: 'Prof. Alexis Pérez',
        ),
        const BloqueTimelineSalon(
          id: 'b3',
          horaInicio: '10:00',
          horaFin: '10:30',
          titulo: 'RECESO',
          esReceso: true,
        ),
        const BloqueTimelineSalon(
          id: 'b4',
          horaInicio: '10:30',
          horaFin: '12:00',
          titulo: 'Materia 1',
          profesor: 'Prof. Alexis Pérez',
        ),
      ];
    }
  }

  void _mostrarDialogoNuevoBloque(BuildContext context) {
    final horaIniCtrl = TextEditingController(text: '12:00');
    final horaFinCtrl = TextEditingController(text: '13:30');
    final materiaCtrl = TextEditingController(text: 'Materia 1');
    final profCtrl = TextEditingController(text: 'Prof. Alexis Pérez');
    String tipo = 'clase';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Agregar bloque de horario'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'clase', label: Text('Clase')),
                    ButtonSegment(value: 'receso', label: Text('Receso')),
                    ButtonSegment(value: 'libre', label: Text('Libre')),
                  ],
                  selected: {tipo},
                  onSelectionChanged: (s) {
                    setModalState(() => tipo = s.first);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: horaIniCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Inicio (ej. 7:00)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: horaFinCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Fin (ej. 8:30)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                if (tipo == 'clase') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: materiaCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Materia',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: profCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Profesor',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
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
                if (horaIniCtrl.text.trim().isEmpty) return;
                final esReceso = tipo == 'receso';
                final esLibre = tipo == 'libre';
                final nuevoBloque = BloqueTimelineSalon(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  horaInicio: horaIniCtrl.text.trim(),
                  horaFin: horaFinCtrl.text.trim(),
                  titulo: esReceso
                      ? 'RECESO'
                      : esLibre
                          ? 'HORA LIBRE'
                          : materiaCtrl.text.trim(),
                  profesor: (esReceso || esLibre)
                      ? null
                      : profCtrl.text.trim(),
                  esReceso: esReceso,
                  esHoraLibre: esLibre,
                );

                setState(() {
                  _bloques.add(nuevoBloque);
                });
                widget.onAgregarBloque?.call(nuevoBloque);

                Navigator.pop(context);
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
  }

  void _handleActualizarBloque(int index, BloqueTimelineSalon actualizado) {
    setState(() {
      _bloques[index] = actualizado;
    });
    widget.onActualizarBloque?.call(index, actualizado);
  }

  void _handleEliminarBloque(int index) {
    final eliminado = _bloques[index];
    setState(() {
      _bloques.removeAt(index);
    });
    widget.onEliminarBloque?.call(index);

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Bloque "${eliminado.titulo}" eliminado'),
        action: SnackBarAction(
          label: 'DESHACER',
          onPressed: () {
            setState(() {
              _bloques.insert(index, eliminado);
            });
            widget.onAgregarBloque?.call(eliminado);
          },
        ),
      ),
    );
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
            if (widget.onBack != null) {
              widget.onBack!();
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: const Text(
          'HORARIOS',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w800,
            fontSize: 18,
            letterSpacing: 0.6,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              onPressed: () => _mostrarDialogoNuevoBloque(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Agregar'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_idLugarActual != null && SupabaseConfig.isInitialized) ...[
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.salon,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0369A1),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final d in _diasSemana)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: ChoiceChip(
                                label: Center(
                                  child: Text(
                                    d.$2,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _diaSeleccionado == d.$1
                                          ? Colors.white
                                          : const Color(0xFF334155),
                                    ),
                                  ),
                                ),
                                selected: _diaSeleccionado == d.$1,
                                selectedColor: const Color(0xFF0369A1),
                                backgroundColor: const Color(0xFFF1F5F9),
                                showCheckmark: false,
                                labelPadding: EdgeInsets.zero,
                                onSelected: (_) {
                                  if (_diaSeleccionado == d.$1) return;
                                  setState(() => _diaSeleccionado = d.$1);
                                  unawaited(_cargarDesdeSupabase());
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_cargandoRemoto) const LinearProgressIndicator(minHeight: 3),
            ],
            Expanded(
              child: _bloques.isEmpty
                  ? Center(
                      child: Text(
                        _cargandoRemoto
                            ? 'Cargando horarios...'
                            : 'Sin clases programadas este día',
                        style: const TextStyle(color: Color(0xFF64748B)),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                      itemCount: _bloques.length,
                      itemBuilder: (context, index) {
                        final bloque = _bloques[index];
                        final esUltimo = index == _bloques.length - 1;

                        return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Columna de horas (7:00, 8:30, 10:00, 10:30)
                  SizedBox(
                    width: 48,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        bloque.horaInicio,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Línea vertical con puntos (nodos) como en el boceto
                  Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: bloque.esReceso
                              ? const Color(0xFFF59E0B)
                              : bloque.esHoraLibre
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFF0F172A),
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (!esUltimo)
                        Expanded(
                          child: Container(
                            width: 2.2,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),

                  // Tarjeta derecha (Materia 1 / RECESO / Hora Libre)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: bloque.esReceso
                              ? const Color(0xFFFEF3C7)
                              : bloque.esHoraLibre
                                  ? const Color(0xFFDCFCE7)
                                  : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF0F172A),
                            width: 1.6,
                          ),
                        ),
                        child: bloque.esReceso || bloque.esHoraLibre
                            ? Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    bloque.titulo,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed: () {
                                          _handleActualizarBloque(
                                            index,
                                            bloque.copyWith(
                                              esReceso: false,
                                              esHoraLibre: false,
                                              titulo: 'Materia 1',
                                              profesor: 'Prof. Alexis Pérez',
                                            ),
                                          );
                                        },
                                        child: const Text('Asignar clase'),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            _handleEliminarBloque(index),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Color(0xFFEF4444),
                                          size: 19,
                                        ), //Icono
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          bloque.titulo,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          bloque.profesor ??
                                              'Prof. Alexis Pérez',
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF334155),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          '${bloque.horaInicio} - ${bloque.horaFin}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF026AA7),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    children: [
                                      IconButton(
                                        tooltip: 'Marcar como Hora Libre',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () {
                                          _handleActualizarBloque(
                                            index,
                                            bloque.copyWith(
                                              esHoraLibre: true,
                                              titulo: 'HORA LIBRE',
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.event_available_rounded,
                                          color: Color(0xFF16A34A),
                                          size: 20,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Eliminar bloque',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            _handleEliminarBloque(index),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Color(0xFFEF4444),
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
            ),
          ],
        ),
      ),
    );
  }
}
