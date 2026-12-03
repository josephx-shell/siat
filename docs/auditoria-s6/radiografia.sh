#!/usr/bin/env bash
# Paso 1 / Paso 7 de la GTA S6: corre las herramientas sobre la app y guarda cada salida.
# Uso (desde la raíz del repo):  bash docs/auditoria-s6/radiografia.sh antes|despues
set -u
ETAPA="${1:?indica antes o despues}"
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"
SAL="$RAIZ/docs/auditoria-s6/$ETAPA"
mkdir -p "$SAL"
cd "$RAIZ/app"
FLUTTER="${FLUTTER:-flutter}"

cabecera() { echo "# $1"; echo "# commit: $(git rev-parse --short HEAD) · rama: $(git branch --show-current) · fecha: $(date '+%Y-%m-%d %H:%M')"; echo; }

{ cabecera "flutter analyze"; "$FLUTTER" analyze 2>&1; } > "$SAL/01_flutter_analyze.txt"
{ cabecera "flutter test"; "$FLUTTER" test 2>&1 | sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g' | tr '\r' '\n' | grep -vE '^\s*$' ; } > "$SAL/02_flutter_test.txt"
{ cabecera "Eje 1: colores, estilos y APIs obsoletas"; grep -rnE "Color\(0x|Colors\.|withOpacity|surfaceVariant|textScaleFactor|primarySwatch|useMaterial3: false|fontSize:" lib/; } > "$SAL/03_eje1_tema.txt"
{ cabecera "Eje 2: medidas fijas y MediaQuery antiguo"; grep -rnE "MediaQuery\.of\(|width: [0-9]{3}|height: [0-9]{3}" lib/; } > "$SAL/04_eje2_adaptable.txt"
{ cabecera "Eje 3: pantallas que hablan con la red o Firebase"; grep -rnE "import 'package:http|http\.(get|post|put|delete)\(|FirebaseFirestore\.instance" lib/; } > "$SAL/05_eje3_red.txt"
{ cabecera "Eje 4: navegación antigua y rutas como texto"; grep -rnE "Navigator\.(push|pushNamed|pushReplacement|of)|MaterialPageRoute" lib/; echo "--- context.go/push con texto:"; grep -rnE "context\.(go|push)\('" lib/; } > "$SAL/06_eje4_navegacion.txt"
{ cabecera "Eje 5: uso de Provider"; grep -rnE "context\.watch|context\.read|Provider\.of\(" lib/; } > "$SAL/07_eje5_provider.txt"
{ cabecera "Archivos más grandes (líneas)"; find lib -name "*.dart" -exec wc -l {} + | sort -n | tail -6; } > "$SAL/08_archivos_grandes.txt"
{ cabecera "Eje 7: datos sensibles"; grep -rniE "api[_-]?key|password|secret|bearer [a-z0-9]" lib/ assets/; } > "$SAL/09_eje7_sensibles.txt"

# Resumen: líneas marcadas por cada búsqueda (sin contar la cabecera)
{
  echo "# Resumen ($ETAPA) · commit $(git rev-parse --short HEAD)"
  echo "analyze_problemas: $(grep -cE '^\s*(info|warning|error) •' "$SAL/01_flutter_analyze.txt")"
  echo "test: $(grep -E 'All tests passed|Some tests failed' "$SAL/02_flutter_test.txt" | tail -1) $(grep -oE '\+[0-9]+( -[0-9]+)?' "$SAL/02_flutter_test.txt" | tail -1)"
  for f in 03_eje1_tema 04_eje2_adaptable 05_eje3_red 06_eje4_navegacion 07_eje5_provider 09_eje7_sensibles; do
    echo "$f: $(grep -cE '^lib/|^assets/' "$SAL/$f.txt")"
  done
} > "$SAL/00_resumen.txt"
cat "$SAL/00_resumen.txt"
