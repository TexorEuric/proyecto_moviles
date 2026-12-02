import 'package:flutter/material.dart';
import 'package:proyecto_moviles/data/app_data.dart';
import 'package:proyecto_moviles/screens/login_screen.dart';
import 'package:proyecto_moviles/services/supabase_config.dart';
import 'package:proyecto_moviles/services/supabase_service.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final _nombre = TextEditingController(text: AppData.alumnoNombre);
  final _usuario = TextEditingController(text: AppData.usuarioUsername.value);
  final _password = TextEditingController();
  bool _verPassword = false;
  bool _tieneFoto = AppData.usuarioFoto.value != null || true;
  bool _guardandoDatos = false;
  bool _guardandoPassword = false;

  @override
  void dispose() {
    _nombre.dispose();
    _usuario.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _sesionRemotaActiva =>
      SupabaseConfig.isInitialized &&
      SupabaseService.usuarioAuthActual != null &&
      (AppData.idUsuarioActual ?? 0) > 0;

  void _mostrarSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? const Color(0xFFDC2626) : null,
      ),
    );
  }

  Future<void> _guardarDatos() async {
    FocusScope.of(context).unfocus();
    final nuevoNombre = _nombre.text.trim();
    final nuevoUsuario = _usuario.text.trim();

    if (nuevoNombre.isEmpty) {
      _mostrarSnack('El nombre no puede quedar vacío.', error: true);
      return;
    }

    setState(() => _guardandoDatos = true);
    try {
      if (_sesionRemotaActiva) {
        final actualizado = await SupabaseService.actualizarPerfilUsuario(
          idUsuario: AppData.idUsuarioActual!,
          nombre: nuevoNombre,
          usuario: nuevoUsuario.isNotEmpty ? nuevoUsuario : null,
        );
        if (actualizado != null) {
          AppData.alumnoNombre = actualizado.nombre;
          AppData.usuarioUsername.value = actualizado.usuario;
        }
      } else {
        AppData.alumnoNombre = nuevoNombre;
        if (nuevoUsuario.isNotEmpty) {
          AppData.usuarioUsername.value = nuevoUsuario;
        }
      }
      _mostrarSnack('Datos de perfil actualizados.');
    } catch (e) {
      _mostrarSnack(SupabaseService.traducirError(e).message, error: true);
    } finally {
      if (mounted) setState(() => _guardandoDatos = false);
    }
  }

  Future<void> _actualizarPassword() async {
    FocusScope.of(context).unfocus();
    final pass = _password.text.trim();
    if (pass.length < 6) {
      _mostrarSnack('La contraseña debe tener al menos 6 caracteres', error: true);
      return;
    }

    setState(() => _guardandoPassword = true);
    try {
      if (SupabaseConfig.isInitialized &&
          SupabaseService.usuarioAuthActual != null) {
        await SupabaseService.actualizarContrasena(pass);
      }
      _password.clear();
      _mostrarSnack('Contraseña actualizada');
    } catch (e) {
      _mostrarSnack(SupabaseService.traducirError(e).message, error: true);
    } finally {
      if (mounted) setState(() => _guardandoPassword = false);
    }
  }

  Future<void> _cerrarSesion() async {
    await SupabaseService.cerrarSesion();
    AppData.limpiarSesion();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  InputDecoration _deco({String? hint, Widget? suffix}) => InputDecoration(
        hintText: hint,
        suffixIcon: suffix,
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Color(0xFF334155)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Color(0xFF334155)),
        ),
      );

  Widget _etiqueta(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
      );

  @override
  Widget build(BuildContext context) {
    final correo = AppData.usuarioCorreo.value;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Row(
          children: [
            Text('Perfil', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(width: 8),
            Icon(Icons.person, color: kAzul),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Datos', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                TextButton.icon(
                  onPressed: _guardandoDatos ? null : _guardarDatos,
                  icon: _guardandoDatos
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined, size: 18, color: kAzul),
                  label: const Text('Guardar datos', style: TextStyle(color: kAzul)),
                ),
              ],
            ),
            if (correo.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                correo,
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ],
            _etiqueta('Nombre'),
            TextField(controller: _nombre, decoration: _deco()),
            _etiqueta('Usuario'),
            TextField(controller: _usuario, decoration: _deco(hint: 'Número de boleta')),
            _etiqueta('Actualizar contraseña'),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _password,
                    obscureText: !_verPassword,
                    decoration: _deco(
                      hint: 'Nueva contraseña',
                      suffix: IconButton(
                        icon: Icon(_verPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () => setState(() => _verPassword = !_verPassword),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: kAzul),
                  onPressed: _guardandoPassword ? null : _actualizarPassword,
                  icon: _guardandoPassword
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check, color: Colors.white),
                ),
              ],
            ),
            _etiqueta('Foto perfil'),
            Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: const Color(0xFFE2E8F0),
                  child: Icon(_tieneFoto ? Icons.face : Icons.person_outline,
                      size: 36, color: const Color(0xFF334155)),
                ),
                const SizedBox(width: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 120,
                      child: ElevatedButton(
                        onPressed: () => setState(() => _tieneFoto = true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAzul,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        child: const Text('Agregar'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 120,
                      child: ElevatedButton(
                        onPressed: _tieneFoto ? () => setState(() => _tieneFoto = false) : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAzul,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        child: const Text('Eliminar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: _cerrarSesion,
              icon: const Icon(Icons.logout, color: Color(0xFFDC2626)),
              label: const Text('Cerrar sesión', style: TextStyle(color: Color(0xFFDC2626))),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: Color(0xFFDC2626)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
