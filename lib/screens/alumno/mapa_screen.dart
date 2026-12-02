import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proyecto_moviles/data/app_data.dart';
import 'package:proyecto_moviles/screens/alumno/directorio_screen.dart';
import 'package:proyecto_moviles/screens/alumno/edificio_screen.dart';
import 'package:proyecto_moviles/screens/alumno/favoritos_screen.dart';
import 'package:proyecto_moviles/screens/alumno/horario_salon_screen.dart';
import 'package:proyecto_moviles/screens/alumno/horarios_screen.dart';
import 'package:proyecto_moviles/screens/alumno/perfil_screen.dart';
import 'package:proyecto_moviles/screens/contenedor_interfaces_verdes.dart';
import 'package:proyecto_moviles/screens/pantallasnuevas/croquis_screen.dart';
import 'package:proyecto_moviles/screens/pantallasnuevas/main.dart' as nuevas;
import 'package:proyecto_moviles/screens/pantallasnuevas/models.dart';
import 'package:proyecto_moviles/screens/profesor/directorio_screen.dart' as prof_dir;
import 'package:proyecto_moviles/services/supabase_config.dart';

/// Mapa virtual de ESCOM. Basado en el nuevo Croquis oficial (mampara física).
/// Si [ubicar] no es null, muestra el pin y banner del profesor ubicado.
class MapaScreen extends StatefulWidget {
  final Profesor? ubicar;
  const MapaScreen({super.key, this.ubicar});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  late DateTime _fechaHora;
  Timer? _relojTimer;
  String? _profesorUbicadoId;
  ProfesorDirectorio? _profesorUbicadoFallback;

  @override
  void initState() {
    super.initState();
    _fechaHora = DateTime.now();
    _relojTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _fechaHora = DateTime.now());
      }
    });

    if (widget.ubicar != null) {
      _profesorUbicadoId = widget.ubicar!.id;
      _profesorUbicadoFallback = _convertirAProfesorDirectorio(
        widget.ubicar!,
        AppData.favoritos.value.contains(widget.ubicar!.id),
      );
    }

    if (SupabaseConfig.isInitialized) {
      unawaited(AppData.refrescarProfesoresDesdeSupabase());
    }
  }

  @override
  void didUpdateWidget(covariant MapaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ubicar != oldWidget.ubicar) {
      if (widget.ubicar != null) {
        _profesorUbicadoId = widget.ubicar!.id;
        _profesorUbicadoFallback = _convertirAProfesorDirectorio(
          widget.ubicar!,
          AppData.favoritos.value.contains(widget.ubicar!.id),
        );
      } else {
        _profesorUbicadoId = null;
        _profesorUbicadoFallback = null;
      }
    }
  }

  @override
  void dispose() {
    _relojTimer?.cancel();
    super.dispose();
  }

  String get _horaFormateada {
    final h = _fechaHora.hour.toString().padLeft(2, '0');
    final m = _fechaHora.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  ProfesorDirectorio _convertirAProfesorDirectorio(Profesor p, bool esFav) {
    final partes = p.nombre.split(' ');
    final nombres = partes.isNotEmpty ? partes.first : p.nombre;
    final apellidos = partes.length > 1 ? partes.sublist(1).join(' ') : '';

    return ProfesorDirectorio(
      id: p.id,
      nombres: nombres,
      apellidos: apellidos,
      idAcademia: p.academia,
      departamento: 'Dpto. ${p.academia}',
      idsMateriasActivas: p.materias,
      nombresMateriasActivas: p.materias,
      cubiculo: p.ubicacion,
      edificioUbicacion: 'Edificio ${p.zona}',
      correo: p.correo,
      disponibilidad: switch (p.estado) {
        Estado.libre => EstadoDisponibilidad.libre,
        Estado.enClase => EstadoDisponibilidad.enClase,
        Estado.asesoria => EstadoDisponibilidad.asesoria,
        Estado.ocupado => EstadoDisponibilidad.ocupado,
      },
      esFavorito: esFav,
    );
  }

  List<ProfesorDirectorio> _obtenerListaProfesores() {
    final favs = AppData.favoritos.value;
    return AppData.profesores
        .map((p) => _convertirAProfesorDirectorio(p, favs.contains(p.id)))
        .toList();
  }

  void _ir(Widget pantalla) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => pantalla));
  }

  void _seleccionarEdificio(String edif) {
    _ir(VistaPorEdificioScreen(
      edificioSeleccionado: edif,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Profesor>>(
      valueListenable: AppData.profesoresNotifier,
      builder: (_, _, _) {
        return ValueListenableBuilder<Set<String>>(
          valueListenable: AppData.favoritos,
          builder: (_, favs, _) {
            final listaProfesores = _obtenerListaProfesores();
            ProfesorDirectorio? profUbicadoVivo;
            if (_profesorUbicadoId != null) {
              for (final p in listaProfesores) {
                if (p.id == _profesorUbicadoId) {
                  profUbicadoVivo = p;
                  break;
                }
              }
              profUbicadoVivo ??= _profesorUbicadoFallback;
            }

            return CroquisEscomScreen(
              profesores: listaProfesores,
              profesorUbicado: profUbicadoVivo,
              horaOficial: _horaFormateada,
              onSeleccionarEdificio: _seleccionarEdificio,
              onIrADirectorio: () => _ir(const DirectorioScreen()),
              onIrAFavoritos: () => _ir(const FavoritosScreen()),
              onIrAPerfil: () => _ir(const PerfilScreen()),
              onUbicarProfesor: (prof) {
                setState(() {
                  _profesorUbicadoId = prof.id;
                  _profesorUbicadoFallback = prof;
                });
              },
              onToggleFavorito: (id) => AppData.toggleFavorito(id),
              actions: [
                IconButton(
                  tooltip: 'Vista por Edificios (Pisos y Aulas)',
                  icon: const Icon(Icons.domain_rounded, color: Color(0xFF026AA7)),
                  onPressed: () => _ir(const VistaPorEdificioScreen()),
                ),
                IconButton(
                  tooltip: 'Horario de Salón',
                  icon: const Icon(Icons.meeting_room_rounded, color: Color(0xFF026AA7)),
                  onPressed: () => _ir(const HorarioSalonScreen()),
                ),
                IconButton(
                  tooltip: 'Línea de tiempo de horarios',
                  icon: const Icon(Icons.timeline_rounded, color: Color(0xFF026AA7)),
                  onPressed: () => _ir(const HorariosScreen()),
                ),
                IconButton(
                  tooltip: 'Directorio departamental',
                  icon: const Icon(Icons.badge_outlined, color: Color(0xFF026AA7)),
                  onPressed: () => _ir(const prof_dir.DirectorioScreen()),
                ),
                IconButton(
                  tooltip: 'Panel integrado de salones y directorio',
                  icon: const Icon(Icons.dashboard_customize_outlined, color: Color(0xFF026AA7)),
                  onPressed: () => _ir(const ContenedorInterfacesVerdes()),
                ),
                IconButton(
                  tooltip: 'Hub Integral ESCOM',
                  icon: const Icon(Icons.hub_rounded, color: Color(0xFF026AA7)),
                  onPressed: () => _ir(const nuevas.HubPrincipalUnificado()),
                ),
                const SizedBox(width: 4),
              ],
            );
          },
        );
      },
    );
  }
}
