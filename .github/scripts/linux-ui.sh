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

# Carpeta de datos JSON que usa Foundation. En el contenedor de GitHub Actions HOME
# es /github/home, pero Documentos se resuelve desde el usuario real del sistema.
APP_HOME="$(getent passwd "$(id -u)" | cut -d: -f6)"
[ -n "$APP_HOME" ] || APP_HOME="$HOME"
APP_DOCUMENTS="$APP_HOME/Documents"
# UserDefaults, en cambio, sí sigue HOME en Linux.
APP_PREFERENCES="$HOME/.config/inkd.plist"
echo "Datos de la app: $APP_DOCUMENTS"
echo "Ajustes de la app: $APP_PREFERENCES"

# Empezar sin datos guardados: libros (JSON) y ajustes (UserDefaults).
rm -f "$APP_DOCUMENTS"/{books,notes,reviews,categories,loans,reading-dates,abandoned,favorites,archive}.json "$APP_PREFERENCES"

start() { "$BIN" > "$OUT/app.log" 2>&1 & APP=$!; sleep 8; }
shot()  { import -window root "$OUT/$1.png"; echo "captura: $OUT/$1.png"; }
click() { xdotool mousemove "$1" "$2" click 1; sleep 1; }
alive() { kill -0 $APP 2>/dev/null || { echo "La app se ha cerrado"; cat "$OUT/app.log"; exit 1; }; }

# Barra lateral (Biblioteca / Ajustes) a la izquierda; el contenido, a la derecha.
start; alive; shot 1-inicio

# Favoritos: marcar desde la fila, filtrar, desmarcar con el filtro activo, conservar
# el ajuste y ocultar la característica sin borrar los ids guardados.
if [ "$VARIANT" = Favoritos ]; then
    # El detalle aporta la sección y su interruptor.
    click 370 458;  shot 2-detalle                     # El principito
    click 282 241;  shot 3-detalle-marcado             # Favorito
    click 45 27;    shot 4-lista-tras-detalle          # Volver

    # Marcar desde la fila y filtrar.
    click 355 355;  shot 5-desmarcado-desde-la-fila    # El nombre del viento: Favorito
    click 282 236;  shot 6-solo-favoritos              # Solo favoritos
    click 355 355;  shot 7-solo-el-principito          # El nombre del viento ya no es favorito
    alive
    kill $APP; sleep 1

    # El principito sigue siendo favorito después de reiniciar.
    start; alive; shot 8-tras-reiniciar
    click 282 236;  shot 9-filtro-tras-reiniciar
    click 355 355;  shot 10-sin-favoritos              # El principito: Favorito
    alive

    # Ajustes: ocultar la característica quita sus controles y vuelve a mostrar todo.
    click 77 106;   shot 11-ajustes
    click 283 114                                  # Mostrar favoritos
    click 77 74;    shot 12-ocultos
    alive
    kill $APP; sleep 1

    # El ajuste apagado se conserva; las marcas siguen guardadas para cuando se reactive.
    start; alive; shot 13-tras-reiniciar-oculto
    kill $APP
    exit 0
fi

# Archivados: el botón abre una pantalla independiente (no una lista incrustada),
# archivar oculta el libro de Mis libros, desarchivar actualiza la pantalla al momento y
# la marca sobrevive al reinicio y al ocultar la característica. Sin el trait se ven
# todos los libros sin tocar archive.json.
if [ "$VARIANT" = Archivados ]; then
    # La pantalla propia empieza vacía y se vuelve sin alterar la biblioteca.
    click 525 220;  shot 2-pantalla-archivados-vacia  # Botón Archivados
    click 32 25;    shot 3-vuelta-a-mis-libros         # Volver

    # Archivar desde el detalle: el libro sale de Mis libros, no de la aplicación.
    click 370 397;  shot 4-detalle                     # El principito
    click 333 260;  shot 5-detalle-archivado           # Archivar libro
    click 32 25;    shot 6-lista-sin-archivado         # Volver: solo quedan dos libros

    # El botón abre la pantalla Archivados con el libro, separada de Mis libros.
    click 525 220;  shot 7-pantalla-con-archivado
    click 32 25;    shot 8-vuelta-con-archivado
    alive
    kill $APP; sleep 1

    # La marca se conserva entre ejecuciones y sigue en la pantalla propia.
    start; alive; shot 9-tras-reiniciar
    click 525 220;  shot 10-archivado-tras-reiniciar
    click 32 25

    # Ajustes: con Archivados apagado se muestran todos, sin perder la marca.
    click 77 106;   shot 11-ajustes
    click 285 115                                  # Mostrar archivados
    click 77 74;    shot 12-desactivado
    if [ ! -f "$APP_DOCUMENTS/archive.json" ]; then
        echo "No se ha conservado $APP_DOCUMENTS/archive.json al desactivar Archivados"
        kill $APP
        exit 1
    fi
    alive
    kill $APP; sleep 1

    # El ajuste apagado también se conserva al reiniciar.
    start; alive; shot 13-tras-reiniciar-desactivado
    click 77 106;   click 285 115                  # Volver a activar Archivados
    click 77 74;    shot 14-reactivado
    alive

    # Desarchivar elimina la fila inmediatamente y, al volver, reaparece en Mis libros.
    click 525 220;  shot 15-pantalla-antes-de-desarchivar
    click 722 82;   shot 16-desarchivado-inmediato
    click 32 25;    shot 17-de-vuelta-en-mis-libros
    alive
    kill $APP; sleep 1

    # Sin el plugin, se ven todos los libros y archive.json no cambia.
    start; alive
    click 370 397;  click 333 260                  # Volver a archivar El principito
    sleep 1
    kill $APP; sleep 1
    SUM_BEFORE=$(sha256sum "$APP_DOCUMENTS/archive.json" | cut -d' ' -f1)
    swift build --product inkd > "$OUT/build-sin-plugin.log" 2>&1 || exit 1
    BASE_BIN="$(swift build --product inkd --show-bin-path)/inkd"
    "$BASE_BIN" > "$OUT/app-sin-plugin.log" 2>&1 & APP=$!
    sleep 8
    alive
    import -window root "$OUT/18-sin-plugin-todos.png"
    SUM_AFTER=$(sha256sum "$APP_DOCUMENTS/archive.json" | cut -d' ' -f1)
    if [ "$SUM_BEFORE" != "$SUM_AFTER" ]; then
        echo "archive.json ha cambiado al ejecutar el producto base"
        kill $APP
        exit 1
    fi
    kill $APP
    exit 0
fi

# Categorías + Favoritos: los dos filtros se aplican a la vez (intersección).
if [ "$VARIANT" = "Categorias,Favoritos" ]; then
    click 397 245;  click 390 367;  shot 2-filtrada-por-fantasia
    click 274 324;  shot 3-fantasia-y-favoritos
    alive
    kill $APP; sleep 1

    # Una selección de filtro no se guarda; las categorías y favoritos sí.
    start; alive; shot 4-tras-reiniciar
    kill $APP
    exit 0
fi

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
