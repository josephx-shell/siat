import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../sesion.dart';
import '../tema/siat_tema.dart';

/// Correos de las cuentas de demostración (datos ficticios del backend).
const _correoDemoTutor = 'docente01@uide.edu.ec';
const _claveDemo = 'siat2026';

/// E1 · Inicio de sesión (Figma: SIAT-Loja · Prototipo móvil).
class LoginScreen extends StatefulWidget {
  final AuthService? servicio;

  /// A dónde ir después de iniciar sesión, según el rol.
  final void Function(BuildContext context, Usuario usuario) alIniciar;

  /// Botón «Administración» del acceso de demostración.
  final void Function(BuildContext context) alAdministracion;

  const LoginScreen({
    super.key,
    this.servicio,
    required this.alIniciar,
    required this.alAdministracion,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final AuthService _servicio = widget.servicio ?? AuthService();
  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _cargando = false;
  bool _ocultarClave = true;
  String? _error;

  /// Hay cambios sin enviar (correo o contraseña escritos).
  bool get _hayCambios => _correo.text.trim().isNotEmpty || _clave.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _correo.addListener(_alCambiarTexto);
    _clave.addListener(_alCambiarTexto);
  }

  void _alCambiarTexto() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _correo.removeListener(_alCambiarTexto);
    _clave.removeListener(_alCambiarTexto);
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  /// PopScope del formulario: preguntar antes de perder lo escrito.
  Future<bool> _confirmarDescartar() async {
    final descartar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Descartar lo que escribiste?'),
        content: const Text('Si sales, perderás los datos del formulario.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Seguir editando'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    return descartar ?? false;
  }

  Future<void> _iniciar({String? correo, String? clave}) async {
    if (correo == null && !_formulario.currentState!.validate()) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final usuario = await _servicio.iniciarSesion(
          correo ?? _correo.text, clave ?? _clave.text);
      Sesion.actual.usuario = usuario;
      if (mounted) widget.alIniciar(context, usuario);
    } on ErrorLogin catch (e) {
      setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _olvideClave() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Escribe a soporte académico para restablecer tu contraseña.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Sin cambios: retroceso normal. Con cambios sin enviar: confirmación.
      canPop: !_hayCambios,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !_hayCambios) return;
        final salir = await _confirmarDescartar();
        if (!salir) return;
        if (!context.mounted || !mounted) return; // seguimos vivos tras el diálogo
        // El formulario no pide permiso dos veces; salir limpia lo que haya.
        final nav = Navigator.of(context);
        if (nav.canPop()) {
          nav.pop(); // login no es la raíz aquí: salir del formulario
        } else {
          SystemNavigator.pop(); // E1 es la raíz: cerrar la app
        }
      },
      child: Scaffold(
      backgroundColor: SiatColores.tarjeta,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    SiatEspacio.s20, 88, SiatEspacio.s20, SiatEspacio.s20),
                child: Form(
                  key: _formulario,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Marca(),
                      const SizedBox(height: SiatEspacio.s24),
                      _CampoConEtiqueta(
                        etiqueta: 'Correo institucional',
                        child: TextFormField(
                          key: const Key('campo-correo'),
                          controller: _correo,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          style: SiatTexto.cuerpoL,
                          decoration: const InputDecoration(
                            hintText: 'nombre.apellido@uide.edu.ec',
                            prefixIcon: _IconoCampo('assets/iconos/correo.svg'),
                          ),
                          validator: (v) {
                            final correo = (v ?? '').trim();
                            if (correo.isEmpty) return 'Escribe tu correo institucional.';
                            if (!correo.toLowerCase().endsWith('@uide.edu.ec')) {
                              return 'Usa tu correo @uide.edu.ec.';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: SiatEspacio.s16),
                      _CampoConEtiqueta(
                        etiqueta: 'Contraseña',
                        child: TextFormField(
                          key: const Key('campo-clave'),
                          controller: _clave,
                          obscureText: _ocultarClave,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _iniciar(),
                          style: SiatTexto.cuerpoL,
                          decoration: InputDecoration(
                            hintText: '••••••••',
                            prefixIcon: const _IconoCampo('assets/iconos/candado.svg'),
                            suffixIcon: IconButton(
                              tooltip: _ocultarClave ? 'Mostrar contraseña' : 'Ocultar contraseña',
                              icon: Icon(
                                _ocultarClave ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                color: SiatColores.textoSecundario,
                              ),
                              onPressed: () => setState(() => _ocultarClave = !_ocultarClave),
                            ),
                          ),
                          validator: (v) =>
                              (v ?? '').isEmpty ? 'Escribe tu contraseña.' : null,
                        ),
                      ),
                      const SizedBox(height: SiatEspacio.s16),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _olvideClave,
                          child: const Text('¿Olvidaste tu contraseña?'),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: SiatEspacio.s8),
                        _MensajeError(_error!),
                      ],
                      const SizedBox(height: SiatEspacio.s24),
                      FilledButton(
                        onPressed: _cargando ? null : _iniciar,
                        child: _cargando
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: SiatColores.sobrePrimario),
                              )
                            : const Text('Iniciar sesión'),
                      ),
                      const SizedBox(height: SiatEspacio.s24),
                      Text('Acceso de demostración (datos ficticios)',
                          textAlign: TextAlign.center, style: SiatTexto.leyenda),
                      const SizedBox(height: SiatEspacio.s8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _cargando
                                  ? null
                                  : () => _iniciar(correo: _correoDemoTutor, clave: _claveDemo),
                              child: const Text('Soy tutor'),
                            ),
                          ),
                          const SizedBox(width: SiatEspacio.s8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _cargando ? null : () => widget.alAdministracion(context),
                              child: const Text('Administración'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  SiatEspacio.s20, SiatEspacio.s24, SiatEspacio.s20, 36),
              child: Text('Universidad Internacional del Ecuador · Sede Loja',
                  textAlign: TextAlign.center, style: SiatTexto.leyenda),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _Marca extends StatelessWidget {
  const _Marca();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(color: SiatColores.primario, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: SvgPicture.asset('assets/iconos/libro.svg', width: 33, height: 33),
        ),
        const SizedBox(height: SiatEspacio.s12),
        Text('SIAT-Loja', style: SiatTexto.tituloXL),
        const SizedBox(height: SiatEspacio.s12),
        Text('Sistema Inteligente de Alerta Temprana y Tutorías Académicas',
            textAlign: TextAlign.center, style: SiatTexto.cuerpoM),
      ],
    );
  }
}

/// Campo con la etiqueta visible arriba (componente «Campo de texto» del Figma).
class _CampoConEtiqueta extends StatelessWidget {
  final String etiqueta;
  final Widget child;

  const _CampoConEtiqueta({required this.etiqueta, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(etiqueta, style: SiatTexto.etiquetaM),
        const SizedBox(height: SiatEspacio.s8),
        child,
      ],
    );
  }
}

class _IconoCampo extends StatelessWidget {
  final String ruta;
  const _IconoCampo(this.ruta);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: SiatEspacio.s16, right: SiatEspacio.s12),
      child: SvgPicture.asset(ruta, width: 24, height: 24),
    );
  }
}

class _MensajeError extends StatelessWidget {
  final String mensaje;
  const _MensajeError(this.mensaje);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(SiatEspacio.s12),
      decoration: BoxDecoration(
        color: SiatColores.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(SiatRadio.md),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: SiatColores.error, size: 20),
          const SizedBox(width: SiatEspacio.s8),
          Expanded(
            child: Text(mensaje,
                style: SiatTexto.cuerpoM.copyWith(color: SiatColores.error)),
          ),
        ],
      ),
    );
  }
}
