// Fondo animado: estrellas que parpadean y meteoritos que caen en diagonal con estela.
// Se pone como primer hijo (anchors.fill) de un contenedor recortado (ClippingRectangle).
import QtQuick

Item {
    id: cielo
    property int cantidad: 9          // meteoritos a la vez
    property int estrellas: 70
    property real angulo: 35          // grados por debajo de la horizontal (caen hacia la izquierda)
    property bool activo: visible

    // ---------- Estrellas fijas que parpadean ----------
    Repeater {
        model: cielo.estrellas
        Rectangle {
            readonly property real fx: Math.random()
            readonly property real fy: Math.random()
            x: fx * cielo.width; y: fy * cielo.height
            width: Math.random() < 0.15 ? 2 : 1; height: width; radius: width
            color: "white"
            opacity: 0.15 + Math.random() * 0.35
            SequentialAnimation on opacity {
                running: cielo.activo
                loops: Animation.Infinite
                PauseAnimation { duration: Math.random() * 3000 }
                NumberAnimation { to: 0.05; duration: 900 + Math.random() * 1500; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.5;  duration: 900 + Math.random() * 1500; easing.type: Easing.InOutSine }
            }
        }
    }

    // ---------- Meteoritos ----------
    Repeater {
        model: cielo.cantidad
        Item {
            id: met
            property real largo: 90
            property real recorrido: 600
            property int duracion: 1200
            property real x0: 0
            property real y0: 0
            readonly property real rad: cielo.angulo * Math.PI / 180
            opacity: 0

            function lanzar() {
                largo = 60 + Math.random() * 140
                duracion = 900 + Math.random() * 1400
                recorrido = (cielo.width + cielo.height) * (0.35 + Math.random() * 0.4)
                // salen por arriba o por la derecha
                if (Math.random() < 0.6) { x0 = Math.random() * cielo.width * 1.3; y0 = -20 }
                else { x0 = cielo.width + 20; y0 = Math.random() * cielo.height * 0.6 }
                vuelo.restart()
            }

            // Estela: cabeza brillante a la izquierda (x=0), cola hacia arriba-derecha
            Rectangle {
                width: met.largo; height: 2; radius: 1
                transformOrigin: Item.Left
                rotation: -cielo.angulo
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0;  color: Qt.rgba(1, 1, 1, 0.95) }
                    GradientStop { position: 0.15; color: Qt.rgba(1, 1, 1, 0.45) }
                    GradientStop { position: 1.0;  color: Qt.rgba(1, 1, 1, 0) }
                }
            }
            // Cabeza con brillo
            Rectangle { x: -2; y: -1.5; width: 5; height: 5; radius: 2.5; color: "white"; opacity: 0.9 }
            Rectangle { x: -6; y: -5.5; width: 13; height: 13; radius: 6.5; color: Qt.rgba(1, 1, 1, 0.12) }

            SequentialAnimation {
                id: vuelo
                ParallelAnimation {
                    NumberAnimation { target: met; property: "x"; from: met.x0; to: met.x0 - met.recorrido * Math.cos(met.rad); duration: met.duracion; easing.type: Easing.InQuad }
                    NumberAnimation { target: met; property: "y"; from: met.y0; to: met.y0 + met.recorrido * Math.sin(met.rad); duration: met.duracion; easing.type: Easing.InQuad }
                    SequentialAnimation {
                        NumberAnimation { target: met; property: "opacity"; from: 0; to: 0.9; duration: met.duracion * 0.2 }
                        PauseAnimation { duration: met.duracion * 0.5 }
                        NumberAnimation { target: met; property: "opacity"; to: 0; duration: met.duracion * 0.3 }
                    }
                }
                onFinished: espera.restart()
            }
            Timer {
                id: espera
                interval: 400 + Math.random() * 3500
                onTriggered: { interval = 400 + Math.random() * 3500; if (cielo.activo) met.lanzar() }
            }
            Component.onCompleted: espera.start()
            Connections {
                target: cielo
                function onActivoChanged() { if (cielo.activo) espera.restart(); else { vuelo.stop(); met.opacity = 0 } }
            }
        }
    }
}
