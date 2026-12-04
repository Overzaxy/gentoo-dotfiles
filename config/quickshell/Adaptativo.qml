// Cristal adaptativo (opción 2, panel lateral e inferior): ANTES de que el
// panel aparezca, ~/.local/bin/mapa-claridad captura lo que hay detrás y devuelve un
// mapa negro translúcido que oscurece SOLO las zonas claras. El panel espera a
// "preparado" (~100 ms) para animarse, así la captura no ve el propio panel.
// Se pone dentro del Rectangle de cristal, después de Brillo {} y antes del contenido.
// Se apaga con Tema.adaptativo = false.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

ClippingRectangle {
    id: raiz
    required property string espacio
    required property bool abierto
    required property string ancla     // "derecha" | "arriba" | "abajo" (cómo está anclada la ventana)
    required property int margen       // margen de la ventana respecto a ese borde
    readonly property Item ventana: parent.parent
    anchors.fill: parent
    radius: parent.radius
    color: "transparent"
    visible: Tema.adaptativo

    property bool preparado: false
    property int n: 0
    readonly property string ruta: Quickshell.env("XDG_RUNTIME_DIR") + "/claridad-" + espacio + ".png"

    // El mapa cubre toda la ventana y se queda quieto aunque el cristal se mueva al animarse
    Image {
        id: mapa
        x: -raiz.parent.x
        y: -raiz.parent.y
        width: raiz.ventana.width
        height: raiz.ventana.height
        cache: false
        smooth: true
        fillMode: Image.Stretch
    }

    // mapa-claridad --servidor se queda abierto (Python y PIL ya cargados):
    // cada apertura tarda ~40 ms en vez de ~120 ms. Cada petición lleva un número para
    // ignorar respuestas viejas (abrir/cerrar muy rápido).
    property int peticion: 0
    Process {
        id: servidor
        command: [Quickshell.env("HOME") + "/.local/bin/mapa-claridad", "--servidor"]
        running: Tema.adaptativo
        stdinEnabled: true
        stdout: SplitParser {
            onRead: (linea) => {
                const p = linea.trim().split(" ")
                if (Number(p[0]) !== raiz.peticion || !raiz.abierto) return
                if (p[1] === "ok") { raiz.n++; mapa.source = "file://" + raiz.ruta + "?" + raiz.n }
                raiz.preparado = true
            }
        }
        // si se cae, volver a arrancarlo
        onRunningChanged: if (!running && Tema.adaptativo) reinicio.restart()
    }
    Timer { id: reinicio; interval: 1000; onTriggered: servidor.running = true }
    // Por si algo falla: que el panel nunca se quede sin abrir
    Timer { id: seguro; interval: 250; onTriggered: if (raiz.abierto) raiz.preparado = true }

    onAbiertoChanged: {
        if (!abierto) { preparado = false; return }
        if (!Tema.adaptativo) { preparado = true; return }
        if (!servidor.running) { preparado = true; return }
        peticion++
        servidor.write(peticion + " " + ruta + " " + ancla + " " + Math.round(ventana.width) + " "
                       + Math.round(ventana.height) + " " + margen + "\n")
        seguro.restart()
    }
}
