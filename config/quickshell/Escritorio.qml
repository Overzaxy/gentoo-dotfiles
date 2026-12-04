// Widgets del escritorio (detrás de las ventanas, encima del fondo):
// reloj grande en dos líneas + saludo y tarjeta de música (la de sistema se quitó el 15-11).
// Los clics atraviesan todo salvo la tarjeta de música (para sus botones).
// Ocultar/mostrar: qs ipc call escritorio toggle
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Mpris

PanelWindow {
    id: esc
    required property var modelData
    screen: modelData
    visible: Estado.widgets

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Normal   // respeta la barra de arriba
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "qs-escritorio"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: musica.visible ? musica : null }

    SystemClock { id: reloj; precision: SystemClock.Minutes }

    readonly property real k: Math.max(1, Math.min(width / 1536, height / 864))   // tamaño relativo a la pantalla
    readonly property int margen: Math.round(48 * k)

    function saludo() {
        const h = reloj.date.getHours()
        if (h < 6)  return "Buenas noches"
        if (h < 13) return "Buenos días"
        if (h < 21) return "Buenas tardes"
        return "Buenas noches"
    }

    readonly property var reproductor: {
        const ps = Mpris.players.values
        for (let i = 0; i < ps.length; i++) if (ps[i].isPlaying) return ps[i]
        return ps.length > 0 ? ps[0] : null
    }

    // ================= Reloj =================
    Column {
        id: relojCol
        x: esc.margen
        y: Math.round(esc.height * 0.10)
        spacing: 0
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.55; shadowBlur: 0.8 }

        Text {
            text: Qt.formatDateTime(reloj.date, "HH")
            color: Tema.texto
            font.family: Tema.fuente; font.weight: Font.Black
            font.pixelSize: Math.round(150 * esc.k)
            height: Math.round(font.pixelSize * 0.84)
            verticalAlignment: Text.AlignVCenter
        }
        Text {
            text: Qt.formatDateTime(reloj.date, "mm")
            color: Qt.rgba(0.93, 0.93, 0.93, 0.45)
            font.family: Tema.fuente; font.weight: Font.Black
            font.pixelSize: Math.round(150 * esc.k)
            height: Math.round(font.pixelSize * 0.84)
            verticalAlignment: Text.AlignVCenter
        }
    }
    Column {
        anchors { left: relojCol.left; leftMargin: Math.round(8 * esc.k); top: relojCol.bottom; topMargin: Math.round(14 * esc.k) }
        spacing: Math.round(6 * esc.k)
        Text {
            text: {
                const t = Qt.locale("es_ES").toString(reloj.date, "dddd, d 'de' MMMM")
                return t.charAt(0).toUpperCase() + t.slice(1)
            }
            color: Tema.texto
            font.family: Tema.fuente; font.weight: Font.Bold
            font.pixelSize: Math.round(18 * esc.k)
        }
        Text {
            text: esc.saludo() + ", " + Tema.nombre
            color: Tema.tenue
            font.family: Tema.fuente
            font.pixelSize: Math.round(15 * esc.k)
        }
    }

    // ================= Música (solo si hay un reproductor) =================
    Rectangle {
        id: musica
        visible: esc.reproductor !== null
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: esc.margen; bottomMargin: esc.margen }
        width: 340
        height: 104
        radius: Tema.radio
        color: Tema.fondo
        border.width: 1; border.color: Tema.borde

        RowLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 14

            ClippingRectangle {
                Layout.preferredWidth: 76; Layout.preferredHeight: 76
                radius: 14
                color: Tema.tarjeta
                Icono { anchors.centerIn: parent; text: ""; tam: 22; color: Tema.tenue }
                Image {
                    anchors.fill: parent
                    source: esc.reproductor ? esc.reproductor.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: esc.reproductor && esc.reproductor.trackTitle ? esc.reproductor.trackTitle : "Sin título"
                    color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: esc.reproductor && esc.reproductor.trackArtist ? esc.reproductor.trackArtist : ""
                    color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11
                    elide: Text.ElideRight
                }
                Row {
                    Layout.topMargin: 4
                    spacing: 4
                    Boton { implicitWidth: 32; implicitHeight: 32; color: "transparent"; icono: ""; tamIcono: 11; onPulsado: if (esc.reproductor) esc.reproductor.previous() }
                    Boton { implicitWidth: 32; implicitHeight: 32; icono: esc.reproductor && esc.reproductor.isPlaying ? "" : ""; tamIcono: 12; onPulsado: if (esc.reproductor) esc.reproductor.togglePlaying() }
                    Boton { implicitWidth: 32; implicitHeight: 32; color: "transparent"; icono: ""; tamIcono: 11; onPulsado: if (esc.reproductor) esc.reproductor.next() }
                }
            }
        }
    }
}
