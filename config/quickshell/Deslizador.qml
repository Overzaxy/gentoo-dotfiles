// Barra deslizante (volumen, brillo…). valor 0..1; emite movido(v) al arrastrar
import QtQuick

Item {
    id: d
    property real valor: 0
    property string icono: ""
    signal movido(real v)
    signal iconoPulsado()
    implicitHeight: 34

    Rectangle {
        id: pista
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.08)
        clip: true
        Rectangle {
            width: Math.max(pista.height, pista.width * Math.min(1, d.valor))
            height: parent.height
            radius: height / 2
            color: Tema.activo
            Behavior on width { enabled: !zona.pressed; NumberAnimation { duration: 160 } }
        }
    }
    Icono {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        text: d.icono; tam: 12
        color: Tema.textoActivo
        z: 2
        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: d.iconoPulsado() }
    }
    MouseArea {
        id: zona
        anchors.fill: parent
        anchors.leftMargin: 34
        cursorShape: Qt.PointingHandCursor
        function poner(x) { d.movido(Math.max(0, Math.min(1, (x + 34) / d.width))) }
        onPressed: ev => poner(ev.x)
        onPositionChanged: ev => { if (pressed) poner(ev.x) }
        onWheel: ev => d.movido(Math.max(0, Math.min(1, d.valor + (ev.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
