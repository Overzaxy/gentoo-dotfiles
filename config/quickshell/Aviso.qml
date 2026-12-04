// Aviso flotante (OSD) abajo al cambiar el volumen o el brillo
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

Scope {
    id: aviso
    property string icono: ""
    property real valor: 0
    property bool mostrar: false
    property bool listo: false     // no avisar al arrancar

    function enseñar(i, v) {
        icono = i; valor = v; mostrar = true
        ocultar.restart()
    }
    Timer { id: ocultar; interval: 1500; onTriggered: aviso.mostrar = false }
    Timer { interval: 2000; running: true; onTriggered: aviso.listo = true }

    // ---- Volumen: se entera solo ----
    readonly property var salida: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [aviso.salida] }
    Connections {
        target: aviso.salida && aviso.salida.audio ? aviso.salida.audio : null
        function onVolumeChanged() { aviso.avisarVolumen() }
        function onMutedChanged()  { aviso.avisarVolumen() }
    }
    function avisarVolumen() {
        if (!listo || !salida || !salida.audio) return
        const m = salida.audio.muted, v = salida.audio.volume
        enseñar(m ? "" : (v < 0.34 ? "" : (v < 0.67 ? "" : "")), m ? 0 : v)
    }

    // ---- Brillo: lo avisa la tecla (qs ipc call aviso brillo) ----
    Process {
        id: leerBrillo
        command: ["light", "-G"]
        stdout: StdioCollector { onStreamFinished: aviso.enseñar("", Number(text.trim()) / 100) }
    }
    IpcHandler {
        target: "aviso"
        function brillo(): void { leerBrillo.running = true }
    }

    PanelWindow {
        id: ventana
        visible: aviso.mostrar || opacidad.running
        anchors.bottom: true
        margins.bottom: 70
        implicitWidth: 300
        implicitHeight: 54
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-aviso"
        mask: Region {}      // no roba clics

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Tema.fondo
            border.width: 1; border.color: Tema.borde
            opacity: aviso.mostrar ? 1 : 0
            Behavior on opacity { NumberAnimation { id: opacidad; duration: 200 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 20; anchors.rightMargin: 20
                spacing: 14
                Icono { text: aviso.icono; tam: 15; Layout.preferredWidth: 20 }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6; radius: 3
                    color: Qt.rgba(1, 1, 1, 0.12)
                    Rectangle {
                        width: parent.width * Math.min(1, aviso.valor); height: parent.height; radius: 3
                        color: Tema.activo
                        Behavior on width { NumberAnimation { duration: 120 } }
                    }
                }
                Text {
                    text: Math.round(aviso.valor * 100)
                    Layout.preferredWidth: 28
                    horizontalAlignment: Text.AlignRight
                    color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold
                }
            }
        }
    }
}
