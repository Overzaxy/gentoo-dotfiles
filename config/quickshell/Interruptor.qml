// Interruptor deslizante
import QtQuick

Rectangle {
    id: s
    property bool encendido: false
    signal cambiado(bool valor)

    implicitWidth: 46; implicitHeight: 26
    radius: height / 2
    color: encendido ? Tema.activo : Qt.rgba(1, 1, 1, 0.12)
    Behavior on color { ColorAnimation { duration: 180 } }

    Rectangle {
        width: 20; height: 20; radius: 10
        y: 3
        x: s.encendido ? s.width - width - 3 : 3
        color: s.encendido ? Tema.textoActivo : Tema.texto
        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: s.cambiado(!s.encendido)
    }
}
