// Colores y fuentes de todo el escritorio (cristal oscuro, gris y blanco)
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // Nombre que sale en el saludo y en los paneles (por defecto, el usuario del sistema)
    readonly property string nombre: Quickshell.env("USER") || "usuario"
    readonly property color fondo:        Qt.rgba(0.10, 0.10, 0.11, 0.55)
    // Cristal líquido (panel lateral e inferior): casi transparente, el color lo pone el fondo desenfocado
    readonly property color cristal:      Qt.rgba(0.05, 0.05, 0.07, 0.35)  // 0.06 → 0.35 para que se lea sobre fondos claros
    readonly property color bordeCristal: Qt.rgba(1, 1, 1, 0.28)
    readonly property color tarjeta:      Qt.rgba(1, 1, 1, 0.045)
    readonly property color tarjetaHover: Qt.rgba(1, 1, 1, 0.12)
    readonly property color borde:        Qt.rgba(1, 1, 1, 0.13)
    readonly property color texto:        "#ececec"
    readonly property color tenue:        Qt.rgba(0.93, 0.93, 0.93, 0.55)
    readonly property color activo:       "#e9e9e9"
    readonly property color textoActivo:  "#1b1b1d"

    // Cristal adaptativo del panel lateral (Adaptativo.qml + ~/.local/bin/mapa-claridad)
    readonly property bool adaptativo: true

    // Esconder la barra de arriba cuando hay ventanas (Barra.qml); false = siempre visible
    readonly property bool ocultarBarra: true

    // Halo oscuro de textos/iconos (Sombra.qml)
    readonly property real sombraOpacidad: 1.0
    readonly property real sombraDesenfoque: 0.6

    readonly property string fuente: "JetBrains Mono"
    readonly property string iconos: "Font Awesome 6 Free"
    readonly property string marcas: "Font Awesome 6 Brands"

    readonly property int radio: 20
    readonly property int animacion: 280
}
