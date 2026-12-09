import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/horario.dart';
import '../models/tutoria.dart';
import '../repositories/solicitud_repository.dart';
import '../services/solicitud_service.dart';
import '../view_models/mis_tutorias_view_model.dart' show EstadoCarga;
import '../view_models/solicitar_tutoria_view_model.dart';
import '../widgets/estados_vista.dart';

/// HU-02 + HU-03 · El estudiante elige un horario libre y solicita la tutoría.
///
/// Al terminar vuelve a «Mis tutorías» con `pop(tutoria)`; si sale sin pedir
/// nada vuelve con `null`.
class SolicitarTutoriaScreen extends StatelessWidget {
  final int estudianteId;
  final SolicitudRepository? repositorio;

  const SolicitarTutoriaScreen({super.key, required this.estudianteId, this.repositorio});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SolicitarTutoriaViewModel(
        repositorio: repositorio ?? SolicitudService(),
        estudianteId: estudianteId,
      )..cargar(),
      child: const _Vista(),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista();

  Future<void> _abrirFormulario(BuildContext context, Horario horario) async {
    final vm = context.read<SolicitarTutoriaViewModel>();
    final creada = await showModalBottomSheet<Tutoria>(
      context: context,
      isScrollControlled: true, // sube con el teclado
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: vm,
        child: _FormularioSolicitud(horario: horario),
      ),
    );
    if (creada != null && context.mounted) Navigator.of(context).pop(creada);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SolicitarTutoriaViewModel>();
    final Widget cuerpo = switch (vm.estado) {
      EstadoCarga.cargando => const EstadoCargando(mensaje: 'Buscando horarios libres…'),
      EstadoCarga.error => EstadoError(onReintentar: vm.cargar),
      EstadoCarga.listo when vm.materias.isEmpty => EstadoVacio(
          onRecargar: vm.cargar,
          titulo: 'No hay horarios libres',
          detalle: 'Los docentes todavía no publican horarios para los próximos días.',
        ),
      EstadoCarga.listo => _ListaHorarios(alElegir: (h) => _abrirFormulario(context, h)),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Solicitar tutoría')),
      body: SafeArea(child: cuerpo),
    );
  }
}

class _ListaHorarios extends StatelessWidget {
  final void Function(Horario) alElegir;

  const _ListaHorarios({required this.alElegir});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SolicitarTutoriaViewModel>();
    final texto = Theme.of(context).textTheme;
    final horarios = vm.horarios;
    return RefreshIndicator(
      onRefresh: vm.cargar,
      child: Center(
        // En tableta u horizontal la lista no se estira de borde a borde.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Elige un horario libre', style: texto.titleMedium),
              ),
              const SizedBox(height: 8),
              // Wrap: con letra grande los filtros bajan de línea.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilterChip(
                      label: const Text('Todas'),
                      selected: vm.materia == null,
                      onSelected: (_) => vm.elegirMateria(null),
                    ),
                    for (final m in vm.materias)
                      FilterChip(
                        label: Text(m),
                        selected: vm.materia == m,
                        onSelected: (_) => vm.elegirMateria(m),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              for (final h in horarios) _TarjetaHorario(horario: h, onTap: () => alElegir(h)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Texto de fecha legible: «jueves 10 de diciembre · 10:00».
String fechaLarga(DateTime d) {
  const dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
  const meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
      'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];
  final hora = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  return '${dias[d.weekday - 1]} ${d.day} de ${meses[d.month - 1]} · $hora';
}

class _TarjetaHorario extends StatelessWidget {
  final Horario horario;
  final VoidCallback onTap;

  const _TarjetaHorario({required this.horario, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final h = horario;
    final scheme = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final secundario = texto.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(h.materia, style: texto.titleMedium),
                    const SizedBox(height: 4),
                    Text(fechaLarga(h.inicio), style: texto.bodyLarge),
                    const SizedBox(height: 4),
                    Text('${h.modalidad} · ${h.duracionMin} min · ${h.docenteNombre}', style: secundario),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hoja inferior con el tema y la dificultad. Si el horario se ocupó, ofrece
/// las alternativas que manda el backend sin perder lo escrito.
class _FormularioSolicitud extends StatefulWidget {
  final Horario horario;

  const _FormularioSolicitud({required this.horario});

  @override
  State<_FormularioSolicitud> createState() => _FormularioSolicitudState();
}

class _FormularioSolicitudState extends State<_FormularioSolicitud> {
  final _formulario = GlobalKey<FormState>();
  final _tema = TextEditingController();
  late Horario _horario = widget.horario;
  String _dificultad = 'Media';
  ErrorSolicitud? _error;

  @override
  void dispose() {
    _tema.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() => _error = null);
    final vm = context.read<SolicitarTutoriaViewModel>();
    try {
      final creada = await vm.solicitar(_horario, tema: _tema.text, nivelDificultad: _dificultad);
      if (mounted) Navigator.of(context).pop(creada);
    } on ErrorSolicitud catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enviando = context.watch<SolicitarTutoriaViewModel>().enviando;
    final scheme = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final error = _error;

    return Padding(
      // Deja espacio para el teclado.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _formulario,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_horario.materia, style: texto.titleLarge),
              const SizedBox(height: 4),
              Text('${fechaLarga(_horario.inicio)}\n${_horario.modalidad} · ${_horario.docenteNombre}',
                  style: texto.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 20),
              TextFormField(
                key: const Key('campo-tema'),
                controller: _tema,
                enabled: !enviando,
                minLines: 2,
                maxLines: 4,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: '¿Qué quieres repasar?',
                  hintText: 'Ej.: ejercicios de pruebas de hipótesis',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe el tema de la tutoría.' : null,
              ),
              const SizedBox(height: 12),
              Text('¿Qué tan difícil te resulta?', style: texto.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [for (final n in nivelesDificultad) ButtonSegment(value: n, label: Text(n))],
                selected: {_dificultad},
                onSelectionChanged: enviando ? null : (s) => setState(() => _dificultad = s.first),
              ),
              if (error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(error.mensaje, style: texto.bodyMedium?.copyWith(color: scheme.onErrorContainer)),
                ),
                if (error.alternativas.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('Horarios libres parecidos:', style: texto.labelLarge),
                  for (final alt in error.alternativas)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_available),
                      title: Text(fechaLarga(alt.inicio)),
                      subtitle: Text('${alt.modalidad} · ${alt.docenteNombre}'),
                      trailing: const Text('Elegir'),
                      onTap: () => setState(() {
                        _horario = alt;
                        _error = null;
                      }),
                    ),
                ],
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: enviando ? null : _enviar,
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: enviando
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send),
                label: Text(enviando ? 'Enviando…' : 'Enviar solicitud'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
