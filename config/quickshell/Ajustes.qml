// App de Ajustes: fondo, pantalla, sonido, Wi-Fi, Bluetooth, sistema y atajos.
// Abrir: qs ipc call ajustes abrir   (o "Ajustes" en el panel / SUPER+I)
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire

FloatingWindow {
    id: win
    title: "Ajustes"
    implicitWidth: 920
    implicitHeight: 620
    color: "transparent"
    onClosed: Estado.ajustes = false

    property int seccion: Estado.seccionAjustes

    readonly property var secciones: [
        { icono: "", nombre: "Fondo" },
        { icono: "", nombre: "Pantalla" },
        { icono: "", nombre: "Sonido" },
        { icono: "", nombre: "Wi-Fi" },
        { icono: "", nombre: "Bluetooth", marca: true },
        { icono: "", nombre: "Atajos" },
        { icono: "", nombre: "Sistema" }
    ]

    // ---------- Componentes pequeños ----------
    component Titulo: Text {
        color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 22; font.weight: Font.ExtraBold
    }
    component Subtitulo: Text {
        color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold
        font.capitalization: Font.AllUppercase; font.letterSpacing: 1
    }
    component Fila: Rectangle {
        id: fila
        default property alias contenido: interior.data
        property bool clicable: false
        signal pulsado()
        Layout.fillWidth: true
        implicitHeight: 54
        radius: 16
        color: clicable && zf.containsMouse ? Tema.tarjetaHover : Tema.tarjeta
        border.width: 1; border.color: Tema.borde
        Behavior on color { ColorAnimation { duration: 140 } }
        MouseArea { id: zf; anchors.fill: parent; enabled: fila.clicable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fila.pulsado() }
        RowLayout { id: interior; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 14; spacing: 12 }
    }
    component Texto: Text {
        color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13
    }
    component TextoTenue: Text {
        color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11
    }

    Rectangle {
        anchors.fill: parent
        radius: 24
        color: Qt.rgba(0.03, 0.03, 0.04, 0.88)
        border.width: 1
        border.color: Tema.borde

        // Cielo con estrellas y meteoritos cayendo, detrás de todo
        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.radius - 1
            color: "transparent"
            Meteoros { anchors.fill: parent; activo: win.visible }
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // ================= Barra lateral =================
            ColumnLayout {
                Layout.preferredWidth: 182
                Layout.maximumWidth: 182
                Layout.fillWidth: false
                Layout.fillHeight: true
                Layout.margins: 14
                spacing: 4

                RowLayout {
                    Layout.margins: 6
                    Layout.bottomMargin: 14
                    spacing: 10
                    ClippingRectangle {
                        implicitWidth: 40; implicitHeight: 40; radius: 20; color: "white"
                        Image { anchors.fill: parent; source: "file://" + Quickshell.env("HOME") + "/.face"; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(80, 80) }
                    }
                    ColumnLayout {
                        spacing: 1
                        Texto { text: Tema.nombre; font.weight: Font.Bold }
                        TextoTenue { text: "Ajustes" }
                    }
                }

                Repeater {
                    model: win.secciones
                    Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool actual: win.seccion === index
                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: 20
                        color: actual ? Tema.activo : (zs.containsMouse ? Tema.tarjetaHover : "transparent")
                        Behavior on color { ColorAnimation { duration: 140 } }
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 16
                            spacing: 12
                            Icono { text: modelData.icono; marca: modelData.marca === true; tam: 13; color: actual ? Tema.textoActivo : Tema.texto; Layout.preferredWidth: 18 }
                            Text { text: modelData.nombre; font.family: Tema.fuente; font.pixelSize: 13; font.weight: actual ? Font.Bold : Font.Normal; color: actual ? Tema.textoActivo : Tema.texto; Layout.fillWidth: true }
                        }
                        MouseArea { id: zs; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Estado.seccionAjustes = index }
                    }
                }
                Item { Layout.fillHeight: true }
            }

            Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: Tema.borde }

            // ================= Contenido =================
            Flickable {
                id: hoja
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: pila.implicitHeight + 56
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Connections { target: win; function onSeccionChanged() { hoja.contentY = 0 } }

                ColumnLayout {
                    id: pila
                    x: 28; y: 28
                    width: hoja.width - 56
                    spacing: 12

                    // ---------------- Fondo ----------------
                    ColumnLayout {
                        visible: win.seccion === 0
                        Layout.fillWidth: true
                        spacing: 12
                        Titulo { text: "Fondo de pantalla" }
                        TextoTenue { text: "Pon tus imágenes en ~/Imágenes/Fondos. También: SUPER+W (elegir) y SUPER+SHIFT+W (al azar)." }
                        Grid {
                            id: rejillaFondos
                            Layout.fillWidth: true
                            columns: 3
                            spacing: 12
                            readonly property real ancho: (width - spacing * 2) / 3
                            Repeater {
                                model: fondos.lista
                                Rectangle {
                                    required property var modelData
                                    readonly property bool puesto: modelData === fondos.actual
                                    width: rejillaFondos.ancho; height: width * 9 / 16
                                    radius: 16
                                    color: Tema.tarjeta
                                    border.width: puesto ? 3 : 1
                                    border.color: puesto ? Tema.activo : Tema.borde
                                    ClippingRectangle {
                                        anchors.fill: parent; anchors.margins: parent.puesto ? 4 : 1
                                        radius: 14
                                        color: "transparent"
                                        Image {
                                            anchors.fill: parent
                                            source: "file://" + modelData
                                            fillMode: Image.PreserveAspectCrop
                                            sourceSize.width: 360
                                            asynchronous: true
                                        }
                                    }
                                    scale: zfo.containsMouse ? 1.03 : 1
                                    Behavior on scale { NumberAnimation { duration: 140 } }
                                    MouseArea {
                                        id: zfo; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { fondos.actual = modelData; Quickshell.execDetached(["fondos", "--poner", modelData]) }
                                    }
                                }
                            }
                        }
                        RowLayout {
                            spacing: 8
                            Boton { icono: ""; texto: "Al azar"; onPulsado: { Quickshell.execDetached(["fondos", "--azar"]); fondos.releer() } }
                            Boton { icono: ""; texto: "Abrir carpeta"; onPulsado: Quickshell.execDetached(["thunar", Quickshell.env("HOME") + "/Imágenes/Fondos"]) }
                            Boton { icono: ""; texto: "Recargar"; onPulsado: fondos.releer() }
                        }
                    }

                    // ---------------- Pantalla ----------------
                    ColumnLayout {
                        visible: win.seccion === 1
                        Layout.fillWidth: true
                        spacing: 12
                        Titulo { text: "Pantalla" }
                        Subtitulo { text: "Brillo" }
                        Deslizador {
                            Layout.fillWidth: true
                            icono: ""
                            valor: pantalla.brillo / 100
                            onMovido: v => pantalla.ponerBrillo(Math.max(1, Math.round(v * 100)))
                        }
                        Subtitulo { text: "Energía"; Layout.topMargin: 10 }
                        Fila {
                            Icono { text: ""; tam: 14 }
                            ColumnLayout { Layout.fillWidth: true; Layout.preferredWidth: 10000; spacing: 2
                                Texto { text: "Mantener despierto" }
                                TextoTenue { text: "La pantalla no se apaga ni se bloquea sola" } }
                            Interruptor { encendido: Estado.despierto; onCambiado: v => Estado.despierto = v }
                        }
                        Subtitulo { text: "Efectos"; Layout.topMargin: 10 }
                        Fila {
                            Icono { text: ""; tam: 14 }
                            ColumnLayout { Layout.fillWidth: true; Layout.preferredWidth: 10000; spacing: 2
                                Texto { text: "Modo juego" }
                                TextoTenue { text: "Sin animaciones ni desenfoque (más rendimiento)" } }
                            Interruptor { encendido: Estado.modoJuego; onCambiado: v => Estado.modoJuego = v }
                        }
                        Fila {
                            Icono { text: ""; tam: 14 }
                            ColumnLayout { Layout.fillWidth: true; Layout.preferredWidth: 10000; spacing: 2
                                Texto { text: "No molestar" }
                                TextoTenue { text: "Oculta las notificaciones" } }
                            Interruptor { encendido: Estado.noMolestar; onCambiado: v => Estado.noMolestar = v }
                        }
                    }

                    // ---------------- Sonido ----------------
                    ColumnLayout {
                        visible: win.seccion === 2
                        Layout.fillWidth: true
                        spacing: 12
                        Titulo { text: "Sonido" }
                        Subtitulo { text: "Volumen de salida" }
                        Deslizador {
                            Layout.fillWidth: true
                            readonly property var nodo: Pipewire.defaultAudioSink
                            icono: nodo && nodo.audio && nodo.audio.muted ? "" : ""
                            valor: nodo && nodo.audio ? nodo.audio.volume : 0
                            onMovido: v => { if (nodo && nodo.audio) { nodo.audio.muted = false; nodo.audio.volume = v } }
                            onIconoPulsado: if (nodo && nodo.audio) nodo.audio.muted = !nodo.audio.muted
                        }
                        Subtitulo { text: "Micrófono"; Layout.topMargin: 6 }
                        Deslizador {
                            Layout.fillWidth: true
                            readonly property var nodo: Pipewire.defaultAudioSource
                            icono: nodo && nodo.audio && nodo.audio.muted ? "" : ""
                            valor: nodo && nodo.audio ? nodo.audio.volume : 0
                            onMovido: v => { if (nodo && nodo.audio) { nodo.audio.muted = false; nodo.audio.volume = v } }
                            onIconoPulsado: if (nodo && nodo.audio) nodo.audio.muted = !nodo.audio.muted
                        }
                        Subtitulo { text: "Salida"; Layout.topMargin: 6 }
                        Repeater {
                            model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
                            Fila {
                                required property var modelData
                                readonly property bool actual: Pipewire.defaultAudioSink === modelData
                                clicable: !actual
                                onPulsado: Pipewire.preferredDefaultAudioSink = modelData
                                Icono { text: modelData.description.toLowerCase().includes("hdmi") ? "" : (modelData.description.toLowerCase().includes("head") ? "" : ""); tam: 14 }
                                Texto { Layout.fillWidth: true; elide: Text.ElideRight; text: (modelData.description || modelData.nickname || modelData.name).replace(/^.*cAVS /, "").replace("Speaker", "Altavoces").replace("Stereo Microphone", "Micrófono") }
                                Icono { visible: actual; text: ""; tam: 13 }
                            }
                        }
                        Subtitulo { text: "Entrada"; Layout.topMargin: 6 }
                        Repeater {
                            model: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
                            Fila {
                                required property var modelData
                                readonly property bool actual: Pipewire.defaultAudioSource === modelData
                                clicable: !actual
                                onPulsado: Pipewire.preferredDefaultAudioSource = modelData
                                Icono { text: ""; tam: 14 }
                                Texto { Layout.fillWidth: true; elide: Text.ElideRight; text: (modelData.description || modelData.nickname || modelData.name).replace(/^.*cAVS /, "").replace("Speaker", "Altavoces").replace("Stereo Microphone", "Micrófono") }
                                Icono { visible: actual; text: ""; tam: 13 }
                            }
                        }
                        PwObjectTracker { objects: Pipewire.nodes.values.filter(n => !n.isStream && n.audio) }
                    }

                    // ---------------- Wi-Fi ----------------
                    ColumnLayout {
                        visible: win.seccion === 3
                        Layout.fillWidth: true
                        spacing: 12
                        Titulo { text: "Wi-Fi" }
                        Fila {
                            Icono { text: ""; tam: 14 }
                            ColumnLayout { Layout.fillWidth: true; Layout.preferredWidth: 10000; spacing: 2
                                Texto { text: "Wi-Fi" }
                                TextoTenue { text: wifi.conectada ? "Conectada a " + wifi.conectada : (Estado.wifi ? "Sin conectar" : "Apagada") } }
                            Interruptor { encendido: Estado.wifi; onCambiado: v => { Estado.ponerWifi(v); wifi.buscarLuego() } }
                        }
                        RowLayout {
                            Layout.topMargin: 6
                            Subtitulo { text: "Redes disponibles" }
                            Item { Layout.fillWidth: true }
                            Boton { implicitHeight: 30; icono: ""; tamIcono: 11; texto: wifi.buscando ? "Buscando…" : "Buscar"; onPulsado: wifi.buscar(true) }
                        }
                        TextoTenue { visible: wifi.mensaje !== ""; text: wifi.mensaje; color: "#ffb4b4" }
                        Repeater {
                            model: wifi.redes
                            ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 6
                                Fila {
                                    clicable: !modelData.enUso
                                    onPulsado: wifi.pulsar(modelData)
                                    Icono { text: ""; tam: 14; opacity: 0.35 + 0.65 * modelData.senal / 100 }
                                    ColumnLayout { Layout.fillWidth: true; Layout.preferredWidth: 10000; spacing: 2
                                        Texto { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.ssid; font.weight: modelData.enUso ? Font.Bold : Font.Normal }
                                        TextoTenue { text: (modelData.enUso ? "Conectada · " : (modelData.guardada ? "Guardada · " : "")) + modelData.senal + "%" } }
                                    Icono { visible: modelData.segura; text: ""; tam: 11; color: Tema.tenue }
                                    Boton { visible: modelData.enUso; implicitHeight: 30; texto: "Desconectar"; onPulsado: wifi.desconectar() }
                                }
                                // pedir contraseña para redes nuevas con clave
                                RowLayout {
                                    visible: wifi.pidiendo === modelData.ssid
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 16
                                    spacing: 8
                                    Rectangle {
                                        Layout.fillWidth: true; implicitHeight: 38; radius: 19
                                        color: Qt.rgba(1, 1, 1, 0.06); border.width: 1; border.color: Tema.borde
                                        TextInput {
                                            id: claveWifi
                                            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                                            verticalAlignment: TextInput.AlignVCenter
                                            echoMode: TextInput.Password
                                            color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13
                                            onVisibleChanged: if (visible) { text = ""; forceActiveFocus() }
                                            onAccepted: wifi.conectar(modelData.ssid, text)
                                            Text { visible: !claveWifi.text; text: "Contraseña de la red"; color: Tema.tenue; font: claveWifi.font }
                                        }
                                    }
                                    Boton { texto: "Conectar"; activo: true; onPulsado: wifi.conectar(modelData.ssid, claveWifi.text) }
                                }
                            }
                        }
                    }

                    // ---------------- Bluetooth ----------------
                    ColumnLayout {
                        visible: win.seccion === 4
                        Layout.fillWidth: true
                        spacing: 12
                        readonly property var adaptador: Bluetooth.defaultAdapter
                        Titulo { text: "Bluetooth" }
                        Fila {
                            Icono { text: ""; marca: true; tam: 15 }
                            ColumnLayout { Layout.fillWidth: true; Layout.preferredWidth: 10000; spacing: 2
                                Texto { text: "Bluetooth" }
                                TextoTenue { text: Bluetooth.defaultAdapter ? (Bluetooth.defaultAdapter.enabled ? "Encendido" : "Apagado") : "No hay adaptador" } }
                            Interruptor {
                                encendido: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false
                                onCambiado: v => { if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = v }
                            }
                        }
                        RowLayout {
                            Layout.topMargin: 6
                            Subtitulo { text: "Dispositivos" }
                            Item { Layout.fillWidth: true }
                            Boton {
                                implicitHeight: 30; tamIcono: 11
                                icono: ""
                                activo: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.discovering : false
                                texto: activo ? "Buscando…" : "Buscar nuevos"
                                onPulsado: if (Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled) Bluetooth.defaultAdapter.discovering = !Bluetooth.defaultAdapter.discovering
                            }
                        }
                        Repeater {
                            model: Bluetooth.devices.values
                                .filter(d => d.paired || d.connected || (d.name && d.name !== d.address.replace(/:/g, "-")))
                                .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
                            Fila {
                                required property var modelData
                                Icono {
                                    text: { const i = modelData.icon || ""
                                            return i.includes("audio") || i.includes("head") ? ""
                                                 : i.includes("phone") ? "" : i.includes("mouse") ? ""
                                                 : i.includes("keyboard") ? "" : "" }
                                    marca: !(modelData.icon || "").match(/audio|head|phone|mouse|keyboard/)
                                    tam: 14
                                }
                                ColumnLayout { Layout.fillWidth: true; Layout.preferredWidth: 10000; spacing: 2
                                    Texto { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.name; font.weight: modelData.connected ? Font.Bold : Font.Normal }
                                    TextoTenue {
                                        text: (modelData.connected ? "Conectado" : modelData.pairing ? "Emparejando…" : modelData.paired ? "Emparejado" : "Disponible")
                                              + (modelData.batteryAvailable ? " · batería " + Math.round(modelData.battery * 100) + "%" : "")
                                    }
                                }
                                Boton {
                                    implicitHeight: 30
                                    texto: modelData.connected ? "Desconectar" : (modelData.paired ? "Conectar" : "Emparejar")
                                    activo: !modelData.connected
                                    onPulsado: {
                                        if (modelData.connected) modelData.disconnect()
                                        else if (modelData.paired) modelData.connect()
                                        else { modelData.trusted = true; modelData.pair() }
                                    }
                                }
                                Boton { visible: modelData.paired; implicitWidth: 30; implicitHeight: 30; icono: ""; tamIcono: 11; onPulsado: modelData.forget() }
                            }
                        }
                        TextoTenue { visible: Bluetooth.devices.values.length === 0; text: "No hay dispositivos. Pulsa «Buscar nuevos» con el otro aparato en modo emparejar." }
                    }

                    // ---------------- Atajos ----------------
                    ColumnLayout {
                        visible: win.seccion === 5
                        Layout.fillWidth: true
                        spacing: 8
                        Titulo { text: "Atajos de teclado" }
                        TextoTenue { text: "SUPER es la tecla de Windows." ; Layout.bottomMargin: 6 }
                        Repeater {
                            model: [
                                ["SUPER (pulsar y soltar)  /  SUPER + C", "Panel inferior: Apps, Dashboard, Control…"],
                                ["SUPER + D", "Dashboard (tiempo, calendario, sistema)"],
                                ["SUPER + R", "Panel (apps, música, accesos)"],
                                ["SUPER + Enter", "Terminal (kitty)"],
                                ["SUPER + E", "Archivos (Thunar)"],
                                ["SUPER + I", "Ajustes"],
                                ["SUPER + TAB", "Ver todas las ventanas abiertas"],
                                ["ALT + TAB", "Cambiar de ventana (mantener Alt para elegir)"],
                                ["ALT + F4", "Cerrar ventana"],
                                ["SUPER + V", "Ventana flotante / fija"],
                                ["SUPER + 1…9", "Ir al escritorio 1…9"],
                                ["SUPER + SHIFT + 1…9", "Mover la ventana al escritorio"],
                                ["SUPER + flechas", "Cambiar de ventana"],
                                ["SUPER + arrastrar (clic izq./der.)", "Mover / redimensionar ventana"],
                                ["SUPER + L", "Bloquear la pantalla"],
                                ["SUPER + W  /  SUPER + SHIFT + W", "Elegir fondo / fondo al azar"],
                                ["Impr Pant  /  SHIFT + Impr Pant", "Captura de una región / de toda la pantalla"],
                                ["SUPER + M", "Cerrar sesión"]
                            ]
                            Fila {
                                required property var modelData
                                implicitHeight: 44
                                Rectangle {
                                    implicitWidth: tecla.implicitWidth + 20; implicitHeight: 26; radius: 8
                                    color: Qt.rgba(1, 1, 1, 0.1); border.width: 1; border.color: Tema.borde
                                    Text { id: tecla; anchors.centerIn: parent; text: modelData[0]; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                                }
                                Item { Layout.fillWidth: true }
                                TextoTenue { text: modelData[1]; font.pixelSize: 12 }
                            }
                        }
                    }

                    // ---------------- Sistema ----------------
                    ColumnLayout {
                        visible: win.seccion === 6
                        Layout.fillWidth: true
                        spacing: 8
                        Titulo { text: "Sistema" }
                        Repeater {
                            model: sistema.datos
                            Fila {
                                required property var modelData
                                implicitHeight: 46
                                TextoTenue { text: modelData[0]; Layout.preferredWidth: 140; font.pixelSize: 12 }
                                Texto { text: modelData[1]; Layout.fillWidth: true; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight }
                            }
                        }
                    }
                }
            }
        }
    }

    // ================= Lógica =================
    QtObject {
        id: fondos
        property var lista: []
        property string actual: ""
        function releer() { leerFondos.running = true }
    }
    Process {
        id: leerFondos
        running: true
        command: ["sh", "-c", "cat \"$HOME/.cache/fondo-actual\" 2>/dev/null || echo; find \"$HOME/Imágenes/Fondos\" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                fondos.actual = l[0].trim()
                fondos.lista = l.slice(1).filter(x => x.trim() !== "")
            }
        }
    }

    QtObject {
        id: pantalla
        property int brillo: 50
        function ponerBrillo(v) { brillo = v; Quickshell.execDetached(["light", "-S", String(v)]) }
    }
    Process {
        running: true
        command: ["light", "-G"]
        stdout: StdioCollector { onStreamFinished: pantalla.brillo = Math.round(Number(text.trim())) || 50 }
    }

    QtObject {
        id: wifi
        property var redes: []
        property string conectada: ""
        property bool buscando: false
        property string pidiendo: ""
        property string mensaje: ""
        property var guardadas: []
        function buscar(forzar) {
            buscando = true
            if (forzar) Quickshell.execDetached(["nmcli", "device", "wifi", "rescan"])
            console.log("[ajustes] buscar redes; ya corriendo:", leerRedes.running)
            if (!leerRedes.running) leerRedes.running = true
        }
        function buscarLuego() { temporizadorWifi.restart() }
        function pulsar(red) {
            mensaje = ""
            if (red.guardada) { ejecutar(["nmcli", "connection", "up", "id", red.ssid]) }
            else if (red.segura) { pidiendo = pidiendo === red.ssid ? "" : red.ssid }
            else ejecutar(["nmcli", "device", "wifi", "connect", red.ssid])
        }
        function conectar(ssid, clave) {
            if (!clave) return
            pidiendo = ""
            ejecutar(["nmcli", "device", "wifi", "connect", ssid, "password", clave])
        }
        function desconectar() {
            ejecutar(["nmcli", "connection", "down", "id", conectada])
        }
        function ejecutar(cmd) {
            mensaje = "Conectando…"
            accionWifi.command = cmd
            accionWifi.running = true
        }
    }
    Timer { id: temporizadorWifi; interval: 2500; onTriggered: wifi.buscar(false) }
    Timer { interval: 15000; running: win.visible && win.seccion === 3; repeat: true; triggeredOnStart: true; onTriggered: wifi.buscar(false) }
    Process {
        id: leerRedes
        command: ["sh", "-c",
            "nmcli -t -f NAME,TYPE connection show | grep ':802-11-wireless$' | sed 's/:802-11-wireless$//'; echo '---'; " +
            "nmcli -t -e no -f IN-USE,SIGNAL,SECURITY,SSID device wifi list"]
        onExited: (codigo) => { if (codigo !== 0) { console.log("[ajustes] nmcli salió con", codigo); wifi.buscando = false } }
        stdout: StdioCollector {
            onStreamFinished: {
                console.log("[ajustes] nmcli devolvió", text.length, "caracteres")
                try {
                const partes = text.split("---\n")
                const guardadas = partes[0].split("\n").filter(x => x)
                const vistas = {}
                let conectada = ""
                for (const linea of (partes[1] || "").split("\n")) {
                    if (!linea.trim()) continue
                    const c = linea.split(":")
                    const ssid = c.slice(3).join(":")
                    if (!ssid) continue
                    const red = { enUso: c[0] === "*", senal: Number(c[1]), segura: c[2] !== "" && c[2] !== "--",
                                  ssid: ssid, guardada: guardadas.includes(ssid) }
                    if (red.enUso) conectada = ssid
                    if (!vistas[ssid] || vistas[ssid].senal < red.senal || red.enUso) vistas[ssid] = red
                }
                wifi.conectada = conectada
                wifi.redes = Object.values(vistas).sort((a, b) => (b.enUso - a.enUso) || (b.guardada - a.guardada) || (b.senal - a.senal))
                wifi.buscando = false
                console.log("[ajustes] redes:", wifi.redes.length, "conectada:", wifi.conectada)
                } catch (e) { console.log("[ajustes] error leyendo redes:", e, e.stack); wifi.buscando = false }
            }
        }
    }
    Process {
        id: accionWifi
        stderr: StdioCollector { id: errorWifi }
        onExited: codigo => {
            wifi.mensaje = codigo === 0 ? "" : ("No se pudo conectar" + (errorWifi.text ? ": " + errorWifi.text.trim().split("\n").pop() : ""))
            wifi.buscarLuego()
        }
    }

    QtObject {
        id: sistema
        property var datos: []
    }
    Process {
        running: true
        command: ["sh", "-c",
            ". /etc/os-release; echo \"Sistema|$PRETTY_NAME\"; " +
            "echo \"Equipo|$(cat /etc/hostname)\"; " +
            "echo \"Kernel|$(uname -r)\"; " +
            "echo \"Procesador|$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ *//') ($(nproc) hilos)\"; " +
            "echo \"Gráfica|$(grep -m1 -i 'vga\\|display' /dev/null; cat /sys/class/drm/card0/device/uevent 2>/dev/null | grep -q i915 && echo 'Intel Iris Xe (i915)' || echo '—')\"; " +
            "echo \"Memoria|$(awk '/MemTotal/ {printf \"%.1f GB\", $2/1048576}' /proc/meminfo)\"; " +
            "echo \"Disco (/)|$(df -h --output=used,size / | tail -1 | awk '{print $1\" usados de \"$2}')\"; " +
            "echo \"Escritorio|Hyprland $(hyprctl version -j 2>/dev/null | grep -m1 '\"tag\"' | cut -d'\"' -f4)\"; " +
            "echo \"Encendido|$(uptime -p | sed 's/up //')\"; " +
            "echo \"Paquetes|$(ls -d /var/db/pkg/*/* 2>/dev/null | wc -l) (Portage)\""]
        stdout: StdioCollector {
            onStreamFinished: sistema.datos = text.trim().split("\n").map(l => { const i = l.indexOf("|"); return [l.slice(0, i), l.slice(i + 1)] })
        }
    }
}
