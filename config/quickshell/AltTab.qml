// Alt+Tab como en GNOME/Windows: mantener Alt, pulsar Tab para avanzar (Shift+Tab atrás),
// soltar Alt para ir. Un toque rápido salta a la ventana anterior sin mostrar nada.
// Las ventanas van por orden de uso reciente, con miniatura en directo.
// Hyprland llama a:  qs ipc call alttab siguiente | anterior | soltar
// (soltar también llega por aquí, al soltar Alt dentro de la tira; se hace caso solo una vez)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

PanelWindow {
    id: tira

    property var entradas: []
    property int sel: 0
    property bool activa: false        // entre el primer Alt+Tab y soltar Alt
    property bool mostrar: false       // la tira se ve (tras un momento con Alt pulsado)
    property bool leyendo: false
    property int pendientes: 0         // pulsaciones de Tab que llegan mientras se lee la lista
    property bool soltarPendiente: false
    property real aparecer: mostrar ? 1 : 0
    Behavior on aparecer { NumberAnimation { duration: tira.mostrar ? 260 : 140; easing.type: tira.mostrar ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.3 } }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: activa || aparecer > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-alttab"
    WlrLayershell.keyboardFocus: activa ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // mientras no se ve, que el ratón atraviese la ventana
    mask: Region { item: tira.mostrar ? fondo : null }

    // ================= Órdenes =================
    // Hyprland numera cada aviso (n crece siempre), porque los procesos "qs ipc" pueden llegar
    // desordenados: en un toque rápido el "soltar" puede llegar antes que el "siguiente".
    property real nApertura: 0        // número del Alt+Tab que abrió la tira
    property real nUltimoSoltar: 0    // número del último "soltar Alt" recibido

    function siguiente(num) { mover(1, num) }
    function anterior(num) { mover(-1, num) }

    function mover(d, num) {
        console.log("[alttab] mover", d, num, "activa", activa, "leyendo", leyendo)
        if (!activa) {
            if (leyendo) { pendientes += d; return }
            leyendo = true; pendientes = d
            nApertura = num ?? 0
            // ¿ya se soltó Alt después de esta pulsación? (llegó antes) → toque rápido
            soltarPendiente = nApertura > 0 && nUltimoSoltar > nApertura
            leer.running = true
            return
        }
        const n = entradas.length
        if (n > 0) sel = (sel + d + n) % n
        mostrar = true      // si sigue pulsando Tab, enseñarla ya
    }

    // n: número del aviso de Hyprland; sin n = lo detectó la propia tira (siempre vale)
    function soltar(n) {
        console.log("[alttab] soltar", n, "activa", activa, "leyendo", leyendo, "apertura", nApertura)
        if (n !== undefined) {
            nUltimoSoltar = Math.max(nUltimoSoltar, n)
            if (nApertura > 0 && n < nApertura) return   // es un soltar viejo, de antes de este Alt+Tab
        }
        if (leyendo) { soltarPendiente = true; return }
        if (!activa) return
        activa = false
        mostrar = false
        aMostrar.stop()
        if (entradas.length > 0) {
            destino = entradas[sel].dir
            saltar.restart()      // tras soltar el teclado (si no, Hyprland devuelve el foco a la anterior)
        }
    }

    function cancelar() {
        activa = false; mostrar = false; aMostrar.stop(); destino = ""
    }

    property string destino: ""
    Timer {
        id: saltar; interval: 70
        onTriggered: Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + tira.destino + "\" })"])
    }
    // un toque rápido no enseña nada; si se mantiene Alt, aparece
    Timer { id: aMostrar; interval: 130; onTriggered: if (tira.activa) tira.mostrar = true }

    Process {
        id: leer
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector { onStreamFinished: tira.preparar(text) }
    }

    function preparar(texto) {
        leyendo = false
        let clientes
        try { clientes = JSON.parse(texto) } catch (e) { return }
        const limpiar = a => String(a).replace(/^0x/, "")
        const tops = Hyprland.toplevels.values
        entradas = clientes
            .filter(c => c.mapped && !c.hidden && c.workspace.id !== -1 && c.size[0] > 0)
            .sort((a, b) => a.focusHistoryID - b.focusHistoryID)
            .map(c => ({
                dir: c.address,
                titulo: c.title || c.class,
                clase: c.class,
                wsNombre: c.workspace.name.replace(/^special:/, "✦ "),
                asp: c.size[0] / c.size[1],
                tl: tops.find(t => limpiar(t.address) === limpiar(c.address)) ?? null
            }))
        if (entradas.length === 0) return
        const n = entradas.length
        sel = ((pendientes % n) + n) % n
        if (n > 1 && sel === 0) sel = pendientes > 0 ? 1 : n - 1
        activa = true
        Estado.panelAbierto = false; Estado.dashboard = false; Estado.inferior = false; Estado.menuApagar = false
        if (soltarPendiente) { soltar(); return }
        aMostrar.restart()
        teclas.forceActiveFocus()
    }

    // ================= Teclado (soltar Alt, Esc, flechas, Enter) =================
    Item {
        id: teclas
        focus: true
        Keys.onReleased: ev => {
            if (ev.key === Qt.Key_Alt || ev.key === Qt.Key_Meta || ev.key === Qt.Key_AltGr) tira.soltar()
        }
        Keys.onPressed: ev => {
            switch (ev.key) {
            case Qt.Key_Escape: tira.cancelar(); break
            case Qt.Key_Return: case Qt.Key_Enter: tira.soltar(); break
            case Qt.Key_Right: case Qt.Key_Tab: tira.mover(1); break
            case Qt.Key_Left: case Qt.Key_Backtab: tira.mover(-1); break
            default: return
            }
            ev.accepted = true
        }
    }

    // ================= Tira =================
    readonly property int altoMini: 150
    readonly property int hueco: 14

    Rectangle {
        id: fondo
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.92, lista.contentWidth + 2 * 22)
        height: altoMini + 2 * 22 + 46
        radius: Tema.radio
        color: Tema.cristal
        border.color: Tema.bordeCristal
        border.width: 1
        opacity: Math.min(1, tira.aparecer)
        scale: 0.92 + 0.08 * tira.aparecer

        ListView {
            id: lista
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 22 }
            height: tira.altoMini
            orientation: ListView.Horizontal
            spacing: tira.hueco
            model: tira.entradas.length
            currentIndex: tira.sel
            interactive: false
            highlightFollowsCurrentItem: true
            highlightMoveDuration: 170
            highlightResizeDuration: 170
            preferredHighlightBegin: width / 2 - 100
            preferredHighlightEnd: width / 2 + 100
            highlightRangeMode: ListView.ApplyRange
            boundsBehavior: Flickable.StopAtBounds

            highlight: Rectangle {
                radius: 14
                color: Tema.tarjetaHover
                border.color: Tema.activo
                border.width: 2
            }

            delegate: Item {
                id: carta
                required property int index
                readonly property var e: tira.entradas[index] ?? null
                readonly property bool elegida: index === tira.sel
                width: Math.max(90, Math.min(260, (tira.altoMini - 12) * (e?.asp ?? 1.6))) + 12
                height: tira.altoMini

                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: 10
                    color: Qt.rgba(0.12, 0.12, 0.14, 0.85)
                    scale: carta.elegida ? 1 : 0.94
                    opacity: carta.elegida ? 1 : 0.7
                    Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 170 } }

                    ScreencopyView {
                        id: captura
                        anchors.fill: parent
                        captureSource: tira.visible && carta.e?.tl ? carta.e.tl.wayland : null
                        live: tira.mostrar
                    }
                    Image {
                        anchors.centerIn: parent
                        visible: !captura.hasContent
                        width: Math.min(parent.width, parent.height) * 0.45; height: width
                        sourceSize: Qt.size(128, 128)
                        source: carta.e ? Quickshell.iconPath(DesktopEntries.heuristicLookup(carta.e.clase)?.icon ?? "", "application-x-executable") : ""
                    }
                    // icono de la app en la esquina
                    Rectangle {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 6 }
                        width: 28; height: 28; radius: 8
                        color: Qt.rgba(0, 0, 0, 0.55)
                        visible: captura.hasContent
                        Image {
                            anchors.centerIn: parent
                            width: 18; height: 18
                            sourceSize: Qt.size(36, 36)
                            source: carta.e ? Quickshell.iconPath(DesktopEntries.heuristicLookup(carta.e.clase)?.icon ?? "", "application-x-executable") : ""
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: tira.sel = carta.index
                    onClicked: { tira.sel = carta.index; tira.soltar() }
                }
            }
        }

        // título de la elegida
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
            spacing: 10
            layer.enabled: true
            layer.effect: Sombra {}
            Rectangle {
                width: Math.max(22, wsTexto.implicitWidth + 12); height: 22; radius: 11
                color: Qt.rgba(1, 1, 1, 0.12)
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    id: wsTexto
                    anchors.centerIn: parent
                    text: tira.entradas[tira.sel]?.wsNombre ?? ""
                    color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 12; font.bold: true
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, fondo.width - 100)
                elide: Text.ElideRight
                text: tira.entradas[tira.sel]?.titulo ?? ""
                color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 14; font.bold: true
            }
        }
    }
}
