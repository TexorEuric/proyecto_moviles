import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proyecto_moviles/data/app_data.dart';
import 'package:proyecto_moviles/screens/alumno/directorio_screen.dart';
import 'package:proyecto_moviles/screens/alumno/horario_salon_screen.dart';
import 'package:proyecto_moviles/screens/pantallasnuevas/models.dart';
import 'package:proyecto_moviles/services/supabase_config.dart';
import 'package:proyecto_moviles/services/supabase_service.dart';

/// ============================================================================
/// VISTA POR EDIFICIO SCREEN (Planta Baja, Primer Piso, Segundo Piso)
/// Edificios 1 al 5 con carrusel de salones, cubículos y laboratorios.
/// ============================================================================

class VistaPorEdificioScreen extends StatefulWidget {
  final String edificioSeleccionado;
  final String nivelSeleccionado;
  final List<EspacioEdificio>? espaciosDelPiso;
  final int indiceSeleccionado;
  final String? horaOficial;
  final VoidCallback? onIrACroquis;
  final ValueChanged<String>? onEdificioChanged;
  final ValueChanged<String>? onNivelChanged;
  final ValueChanged<int>? onIndiceChanged;
  final ValueChanged<int>? onToggleEstadoEspacio;
  final ValueChanged<EspacioEdificio>? onAgregarEspacio;
  final ValueChanged<int>? onEliminarEspacio;
  final ValueChanged<int>? onAbrirHorarioEspacio;
  final ValueChanged<int>? onAbrirDirectorioEspacio;

  const VistaPorEdificioScreen({
    super.key,
    this.edificioSeleccionado = 'Edificio 2',
    this.nivelSeleccionado = 'Planta Baja',
    this.espaciosDelPiso,
    this.indiceSeleccionado = 0,
    this.horaOficial,
    this.onIrACroquis,
    this.onEdificioChanged,
    this.onNivelChanged,
    this.onIndiceChanged,
    this.onToggleEstadoEspacio,
    this.onAgregarEspacio,
    this.onEliminarEspacio,
    this.onAbrirHorarioEspacio,
    this.onAbrirDirectorioEspacio,
  });

  @override
  State<VistaPorEdificioScreen> createState() => _VistaPorEdificioScreenState();
}

class _VistaPorEdificioScreenState extends State<VistaPorEdificioScreen> {
  late PageController _pageController;

  late String _edificioActual;
  late String _nivelActual;
  late int _indiceActual;
  late List<EspacioEdificio> _todosLosEspacios;
  final Map<String, int> _claveAIdLugar = {};
  List<Map<String, dynamic>> _horariosHoyDb = [];

  static const List<String> _edificiosFallback = [
    'Edificio 1',
    'Edificio 2',
    'Edificio 3',
    'Edificio 4',
    'Edificio 5',
  ];

  List<String> get _edificios {
    final remotos = AppData.edificios.value
        .map((e) => (e['nombre'] ?? '').toString().trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (remotos.isEmpty) return _edificiosFallback;
    if (!remotos.contains(_edificioActual)) {
      return [_edificioActual, ...remotos];
    }
    return remotos;
  }

  final List<String> _niveles = const [
    'Planta Baja',
    'Primer Piso',
    'Segundo Piso',
  ];

  @override
  void initState() {
    super.initState();
    _edificioActual = widget.edificioSeleccionado;
    _nivelActual = widget.nivelSeleccionado;
    _indiceActual = widget.indiceSeleccionado;

    if (widget.espaciosDelPiso != null) {
      _todosLosEspacios = List.from(widget.espaciosDelPiso!);
    } else if (SupabaseConfig.isInitialized && AppData.lugares.value.isNotEmpty) {
      _todosLosEspacios = _construirEspaciosDesdeSupabase(
        AppData.lugares.value,
        _horariosHoyDb,
      );
    } else {
      _todosLosEspacios = _construirEspaciosTodosLosEdificiosYPisos();
    }

    _pageController = PageController(
      initialPage: _indiceActual,
      viewportFraction: 0.84,
    );

    if (widget.espaciosDelPiso == null && SupabaseConfig.isInitialized) {
      AppData.lugares.addListener(_onLugaresActualizados);
      unawaited(_cargarOcupacionDesdeSupabase());
    }
  }

  void _onLugaresActualizados() {
    if (!mounted || AppData.lugares.value.isEmpty) return;
    setState(() {
      _todosLosEspacios = _construirEspaciosDesdeSupabase(
        AppData.lugares.value,
        _horariosHoyDb,
      );
    });
  }

  Future<void> _cargarOcupacionDesdeSupabase() async {
    try {
      final hoy = SupabaseService.diaActualDb();
      final diaConsulta = (hoy == 'sabado' || hoy == 'domingo') ? 'lunes' : hoy;
      final horarios = await SupabaseService.obtenerHorariosPorDia(diaConsulta);
      if (!mounted) return;
      setState(() {
        _horariosHoyDb = horarios;
        if (AppData.lugares.value.isNotEmpty) {
          _todosLosEspacios = _construirEspaciosDesdeSupabase(
            AppData.lugares.value,
            _horariosHoyDb,
          );
        }
      });
    } catch (e) {
      debugPrint('[VistaPorEdificioScreen] Error cargando ocupación: $e');
    }
  }

  String _claveEspacio(String edif, String nivel, String codigo) =>
      '$edif|$nivel|$codigo';

  List<EspacioEdificio> _construirEspaciosDesdeSupabase(
    List<Map<String, dynamic>> lugaresDb,
    List<Map<String, dynamic>> horariosDb,
  ) {
    _claveAIdLugar.clear();

    final ahora = DateTime.now();
    final minAhora = ahora.hour * 60 + ahora.minute;
    final hoy = SupabaseService.diaActualDb(ahora);
    final esFinDeSemana = hoy == 'sabado' || hoy == 'domingo';

    // Indexar horarios por id_lugar
    final horariosPorLugar = <int, List<Map<String, dynamic>>>{};
    for (final h in horariosDb) {
      final idLug = (h['id_lugar'] as num?)?.toInt();
      if (idLug != null) {
        horariosPorLugar.putIfAbsent(idLug, () => []).add(h);
      }
    }

    final resultado = <EspacioEdificio>[];
    for (final l in lugaresDb) {
      final idLugar = (l['id_lugar'] as num?)?.toInt();
      final edifMap = l['edificio'] as Map<String, dynamic>?;
      final edifNombre = (edifMap?['nombre'] ?? '').toString().trim();
      if (edifNombre.isEmpty) continue;

      final piso = (l['piso'] as num?)?.toInt() ?? 0;
      final nivel = switch (piso) {
        0 => 'Planta Baja',
        1 => 'Primer Piso',
        _ => 'Segundo Piso',
      };

      final tipoDb = (l['tipo'] ?? 'salon').toString().toLowerCase();
      final tipoUi = switch (tipoDb) {
        'laboratorio' => TipoEspacioEdificio.laboratorio,
        'cubiculo' => TipoEspacioEdificio.cubiculoProfesores,
        'departamento' || 'otro' => TipoEspacioEdificio.departamento,
        _ => TipoEspacioEdificio.salon,
      };

      final nombreLugar = l['nombre']?.toString().trim();
      final subtipo = l['subtipo']?.toString().trim();
      final codigo = (nombreLugar != null && nombreLugar.isNotEmpty)
          ? nombreLugar
          : (subtipo != null && subtipo.isNotEmpty
              ? subtipo
              : 'L-${idLugar ?? 0}');

      final titulo = switch (tipoDb) {
        'laboratorio' => 'LABORATORIO',
        'cubiculo' => 'CUBÍCULO\nPROFESORES',
        'departamento' => 'DEPARTAMENTO',
        'otro' => 'ESPACIO',
        _ => 'SALÓN',
      };

      // Determinar ocupación actual según horario del día
      bool estaLibre = true;
      String profActual = 'Sin clase en curso';
      String horarioActual = 'Disponible ahora';
      String matActual = 'Libre';
      String grupoActual = '';

      final listaH = idLugar != null ? (horariosPorLugar[idLugar] ?? const []) : const [];
      Map<String, dynamic>? enCurso;
      Map<String, dynamic>? referencia;

      for (final h in listaH) {
        final ini = SupabaseService.minutosDesdeHoraDb((h['hora_inicio'] ?? '').toString());
        final fin = SupabaseService.minutosDesdeHoraDb((h['hora_fin'] ?? '').toString());
        if (!esFinDeSemana && minAhora >= ini && minAhora < fin) {
          enCurso = h;
          break;
        }
        if (referencia == null && (esFinDeSemana || ini > minAhora)) {
          referencia = h;
        }
      }

      final elegido = enCurso ?? referencia;
      if (enCurso != null) {
        estaLibre = false;
      }
      if (elegido != null) {
        final profMap = elegido['profesor'] as Map<String, dynamic>?;
        final matMap = elegido['materia'] as Map<String, dynamic>?;
        final iniStr = SupabaseService.formatearHoraCorta(
          (elegido['hora_inicio'] ?? '').toString(),
        );
        final finStr = SupabaseService.formatearHoraCorta(
          (elegido['hora_fin'] ?? '').toString(),
        );
        profActual = profMap != null
            ? '${profMap['nombre'] ?? ''} ${profMap['apellidos'] ?? ''}'.trim()
            : 'Profesor asignado';
        horarioActual = '$iniStr - $finStr';
        matActual = matMap?['nombre']?.toString() ?? 'Asesoría';
        grupoActual = (elegido['grupo'] ?? '').toString();
      }

      if (idLugar != null) {
        _claveAIdLugar[_claveEspacio(edifNombre, nivel, codigo)] = idLugar;
      }

      resultado.add(
        EspacioEdificio(
          codigo: codigo,
          titulo: titulo,
          subtitulo: (nombreLugar != null && subtipo != null && subtipo.isNotEmpty)
              ? subtipo
              : null,
          edificio: edifNombre,
          nivel: nivel,
          tipo: tipoUi,
          estaLibre: estaLibre,
          profesorActual: profActual,
          horarioActual: horarioActual,
          materiaActual: matActual,
          grupoActual: grupoActual,
        ),
      );
    }

    return resultado;
  }

  @override
  void didUpdateWidget(covariant VistaPorEdificioScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.edificioSeleccionado != oldWidget.edificioSeleccionado) {
      _edificioActual = widget.edificioSeleccionado;
    }
    if (widget.nivelSeleccionado != oldWidget.nivelSeleccionado) {
      _nivelActual = widget.nivelSeleccionado;
    }
    if (widget.indiceSeleccionado != oldWidget.indiceSeleccionado &&
        _pageController.hasClients) {
      _indiceActual = widget.indiceSeleccionado;
      final paginaActual = _pageController.page?.round() ?? 0;
      if (paginaActual != widget.indiceSeleccionado) {
        _pageController.animateToPage(
          widget.indiceSeleccionado,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  @override
  void dispose() {
    if (widget.espaciosDelPiso == null && SupabaseConfig.isInitialized) {
      AppData.lugares.removeListener(_onLugaresActualizados);
    }
    _pageController.dispose();
    super.dispose();
  }

  List<EspacioEdificio> get _espaciosFiltrados {
    if (widget.espaciosDelPiso != null) {
      return widget.espaciosDelPiso!;
    }
    final lista = _todosLosEspacios
        .where((e) => e.edificio == _edificioActual && e.nivel == _nivelActual)
        .toList();
    if (lista.isEmpty) {
      return [
        EspacioEdificio(
          codigo: NomenclaturaEscom.formarCodigo(_edificioActual, _nivelActual, 1),
          titulo: 'SALÓN',
          edificio: _edificioActual,
          nivel: _nivelActual,
          tipo: TipoEspacioEdificio.salon,
        ),
      ];
    }
    return lista;
  }

  void _irAEspacio(int index) {
    setState(() => _indiceActual = index);
    widget.onIndiceChanged?.call(index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _cambiarEdificio(String nuevoEdif) {
    setState(() {
      _edificioActual = nuevoEdif;
      _indiceActual = 0;
    });
    widget.onEdificioChanged?.call(nuevoEdif);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  void _cambiarNivel(String nuevoNiv) {
    setState(() {
      _nivelActual = nuevoNiv;
      _indiceActual = 0;
    });
    widget.onNivelChanged?.call(nuevoNiv);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  void _abrirHorario(EspacioEdificio esp, int index) {
    if (widget.onAbrirHorarioEspacio != null) {
      widget.onAbrirHorarioEspacio!(index);
    } else {
      final idLug = _claveAIdLugar[_claveEspacio(esp.edificio, esp.nivel, esp.codigo)];
      final etiquetaSalon = esp.tipo == TipoEspacioEdificio.laboratorio
          ? (RegExp(r'^\d').hasMatch(esp.codigo) ? 'LAB. ${esp.codigo}' : esp.codigo)
          : (esp.codigo.toUpperCase().startsWith('SAL') ? esp.codigo : 'SALÓN ${esp.codigo}');
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HorarioSalonScreen(
            idLugar: idLug,
            salon: etiquetaSalon,
            salonLibre: esp.estaLibre,
            profesor: esp.profesorActual,
            horario: esp.horarioActual,
            materia: esp.materiaActual,
          ),
        ),
      );
    }
  }

  void _abrirDirectorio(EspacioEdificio esp, int index) {
    if (widget.onAbrirDirectorioEspacio != null) {
      widget.onAbrirDirectorioEspacio!(index);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const DirectorioScreen(),
        ),
      );
    }
  }

  void _toggleEstado(int index, List<EspacioEdificio> espacios) {
    if (widget.onToggleEstadoEspacio != null) {
      widget.onToggleEstadoEspacio!(index);
    } else {
      final codigo = espacios[index].codigo;
      setState(() {
        final masterIdx = _todosLosEspacios.indexWhere((e) => e.codigo == codigo);
        if (masterIdx != -1) {
          final actual = _todosLosEspacios[masterIdx];
          _todosLosEspacios[masterIdx] = actual.copyWith(estaLibre: !actual.estaLibre);
        }
      });
    }
  }

  void _mostrarDialogoAgregarEspacio(List<EspacioEdificio> espaciosDelPiso) {
    final prefijo =
        '${NomenclaturaEscom.digitoEdificio(_edificioActual)}${NomenclaturaEscom.digitoNivel(_nivelActual)}';
    final siguienteNumero = (espaciosDelPiso.length + 1).toString().padLeft(2, '0');

    final codigoCtrl = TextEditingController(text: '$prefijo$siguienteNumero');
    final tituloCtrl = TextEditingController(text: 'SALÓN');
    final subtituloCtrl = TextEditingController();
    TipoEspacioEdificio tipoSeleccionado = TipoEspacioEdificio.salon;
    bool libreInicial = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Agregar espacio'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: codigoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Código',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<TipoEspacioEdificio>(
                        initialValue: tipoSeleccionado,
                        decoration: const InputDecoration(
                          labelText: 'Tipo',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: TipoEspacioEdificio.salon,
                            child: Text('Salón'),
                          ),
                          DropdownMenuItem(
                            value: TipoEspacioEdificio.cubiculoProfesores,
                            child: Text('Cubículo'),
                          ),
                          DropdownMenuItem(
                            value: TipoEspacioEdificio.laboratorio,
                            child: Text('Laboratorio'),
                          ),
                          DropdownMenuItem(
                            value: TipoEspacioEdificio.departamento,
                            child: Text('Depto.'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              tipoSeleccionado = val;
                              if (val == TipoEspacioEdificio.salon) {
                                tituloCtrl.text = 'SALÓN';
                              } else if (val == TipoEspacioEdificio.cubiculoProfesores) {
                                tituloCtrl.text = 'CUBÍCULO\nPROFESORES';
                              } else if (val == TipoEspacioEdificio.laboratorio) {
                                tituloCtrl.text = 'LABORATORIO';
                              } else {
                                tituloCtrl.text = 'DEPARTAMENTO';
                              }
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tituloCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: subtituloCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subtítulo opcional',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                if (tipoSeleccionado.muestraEstado) ...[
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Marcar inicialmente como Libre'),
                    value: libreInicial,
                    onChanged: (v) => setModalState(() => libreInicial = v),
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
                if (codigoCtrl.text.trim().isEmpty) return;
                final nuevoEspacio = EspacioEdificio(
                  codigo: codigoCtrl.text.trim(),
                  titulo: tituloCtrl.text.trim().isEmpty ? 'SALÓN' : tituloCtrl.text.trim(),
                  subtitulo: subtituloCtrl.text.trim().isEmpty ? null : subtituloCtrl.text.trim(),
                  edificio: _edificioActual,
                  nivel: _nivelActual,
                  tipo: tipoSeleccionado,
                  estaLibre: libreInicial,
                );

                if (widget.onAgregarEspacio != null) {
                  widget.onAgregarEspacio!(nuevoEspacio);
                } else {
                  setState(() {
                    _todosLosEspacios.add(nuevoEspacio);
                    _indiceActual = _espaciosFiltrados.length - 1;
                  });
                  _irAEspacio(_indiceActual);
                }
                Navigator.pop(context);
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
  }

  void _eliminarEspacio(int index, List<EspacioEdificio> espacios) {
    if (widget.onEliminarEspacio != null) {
      widget.onEliminarEspacio!(index);
    } else {
      if (espacios.length <= 1) return;
      final eliminado = espacios[index];
      final masterIdx = _todosLosEspacios.indexWhere((e) => e.codigo == eliminado.codigo);
      if (masterIdx == -1) return;

      setState(() {
        _todosLosEspacios.removeAt(masterIdx);
        _indiceActual = _indiceActual.clamp(0, _espaciosFiltrados.length - 1);
      });

      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Espacio ${eliminado.codigo} eliminado'),
          action: SnackBarAction(
            label: 'DESHACER',
            onPressed: () {
              setState(() {
                _todosLosEspacios.insert(masterIdx, eliminado);
                _indiceActual = index;
              });
              _irAEspacio(index);
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final espacios = _espaciosFiltrados;
    final indiceValido = _indiceActual.clamp(0, espacios.isEmpty ? 0 : espacios.length - 1);
    final espacioActual = espacios.isEmpty
        ? EspacioEdificio(
            codigo: '2001',
            titulo: 'SALÓN',
            edificio: _edificioActual,
            nivel: _nivelActual,
            tipo: TipoEspacioEdificio.salon,
          )
        : espacios[indiceValido];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 20,
        title: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _edificioActual,
            isDense: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF0F172A),
              size: 22,
            ),
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
            onChanged: (nuevo) {
              if (nuevo != null) _cambiarEdificio(nuevo);
            },
            items: _edificios.map((e) {
              final etiqueta = e.replaceFirstMapped(
                RegExp(r'^Edificio (\d+)$'),
                (m) => 'Edificio: ${m.group(1)}',
              );
              return DropdownMenuItem(
                value: e,
                child: Text(etiqueta, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Agregar espacio',
            onPressed: () => _mostrarDialogoAgregarEspacio(espacios),
            icon: const Icon(
              Icons.add_business_rounded,
              color: Color(0xFF026AA7),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Volver al Croquis',
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFF1F5F9),
              ),
              onPressed: () {
                if (widget.onIrACroquis != null) {
                  widget.onIrACroquis!();
                } else {
                  Navigator.of(context).maybePop();
                }
              },
              icon: const Icon(
                Icons.home_outlined,
                color: Color(0xFF0F172A),
                size: 24,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. FILA DE DROPDOWNS: [Planta Baja ▼] y [2001 ▼]
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF0F172A),
                            width: 1.6,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _nivelActual,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.arrow_drop_down_rounded,
                              color: Color(0xFF0F172A),
                            ),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                            onChanged: (nuevo) {
                              if (nuevo != null) _cambiarNivel(nuevo);
                            },
                            items: _niveles.map((nivel) {
                              return DropdownMenuItem(
                                value: nivel,
                                child: Text(nivel),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF0F172A),
                            width: 1.6,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: indiceValido,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.arrow_drop_down_rounded,
                              color: Color(0xFF0F172A),
                            ),
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF026AA7),
                            ),
                            onChanged: (nuevoIdx) {
                              if (nuevoIdx != null) _irAEspacio(nuevoIdx);
                            },
                            items: List.generate(
                              espacios.length,
                              (i) {
                                return DropdownMenuItem(
                                  value: i,
                                  child: Text(espacios[i].codigo),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. BOTÓN CONTEXTUAL ([HORARIOS] / [DIRECTORIO] / [HORARIO])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        if (espacioActual.tipo.abreDirectorio) {
                          _abrirDirectorio(espacioActual, indiceValido);
                        } else {
                          _abrirHorario(espacioActual, indiceValido);
                        }
                      },
                      icon: Icon(espacioActual.tipo.iconoBoton, size: 18),
                      label: Text(
                        espacioActual.tipo.etiquetaBoton,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF026AA7),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        if (espacioActual.tipo.muestraEstado)
                          ActionChip(
                            avatar: CircleAvatar(
                              radius: 5,
                              backgroundColor: espacioActual.estaLibre
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFFDC2626),
                            ),
                            label: Text(
                              espacioActual.estaLibre ? 'Marcar Ocupado' : 'Marcar Libre',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => _toggleEstado(indiceValido, espacios),
                          ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Eliminar espacio',
                          onPressed: () => _eliminarEspacio(indiceValido, espacios),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. CARRUSEL LIMPIO DE VISTAS DEL PISO ACTUAL
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF0F172A),
                      width: 2.0,
                    ),
                  ),
                  child: PageView.builder(
                    controller: _pageController,
                    padEnds: false,
                    itemCount: espacios.length,
                    onPageChanged: (idx) {
                      setState(() => _indiceActual = idx);
                      widget.onIndiceChanged?.call(idx);
                    },
                    itemBuilder: (context, index) {
                      final esp = espacios[index];
                      final seleccionado = index == indiceValido;

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: EdgeInsets.only(
                          left: index == 0 ? 18 : 8,
                          right: 10,
                          top: seleccionado ? 4 : 14,
                          bottom: seleccionado ? 4 : 14,
                        ),
                        decoration: BoxDecoration(
                          color: seleccionado ? const Color(0xFFF8FAFC) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: seleccionado
                                ? const Color(0xFF0F172A)
                                : const Color(0xFF94A3B8),
                            width: seleccionado ? 2.2 : 1.5,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            if (!seleccionado) {
                              _irAEspacio(index);
                              return;
                            }
                            if (esp.tipo.abreDirectorio) {
                              _abrirDirectorio(esp, index);
                            } else {
                              _abrirHorario(esp, index);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  esp.codigo,
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 3.0,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  esp.titulo,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1E293B),
                                    height: 1.2,
                                  ),
                                ),
                                if (esp.subtitulo != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    esp.subtitulo!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ],
                                if (esp.tipo.muestraEstado) ...[
                                  const SizedBox(height: 16),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () => _toggleEstado(index, espacios),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'Estado ',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: esp.estaLibre
                                                ? const Color(0xFF16A34A)
                                                : const Color(0xFFDC2626),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 4. Cápsula indicadora de página inferior ( • • • )
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: const Color(0xFF0F172A),
                      width: 1.6,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < 4; i++)
                        GestureDetector(
                          onTap: () => _irAEspacio(i.clamp(0, espacios.length - 1)),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: (indiceValido == i || (i == 3 && indiceValido >= 3))
                                ? 18
                                : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: (indiceValido == i || (i == 3 && indiceValido >= 3))
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static List<EspacioEdificio> _construirEspaciosTodosLosEdificiosYPisos() {
    final List<EspacioEdificio> resultado = [];
    const edificios = [
      'Edificio 1',
      'Edificio 2',
      'Edificio 3',
      'Edificio 4',
      'Edificio 5',
    ];
    const niveles = ['Planta Baja', 'Primer Piso', 'Segundo Piso'];

    for (final edif in edificios) {
      for (final niv in niveles) {
        for (int numSalon = 1; numSalon <= 14; numSalon++) {
          final codigo = NomenclaturaEscom.formarCodigo(edif, niv, numSalon);

          if (numSalon == 1) {
            resultado.add(
              EspacioEdificio(
                codigo: codigo,
                titulo: 'SALÓN',
                edificio: edif,
                nivel: niv,
                tipo: TipoEspacioEdificio.salon,
                estaLibre: true,
                profesorActual: 'Juan Pérez',
                horarioActual: '10:30 - 12:00',
                materiaActual: 'Fundamentos de programación',
                grupoActual: '2CM2',
              ),
            );
          } else if (numSalon == 2) {
            resultado.add(
              EspacioEdificio(
                codigo: codigo,
                titulo: 'CUBÍCULO\nPROFESORES',
                edificio: edif,
                nivel: niv,
                tipo: TipoEspacioEdificio.cubiculoProfesores,
                estaLibre: true,
              ),
            );
          } else if (numSalon == 3) {
            resultado.add(
              EspacioEdificio(
                codigo: codigo,
                titulo: 'LABORATORIO',
                edificio: edif,
                nivel: niv,
                tipo: TipoEspacioEdificio.laboratorio,
                estaLibre: true,
                profesorActual: 'Alexis Pérez',
                horarioActual: '08:30 - 10:00',
                materiaActual: 'Estructuras y Algoritmos',
                grupoActual: '3CM7',
              ),
            );
          } else if (numSalon == 4) {
            resultado.add(
              EspacioEdificio(
                codigo: codigo,
                titulo: 'DEPARTAMENTO',
                subtitulo: 'UNIDAD DE INF.',
                edificio: edif,
                nivel: niv,
                tipo: TipoEspacioEdificio.departamento,
                estaLibre: true,
              ),
            );
          } else {
            resultado.add(
              EspacioEdificio(
                codigo: codigo,
                titulo: 'SALÓN',
                edificio: edif,
                nivel: niv,
                tipo: TipoEspacioEdificio.salon,
                estaLibre: numSalon.isOdd,
                profesorActual: numSalon.isEven ? 'Pepe Armendiz' : 'Juan Díaz',
                horarioActual: '12:00 - 13:30',
                materiaActual: numSalon.isEven ? 'Cálculo Aplicado' : 'Ingeniería de Software',
                grupoActual: '${NomenclaturaEscom.digitoEdificio(edif)}CM$numSalon',
              ),
            );
          }
        }
      }
    }
    return resultado;
  }
}
