// Vista de ventanas (SUPER+TAB): todas las ventanas abiertas con miniatura en directo.
// Al abrir, cada ventana vuela desde su sitio real hasta la cuadrícula (estilo Exposé).
//   Escribir → filtrar · Flechas/Tab → moverse · Enter/clic → ir · Clic central → cerrar ventana · Esc → salir
// Abrir/cerrar desde fuera:  qs ipc call ventanas toggle
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

PanelWindow {
    id: vista

    // ================= Estado =================
    property var entradas: []          // ventanas leídas de hyprctl
    property string filtro: ""
    property int sel: 0                // índice dentro de "visibles"
    property real progreso: 0          // 0 = ventanas en su sitio real, 1 = en la cuadrícula
    property bool asentado: false      // tras la animación de entrada, los cambios de filtro se animan
    property string destino: ""        // dirección de la ventana elegida al cerrar
    property bool abierta: false
    property var cerradas: []          // ventanas cerradas con clic central mientras está abierta

    readonly property var visibles: {
        const f = filtro.toLowerCase()
        const r = []
        for (let i = 0; i < entradas.length; i++) {
            const e = entradas[i]
            if (cerradas.includes(e.dir)) continue
            if (f === "" || e.titulo.toLowerCase().includes(f) || e.clase.toLowerCase().includes(f)) r.push(i)
        }
        return r
    }
    readonly property var rejilla: calcularRejilla(visibles.length)

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: abierta || progreso > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-ventanas"
    WlrLayershell.keyboardFocus: abierta ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // ================= Abrir / cerrar =================
    function alternar() { abierta ? cerrar("") : leer.running = true }

    Process {
        id: leer
        command: ["sh", "-c", "hyprctl clients -j; echo '@@'; hyprctl monitors -j; echo '@@'; hyprctl activeworkspace -j"]
        stdout: StdioCollector { onStreamFinished: vista.abrir(text) }
    }

    function abrir(texto) {
        const p = texto.split("@@")
        let clientes, monitores, activo
        try { clientes = JSON.parse(p[0]); monitores = JSON.parse(p[1]); activo = JSON.parse(p[2]) } catch (e) { return }
        const mon = monitores.find(m => m.name === vista.screen.name) ?? monitores[0]
        const visiblesWs = monitores.map(m => m.activeWorkspace.id)
        const limpiar = a => String(a).replace(/^0x/, "")
        const tops = Hyprland.toplevels.values

        const lista = clientes
            .filter(c => c.mapped && !c.hidden && c.workspace.id !== -1 && c.size[0] > 0)
            .map(c => ({
                dir: c.address,
                titulo: c.title || c.class,
                clase: c.class,
                ws: c.workspace.id,
                wsNombre: c.workspace.name.replace(/^special:/, "✦ "),
                historial: c.focusHistoryID,
                // posición real dentro de este monitor (coordenadas lógicas)
                ox: c.at[0] - mon.x, oy: c.at[1] - mon.y, ow: c.size[0], oh: c.size[1],
                enPantalla: c.monitor === mon.id && visiblesWs.includes(c.workspace.id),
                tl: tops.find(t => limpiar(t.address) === limpiar(c.address)) ?? null
            }))
            .sort((a, b) => a.ws - b.ws || a.oy - b.oy || a.ox - b.ox)

        if (lista.length === 0) return
        Estado.panelAbierto = false; Estado.dashboard = false; Estado.inferior = false; Estado.menuApagar = false
        filtro = ""; buscador.text = ""; cerradas = []
        entradas = lista
        // como Alt+Tab: preseleccionar la ventana usada justo antes que la actual
        const previa = lista.findIndex(e => e.historial === 1)
        sel = previa >= 0 ? previa : 0
        asentado = false
        destino = ""
        abierta = true
        animSalida.stop()
        animEntrada.start()
        buscador.forceActiveFocus()
    }

    function cerrar(dir) {
        if (!abierta) return
        destino = dir
        abierta = false
        asentado = false
        animEntrada.stop()
        // saltar a la elegida en cuanto la vista suelte el teclado (si no, Hyprland devuelve el foco
        // a la ventana anterior justo después); el cambio de escritorio se ve detrás mientras crece
        if (dir !== "") saltar.restart()
        animSalida.start()
    }

    function irA(dir) {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + dir + "\" })"])
    }
    Timer { id: saltar; interval: 70; onTriggered: vista.irA(vista.destino) }

    function elegir() {
        if (visibles.length > 0) cerrar(entradas[visibles[sel]].dir)
    }

    NumberAnimation {
        id: animEntrada
        target: vista; property: "progreso"; to: 1
        duration: 420; easing.type: Easing.OutBack; easing.overshoot: 0.9
        onFinished: vista.asentado = true
    }
    NumberAnimation {
        id: animSalida
        target: vista; property: "progreso"; to: 0
        duration: 260; easing.type: Easing.InOutCubic
        onFinished: {
            if (vista.destino !== "") vista.irA(vista.destino)   // segunda vez por seguridad (no hace nada si ya está)
            vista.entradas = []
        }
    }

    // ================= Cuadrícula =================
    readonly property int hueco: 28
    readonly property int etiqueta: 34
    readonly property int arriba: 120   // espacio del buscador

    function calcularRejilla(n) {
        const W = width * 0.9, H = height - arriba - 60
        let mejor = { cols: 1, filas: 1, cw: 0, ch: 0 }
        for (let cols = 1; cols <= Math.max(1, n); cols++) {
            const filas = Math.ceil(Math.max(1, n) / cols)
            let cw = (W - hueco * (cols - 1)) / cols
            let ch = (H - (hueco + etiqueta) * filas) / filas
            // celdas de proporción 16:10 como máximo, sin pasar de un tamaño razonable
            cw = Math.min(cw, ch * 1.6, width * 0.42)
            ch = Math.min(ch, cw / 1.3)
            if (cw * ch > mejor.cw * mejor.ch) mejor = { cols: cols, filas: filas, cw: cw, ch: ch }
        }
        const altoTotal = mejor.filas * (mejor.ch + etiqueta) + (mejor.filas - 1) * hueco
        mejor.y0 = arriba + Math.max(0, (H - altoTotal) / 2)
        return mejor
    }

    // Rectángulo final de la ventana "i" (índice en entradas) dentro de la cuadrícula
    function hueco_de(i) {
        const s = visibles.indexOf(i)
        const g = rejilla
        if (s < 0) return null
        const fila = Math.floor(s / g.cols), col = s % g.cols
        const enFila = Math.min(g.cols, visibles.length - fila * g.cols)
        const anchoFila = enFila * g.cw + (enFila - 1) * hueco
        const x0 = (width - anchoFila) / 2
        const e = entradas[i]
        const asp = e.ow / e.oh
        let w = g.cw, h = g.cw / asp
        if (h > g.ch) { h = g.ch; w = h * asp }
        return {
            x: x0 + col * (g.cw + hueco) + (g.cw - w) / 2,
            y: g.y0 + fila * (g.ch + etiqueta + hueco) + (g.ch - h),
            w: w, h: h
        }
    }

    // ================= Fondo =================
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.02, 0.02, 0.03, 0.55 * Math.min(1, vista.progreso))
        MouseArea { anchors.fill: parent; onClicked: vista.cerrar("") }
    }

    // ================= Buscador =================
    Rectangle {
        id: pastilla
        anchors.horizontalCenter: parent.horizontalCenter
        y: 40 - 30 * (1 - Math.min(1, vista.progreso))
        opacity: Math.min(1, vista.progreso)
        width: Math.max(320, filaBusca.implicitWidth + 44)
        height: 46
        radius: 23
        color: Tema.cristal
        border.color: Tema.bordeCristal
        border.width: 1
        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Row {
            id: filaBusca
            anchors.centerIn: parent
            spacing: 12
            Icono { text: ""; tam: 15; color: Tema.tenue; anchors.verticalCenter: parent.verticalCenter }
            Item {
                width: Math.max(220, buscador.contentWidth); height: 24
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    visible: buscador.text === ""
                    text: vista.entradas.length + (vista.entradas.length === 1 ? " ventana" : " ventanas") + " · escribe para buscar"
                    color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 14
                    anchors.verticalCenter: parent.verticalCenter
                }
                TextInput {
                    id: buscador
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 14
                    selectionColor: Qt.rgba(1, 1, 1, 0.25)
                    onTextChanged: { vista.filtro = text; vista.sel = 0 }

                    Keys.onPressed: ev => {
                        const n = vista.visibles.length, cols = vista.rejilla.cols
                        const mover = d => { if (n > 0) vista.sel = (vista.sel + d + n) % n }
                        switch (ev.key) {
                        case Qt.Key_Escape:
                            if (text !== "") text = ""; else vista.cerrar("")
                            break
                        case Qt.Key_Return: case Qt.Key_Enter: vista.elegir(); break
                        case Qt.Key_Right: mover(1); break
                        case Qt.Key_Left: mover(-1); break
                        case Qt.Key_Tab: mover(1); break
                        case Qt.Key_Backtab: mover(-1); break
                        case Qt.Key_Down: if (vista.sel + cols < n) vista.sel += cols; break
                        case Qt.Key_Up: if (vista.sel - cols >= 0) vista.sel -= cols; break
                        default: return
                        }
                        ev.accepted = true
                    }
                }
            }
        }
    }

    // ================= Tarjetas =================
    Repeater {
        model: vista.entradas.length

        Item {
            id: tarjeta
            required property int index
            readonly property var e: vista.entradas[index] ?? null
            readonly property var meta: e ? vista.hueco_de(index) : null
            readonly property bool dentro: meta !== null
            readonly property bool elegida: dentro && vista.visibles[vista.sel] === index
            readonly property bool cerrandoHaciaMi: !vista.abierta && vista.destino === (e?.dir ?? "-")

            // destino en la cuadrícula (animado al filtrar)
            property real gx: 0
            property real gy: 0
            property real gw: 1
            property real gh: 1
            function fijar() { if (meta) { gx = meta.x; gy = meta.y; gw = meta.w; gh = meta.h } }
            onMetaChanged: fijar()
            Component.onCompleted: fijar()
            Behavior on gx { enabled: vista.asentado; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            Behavior on gy { enabled: vista.asentado; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            Behavior on gw { enabled: vista.asentado; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            Behavior on gh { enabled: vista.asentado; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

            // origen (al abrir) / destino (al cerrar):
            //  - al elegir una: solo ella vuelve a su sitio real; las demás se encogen y desaparecen en su hueco
            //  - si no (abrir o Esc): su sitio real si se ve en pantalla; si no, un poco más pequeña en su hueco
            readonly property real p: vista.progreso
            readonly property bool eligiendo: !vista.abierta && vista.destino !== ""
            readonly property bool aSuSitio: e && (eligiendo ? cerrandoHaciaMi : e.enPantalla)
            readonly property real encoger: eligiendo ? 0.08 : 0.1
            readonly property real sx: aSuSitio ? e.ox : gx + gw * encoger
            readonly property real sy: aSuSitio ? e.oy : gy + gh * encoger + (eligiendo ? 0 : 40)
            readonly property real sw: aSuSitio ? e.ow : gw * (1 - 2 * encoger)
            readonly property real sh: aSuSitio ? e.oh : gh * (1 - 2 * encoger)

            x: sx + (gx - sx) * p
            y: sy + (gy - sy) * p
            width: Math.max(1, sw + (gw - sw) * p)
            height: Math.max(1, sh + (gh - sh) * p)
            z: elegida ? 2 : (cerrandoHaciaMi ? 3 : 1)
            opacity: !dentro ? 0
                   : eligiendo ? (cerrandoHaciaMi ? 1 : p)
                   : (e && e.enPantalla) ? 1
                   : (vista.abierta ? Math.min(1, p * 1.4) : (cerrandoHaciaMi ? 1 : p))
            Behavior on opacity { enabled: vista.asentado; NumberAnimation { duration: 200 } }
            scale: elegida && vista.abierta ? 1.045 : 1
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2 } }

            ClippingRectangle {
                id: marco
                anchors.fill: parent
                radius: 12 * vista.progreso + 4
                color: Qt.rgba(0.12, 0.12, 0.14, 0.85)

                ScreencopyView {
                    id: captura
                    anchors.fill: parent
                    captureSource: vista.visible && tarjeta.e?.tl ? tarjeta.e.tl.wayland : null
                    live: vista.abierta
                }

                // si no hay captura (ventana en otro escritorio aún sin imagen) → icono grande
                Image {
                    anchors.centerIn: parent
                    visible: !captura.hasContent
                    width: Math.min(parent.width, parent.height) * 0.4
                    height: width
                    sourceSize: Qt.size(128, 128)
                    source: tarjeta.e ? Quickshell.iconPath(DesktopEntries.heuristicLookup(tarjeta.e.clase)?.icon ?? "", "application-x-executable") : ""
                }

                // velo para las no elegidas
                Rectangle {
                    anchors.fill: parent
                    color: "black"
                    opacity: tarjeta.elegida || !vista.abierta ? 0 : (zona.containsMouse ? 0.05 : 0.22) * vista.progreso
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }

                // número de escritorio
                Rectangle {
                    anchors { top: parent.top; right: parent.right; margins: 8 }
                    width: Math.max(24, numWs.implicitWidth + 14); height: 24; radius: 12
                    color: Qt.rgba(0, 0, 0, 0.55)
                    opacity: vista.progreso
                    Text {
                        id: numWs
                        anchors.centerIn: parent
                        text: tarjeta.e?.wsNombre ?? ""
                        color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 12; font.bold: true
                    }
                }
            }

            // borde de selección
            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                radius: marco.radius + 3
                color: "transparent"
                border.width: 2
                border.color: Tema.activo
                opacity: tarjeta.elegida && vista.abierta ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }
            }

            // icono + título debajo
            Row {
                anchors.top: parent.bottom
                anchors.topMargin: 10
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                opacity: vista.abierta ? Math.max(0, (vista.progreso - 0.6) / 0.4) : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
                layer.enabled: true
                layer.effect: Sombra {}

                Image {
                    width: 18; height: 18
                    anchors.verticalCenter: parent.verticalCenter
                    sourceSize: Qt.size(36, 36)
                    source: tarjeta.e ? Quickshell.iconPath(DesktopEntries.heuristicLookup(tarjeta.e.clase)?.icon ?? "", "application-x-executable") : ""
                }
                Text {
                    width: Math.min(implicitWidth, tarjeta.width - 30)
                    elide: Text.ElideRight
                    anchors.verticalCenter: parent.verticalCenter
                    text: tarjeta.e?.titulo ?? ""
                    color: tarjeta.elegida ? Tema.texto : Tema.tenue
                    font.family: Tema.fuente; font.pixelSize: 13
                    font.bold: tarjeta.elegida
                }
            }

            MouseArea {
                id: zona
                anchors.fill: parent
                hoverEnabled: true
                enabled: vista.abierta && tarjeta.dentro
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onEntered: vista.sel = vista.visibles.indexOf(tarjeta.index)
                onClicked: ev => {
                    if (ev.button === Qt.MiddleButton) {
                        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.close({ window = \"address:" + tarjeta.e.dir + "\" })"])
                        vista.cerradas = vista.cerradas.concat([tarjeta.e.dir])
                        if (vista.visibles.length === 0) vista.cerrar("")
                        else vista.sel = Math.min(vista.sel, vista.visibles.length - 1)
                    } else {
                        vista.sel = vista.visibles.indexOf(tarjeta.index)
                        vista.elegir()
                    }
                }
            }
        }
    }
}
