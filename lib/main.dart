import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proyecto_moviles/data/app_data.dart';
import 'package:proyecto_moviles/screens/alumno/mapa_screen.dart';
import 'package:proyecto_moviles/screens/docente/docente_home_screen.dart';
import 'package:proyecto_moviles/screens/login_screen.dart';
import 'package:proyecto_moviles/services/supabase_config.dart';
import 'package:proyecto_moviles/services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final conectado = await SupabaseConfig.initialize();

  Widget? pantallaInicial;
  if (conectado) {
    if (SupabaseService.usuarioAuthActual != null) {
      await AppData.sincronizarDesdeSupabase().timeout(
        const Duration(seconds: 8),
        onTimeout: () => false,
      );
      pantallaInicial = AppData.rolActual == 'profesor'
          ? const DocenteHomeScreen()
          : const MapaScreen();
    } else {
      unawaited(AppData.sincronizarDesdeSupabase());
    }
  }

  runApp(MyApp(initialHome: pantallaInicial));
}

class MyApp extends StatelessWidget {
  final Widget? initialHome;

  const MyApp({super.key, this.initialHome});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Proyecto Nativas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          primary: const Color(0xFF1E3A8A),
        ),
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
        fontFamily: null,
      ),
      home: initialHome ?? const LoginScreen(),
    );
  }
}
