// Panel inferior con pestañas (como la foto): Dashboard, Control, Tareas, Fondo y Rendimiento.
// Abrir/cerrar: SUPER+C  o  qs ipc call inferior toggle
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

PanelWindow {
    id: inf
    property var dash: null          // el Dashboard (para reutilizar el tiempo)

    // espera a que el cristal adaptativo haya medido lo de detrás (como el panel lateral)
    property real escondido: Estado.inferior && (!Tema.adaptativo || adaptInf.preparado) ? 0 : 1
    Behavior on escondido { NumberAnimation { duration: Tema.animacion; easing.type: Easing.OutCubic } }
    // La ventana NO se destruye al cerrar (antes visible: escondido < 1): recrearla en cada
    // apertura congelaba ~100 ms el primer fotograma. Cerrada = transparente y sin recibir el ratón.
    readonly property bool abierto: escondido < 1
    mask: Region { item: zonaRaton }
    // (la zona se abre ya al pedirlo: si HyprlandFocusGrab se activa con la zona vacía, se suelta al instante)
    readonly property bool recibe: Estado.inferior || abierto
    Item { id: zonaRaton; width: inf.recibe ? inf.width : 0; height: inf.recibe ? inf.height : 0 }

    anchors.bottom: true
    margins.bottom: 12
    implicitWidth: 940
    implicitHeight: 392
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-inferior"
    // Exclusive todo el rato mientras está abierto (el buscador de Apps recibe el teclado al momento).
    // Ojo: cambiar el modo con el panel abierto hace que HyprlandFocusGrab lo cierre.
    WlrLayershell.keyboardFocus: Estado.inferior ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [inf]
        active: Estado.inferior && inf.abierto
        onCleared: Estado.inferior = false
    }

    SystemClock { id: reloj; precision: SystemClock.Seconds }

    readonly property var adaptadorBt: Bluetooth.defaultAdapter
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [inf.salida, inf.entrada] }
    readonly property var reproductor: {
        const ps = Mpris.players.values
        for (let i = 0; i < ps.length; i++) if (ps[i].isPlaying) return ps[i]
        return ps.length > 0 ? ps[0] : null
    }

    function saludo() {
        const h = reloj.date.getHours()
        if (h < 6)  return "Buenas noches"
        if (h < 13) return "Buenos días"
        if (h < 21) return "Buenas tardes"
        return "Buenas noches"
    }
    function cerrarY(cmd) { Estado.inferior = false; Estado.lanzar("sleep 0.35; " + cmd) }

    // ---------- Brillo ----------
    property int brillo: 50
    function ponerBrillo(v) { brillo = v; Quickshell.execDetached(["light", "-S", String(v)]) }
    Process { id: leerBrillo; command: ["light", "-G"]
        stdout: StdioCollector { onStreamFinished: inf.brillo = Math.round(Number(text.trim())) || 50 } }

    // ---------- Modo avión ----------
    property bool avion: false
    Process { id: leerAvion; command: ["sh", "-c", "rfkill list | grep -c 'Soft blocked: no'"]
        stdout: StdioCollector { onStreamFinished: inf.avion = Number(text.trim()) === 0 } }
    function ponerAvion(v) {
        avion = v
        if (v) { Estado.lanzar("nmcli radio all off"); if (adaptadorBt) adaptadorBt.enabled = false; Estado.wifi = false }
        else   { Estado.lanzar("nmcli radio all on");  if (adaptadorBt) adaptadorBt.enabled = true;  Estado.wifi = true }
    }

    // ---------- Punto de acceso Wi-Fi (conexión NM «Punto de acceso», SSID Gentoo-Hotspot) ----------
    // Solo se enciende con el mosaico de Control. Mientras está encendido, el Wi-Fi deja de ser cliente
    // (internet sale por el cable).
    property bool puntoAcceso: false
    property bool puntoCambiando: false
    Process { id: leerPunto; command: ["sh", "-c", "nmcli -t -f NAME con show --active | grep -qx 'Punto de acceso'"]
        onExited: (codigo) => inf.puntoAcceso = codigo === 0 }
    Process { id: cambiarPunto
        onExited: (codigo) => {
            inf.puntoCambiando = false; leerPunto.running = true
            if (codigo !== 0) Quickshell.execDetached(["notify-send", "Punto de acceso", "No se pudo cambiar. ¿Hay cable conectado?"])
        } }
    function alternarPunto() {
        if (puntoCambiando) return
        puntoCambiando = true
        cambiarPunto.command = ["nmcli", "con", puntoAcceso ? "down" : "up", "Punto de acceso"]
        cambiarPunto.running = true
    }

    // ---------- Grabación de pantalla (wf-recorder) ----------
    property bool grabando: false
    Process { id: leerGrabando; command: ["pgrep", "-x", "wf-recorder"]
        onExited: (codigo) => inf.grabando = codigo === 0 }
    Timer { interval: 1500; running: inf.abierto || inf.grabando; repeat: true; onTriggered: leerGrabando.running = true }
    function grabar(region) {
        if (grabando) { Estado.lanzar("pkill -INT -x wf-recorder"); grabando = false; return }
        cerrarY('command -v wf-recorder >/dev/null || { notify-send "Grabar pantalla" "Falta wf-recorder: sudo emerge gui-apps/wf-recorder"; exit; }; ' +
                'mkdir -p "$HOME/Vídeos/Grabaciones"; f="$HOME/Vídeos/Grabaciones/$(date +%F_%H-%M-%S).mp4"; ' +
                (region ? 'g="$(slurp)" || exit; wf-recorder -g "$g" -f "$f"' : 'wf-recorder -f "$f"') +
                ' && notify-send "Grabación guardada" "$f"')
    }

    // ---------- Tareas (~/.local/share/tareas.json) ----------
    property var tareas: []
    FileView {
        id: archivoTareas
        path: Quickshell.env("HOME") + "/.local/share/tareas.json"
        onLoaded: { try { inf.tareas = JSON.parse(text()) } catch (e) { inf.tareas = [] } }
        onLoadFailed: inf.tareas = []
    }
    function guardarTareas(t) { tareas = t; archivoTareas.setText(JSON.stringify(t, null, 1)) }
    function anadirTarea(texto) {
        texto = texto.trim(); if (!texto) return
        guardarTareas(tareas.concat([{ texto: texto, hecha: false }]))
    }
    function marcarTarea(i) { const t = tareas.slice(); t[i] = { texto: t[i].texto, hecha: !t[i].hecha }; guardarTareas(t) }
    function borrarTarea(i) { const t = tareas.slice(); t.splice(i, 1); guardarTareas(t) }
    function borrarHechas() { guardarTareas(tareas.filter(t => !t.hecha)) }

    // ---------- Fondos ----------
    property var fondos: []
    property string fondoActual: ""
    Process { id: leerFondos
        command: ["sh", "-c", "cat \"$HOME/.cache/fondo-actual\" 2>/dev/null; echo; find \"$HOME/Imágenes/Fondos\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \\) | sort"]
        stdout: StdioCollector { onStreamFinished: {
            const l = text.split("\n")
            inf.fondoActual = l[0].trim()
            // solo si cambia: reasignar la lista recrea las miniaturas en cada apertura (tirones)
            const nuevos = l.slice(1).filter(x => x.trim() !== "")
            if (JSON.stringify(nuevos) !== JSON.stringify(inf.fondos)) inf.fondos = nuevos
        } } }

    // ---------- Procesos (Rendimiento) ----------
    property var procesos: []
    Process { id: leerProcesos
        // uso de CPU actual (segunda pasada de top), no la media desde que arrancó
        command: ["sh", "-c", "top -b -n2 -d0.5 -o %CPU -w 250 | awk '/^top -/{n++} n==2 && $1 ~ /^[0-9]+$/ {print $12, $9, $10}' | head -6"]
        stdout: StdioCollector { onStreamFinished: {
            inf.procesos = text.trim().split("\n").filter(x => x).map(x => {
                const p = x.trim().split(/\s+/)
                return { nombre: p[0], cpu: Number(p[1].replace(",", ".")), mem: Number(p[2].replace(",", ".")) }
            })
        } } }
    Timer { interval: 2000; running: inf.abierto && Estado.pestanaInferior === 5; repeat: true; triggeredOnStart: true; onTriggered: leerProcesos.running = true }

    onAbiertoChanged: if (abierto) {
        leerBrillo.running = true; leerAvion.running = true; leerPunto.running = true; leerGrabando.running = true; leerFondos.running = true
        archivoTareas.reload()
    }

    // ================= Piezas =================
    component Titulo: Text {
        color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1
    }
    // Mosaico de ajuste rápido (icono, nombre y estado)
    component Mosaico: Rectangle {
        id: mo
        property string icono: ""
        property bool marca: false
        property string nombre: ""
        property bool activo: false
        property string estado: activo ? "Activado" : "Desactivado"
        signal pulsado()
        Layout.fillWidth: true; Layout.fillHeight: true
        radius: 16
        color: activo ? Tema.activo : (zonaMo.containsMouse ? Tema.tarjetaHover : Tema.tarjeta)
        border.width: 1; border.color: activo ? "transparent" : Tema.borde
        Behavior on color { ColorAnimation { duration: 160 } }
        scale: zonaMo.pressed ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
        Icono { x: 9; y: 12; text: mo.icono; marca: mo.marca; tam: 16; color: mo.activo ? Tema.textoActivo : Tema.texto }
        Column {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }  // 12→8 y letra 12→10 / 10→9 para que quepan 5 columnas
            spacing: 1
            Text { width: parent.width; elide: Text.ElideRight; text: mo.nombre; font.family: Tema.fuente; font.pixelSize: 10; font.weight: Font.Bold
                   color: mo.activo ? Tema.textoActivo : Tema.texto }
            Text { width: parent.width; elide: Text.ElideRight; text: mo.estado; font.family: Tema.fuente; font.pixelSize: 9
                   color: mo.activo ? Qt.rgba(0.1, 0.1, 0.11, 0.6) : Tema.tenue }
        }
        MouseArea { id: zonaMo; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mo.pulsado() }
    }
    // Botón cuadrado con icono y texto debajo (captura / sesión)
    component Accion: Rectangle {
        id: ac
        property string icono: ""
        property string nombre: ""
        property bool activo: false
        property color colorIcono: Tema.texto
        signal pulsado()
        Layout.fillWidth: true; Layout.fillHeight: true
        radius: 14
        color: activo ? Tema.activo : (zonaAc.containsMouse ? Tema.tarjetaHover : Tema.tarjeta)
        border.width: 1; border.color: Tema.borde
        Behavior on color { ColorAnimation { duration: 160 } }
        scale: zonaAc.pressed ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
        Column {
            anchors.centerIn: parent
            spacing: 5
            Icono { anchors.horizontalCenter: parent.horizontalCenter; text: ac.icono; tam: 15; color: ac.activo ? Tema.textoActivo : ac.colorIcono }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: ac.nombre; font.family: Tema.fuente; font.pixelSize: 10
                   color: ac.activo ? Tema.textoActivo : Tema.tenue }
        }
        MouseArea { id: zonaAc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ac.pulsado() }
    }
    component Caja: Rectangle {
        default property alias contenido: interiorCaja.data
        radius: 18
        color: Tema.tarjeta
        border.width: 1; border.color: Tema.borde
        Item { id: interiorCaja; anchors.fill: parent; anchors.margins: 12 }
    }

    // ================= Contenido =================
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: inf.escondido * 60
        anchors.bottomMargin: -inf.escondido * 60
        opacity: 1 - inf.escondido
        radius: 28
        color: Tema.cristal
        Brillo {}
        Adaptativo { id: adaptInf; espacio: "qs-inferior"; abierto: Estado.inferior; ancla: "abajo"; margen: 12 }  // oscurece solo las zonas claras de detrás

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 12
            layer.enabled: true
            layer.effect: Sombra {}

            // ---------- Pestañas ----------
            Rectangle {
                id: pestanas
                Layout.fillWidth: true
                implicitHeight: 48
                radius: 18
                color: Tema.tarjeta
                border.width: 1; border.color: Tema.borde

                readonly property var lista: [
                    { icono: "", nombre: "Apps" },
                    { icono: "", nombre: "Dashboard" },
                    { icono: "", nombre: "Control" },
                    { icono: "", nombre: "Tareas" },
                    { icono: "", nombre: "Fondo" },
                    { icono: "", nombre: "Rendimiento" }
                ]
                // Pastilla blanca que se desliza a la pestaña activa
                Rectangle {
                    y: 5; height: parent.height - 10
                    width: (pestanas.width - 10) / pestanas.lista.length
                    x: 5 + Estado.pestanaInferior * width
                    radius: 14
                    color: Tema.activo
                    Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                }
                Row {
                    anchors { fill: parent; margins: 5 }
                    Repeater {
                        model: pestanas.lista
                        Item {
                            required property var modelData
                            required property int index
                            width: (pestanas.width - 10) / pestanas.lista.length
                            height: parent.height
                            readonly property bool sel: Estado.pestanaInferior === index
                            Row {
                                anchors.centerIn: parent
                                spacing: 8
                                Icono { text: modelData.icono; tam: 12; anchors.verticalCenter: parent.verticalCenter
                                        color: sel ? Tema.textoActivo : Tema.texto }  // no seleccionadas en blanco (antes tenue)
                                Text { text: modelData.nombre; font.family: Tema.fuente; font.pixelSize: 12; font.weight: Font.Bold
                                       anchors.verticalCenter: parent.verticalCenter
                                       color: sel ? Tema.textoActivo : Tema.texto }  // no seleccionadas en blanco (antes tenue)
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Estado.pestanaInferior = index }
                        }
                    }
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: Estado.pestanaInferior

                // ======== 0. Apps (PestanaApps.qml) ========
                PestanaApps { activa: Estado.inferior && Estado.pestanaInferior === 0 }

                // ======== 1. Dashboard ========
                RowLayout {
                    spacing: 12
                    // Perfil + hora
                    Caja {
                        Layout.preferredWidth: 280; Layout.fillHeight: true
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 6
                            RowLayout {
                                spacing: 12
                                ClippingRectangle {
                                    implicitWidth: 52; implicitHeight: 52; radius: 26; color: "white"
                                    Image { anchors.fill: parent; source: "file://" + Quickshell.env("HOME") + "/.face"
                                            fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(104, 104) }
                                }
                                ColumnLayout {
                                    spacing: 0
                                    Text { text: inf.saludo(); color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                                    Text { text: Tema.nombre; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 17; font.weight: Font.Bold }
                                }
                            }
                            Item { Layout.fillHeight: true }
                            Text { text: Qt.formatDateTime(reloj.date, "HH:mm"); color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 56; font.weight: Font.Black }
                            Text {
                                text: { const t = Qt.locale("es_ES").toString(reloj.date, "dddd, d 'de' MMMM"); return t.charAt(0).toUpperCase() + t.slice(1) }
                                color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 12
                            }
                            Text { text: "Encendido " + Sistema.encendido; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 10 }
                        }
                    }
                    // Tiempo
                    Caja {
                        id: cajaTiempo
                        Layout.fillWidth: true; Layout.fillHeight: true
                        readonly property var t: inf.dash ? inf.dash.tiempo : null
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 6
                            Titulo { text: "TIEMPO" + (cajaTiempo.t ? " · " + cajaTiempo.t.lugar : "") }
                            RowLayout {
                                spacing: 12
                                Icono { text: cajaTiempo.t ? inf.dash.iconoTiempo(cajaTiempo.t.codigo) : ""; tam: 34 }
                                Text { text: cajaTiempo.t ? cajaTiempo.t.temp + "°" : "--"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 38; font.weight: Font.Bold }
                            }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight
                                   text: cajaTiempo.t ? cajaTiempo.t.desc : "Sin datos del tiempo"
                                   color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 12; font.weight: Font.Bold }
                            Text { text: cajaTiempo.t ? "↑ " + cajaTiempo.t.max + "°   ↓ " + cajaTiempo.t.min + "°   sensación " + cajaTiempo.t.sensacion + "°" : ""
                                   color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            Item { Layout.fillHeight: true }
                            RowLayout {
                                Layout.fillWidth: true
                                Repeater {
                                    model: cajaTiempo.t ? cajaTiempo.t.horas : []
                                    ColumnLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 4
                                        Text { Layout.alignment: Qt.AlignHCenter; text: String(modelData.hora).padStart(2, "0") + "h"; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 10 }
                                        Icono { Layout.alignment: Qt.AlignHCenter; text: inf.dash.iconoTiempo(modelData.codigo, modelData.hora); tam: 14 }
                                        Text { Layout.alignment: Qt.AlignHCenter; text: modelData.temp + "°"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                                    }
                                }
                            }
                        }
                    }
                    // Música
                    Caja {
                        Layout.preferredWidth: 250; Layout.fillHeight: true
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 8
                            Titulo { text: "MÚSICA" }
                            ClippingRectangle {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 110; implicitHeight: 110; radius: 16; color: Tema.tarjeta
                                Icono { anchors.centerIn: parent; text: ""; tam: 28; color: Tema.tenue }
                                Image { anchors.fill: parent; source: inf.reproductor ? inf.reproductor.trackArtUrl : ""
                                        fillMode: Image.PreserveAspectCrop; asynchronous: true }
                            }
                            Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                   text: inf.reproductor && inf.reproductor.trackTitle ? inf.reproductor.trackTitle : "No suena nada"
                                   color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 12; font.weight: Font.Bold }
                            Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                   text: inf.reproductor && inf.reproductor.trackArtist ? inf.reproductor.trackArtist : "Pon algo de música"
                                   color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            Row {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 6
                                opacity: inf.reproductor ? 1 : 0.4
                                Boton { implicitWidth: 34; implicitHeight: 34; color: "transparent"; icono: ""; tamIcono: 12; onPulsado: if (inf.reproductor) inf.reproductor.previous() }
                                Boton { implicitWidth: 34; implicitHeight: 34; activo: true; icono: inf.reproductor && inf.reproductor.isPlaying ? "" : ""; tamIcono: 12; onPulsado: if (inf.reproductor) inf.reproductor.togglePlaying() }
                                Boton { implicitWidth: 34; implicitHeight: 34; color: "transparent"; icono: ""; tamIcono: 12; onPulsado: if (inf.reproductor) inf.reproductor.next() }
                            }
                        }
                    }
                }

                // ======== 2. Control ========
                GridLayout {
                    columns: 2
                    rowSpacing: 12; columnSpacing: 12

                    // Mosaicos
                    Caja {
                        Layout.preferredWidth: 470; Layout.fillHeight: true; Layout.preferredHeight: 3
                        GridLayout {
                            anchors.fill: parent
                            columns: 5; rowSpacing: 8; columnSpacing: 8
                            Mosaico { icono: ""; nombre: "Wi-Fi"; activo: Estado.wifi; onPulsado: Estado.ponerWifi(!Estado.wifi) }
                            Mosaico { icono: ""; marca: true; nombre: "Bluetooth"
                                      activo: inf.adaptadorBt ? inf.adaptadorBt.enabled : false
                                      onPulsado: if (inf.adaptadorBt) inf.adaptadorBt.enabled = !inf.adaptadorBt.enabled }
                            Mosaico { icono: Estado.noMolestar ? "" : ""; nombre: "No molestar"; activo: Estado.noMolestar
                                      onPulsado: Estado.noMolestar = !Estado.noMolestar }
                            Mosaico { readonly property bool on: inf.salida && inf.salida.audio ? !inf.salida.audio.muted : false
                                      icono: on ? "" : ""; nombre: "Sonido"; activo: on
                                      onPulsado: if (inf.salida && inf.salida.audio) inf.salida.audio.muted = !inf.salida.audio.muted }
                            Mosaico { readonly property bool on: inf.entrada && inf.entrada.audio ? !inf.entrada.audio.muted : false
                                      icono: on ? "" : ""; nombre: "Micrófono"; activo: on
                                      onPulsado: if (inf.entrada && inf.entrada.audio) inf.entrada.audio.muted = !inf.entrada.audio.muted }
                            Mosaico { icono: ""; nombre: "Despierto"; activo: Estado.despierto; onPulsado: Estado.despierto = !Estado.despierto }
                            Mosaico { icono: ""; nombre: "Modo avión"; activo: inf.avion; onPulsado: inf.ponerAvion(!inf.avion) }
                            Mosaico { icono: ""; nombre: "Modo juego"; activo: Estado.modoJuego; onPulsado: Estado.modoJuego = !Estado.modoJuego }
                            Mosaico { icono: "\uf519"; nombre: "Zona Wi-Fi"; activo: inf.puntoAcceso
                                      estado: inf.puntoCambiando ? (inf.puntoAcceso ? "Apagando…" : "Encendiendo…") : (inf.puntoAcceso ? "Gentoo-Hotspot" : "Desactivado")
                                      onPulsado: inf.alternarPunto() }
                        }
                    }
                    // Volumen y brillo
                    Caja {
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 3
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 6
                            RowLayout {
                                Layout.fillWidth: true
                                Titulo { text: "VOLUMEN" }
                                Item { Layout.fillWidth: true }
                                Text { text: inf.salida && inf.salida.audio ? Math.round(inf.salida.audio.volume * 100) + "%" : "--"
                                       color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                            }
                            Deslizador {
                                Layout.fillWidth: true
                                icono: inf.salida && inf.salida.audio && inf.salida.audio.muted ? "" : ""
                                valor: inf.salida && inf.salida.audio ? inf.salida.audio.volume : 0
                                onMovido: v => { if (inf.salida && inf.salida.audio) { inf.salida.audio.muted = false; inf.salida.audio.volume = v } }
                                onIconoPulsado: if (inf.salida && inf.salida.audio) inf.salida.audio.muted = !inf.salida.audio.muted
                            }
                            Item { Layout.fillHeight: true }
                            RowLayout {
                                Layout.fillWidth: true
                                Titulo { text: "BRILLO" }
                                Item { Layout.fillWidth: true }
                                Text { text: inf.brillo + "%"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                            }
                            Deslizador {
                                Layout.fillWidth: true
                                icono: ""
                                valor: inf.brillo / 100
                                onMovido: v => inf.ponerBrillo(Math.max(1, Math.round(v * 100)))
                            }
                        }
                    }
                    // Captura
                    Caja {
                        Layout.preferredWidth: 470; Layout.fillHeight: true; Layout.preferredHeight: 2
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 8
                            Titulo { text: inf.grabando ? "CAPTURA · GRABANDO…" : "CAPTURA" }
                            RowLayout {
                                Layout.fillWidth: true; Layout.fillHeight: true
                                spacing: 8
                                Accion { icono: ""; nombre: "Pantalla"; onPulsado: { Estado.inferior = false; Estado.captura(false) } }
                                Accion { icono: ""; nombre: "Región"; onPulsado: { Estado.inferior = false; Estado.captura(true) } }
                                Accion { icono: inf.grabando ? "" : ""; nombre: inf.grabando ? "Parar" : "Grabar"; colorIcono: "#ffb4b4"
                                         activo: inf.grabando; onPulsado: inf.grabar(false) }
                                Accion { icono: inf.grabando ? "" : ""; nombre: inf.grabando ? "Parar" : "Grabar región"; colorIcono: "#ffb4b4"
                                         activo: inf.grabando; onPulsado: inf.grabar(true) }
                            }
                        }
                    }
                    // Sesión
                    Caja {
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 2
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 8
                            Titulo { text: "SESIÓN" }
                            RowLayout {
                                Layout.fillWidth: true; Layout.fillHeight: true
                                spacing: 8
                                Accion { icono: ""; nombre: "Bloquear"; onPulsado: inf.cerrarY("qs ipc call bloqueo bloquear") }
                                Accion { icono: ""; nombre: "Suspender"; onPulsado: inf.cerrarY("systemctl suspend") }
                                Accion { icono: ""; nombre: "Salir"; onPulsado: inf.cerrarY("hyprctl dispatch 'hl.dsp.exit()'") }
                                Accion { icono: ""; nombre: "Apagar"; onPulsado: { Estado.inferior = false; Estado.menuApagar = true } }
                            }
                        }
                    }
                }

                // ======== 3. Tareas ========
                Caja {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            Titulo { text: "TAREAS · " + inf.tareas.filter(t => !t.hecha).length + " pendientes" }
                            Item { Layout.fillWidth: true }
                            Boton { implicitHeight: 28; texto: "Borrar hechas"; visible: inf.tareas.some(t => t.hecha); onPulsado: inf.borrarHechas() }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 40
                            radius: 14
                            color: Tema.tarjeta
                            border.width: 1; border.color: entradaTarea.activeFocus ? Qt.rgba(1, 1, 1, 0.3) : Tema.borde
                            RowLayout {
                                anchors { fill: parent; leftMargin: 14; rightMargin: 6 }
                                Icono { text: ""; tam: 12; color: Tema.tenue }
                                TextInput {
                                    id: entradaTarea
                                    Layout.fillWidth: true
                                    color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13
                                    selectionColor: Qt.rgba(1, 1, 1, 0.3)
                                    clip: true
                                    Text { anchors.fill: parent; text: "Nueva tarea… (Enter para añadir)"; visible: !parent.text
                                           color: Tema.tenue; font: parent.font }
                                    onAccepted: { inf.anadirTarea(text); text = "" }
                                    Keys.onEscapePressed: Estado.inferior = false
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: entradaTarea.forceActiveFocus(); propagateComposedEvents: true }
                        }
                        ListView {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: inf.tareas
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: ListView.view.width
                                height: 38
                                radius: 12
                                color: zonaT.containsMouse ? Tema.tarjetaHover : Tema.tarjeta
                                RowLayout {
                                    anchors { fill: parent; leftMargin: 12; rightMargin: 6 }
                                    spacing: 10
                                    Rectangle {
                                        implicitWidth: 18; implicitHeight: 18; radius: 6
                                        color: modelData.hecha ? Tema.activo : "transparent"
                                        border.width: 1.5; border.color: modelData.hecha ? Tema.activo : Tema.tenue
                                        Icono { anchors.centerIn: parent; text: ""; tam: 10; color: Tema.textoActivo; visible: modelData.hecha }
                                    }
                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.texto
                                           font.family: Tema.fuente; font.pixelSize: 13; font.strikeout: modelData.hecha
                                           color: modelData.hecha ? Tema.tenue : Tema.texto }
                                    Boton { implicitWidth: 28; implicitHeight: 28; color: "transparent"; icono: ""; tamIcono: 11
                                            visible: zonaT.containsMouse; onPulsado: inf.borrarTarea(index) }
                                }
                                MouseArea { id: zonaT; anchors.fill: parent; anchors.rightMargin: 40; hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor; onClicked: inf.marcarTarea(index) }
                            }
                            Text { anchors.centerIn: parent; visible: inf.tareas.length === 0
                                   text: "No hay tareas. ¡Todo hecho!"; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 12 }
                        }
                    }
                }

                // ======== 4. Fondo ========
                Caja {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            Titulo { text: "FONDO DE PANTALLA · " + inf.fondos.length + " en ~/Imágenes/Fondos" }
                            Item { Layout.fillWidth: true }
                            Boton { implicitHeight: 28; icono: ""; tamIcono: 11; texto: "Al azar"
                                    onPulsado: { Estado.lanzar("fondos --azar"); retraso.restart() } }
                            Boton { implicitHeight: 28; icono: ""; tamIcono: 11; texto: "Carpeta"
                                    onPulsado: inf.cerrarY("thunar \"$HOME/Imágenes/Fondos\"") }
                        }
                        Timer { id: retraso; interval: 800; onTriggered: leerFondos.running = true }
                        GridView {
                            id: rejilla
                            Layout.fillWidth: true; Layout.fillHeight: true
                            clip: true
                            cellWidth: width / 5; cellHeight: cellWidth * 0.62
                            model: inf.fondos
                            delegate: Item {
                                required property var modelData
                                width: rejilla.cellWidth; height: rejilla.cellHeight
                                readonly property bool actual: modelData === inf.fondoActual
                                ClippingRectangle {
                                    anchors { fill: parent; margins: 5 }
                                    radius: 12
                                    color: Tema.tarjeta
                                    border.width: actual ? 2 : 0; border.color: Tema.activo
                                    scale: zonaF.containsMouse ? 1.04 : 1
                                    Behavior on scale { NumberAnimation { duration: 140 } }
                                    Image { anchors.fill: parent; source: "file://" + modelData; fillMode: Image.PreserveAspectCrop
                                            asynchronous: true; sourceSize: Qt.size(320, 200) }
                                    Rectangle { visible: actual; anchors { right: parent.right; top: parent.top; margins: 6 }
                                                width: 20; height: 20; radius: 10; color: Tema.activo
                                                Icono { anchors.centerIn: parent; text: ""; tam: 10; color: Tema.textoActivo } }
                                    MouseArea { id: zonaF; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: { inf.fondoActual = modelData; Quickshell.execDetached(["fondos", "--poner", modelData]) } }
                                }
                            }
                        }
                    }
                }

                // ======== 5. Rendimiento ========
                RowLayout {
                    spacing: 12
                    Caja {
                        Layout.preferredWidth: 470; Layout.fillHeight: true
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 10
                            Titulo { text: "USO" }
                            Row {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 14
                                Anillo { valor: Sistema.cpu; etiqueta: "CPU"; icono: "" }
                                Anillo { valor: Sistema.gpu; etiqueta: "GPU"; icono: ""; texto: Sistema.gpuMhz > 0 ? Sistema.gpu + "%" : "reposo" }
                                Anillo { valor: Sistema.ram; etiqueta: "RAM " + Sistema.ramUsadaG.toFixed(1) + "G"; icono: "" }
                                Anillo { valor: Math.min(100, Sistema.temp); etiqueta: "TEMP"; icono: ""; texto: Sistema.temp + "°" }
                            }
                            Item { Layout.fillHeight: true }
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "Disco /"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                                Item { Layout.fillWidth: true }
                                Text { text: Sistema.discoTexto; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            }
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.09)
                                Rectangle { width: parent.width * Sistema.disco / 100; height: parent.height; radius: 3; color: Tema.activo }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "Memoria"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                                Item { Layout.fillWidth: true }
                                Text { text: Sistema.ramUsadaG.toFixed(1) + " / " + Sistema.ramTotalG.toFixed(1) + " GB"; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            }
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.09)
                                Rectangle { width: parent.width * Sistema.ram / 100; height: parent.height; radius: 3; color: Tema.activo
                                            Behavior on width { NumberAnimation { duration: 600 } } }
                            }
                        }
                    }
                    Caja {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 6
                            RowLayout {
                                Layout.fillWidth: true
                                Titulo { text: "PROCESOS QUE MÁS GASTAN" }
                                Item { Layout.fillWidth: true }
                                Boton { implicitHeight: 26; icono: ""; tamIcono: 10; texto: "Modo juego"; activo: Estado.modoJuego
                                        onPulsado: Estado.modoJuego = !Estado.modoJuego }
                            }
                            Repeater {
                                model: inf.procesos
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Text { Layout.preferredWidth: 150; elide: Text.ElideRight; text: modelData.nombre
                                           color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 12 }
                                    Rectangle {
                                        Layout.fillWidth: true; implicitHeight: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.09)
                                        Rectangle { width: parent.width * Math.min(100, modelData.cpu) / 100; height: parent.height; radius: 3
                                                    color: modelData.cpu > 85 ? "#ffb4b4" : Tema.activo }
                                    }
                                    Text { Layout.preferredWidth: 48; horizontalAlignment: Text.AlignRight; text: modelData.cpu.toFixed(1) + "%"
                                           color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                                    Text { Layout.preferredWidth: 64; horizontalAlignment: Text.AlignRight; text: modelData.mem.toFixed(1) + "% RAM"
                                           color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                                }
                            }
                            Item { Layout.fillHeight: true }
                            Boton { Layout.alignment: Qt.AlignRight; implicitHeight: 28; icono: ""; tamIcono: 11; texto: "Abrir btop"
                                    onPulsado: inf.cerrarY("kitty -e btop || kitty -e top") }
                        }
                    }
                }
            }
        }
    }
}
