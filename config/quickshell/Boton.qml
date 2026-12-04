// Botón redondeado con icono y/o texto. "activo" = fondo blanco
import QtQuick

Rectangle {
    id: b
    property string icono: ""
    property bool marca: false
    property string texto: ""
    property bool activo: false
    property int tamIcono: 14
    signal pulsado()

    implicitWidth: fila.implicitWidth + (texto ? 28 : 22)
    implicitHeight: 40
    radius: height / 2
    color: activo ? Tema.activo : (zona.containsMouse ? Tema.tarjetaHover : Tema.tarjeta)
    Behavior on color { ColorAnimation { duration: 160 } }
    scale: zona.pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 120 } }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 8
        Icono {
            visible: b.icono !== ""
            text: b.icono; marca: b.marca; tam: b.tamIcono
            color: b.activo ? Tema.textoActivo : Tema.texto
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: b.texto !== ""
            text: b.texto
            font.family: Tema.fuente; font.pixelSize: 13
            color: b.activo ? Tema.textoActivo : Tema.texto
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: b.pulsado()
    }
}
