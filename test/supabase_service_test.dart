import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_moviles/data/app_data.dart';
import 'package:proyecto_moviles/services/supabase_config.dart';
import 'package:proyecto_moviles/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('SupabaseService helpers', () {
    test('estadoDesdeDb y estadoADb convierten correctamente', () {
      expect(SupabaseService.estadoDesdeDb('libre'), Estado.libre);
      expect(SupabaseService.estadoDesdeDb('en_clase'), Estado.enClase);
      expect(SupabaseService.estadoDesdeDb('asesoria'), Estado.asesoria);
      expect(SupabaseService.estadoDesdeDb('ocupado'), Estado.ocupado);
      expect(SupabaseService.estadoDesdeDb(null), Estado.libre);

      expect(SupabaseService.estadoADb(Estado.libre), 'libre');
      expect(SupabaseService.estadoADb(Estado.enClase), 'en_clase');
      expect(SupabaseService.estadoADb(Estado.asesoria), 'asesoria');
      expect(SupabaseService.estadoADb(Estado.ocupado), 'ocupado');
    });

    test('normalizarDiaDb quita acentos y pasa a minusculas', () {
      expect(SupabaseService.normalizarDiaDb('MIÉRCOLES'), 'miercoles');
      expect(SupabaseService.normalizarDiaDb('Sábado '), 'sabado');
      expect(SupabaseService.normalizarDiaDb('LUNES'), 'lunes');
    });

    test('diaDesdeDb y formatearHoraCorta convierten valores de PostgreSQL', () {
      expect(SupabaseService.diaDesdeDb('miercoles'), 'MIÉRCOLES');
      expect(SupabaseService.diaDesdeDb('sabado'), 'SÁBADO');
      expect(SupabaseService.diaDesdeDb('lunes'), 'LUNES');
      expect(SupabaseService.formatearHoraCorta('08:30:00'), '08:30');
      expect(SupabaseService.formatearHoraCorta('13:30:00'), '13:30');
    });

    test('nombreCortoLugar y etiquetaLugar manejan lugares con y sin nombre', () {
      final conNombre = {
        'id_lugar': 10,
        'nombre': '2108',
        'piso': 1,
        'subtipo': 'Cubículo de profesores (DISC)',
        'edificio': {'nombre': 'Edificio 4'},
      };
      expect(SupabaseService.nombreCortoLugar(conNombre), '2108');
      expect(
        SupabaseService.etiquetaLugar(conNombre),
        '2108 · Cubículo de profesores (DISC) · Edificio 4 (Piso 1)',
      );

      final sinNombre = {
        'id_lugar': 20,
        'nombre': null,
        'piso': 0,
        'subtipo': 'Laboratorio de Física',
        'edificio': {'nombre': 'Edificio de Laboratorios'},
      };
      expect(SupabaseService.nombreCortoLugar(sinNombre), 'Laboratorio de Física');
      expect(
        SupabaseService.etiquetaLugar(sinNombre),
        'Laboratorio de Física · Edificio de Laboratorios (PB)',
      );
    });

    test('Slot convierte horas a formato TIME 24h para PostgreSQL', () {
      final manana = Slot('08:30', TipoSlot.clase);
      expect(manana.horaInicioDb, '08:30:00');
      expect(manana.horaFinDb, '10:00:00');

      final tarde = Slot('13:30', TipoSlot.libre);
      expect(tarde.horaInicioDb, '13:30:00');
      expect(tarde.horaFinDb, '15:00:00');

      final tarde12h = Slot('01:30', TipoSlot.libre);
      expect(tarde12h.horaInicioDb, '13:30:00');
      expect(tarde12h.horaFinDb, '15:00:00');
    });

    test('diaActualDb, minutosDesdeHoraDb y buscarIdLugarEnCatalogo funcionan', () {
      expect(SupabaseService.diaActualDb(DateTime(2026, 12, 2)), 'miercoles');
      expect(SupabaseService.minutosDesdeHoraDb('08:30:00'), 510);
      expect(SupabaseService.minutosDesdeHoraDb('13:30'), 810);

      final catalogo = [
        {'id_lugar': 42, 'nombre': '2002', 'subtipo': null},
        {'id_lugar': 88, 'nombre': null, 'subtipo': 'Laboratorio de Física'},
      ];
      expect(SupabaseService.buscarIdLugarEnCatalogo('SALÓN 2002', catalogo), 42);
      expect(SupabaseService.buscarIdLugarEnCatalogo('2002', catalogo), 42);
      expect(
        SupabaseService.buscarIdLugarEnCatalogo('Laboratorio de Física', catalogo),
        88,
      );
      expect(SupabaseService.buscarIdLugarEnCatalogo('9999', catalogo), isNull);
    });

    test('traducirError traduce codigos PostgreSQL esperados', () {
      final dup = SupabaseService.traducirError(
        const PostgrestException(message: 'duplicate', code: '23505'),
      );
      expect(dup.code, '23505');
      expect(dup.message, contains('ya existe'));

      final fk = SupabaseService.traducirError(
        const PostgrestException(message: 'fk', code: '23503'),
      );
      expect(fk.code, '23503');
      expect(fk.message, contains('depende'));

      final chk = SupabaseService.traducirError(
        const PostgrestException(message: 'check', code: '23514'),
      );
      expect(chk.code, '23514');
      expect(chk.message, contains('Valor no permitido'));
    });

    test('SupabaseConfig sin credenciales reporta no inicializado sin lanzar error', () {
      expect(SupabaseConfig.isInitialized, isFalse);
      expect(SupabaseConfig.clientOrNull, isNull);
    });
  });
}
