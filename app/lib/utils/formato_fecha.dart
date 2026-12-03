/// Formatos de fecha que antes estaban repetidos en la tarjeta y en el detalle.
library;

const _mesesCortos = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

const _mesesLargos = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
  'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

String _hora(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// «3 dic · 10:00» (tarjeta de la lista).
String fechaCorta(DateTime d) => '${d.day} ${_mesesCortos[d.month - 1]} · ${_hora(d)}';

/// «3 de diciembre, 10:00» (detalle).
String fechaLarga(DateTime d) => '${d.day} de ${_mesesLargos[d.month - 1]}, ${_hora(d)}';
