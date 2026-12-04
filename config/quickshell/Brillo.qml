// Reflejo de "cristal líquido": degradado claro arriba y borde iluminado.
// Se pone como PRIMER hijo de un Rectangle de cristal (anchors.fill: parent).
import QtQuick

Rectangle {
    anchors.fill: parent
    radius: parent.radius
    color: "transparent"
    border.width: 1
    border.color: Tema.bordeCristal
    gradient: Gradient {
        GradientStop { position: 0.0;  color: Qt.rgba(1, 1, 1, 0.07) }
        GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0.0) }
        GradientStop { position: 1.0;  color: Qt.rgba(1, 1, 1, 0.03) }
    }
}
