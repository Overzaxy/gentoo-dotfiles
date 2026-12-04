// Halo oscuro detrás de textos e iconos para que se lean sobre fondos claros.
// Uso: en el contenedor del contenido →  layer.enabled: true; layer.effect: Sombra {}
// La sombra es proporcional a lo opaco que es cada cosa: texto/iconos/pastillas la llevan,
// las tarjetas casi transparentes casi no.
import QtQuick
import QtQuick.Effects

MultiEffect {
    shadowEnabled: true
    shadowColor: "black"
    shadowOpacity: Tema.sombraOpacidad
    shadowBlur: Tema.sombraDesenfoque
    blurMax: 16
    shadowHorizontalOffset: 0
    shadowVerticalOffset: 1
}
