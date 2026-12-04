// Medidor circular (CPU, GPU, RAM, temperatura…): anillo con el valor en el centro
import QtQuick

Item {
    id: a
    property real valor: 0          // 0..100
    property string texto: Math.round(valor) + "%"
    property string etiqueta: ""
    property string icono: ""
    property int grosor: 7
    implicitWidth: 88; implicitHeight: 88 + 22

    Canvas {
        id: lienzo
        width: parent.width; height: width
        property real animado: a.valor
        Behavior on animado { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        onAnimadoChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            const r = width / 2 - a.grosor
            c.reset()
            c.lineCap = "round"
            c.lineWidth = a.grosor
            // pista
            c.strokeStyle = Qt.rgba(1, 1, 1, 0.09)
            c.beginPath(); c.arc(width / 2, height / 2, r, 0.75 * Math.PI, 2.25 * Math.PI); c.stroke()
            // valor
            const v = Math.max(0, Math.min(100, animado)) / 100
            if (v > 0.005) {
                c.strokeStyle = animado > 85 ? "#ffb4b4" : Tema.activo
                c.beginPath(); c.arc(width / 2, height / 2, r, 0.75 * Math.PI, (0.75 + 1.5 * v) * Math.PI); c.stroke()
            }
        }
    }
    Column {
        anchors.centerIn: lienzo
        spacing: 2
        Icono { anchors.horizontalCenter: parent.horizontalCenter; text: a.icono; tam: 12; color: Tema.tenue; visible: a.icono !== "" }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: a.texto
            color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 15; font.weight: Font.Bold
        }
    }
    Text {
        anchors { top: lienzo.bottom; topMargin: 4; horizontalCenter: lienzo.horizontalCenter }
        text: a.etiqueta
        color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold
    }
}
