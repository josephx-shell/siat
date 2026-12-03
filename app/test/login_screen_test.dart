import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siat_app/models/usuario.dart';
import 'package:siat_app/screens/login_screen.dart';
import 'package:siat_app/services/auth_service.dart';
import 'package:siat_app/sesion.dart';

class _AuthFalso extends AuthService {
  String? correoRecibido;

  @override
  Future<Usuario> iniciarSesion(String correo, String clave) async {
    correoRecibido = correo;
    if (clave != 'siat2026') throw const ErrorLogin('Correo o contraseña incorrectos');
    final docente = correo.startsWith('docente');
    return Usuario(
      id: 1,
      rol: docente ? Rol.docente : Rol.estudiante,
      nombre: docente ? 'Ing. Andrea Paredes' : 'Estudiante Uno',
      correo: correo,
    );
  }
}

void main() {
  setUp(() => Sesion.actual.cerrar());

  Future<(_AuthFalso, List<Usuario>)> abrir(WidgetTester tester) async {
    // Tamaño de las pantallas del Figma: 390 × 844
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    addTearDown(tester.view.reset);

    final auth = _AuthFalso();
    final ingresos = <Usuario>[];
    await tester.pumpWidget(MaterialApp(
      home: LoginScreen(
        servicio: auth,
        alIniciar: (_, u) => ingresos.add(u),
        alAdministracion: (_) {},
        cuentaDemo: const CuentaDemo(correo: 'docente01@uide.edu.ec', clave: 'siat2026'),
      ),
    ));
    return (auth, ingresos);
  }

  testWidgets('muestra los textos del diseño E1', (tester) async {
    await abrir(tester);
    expect(find.text('SIAT-Loja'), findsOneWidget);
    expect(find.text('Correo institucional'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Soy tutor'), findsOneWidget);
    expect(find.text('Administración'), findsOneWidget);
  });

  testWidgets('valida el correo institucional antes de llamar al backend', (tester) async {
    final (auth, ingresos) = await abrir(tester);
    await tester.enterText(find.byKey(const Key('campo-correo')), 'alguien@gmail.com');
    await tester.enterText(find.byKey(const Key('campo-clave')), 'siat2026');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Usa tu correo @uide.edu.ec.'), findsOneWidget);
    expect(auth.correoRecibido, isNull);
    expect(ingresos, isEmpty);
  });

  testWidgets('muestra el error si la contraseña es incorrecta', (tester) async {
    final (_, ingresos) = await abrir(tester);
    await tester.enterText(find.byKey(const Key('campo-correo')), 'estudiante01@uide.edu.ec');
    await tester.enterText(find.byKey(const Key('campo-clave')), 'mala');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Correo o contraseña incorrectos'), findsOneWidget);
    expect(ingresos, isEmpty);
  });

  testWidgets('inicia sesión como estudiante y guarda la sesión', (tester) async {
    final (_, ingresos) = await abrir(tester);
    await tester.enterText(find.byKey(const Key('campo-correo')), 'estudiante01@uide.edu.ec');
    await tester.enterText(find.byKey(const Key('campo-clave')), 'siat2026');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(ingresos.single.rol, Rol.estudiante);
    expect(Sesion.actual.usuario?.correo, 'estudiante01@uide.edu.ec');
  });

  testWidgets('PopScope: con cambios sin enviar pide confirmación', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byKey(const Key('campo-correo')), 'estudiante01@uide.edu.ec');
    await tester.pump(); // reconstruye PopScope con canPop=false

    // Retroceso del sistema con cambios: no sale; muestra diálogo.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar lo que escribiste?'), findsOneWidget);

    // Cancelar el diálogo deja el formulario intacto.
    await tester.tap(find.text('Seguir editando'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar lo que escribiste?'), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('el botón «Soy tutor» entra con la cuenta de demostración', (tester) async {
    final (auth, ingresos) = await abrir(tester);
    await tester.tap(find.text('Soy tutor'));
    await tester.pumpAndSettle();
    expect(auth.correoRecibido, 'docente01@uide.edu.ec');
    expect(ingresos.single.rol, Rol.docente);
  });

  testWidgets('sin --dart-define no aparece «Soy tutor» (GTA S6 · eje 7)', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LoginScreen(alIniciar: (_, _) {}, alAdministracion: (_) {}),
    ));
    expect(find.text('Soy tutor'), findsNothing);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
