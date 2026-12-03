import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../sesion.dart';
import '../tema/tema_app.dart';

/// Cuenta del acceso de demostración «Soy tutor».
///
/// GTA S6 · eje 7: la contraseña ya no está escrita en el código. Se pasa al
/// compilar, solo en desarrollo:
/// `flutter run --dart-define=DEMO_CORREO=... --dart-define=DEMO_CLAVE=...`
/// Si no se definen, el botón «Soy tutor» no aparece.
class CuentaDemo {
  final String correo;
  final String clave;

  const CuentaDemo({required this.correo, required this.clave});

  /// Lee la cuenta de las variables de compilación; `null` si faltan.
  static CuentaDemo? desdeEntorno() {
    const correo = String.fromEnvironment('DEMO_CORREO');
    const clave = String.fromEnvironment('DEMO_CLAVE');
    if (correo.isEmpty || clave.isEmpty) return null;
    return const CuentaDemo(correo: correo, clave: clave);
  }
}

/// E1 · Inicio de sesión (Figma: SIAT-Loja · Prototipo móvil).
class LoginScreen extends StatefulWidget {
  final AuthService? servicio;

  /// A dónde ir después de iniciar sesión, según el rol.
  final void Function(BuildContext context, Usuario usuario) alIniciar;

  /// Botón «Administración» del acceso de demostración.
  final void Function(BuildContext context) alAdministracion;

  /// Cuenta de demostración; si es `null` se lee de `--dart-define`.
  final CuentaDemo? cuentaDemo;

  const LoginScreen({
    super.key,
    this.servicio,
    required this.alIniciar,
    required this.alAdministracion,
    this.cuentaDemo,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final AuthService _servicio = widget.servicio ?? AuthService();
  late final CuentaDemo? _demo = widget.cuentaDemo ?? CuentaDemo.desdeEntorno();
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
      // Sin color de fondo propio: `scaffoldBackgroundColor` del tema.
      body: SafeArea(
        // GPE S6 · robustez: SafeArea en el body (nada bajo las barras del
        // sistema). Un solo scroll que contiene todo: horizontal, letra al
        // máximo o teclado abierto, el contenido se desplaza sin cortarse.
        child: SingleChildScrollView(
          // `MediaQuery.viewInsets` lo maneja Scaffold (`resizeToAvoidBottomInset`).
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
                    // Estilo de texto del tema (textTheme), no fijo.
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
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      prefixIcon: const _IconoCampo('assets/iconos/candado.svg'),
                      suffixIcon: IconButton(
                        tooltip: _ocultarClave ? 'Mostrar contraseña' : 'Ocultar contraseña',
                        // Rol `onSurfaceVariant`: secundario con contraste en ambos modos.
                        icon: Icon(
                          _ocultarClave ? Icons.visibility_outlined : Icons.visibility_off_outlined,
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
                      ? SizedBox.square(
                          dimension: 20,
                          // Spinner con rol `onPrimary` sobre el botón `primary`.
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : const Text('Iniciar sesión'),
                ),
                const SizedBox(height: SiatEspacio.s24),
                Text('Acceso de demostración (datos ficticios)',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: SiatEspacio.s8),
                // Wrap: con letra al máximo los botones bajan de línea
                // en vez de desbordarse.
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: SiatEspacio.s8,
                  runSpacing: SiatEspacio.s8,
                  children: [
                    if (_demo case final demo?)
                      OutlinedButton(
                        onPressed: _cargando
                            ? null
                            : () => _iniciar(correo: demo.correo, clave: demo.clave),
                        child: const Text('Soy tutor'),
                      ),
                    OutlinedButton(
                      onPressed: _cargando ? null : () => widget.alAdministracion(context),
                      child: const Text('Administración'),
                    ),
                  ],
                ),
                const SizedBox(height: SiatEspacio.s24),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: SiatEspacio.s8, vertical: SiatEspacio.s12),
                  child: Text('Universidad Internacional del Ecuador · Sede Loja',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
          ),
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
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          // `primary` + `onPrimary` del esquema: funciona en claro y oscuro.
          decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: SvgPicture.asset(
            'assets/iconos/libro.svg',
            width: 33,
            height: 33,
            colorFilter: ColorFilter.mode(scheme.onPrimary, BlendMode.srcIn),
          ),
        ),
        const SizedBox(height: SiatEspacio.s12),
        Text('SIAT-Loja', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: SiatEspacio.s12),
        Text('Sistema Inteligente de Alerta Temprana y Tutorías Académicas',
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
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
        Text(etiqueta, style: Theme.of(context).textTheme.titleSmall),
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
      // Icono teñido con `onSurfaceVariant` (texto secundario con contraste).
      child: SvgPicture.asset(
        ruta,
        width: 24,
        height: 24,
        colorFilter: ColorFilter.mode(
          Theme.of(context).colorScheme.onSurfaceVariant,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}

class _MensajeError extends StatelessWidget {
  final String mensaje;
  const _MensajeError(this.mensaje);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(SiatEspacio.s12),
      decoration: BoxDecoration(
        // Roles `errorContainer` + `onErrorContainer`: par con contraste
        // medido por Material en claro y oscuro.
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(SiatRadio.md),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer, size: 20),
          const SizedBox(width: SiatEspacio.s8),
          Expanded(
            child: Text(mensaje,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onErrorContainer)),
          ),
        ],
      ),
    );
  }
}
