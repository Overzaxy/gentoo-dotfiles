// Barra superior mínima: escritorios a la izquierda, estado a la derecha
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth

PanelWindow {
    id: barra
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: 32
    color: "transparent"
    WlrLayershell.namespace: "qs-barra"

    // ===== Ocultar barra (como "Hide Top Bar" de GNOME, modo intellihide) =====
    // Con ventanas en el escritorio se esconde y las ventanas usan toda la pantalla;
    // acercando el ratón al borde de arriba vuelve a bajar. Se apaga con Tema.ocultarBarra.
    exclusionMode: Tema.ocultarBarra ? ExclusionMode.Ignore : ExclusionMode.Auto
    readonly property var monitorHypr: Hyprland.monitorFor(screen)
    readonly property int numVentanas: monitorHypr && monitorHypr.activeWorkspace
        ? monitorHypr.activeWorkspace.toplevels.values.length : 0
    readonly property bool hayVentanas: numVentanas > 0
    // Una sola ventana = "pantalla completa" (sin huecos ni bordes, regla w[tv1] de hyprland.lua):
    // la barra solo baja si el ratón se queda 2 s arriba. Con varias, baja enseguida (como antes).
    readonly property bool soloUna: numVentanas === 1
    property bool encima: false
    readonly property bool mostrar: !Tema.ocultarBarra || !hayVentanas || encima
        || Estado.dashboard || Estado.panelAbierto || Estado.menuApagar
    property real oculto: mostrar ? 0 : 1
    Behavior on oculto { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    // Escondida: solo una franja de 2 px arriba recibe el ratón; el resto deja pasar los clics
    mask: Region { item: zonaRaton }
    Item { id: zonaRaton; width: barra.width; height: barra.oculto > 0.98 ? 2 : barra.height }
    HoverHandler {
        onHoveredChanged: {
            if (hovered) {
                esconder.stop()
                if (barra.soloUna && !barra.mostrar) mostrarTarde.restart()
                else barra.encima = true
            } else {
                mostrarTarde.stop()
                esconder.restart()
            }
        }
    }
    Timer { id: mostrarTarde; interval: 2000; onTriggered: barra.encima = true }
    Timer { id: esconder; interval: 500; onTriggered: barra.encima = false }

    // ----- Ventanas minimizadas (con el botón minimizar de la propia app; shell.qml) -----
    readonly property var minimizadas: Hyprland.toplevels.values.filter(
        t => t.workspace && t.workspace.name === "special:minimizadas")
    onMinimizadasChanged: Hyprland.refreshToplevels()   // para tener la clase (icono) de cada una
    function dir(t) { return "address:0x" + String(t.address).replace(/^0x/, "") }
    function restaurar(t) {
        const ws = monitorHypr && monitorHypr.activeWorkspace ? monitorHypr.activeWorkspace.id : 1
        Quickshell.execDetached(["sh", "-c",
            "hyprctl dispatch \"hl.dsp.window.move({ workspace = '" + ws + "', window = '" + dir(t) + "' })\" && " +
            "hyprctl dispatch \"hl.dsp.focus({ window = '" + dir(t) + "' })\""])
    }

    // "Mantener despierto": impide que hypridle apague o bloquee
    IdleInhibitor { window: barra; enabled: Estado.despierto }

    SystemClock { id: reloj; precision: SystemClock.Minutes }

    readonly property var bateria: UPower.displayDevice
    readonly property int porcentaje: {
        const p = bateria ? bateria.percentage : 0
        return Math.round(p <= 1 ? p * 100 : p)
    }
    readonly property bool cargando: bateria ? bateria.state === UPowerDeviceState.Charging : false

    // Cápsula redondeada; si "clicable", al pulsarla emite pulsado()
    component Pastilla: Rectangle {
        id: pas
        default property alias contenido: fila.data
        property alias espacio: fila.spacing
        property bool clicable: false
        property bool activa: false
        signal pulsado()
        implicitWidth: fila.implicitWidth + 24
        implicitHeight: 24
        radius: 12
        color: activa || (clicable && zonaP.containsMouse) ? Tema.tarjetaHover : Tema.fondo
        Behavior on color { ColorAnimation { duration: 140 } }
        border.width: 1
        border.color: Tema.borde
        MouseArea {
            id: zonaP
            anchors.fill: parent
            enabled: pas.clicable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pas.pulsado()
        }
        RowLayout { id: fila; anchors.centerIn: parent; spacing: 12 }
    }

    // Todo el contenido se desliza hacia arriba al esconderse
    Item {
    id: contenido
    width: barra.width
    height: barra.height
    y: -barra.oculto * (barra.height + 4)
    opacity: 1 - barra.oculto

    // ----- Escritorios -----
    Pastilla {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        espacio: 6
        Repeater {
            model: Hyprland.workspaces.values.filter(w => w.id > 0)
            Rectangle {
                required property var modelData
                readonly property bool actual: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === modelData.id
                implicitWidth: actual ? 26 : 10
                implicitHeight: 10
                radius: 5
                color: actual ? Tema.activo : Tema.tenue
                Behavior on implicitWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Estado.lanzar("hyprctl dispatch 'hl.dsp.focus({workspace=" + modelData.id + "})'")
                }
            }
        }
    }

    // ----- Centro: fecha y hora (clic = dashboard) -----
    Pastilla {
        anchors.centerIn: parent
        clicable: true
        espacio: 10
        onPulsado: Estado.alternarDashboard()
        activa: Estado.dashboard
        Text {
            text: { const t = reloj.date.toLocaleDateString(Qt.locale("es_ES"), "ddd d MMM"); return t.charAt(0).toUpperCase() + t.slice(1) }
            color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 12
        }
        Text { text: Qt.formatDateTime(reloj.date, "HH:mm"); color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 12; font.weight: Font.Bold }
    }

    // ----- Derecha: bandeja, estado (clic = panel), apagar -----
    Row {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 8

        // Ventanas minimizadas: un icono por ventana; clic = vuelve a este escritorio
        Pastilla {
            visible: barra.minimizadas.length > 0
            espacio: 8
            Repeater {
                model: barra.minimizadas
                IconImage {
                    required property var modelData
                    implicitSize: 16
                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData.lastIpcObject?.class ?? "")?.icon ?? "", "application-x-executable")
                    opacity: zonaMin.containsMouse ? 1 : 0.8
                    MouseArea {
                        id: zonaMin
                        anchors.fill: parent; anchors.margins: -3
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: barra.restaurar(modelData)
                    }
                }
            }
        }

        Pastilla {
            visible: SystemTray.items.values.length > 0
            espacio: 10
            Repeater {
                model: SystemTray.items
                IconImage {
                    required property var modelData
                    implicitSize: 16
                    source: modelData.icon
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ev => {
                            if (ev.button === Qt.RightButton || modelData.onlyMenu) {
                                const p = mapToItem(null, 0, height + 8)
                                modelData.display(barra, p.x, p.y)
                            } else modelData.activate()
                        }
                    }
                }
            }
        }

        Pastilla {
            clicable: true
            onPulsado: Estado.alternarPanel()
            Row {
                visible: barra.bateria !== null && barra.bateria.isLaptopBattery
                spacing: 5
                Icono { text: barra.cargando ? "" : ""; tam: 11; anchors.verticalCenter: parent.verticalCenter }
                Text { text: barra.porcentaje + "%"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            }
            Icono {
                text: ""; marca: true; tam: 13
                opacity: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled ? 1 : 0.35
            }
            // Cable conectado → icono de ethernet; si no, Wi-Fi
            Icono { text: Estado.ethernet ? "\uf796" : "\uf1eb"; tam: 12; opacity: Estado.ethernet || Estado.wifi ? 1 : 0.35 }
            Icono { visible: Estado.despierto; text: ""; tam: 12 }
            Icono { visible: Estado.noMolestar; text: ""; tam: 12 }
        }

        Pastilla {
            clicable: true
            onPulsado: { Estado.panelAbierto = false; Estado.menuApagar = !Estado.menuApagar }
            Icono { text: ""; tam: 12 }
        }
    }
    } // contenido
}
