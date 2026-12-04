// Panel lateral: saludo, mantener despierto, apps, música, captura y accesos rápidos
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Bluetooth

PanelWindow {
    id: panel

    // Apps favoritas (nombre del .desktop sin la extensión)
    readonly property var favoritas: ["kitty", "thunar", "firefox-bin", "com.spotify.Client", "com.valvesoftware.Steam", "com.discordapp.Discord", "virtualbox", "ajustes"]
    property bool verTodas: false
    // Nombres cortos para que no se corten
    readonly property var nombres: ({ "thunar": "Archivos", "firefox-bin": "Firefox", "virtualbox": "VBox",
                                      "blueman-manager": "Bluetooth", "kitty": "Terminal", "ajustes": "Ajustes", "com.spotify.Client": "Spotify",
                                      "com.valvesoftware.Steam": "Steam", "com.discordapp.Discord": "Discord" })

    // 0 = abierto, 1 = escondido (para la animación de deslizar)
    property real escondido: Estado.panelAbierto && (!Tema.adaptativo || adaptPanel.preparado) ? 0 : 1
    Behavior on escondido { NumberAnimation { duration: Tema.animacion; easing.type: Easing.OutCubic } }

    // La ventana NO se destruye al cerrar (antes visible: escondido < 1): recrearla en cada
    // apertura congelaba un fotograma a media animación. Cerrada = transparente y sin recibir el ratón.
    readonly property bool abierto: escondido < 1
    mask: Region { item: zonaRaton }
    // (la zona se abre ya al pedirlo: si HyprlandFocusGrab se activa con la zona vacía, se suelta al instante)
    readonly property bool recibe: Estado.panelAbierto || abierto
    Item { id: zonaRaton; width: panel.recibe ? panel.width : 0; height: panel.recibe ? panel.height : 0 }
    anchors { top: true; right: true; bottom: true }
    implicitWidth: 370
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-panel"
    WlrLayershell.keyboardFocus: Estado.panelAbierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Clic fuera del panel = cerrarlo
    HyprlandFocusGrab {
        windows: [panel]
        active: Estado.panelAbierto && panel.abierto
        onCleared: Estado.panelAbierto = false
    }

    Connections {
        target: Estado
        function onPanelAbiertoChanged() {
            if (Estado.panelAbierto) {
                buscador.text = ""
                desplazable.contentY = 0
                panel.verTodas = false
                buscador.forceActiveFocus()
            }
        }
    }

    SystemClock { id: reloj; precision: SystemClock.Minutes }

    function saludo() {
        const h = reloj.date.getHours()
        if (h < 6)  return "Buenas noches"
        if (h < 13) return "Buenos días"
        if (h < 21) return "Buenas tardes"
        return "Buenas noches"
    }

    // ---- Lista de apps según búsqueda / favoritas / todas ----
    readonly property var appsVisibles: {
        const todas = DesktopEntries.applications.values.filter(a => !a.noDisplay)
        const q = buscador.text.trim().toLowerCase()
        if (q !== "")
            return todas.filter(a => (a.name + " " + a.genericName + " " + a.keywords.join(" "))
                                     .toLowerCase().includes(q))
                        .sort((x, y) => x.name.localeCompare(y.name))
        if (verTodas)
            return todas.sort((x, y) => x.name.localeCompare(y.name))
        return favoritas.map(id => todas.find(a => a.id === id)).filter(a => a)
    }

    function abrirApp(app) {
        if (!app) return
        app.execute()
        Estado.panelAbierto = false
    }

    readonly property var reproductor: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property var adaptadorBt: Bluetooth.defaultAdapter

    Rectangle {
        id: contenido
        width: parent.width - 24
        y: 50
        height: Math.min(columna.implicitHeight + 24, panel.height - y - 12)
        x: 12 + panel.escondido * (panel.width)
        opacity: 1 - panel.escondido
        radius: 28
        color: Tema.cristal
        Brillo {}
        Adaptativo { id: adaptPanel; espacio: "qs-panel"; abierto: Estado.panelAbierto; ancla: "derecha"; margen: 0 }

        // Se puede desplazar con la rueda / el panel táctil si no cabe
        Flickable {
            id: desplazable
            anchors.fill: parent
            anchors.margins: 12
            contentHeight: columna.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            layer.enabled: true
            layer.effect: Sombra {}

        ColumnLayout {
            id: columna
            width: desplazable.width
            spacing: 8

            // ---------- Cabecera ----------
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 6
                spacing: 12
                ClippingRectangle {
                    implicitWidth: 38; implicitHeight: 38; radius: 19
                    color: "white"
                    Image {
                        anchors.fill: parent
                        source: "file://" + Quickshell.env("HOME") + "/.face"
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(76, 76)
                    }
                }
                ColumnLayout {
                    spacing: 2
                    Text { text: panel.saludo() + ", " + Tema.nombre; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold }
                    Text {
                        text: { const t = reloj.date.toLocaleDateString(Qt.locale("es_ES"), "dddd, d 'de' MMMM"); return t.charAt(0).toUpperCase() + t.slice(1) }
                        color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11
                    }
                }
                Item { Layout.fillWidth: true }
                Text { text: Qt.formatDateTime(reloj.date, "HH:mm"); color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 21; font.weight: Font.Medium }
            }

            // ---------- Mantener despierto ----------
            Tarjeta {
                Layout.fillWidth: true
                RowLayout {
                    width: parent.width
                    spacing: 10
                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34; radius: 17; color: Tema.tarjeta
                        Icono { anchors.centerIn: parent; text: "" }
                    }
                    ColumnLayout {
                        spacing: 2
                        Text { text: "Mantener despierto"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold }
                        Text { text: Estado.despierto ? "La pantalla no se apagará" : "Ahorro de energía normal"; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                    }
                    Item { Layout.fillWidth: true }
                    Interruptor { encendido: Estado.despierto; onCambiado: v => Estado.despierto = v }
                }
            }

            // ---------- Apps ----------
            Tarjeta {
                Layout.fillWidth: true
                ColumnLayout {
                    width: parent.width
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 17
                        color: Qt.rgba(1, 1, 1, 0.06)
                        border.width: buscador.activeFocus ? 1 : 0
                        border.color: Tema.borde
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16; anchors.rightMargin: 6
                            spacing: 10
                            Icono { text: ""; tam: 13; color: Tema.tenue }
                            TextInput {
                                id: buscador
                                Layout.fillWidth: true
                                color: Tema.texto
                                font.family: Tema.fuente; font.pixelSize: 13
                                clip: true
                                Text {
                                    visible: !buscador.text
                                    text: "Buscar apps"
                                    color: Tema.tenue
                                    font: buscador.font
                                }
                                Keys.onEscapePressed: Estado.panelAbierto = false
                                Keys.onReturnPressed: panel.abrirApp(panel.appsVisibles[0])
                            }
                            Boton {
                                implicitHeight: 26
                                icono: panel.verTodas ? "" : ""
                                tamIcono: 11
                                texto: panel.verTodas ? "Favoritas" : "Todas"
                                onPulsado: panel.verTodas = !panel.verTodas
                            }
                        }
                    }

                    GridView {
                        id: rejilla
                        Layout.fillWidth: true
                        readonly property int filas: Math.ceil(count / 4)
                        Layout.preferredHeight: Math.max(1, Math.min(filas, 3)) * cellHeight
                        cellWidth: width / 4
                        cellHeight: 76
                        clip: true
                        interactive: filas > 3
                        model: panel.appsVisibles
                        delegate: Item {
                            required property var modelData
                            width: rejilla.cellWidth; height: rejilla.cellHeight
                            Rectangle {
                                anchors.fill: parent; anchors.margins: 3
                                radius: 16
                                color: zonaApp.containsMouse ? Tema.tarjetaHover : "transparent"
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }
                            Column {
                                anchors.centerIn: parent
                                spacing: 8
                                IconImage {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    implicitSize: 32
                                    source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                                }
                                Text {
                                    width: rejilla.cellWidth - 10
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: panel.nombres[modelData.id] || modelData.name
                                    color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11
                                }
                            }
                            MouseArea {
                                id: zonaApp
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: panel.abrirApp(modelData)
                            }
                        }
                    }
                    Text {
                        visible: rejilla.count === 0
                        Layout.alignment: Qt.AlignHCenter
                        text: "Ninguna app coincide"
                        color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11
                    }
                }
            }

            // ---------- Música ----------
            Tarjeta {
                Layout.fillWidth: true
                RowLayout {
                    width: parent.width
                    spacing: 10
                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34; radius: 17; color: Tema.tarjeta
                        clip: true
                        Icono { anchors.centerIn: parent; text: ""; visible: !caratula.visible }
                        Image {
                            id: caratula
                            anchors.fill: parent
                            visible: status === Image.Ready
                            source: panel.reproductor ? panel.reproductor.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            Layout.fillWidth: true; elide: Text.ElideRight
                            text: panel.reproductor && panel.reproductor.trackTitle ? panel.reproductor.trackTitle : "No suena nada"
                            color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold
                        }
                        Text {
                            Layout.fillWidth: true; elide: Text.ElideRight
                            text: panel.reproductor && panel.reproductor.trackArtist ? panel.reproductor.trackArtist : "Pon algo de música"
                            color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11
                        }
                    }
                    Row {
                        spacing: 2
                        opacity: panel.reproductor ? 1 : 0.4
                        Boton { implicitWidth: 34; implicitHeight: 34; color: "transparent"; icono: ""; tamIcono: 12; onPulsado: if (panel.reproductor) panel.reproductor.previous() }
                        Boton { implicitWidth: 34; implicitHeight: 34; color: "transparent"; icono: panel.reproductor && panel.reproductor.isPlaying ? "" : ""; tamIcono: 13; onPulsado: if (panel.reproductor) panel.reproductor.togglePlaying() }
                        Boton { implicitWidth: 34; implicitHeight: 34; color: "transparent"; icono: ""; tamIcono: 12; onPulsado: if (panel.reproductor) panel.reproductor.next() }
                    }
                }
            }

            // ---------- Captura ----------
            Tarjeta {
                Layout.fillWidth: true
                ColumnLayout {
                    width: parent.width
                    spacing: 10
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Rectangle {
                            implicitWidth: 34; implicitHeight: 34; radius: 17; color: Tema.tarjeta
                            Icono { anchors.centerIn: parent; text: "" }
                        }
                        ColumnLayout {
                            spacing: 2
                            Text { text: "Captura"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold }
                            Text { text: "Se guarda y se copia al portapapeles"; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                        }
                    }
                    Row {
                        spacing: 8
                        Boton { implicitHeight: 32; icono: ""; texto: "Pantalla"; activo: true; onPulsado: Estado.captura(false) }
                        Boton { implicitHeight: 32; icono: ""; texto: "Región"; onPulsado: Estado.captura(true) }
                    }
                }
            }

            // ---------- Accesos rápidos ----------
            Tarjeta {
                Layout.fillWidth: true
                ColumnLayout {
                    width: parent.width
                    spacing: 10
                    Text { text: "Accesos rápidos"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Boton { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 42; radius: 14; icono: ""; tamIcono: 16
                                activo: Estado.wifi; onPulsado: Estado.ponerWifi(!Estado.wifi) }
                        Boton { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 42; radius: 14; icono: ""; marca: true; tamIcono: 17
                                activo: panel.adaptadorBt ? panel.adaptadorBt.enabled : false
                                onPulsado: if (panel.adaptadorBt) panel.adaptadorBt.enabled = !panel.adaptadorBt.enabled }
                        Boton { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 42; radius: 14; icono: Estado.noMolestar ? "" : ""; tamIcono: 16
                                activo: Estado.noMolestar; onPulsado: Estado.noMolestar = !Estado.noMolestar }
                        Boton { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 42; radius: 14; icono: ""; tamIcono: 16
                                activo: Estado.modoJuego; onPulsado: Estado.modoJuego = !Estado.modoJuego }
                        Boton { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 42; radius: 14; icono: ""; tamIcono: 16
                                onPulsado: { Estado.panelAbierto = false; Estado.lanzar("sleep 0.3; fondos") } }
                        Boton { Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 42; radius: 14; icono: "\uf013"; tamIcono: 16
                                onPulsado: Estado.abrirAjustes() }
                    }
                }
            }
        }
        }
    }
}
