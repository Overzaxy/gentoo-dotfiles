// Diseño de la pantalla de bloqueo: fondo desenfocado, foto, reloj grande en dos
// líneas, saludo, contraseña, botones de energía y uso del sistema abajo.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

Item {
    id: pb
    required property var control   // el Bloqueo.qml (estado, contraseña…)

    SystemClock { id: reloj; precision: SystemClock.Seconds }

    function saludo() {
        const h = reloj.date.getHours()
        if (h < 6)  return "Buenas noches"
        if (h < 13) return "Buenos días"
        if (h < 21) return "Buenas tardes"
        return "Buenas noches"
    }

    // ---------- Fondo: el fondo de pantalla actual, desenfocado y oscurecido ----------
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#2a2a2e" }
            GradientStop { position: 1.0; color: "#0e0e10" }
        }
    }

    Image {
        id: imagenFondo
        anchors.fill: parent
        source: pb.control.fondo ? "file://" + pb.control.fondo : ""
        fillMode: Image.PreserveAspectCrop
        visible: false
        asynchronous: true
    }
    MultiEffect {
        anchors.fill: parent
        source: imagenFondo
        visible: imagenFondo.status === Image.Ready
        blurEnabled: true
        // casi transparente: se ve el fondo con un velo suave (efecto cristal)
        blur: 0.35
        blurMax: 32
        brightness: -0.12
        saturation: -0.1
    }

    // ---------- Contenido central ----------
    Column {
        id: centro
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -24
        spacing: 0
        opacity: 0
        scale: 0.96
        Component.onCompleted: { opacity = 1; scale = 1 }
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

        // Foto
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 66; height: 66; radius: 33
            color: "white"
            border.width: 2
            border.color: Qt.rgba(1, 1, 1, 0.5)
            Image {
                anchors.fill: parent
                anchors.margins: 3
                source: "file://" + Quickshell.env("HOME") + "/.face"
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(160, 160)
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: mascaraFoto
                }
            }
            Rectangle { id: mascaraFoto; anchors.fill: parent; anchors.margins: 3; radius: width / 2; visible: false; layer.enabled: true }
        }

        Item { width: 1; height: 14 }

        // Reloj en dos líneas
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(reloj.date, "HH")
            color: Tema.texto
            font.family: Tema.fuente; font.pixelSize: 112; font.weight: Font.ExtraBold
            height: 92; verticalAlignment: Text.AlignVCenter
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(reloj.date, "mm")
            color: Qt.rgba(0.93, 0.93, 0.93, 0.72)
            font.family: Tema.fuente; font.pixelSize: 112; font.weight: Font.ExtraBold
            height: 92; verticalAlignment: Text.AlignVCenter
        }

        Item { width: 1; height: 16 }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: reloj.date.toLocaleDateString(Qt.locale("es_ES"), "dddd, d 'de' MMMM")
            color: Tema.texto
            font.family: Tema.fuente; font.pixelSize: 17
        }
        Item { width: 1; height: 4 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: pb.saludo() + ", " + Tema.nombre
            color: Tema.tenue
            font.family: Tema.fuente; font.pixelSize: 14; font.weight: Font.Bold
        }

        Item { width: 1; height: 24 }

        // Contraseña
        Item {
            id: cajaClave
            anchors.horizontalCenter: parent.horizontalCenter
            width: 300; height: 44

            // tiembla si la contraseña es incorrecta
            property real temblor: 0
            transform: Translate { x: cajaClave.temblor }
            SequentialAnimation {
                id: animTemblor
                loops: 2
                NumberAnimation { target: cajaClave; property: "temblor"; to: 10;  duration: 50 }
                NumberAnimation { target: cajaClave; property: "temblor"; to: -10; duration: 80 }
                NumberAnimation { target: cajaClave; property: "temblor"; to: 0;   duration: 50 }
            }
            Connections {
                target: pb.control
                function onFallo() { campo.text = ""; animTemblor.restart() }
                function onBloqueadoChanged() { campo.text = "" }
            }

            TextInput {
                id: campo
                anchors.fill: parent
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                color: Tema.texto
                font.family: Tema.fuente; font.pixelSize: 18; font.letterSpacing: 3
                readOnly: pb.control.comprobando   // (no "enabled": desactivarlo le quitaba el foco)
                focus: true
                Component.onCompleted: forceActiveFocus()
                // Recupera el foco siempre: al crearse la superficie aún no tiene el teclado
                Timer {
                    interval: 300; running: !campo.activeFocus; repeat: true; triggeredOnStart: true
                    onTriggered: campo.forceActiveFocus()
                }
                onTextChanged: pb.control.clave = text
                onAccepted: pb.control.probar()
                // Enter capturado a mano también (por si onAccepted no llega)
                Keys.onReturnPressed: pb.control.probar()
                Keys.onEnterPressed:  pb.control.probar()
                Keys.onEscapePressed: text = ""
                onActiveFocusChanged: console.log("[bloqueo] foco del campo:", activeFocus)

                Text {
                    anchors.centerIn: parent
                    visible: !campo.text
                    text: pb.control.comprobando ? "Comprobando…" : "Introduce la contraseña"
                    color: Tema.tenue
                    font.family: Tema.fuente; font.pixelSize: 14
                }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 2; radius: 1
                color: pb.control.mensaje ? "#ff8a8a" : (campo.activeFocus ? Tema.texto : Tema.tenue)
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }

        Item { width: 1; height: 10 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: pb.control.mensaje
            height: 18
            color: "#ff9a9a"
            font.family: Tema.fuente; font.pixelSize: 12
        }

        Item { width: 1; height: 8 }

        // Botones de energía
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 22
            Repeater {
                model: [
                    { icono: "", texto: "Cerrar sesión", cmd: "hyprctl dispatch 'hl.dsp.exit()'" },
                    { icono: "", texto: "Apagar",        cmd: "systemctl poweroff" },
                    { icono: "", texto: "Suspender",     cmd: "systemctl suspend" },
                    { icono: "", texto: "Reiniciar",     cmd: "systemctl reboot" }
                ]
                Rectangle {
                    required property var modelData
                    width: 44; height: 44; radius: 22
                    color: zonaE.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.06)
                    border.width: 1
                    border.color: Tema.borde
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Icono { anchors.centerIn: parent; text: modelData.icono; tam: 16 }
                    MouseArea {
                        id: zonaE
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["sh", "-c", modelData.cmd])
                    }
                    // nombre al pasar el ratón
                    Text {
                        anchors { top: parent.bottom; topMargin: 8; horizontalCenter: parent.horizontalCenter }
                        text: modelData.texto
                        opacity: zonaE.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        color: Tema.tenue
                        font.family: Tema.fuente; font.pixelSize: 11
                    }
                }
            }
        }
    }

    // ---------- Abajo: uso del sistema ----------
    property int cpu: 0
    property int ram: 0
    property int bateria: -1
    property var cpuAnterior: null

    Process {
        id: leerStats
        command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; cat /sys/class/power_supply/BAT0/capacity 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")
                const n = l[0].split(/\s+/).slice(1).map(Number)
                const total = n.reduce((a, b) => a + b, 0), libre = n[3] + n[4]
                if (pb.cpuAnterior) {
                    const dt = total - pb.cpuAnterior.total, dl = libre - pb.cpuAnterior.libre
                    pb.cpu = dt > 0 ? Math.round(100 * (dt - dl) / dt) : 0
                }
                pb.cpuAnterior = { total: total, libre: libre }
                const memT = Number(l[1].split(/\s+/)[1]), memL = Number(l[2].split(/\s+/)[1])
                pb.ram = Math.round(100 * (memT - memL) / memT)
                if (l.length > 3) pb.bateria = Number(l[3])
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: leerStats.running = true }

    Text {
        anchors { bottom: parent.bottom; bottomMargin: 18; horizontalCenter: parent.horizontalCenter }
        text: "CPU " + pb.cpu + "%   ·   RAM " + pb.ram + "%" + (pb.bateria >= 0 ? "   ·   Batería " + pb.bateria + "%" : "")
        color: Tema.tenue
        font.family: Tema.fuente; font.pixelSize: 12; font.weight: Font.Bold
    }
}
