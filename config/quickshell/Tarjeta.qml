// Bloque redondeado del panel
import QtQuick

Rectangle {
    default property alias contenido: interior.data
    property int relleno: 12
    implicitHeight: interior.childrenRect.height + relleno * 2
    radius: Tema.radio
    color: Tema.tarjeta
    border.width: 1
    border.color: Tema.borde

    Item {
        id: interior
        anchors.fill: parent
        anchors.margins: parent.relleno
    }
}
