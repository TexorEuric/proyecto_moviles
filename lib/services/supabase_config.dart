import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Configuración centralizada de la conexión a Supabase.
///
/// Soporta dos formas de inyectar credenciales (en orden de prioridad):
/// 1. Variables de compilación `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
/// 2. Archivo `.env` en la raíz del proyecto (cargado con `flutter_dotenv`).
///
/// Si no hay credenciales configuradas todavía, la app arranca en modo local
/// de demostración sin fallar.
class SupabaseConfig {
  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envPublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const String _envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _initialized = false;
  static String? _lastError;

  static String get url {
    if (_envUrl.trim().isNotEmpty) return _envUrl.trim();
    return (dotenv.maybeGet('SUPABASE_URL') ?? '').trim();
  }

  static String get publishableKey {
    if (_envPublishableKey.trim().isNotEmpty) return _envPublishableKey.trim();
    if (_envAnonKey.trim().isNotEmpty) return _envAnonKey.trim();
    final fromPublishable = (dotenv.maybeGet('SUPABASE_PUBLISHABLE_KEY') ?? '').trim();
    if (fromPublishable.isNotEmpty) return fromPublishable;
    return (dotenv.maybeGet('SUPABASE_ANON_KEY') ?? '').trim();
  }

  /// Indica si existen credenciales válidas (no vacías ni placeholders).
  static bool get hasCredentials {
    final u = url;
    final k = publishableKey;
    if (u.isEmpty || k.isEmpty) return false;
    if (!u.startsWith('http://') && !u.startsWith('https://')) return false;
    if (u.contains('TU-PROYECTO') || k.contains('TU-')) return false;
    return true;
  }

  /// Indica si `Supabase.initialize` ya se completó con éxito.
  static bool get isInitialized => _initialized;

  /// Último error ocurrido durante la inicialización, si hubo alguno.
  static String? get lastError => _lastError;

  /// Cliente de Supabase seguro (devuelve `null` si no está inicializado).
  static SupabaseClient? get clientOrNull =>
      _initialized ? Supabase.instance.client : null;

  /// Cliente de Supabase (lanza [StateError] si no está inicializado).
  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError(
        'Supabase no está inicializado. Configura SUPABASE_URL y '
        'SUPABASE_ANON_KEY en el archivo .env o mediante --dart-define.',
      );
    }
    return Supabase.instance.client;
  }

  /// Carga `.env` (si existe) e inicializa Supabase si hay credenciales válidas.
  /// Devuelve `true` si quedó conectado y listo para operar.
  static Future<bool> initialize() async {
    if (_initialized) return true;
    _lastError = null;

    try {
      await dotenv.load(fileName: '.env');
    } catch (e) {
      // Si no existe .env, aún pueden haberse pasado valores por --dart-define.
      debugPrint('[SupabaseConfig] No se pudo cargar .env: $e');
    }

    if (!hasCredentials) {
      debugPrint(
        '[SupabaseConfig] Credenciales no configuradas. '
        'Iniciando en modo local (datos de demostración).',
      );
      return false;
    }

    try {
      await Supabase.initialize(
        url: url,
        publishableKey: publishableKey,
      );
      _initialized = true;
      debugPrint('[SupabaseConfig] Conectado a Supabase: $url');
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('[SupabaseConfig] Error al inicializar Supabase: $e');
      return false;
    }
  }
}
