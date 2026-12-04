// Icono de Font Awesome (pasar el código, p. ej. "")
import QtQuick

Text {
    property bool marca: false
    property int tam: 15
    font.family: marca ? Tema.marcas : Tema.iconos
    font.weight: marca ? Font.Normal : Font.Black
    font.pixelSize: tam
    color: Tema.texto
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
