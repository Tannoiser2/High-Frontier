#!/bin/bash
# Esporta il gioco (Godot web) in build/web con la pagina, i ponti JavaScript, la pagina dei telefoni, le immagini e i font.
# Uso: tools/costruisci_web.sh [comando godot]
set -e
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
rm -rf build/web
mkdir -p build/web/img/carte
touch build/.gdignore
$GODOT --headless --path . --import >/dev/null 2>&1 || true
$GODOT --headless --path . --export-release "Web" build/web/index.html
test -f build/web/index.pck
cp -r web/js web/font build/web/
cp web/telefono.html build/web/
# immagini per la pagina d'avvio e per i telefoni (carte tradotte, copertina, mappa)
cp assets/img/carte/*.webp build/web/img/carte/
cp assets/img/copertina.webp assets/img/mappa/mappa_piccola.webp build/web/img/
# numero di versione (data e ora) per non far usare al browser i file vecchi
V=$(date -u +%Y%m%d%H%M)
sed -i "s/__VERSIONE__/$V/g" build/web/index.html
sed -i -E "s#(from '\./[a-z_]+\.js)'#\\1?v=$V'#g" build/web/js/*.js
sed -i -E "s#(from '\./js/[a-z_]+\.js)'#\\1?v=$V'#g" build/web/telefono.html
touch build/web/.nojekyll
echo "Pronto in build/web"
