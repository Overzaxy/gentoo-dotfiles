// Estado compartido: qué está abierto y qué interruptores están activos
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool panelAbierto: false
    property bool menuApagar: false
    property bool dashboard: false
    property bool inferior: false    // panel inferior con pestañas (SUPER+C)
    property int pestanaInferior: 0  // 0 Apps, 1 Dashboard, 2 Control, 3 Tareas, 4 Fondo, 5 Rendimiento
    property bool ajustes: false
    property int seccionAjustes: 0

    property bool despierto: false   // no apagar/bloquear la pantalla
    property bool noMolestar: false  // ocultar notificaciones (mako)
    property bool modoJuego: false   // sin animaciones ni desenfoque
    property bool wifi: true
    property bool ethernet: false    // internet va por cable (la ruta por defecto principal no es Wi-Fi)
    property bool widgets: true      // widgets del escritorio (reloj, sistema, música)

    function lanzar(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    function alternarPanel() {
        menuApagar = false; dashboard = false; inferior = false
        panelAbierto = !panelAbierto
    }
    function alternarDashboard() {
        menuApagar = false; panelAbierto = false; inferior = false
        dashboard = !dashboard
    }
    function alternarInferior() {
        menuApagar = false; panelAbierto = false; dashboard = false
        if (!inferior) pestanaInferior = 0   // siempre se abre en la pestaña Apps
        inferior = !inferior
    }
    function abrirAjustes(seccion) {
        panelAbierto = false; dashboard = false; menuApagar = false
        if (seccion !== undefined) seccionAjustes = seccion
        ajustes = true
    }

    onNoMolestarChanged: lanzar(noMolestar ? "makoctl mode -a do-not-disturb"
                                           : "makoctl mode -r do-not-disturb")

    onModoJuegoChanged: lanzar(modoJuego
        ? "hyprctl eval 'hl.config({animations={enabled=false},decoration={blur={enabled=false},shadow={enabled=false}}})'"
        : "hyprctl reload")

    function ponerWifi(encendida) {
        wifi = encendida
        lanzar("nmcli radio wifi " + (encendida ? "on" : "off"))
    }

    Process {
        id: leerWifi
        command: ["nmcli", "radio", "wifi"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.wifi = text.trim() === "enabled" }
    }
    Timer { interval: 10000; running: true; repeat: true; onTriggered: leerWifi.running = true }

    // ¿La conexión principal es por cable? (primera ruta por defecto = menor métrica)
    Process {
        id: leerEthernet
        command: ["sh", "-c", "ip -4 route show default | head -1 | awk '{for(i=1;i<NF;i++) if($i==\"dev\") print $(i+1)}'"]
        running: true
        stdout: StdioCollector { onStreamFinished: { const d = text.trim(); root.ethernet = d !== "" && !d.startsWith("wl") } }
    }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: leerEthernet.running = true }

    // Captura: cierra el panel, espera a que desaparezca y dispara
    function captura(region) {
        panelAbierto = false
        const f = '"$HOME/Imágenes/Capturas/$(date +%F_%H-%M-%S).png"'
        lanzar("sleep 0.45; f=" + f + "; " +
               (region ? 'grim -g "$(slurp)" "$f"' : 'grim "$f"') +
               ' && wl-copy < "$f" && notify-send -i "$f" "Captura" "Guardada y copiada al portapapeles"')
    }
}
