import 'package:flutter/material.dart';

import 'screens/mis_tutorias_screen.dart';

void main() => runApp(const SiatApp());

class SiatApp extends StatelessWidget {
  const SiatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SIAT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B6E70)),
        useMaterial3: true,
      ),
      // Fase I: cada integrante prueba su pantalla por separado.
      home: const MisTutoriasScreen(),
    );
  }
}
