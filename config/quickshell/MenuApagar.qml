// Menú de apagado (botón de la derecha de la barra)
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: menu
    visible: Estado.menuApagar
    anchors { top: true; right: true }
    margins { top: 46; right: 12 }
    implicitWidth: 230
    implicitHeight: lista.implicitHeight + 20
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-menu"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [menu]
        active: Estado.menuApagar
        onCleared: Estado.menuApagar = false
    }

    readonly property var opciones: [
        { icono: "", texto: "Bloquear",       cmd: "loginctl lock-session" },
        { icono: "", texto: "Suspender",      cmd: "systemctl suspend" },
        { icono: "", texto: "Cerrar sesión",  cmd: "hyprctl dispatch 'hl.dsp.exit()'" },
        { icono: "", texto: "Reiniciar",      cmd: "systemctl reboot" },
        { icono: "", texto: "Apagar",         cmd: "systemctl poweroff" }
    ]

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Tema.fondo
        border.width: 1
        border.color: Tema.borde
        focus: true
        Keys.onEscapePressed: Estado.menuApagar = false

        ColumnLayout {
            id: lista
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            spacing: 4
            Repeater {
                model: menu.opciones
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 42
                    radius: 14
                    color: zona.containsMouse ? Tema.tarjetaHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Row {
                        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                        spacing: 14
                        Icono { text: modelData.icono; tam: 14; width: 18 }
                        Text { text: modelData.texto; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13 }
                    }
                    MouseArea {
                        id: zona
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { Estado.menuApagar = false; Estado.lanzar(modelData.cmd) }
                    }
                }
            }
        }
    }
}
