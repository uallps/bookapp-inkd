#!/bin/bash
# Prueba de interfaz en Linux: pantalla virtual (Xvfb), clics con xdotool y capturas en shots/.
# Sin gestor de ventanas, la ventana (800x600) queda en la esquina superior izquierda.
#   linux-ui.sh               producto base
#   linux-ui.sh Notas,Prestamos,FechasLectura   producto con esos traits
set -u
VARIANT=${1:-base}
OUT=shots/${VARIANT//,/+}
mkdir -p "$OUT"
export DISPLAY=:99 GDK_BACKEND=x11 GSK_RENDERER=cairo LANG=C.UTF-8 LC_ALL=C.UTF-8
pgrep -x Xvfb >/dev/null || { Xvfb :99 -screen 0 1280x800x24 2>/dev/null & sleep 2; }

TRAITS=()
[ "$VARIANT" != base ] && TRAITS=(--traits "$VARIANT")
swift build --product inkd "${TRAITS[@]}" || exit 1
BIN="$(swift build --product inkd "${TRAITS[@]}" --show-bin-path)/inkd"

# Empezar sin datos guardados: libros (JSON) y ajustes (UserDefaults).
rm -f ~/Documents/{books,notes,reviews,categories,loans,reading-dates,abandoned}.json ~/.config/inkd.plist

start() { "$BIN" > "$OUT/app.log" 2>&1 & APP=$!; sleep 5; }
shot()  { import -window root "$OUT/$1.png"; echo "captura: $OUT/$1.png"; }
click() { xdotool mousemove "$1" "$2" click 1; sleep 1; }
alive() { kill -0 $APP 2>/dev/null || { echo "La app se ha cerrado"; cat "$OUT/app.log"; exit 1; }; }

# Barra lateral (Biblioteca / Ajustes) a la izquierda; el contenido, a la derecha.
start; alive; shot 1-inicio

# F5: con otros plugins la lista crece y la sección queda debajo del viewport:
# se desplaza solo para capturarla entera. La rueda se aplica sobre la lista.
if [ "$VARIANT" != Estadisticas ] && { [[ "$VARIANT" == *Estadisticas* ]] || [ "$VARIANT" = Completo ]; }; then
    xdotool mousemove 500 400 click --repeat 6 5; sleep 1
    shot 2-estadisticas-desplazadas
    xdotool click --repeat 6 4; sleep 1
fi

# F5 + F3: al filtrar por «Fantasía» la lista se reduce, pero las estadísticas
# siguen describiendo la biblioteca completa (tres libros).
if [ "$VARIANT" = "Categorias,Estadisticas" ]; then
    click 397 245; click 417 366; shot 3-filtrada-por-fantasia
fi

# F5: el producto Estadisticas cambia un estado y añade un libro para comprobar que
# los recuentos se actualizan. Las coordenadas son las medidas en la ventana 800x600.
if [ "$VARIANT" = Estadisticas ]; then
    click 285 342;  shot 2-estado-cambiado            # El principito: Por leer → Leyendo
    click 500 96;   xdotool type --delay 50 "Dune"    # Título en «Nuevo libro»
    click 325 165;  shot 3-libro-anadido              # Añadir libro
    alive
fi

click 77 106;       shot 4-ajustes                    # Ajustes
click 77 74;        shot 5-biblioteca                 # Biblioteca
alive
kill $APP; sleep 1

# Al volver a abrir, la app arranca con los libros, sus estados y las estadísticas.
start; alive; shot 6-tras-reiniciar
if [ "$VARIANT" = Estadisticas ]; then
    click 77 106;   click 283 114                     # Ajustes: desmarcar «Mostrar estadísticas»
    click 77 74;    shot 7-estadisticas-ocultas       # Biblioteca sin la sección
fi
kill $APP
