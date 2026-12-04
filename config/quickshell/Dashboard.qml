// Dashboard (clic en la hora de la barra o SUPER+D): perfil, tiempo, calendario y sistema
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

PanelWindow {
    id: dash

    property real escondido: Estado.dashboard ? 0 : 1
    Behavior on escondido { NumberAnimation { duration: Tema.animacion; easing.type: Easing.OutCubic } }
    visible: escondido < 1

    anchors.top: true
    margins.top: 46
    implicitWidth: 820
    implicitHeight: 410
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-dashboard"
    WlrLayershell.keyboardFocus: Estado.dashboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [dash]
        active: Estado.dashboard
        onCleared: Estado.dashboard = false
    }

    SystemClock { id: reloj; precision: SystemClock.Seconds }

    // ================= Datos =================
    property int cpu: 0
    property int ram: 0
    property real ramUsadaG: 0
    property real ramTotalG: 0
    property int gpu: 0
    property int gpuMhz: 0
    property int temp: 0
    property int disco: 0
    property string discoTexto: ""
    property string encendido: ""
    property var cpuAnterior: null

    Process {
        id: leerSistema
        command: ["sh", "-c",
            "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; " +
            "cat /sys/class/drm/card0/gt_act_freq_mhz /sys/class/drm/card0/gt_RP0_freq_mhz 2>/dev/null || echo 0; " +
            "cat /sys/class/thermal/thermal_zone*/type | grep -n x86_pkg_temp | cut -d: -f1 | head -1 | " +
            "  { read n; cat /sys/class/thermal/thermal_zone$((n-1))/temp 2>/dev/null || echo 0; }; " +
            "cut -d. -f1 /proc/uptime; df -B1 --output=used,size / | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")
                const n = l[0].split(/\s+/).slice(1).map(Number)
                const total = n.reduce((x, y) => x + y, 0), libre = n[3] + n[4]
                if (dash.cpuAnterior) {
                    const dt = total - dash.cpuAnterior.total, dl = libre - dash.cpuAnterior.libre
                    dash.cpu = dt > 0 ? Math.round(100 * (dt - dl) / dt) : 0
                }
                dash.cpuAnterior = { total: total, libre: libre }
                const memT = Number(l[1].split(/\s+/)[1]), memL = Number(l[2].split(/\s+/)[1])
                dash.ram = Math.round(100 * (memT - memL) / memT)
                dash.ramUsadaG = (memT - memL) / 1048576
                dash.ramTotalG = memT / 1048576
                const act = Number(l[3]), max = Number(l[4]) || 1
                dash.gpuMhz = act
                dash.gpu = Math.round(100 * act / max)
                dash.temp = Math.round(Number(l[5]) / 1000)
                const seg = Number(l[6])
                const h = Math.floor(seg / 3600), m = Math.floor(seg % 3600 / 60)
                dash.encendido = (h > 0 ? h + " h " : "") + m + " min"
                const d = l[7].trim().split(/\s+/).map(Number)
                dash.disco = Math.round(100 * d[0] / d[1])
                dash.discoTexto = Math.round(d[0] / 1e9) + " / " + Math.round(d[1] / 1e9) + " GB"
            }
        }
    }
    Timer { interval: 2000; running: dash.visible; repeat: true; triggeredOnStart: true; onTriggered: leerSistema.running = true }

    // ---- Tiempo (wttr.in, cada 30 min) ----
    property var tiempo: null
    Process {
        id: leerTiempo
        command: ["curl", "-s", "-m", "10", "https://wttr.in/?format=j1&lang=es"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    const c = d.current_condition[0]
                    const hoy = d.weather[0]
                    const horas = []
                    // próximas horas (de 3 en 3) de hoy y mañana
                    const ahora = new Date().getHours()
                    for (const dia of [d.weather[0], d.weather[1]]) {
                        for (const h of dia.hourly) {
                            const hh = Number(h.time) / 100
                            if (dia === d.weather[0] && hh <= ahora) continue
                            if (horas.length < 5) horas.push({ hora: hh, temp: h.tempC, codigo: Number(h.weatherCode) })
                        }
                    }
                    dash.tiempo = {
                        temp: c.temp_C, sensacion: c.FeelsLikeC, codigo: Number(c.weatherCode),
                        desc: (c.lang_es && c.lang_es[0] ? c.lang_es[0].value : c.weatherDesc[0].value),
                        lugar: d.nearest_area[0].areaName[0].value,
                        max: hoy.maxtempC, min: hoy.mintempC, humedad: c.humidity, viento: c.windspeedKmph,
                        horas: horas
                    }
                } catch (e) { console.log("[dashboard] tiempo no disponible:", e) }
            }
        }
    }
    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: leerTiempo.running = true }

    function iconoTiempo(codigo, hora) {
        const noche = hora !== undefined ? (hora >= 21 || hora < 7) : (reloj.date.getHours() >= 21 || reloj.date.getHours() < 7)
        if (codigo === 113) return noche ? "" : ""
        if (codigo === 116) return noche ? "" : ""
        if (codigo === 119 || codigo === 122) return ""
        if ([143, 248, 260].includes(codigo)) return ""
        if ([200, 386, 389, 392, 395].includes(codigo)) return ""
        if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371, 374, 377, 182, 185, 311, 314, 317, 320, 350, 362, 365].includes(codigo)) return ""
        return ""
    }

    // ---- Calendario ----
    property int mesVisto: reloj.date.getMonth()
    property int anioVisto: reloj.date.getFullYear()
    Connections {
        target: Estado
        function onDashboardChanged() {
            if (Estado.dashboard) { dash.mesVisto = reloj.date.getMonth(); dash.anioVisto = reloj.date.getFullYear() }
        }
    }
    function moverMes(d) {
        let m = mesVisto + d, a = anioVisto
        if (m < 0) { m = 11; a-- } else if (m > 11) { m = 0; a++ }
        mesVisto = m; anioVisto = a
    }
    readonly property var diasMes: {
        const primero = new Date(anioVisto, mesVisto, 1)
        const desplaz = (primero.getDay() + 6) % 7          // lunes = 0
        const inicio = new Date(anioVisto, mesVisto, 1 - desplaz)
        const r = []
        for (let i = 0; i < 42; i++) {
            const f = new Date(inicio.getFullYear(), inicio.getMonth(), inicio.getDate() + i)
            r.push({ dia: f.getDate(), delMes: f.getMonth() === mesVisto,
                     hoy: f.toDateString() === reloj.date.toDateString(),
                     finde: i % 7 >= 5 })
        }
        return r
    }

    function mayus(t) { return t.charAt(0).toUpperCase() + t.slice(1) }

    // ================= Diseño =================
    Rectangle {
        id: caja
        anchors.fill: parent
        anchors.topMargin: -dash.escondido * 30
        opacity: 1 - dash.escondido
        radius: 28
        color: Tema.fondo
        border.width: 1
        border.color: Tema.borde
        Keys.onEscapePressed: Estado.dashboard = false
        focus: Estado.dashboard

        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12
            layer.enabled: true
            layer.effect: Sombra {}

            // ---------- Columna 1: perfil + tiempo ----------
            ColumnLayout {
                Layout.preferredWidth: 250
                Layout.maximumWidth: 250
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 12

                Tarjeta {
                    Layout.fillWidth: true
                    relleno: 14
                    RowLayout {
                        width: parent.width
                        spacing: 12
                        ClippingRectangle {
                            implicitWidth: 56; implicitHeight: 56; radius: 28
                            color: "white"
                            Image {
                                anchors.fill: parent
                                source: "file://" + Quickshell.env("HOME") + "/.face"
                                fillMode: Image.PreserveAspectCrop
                                sourceSize: Qt.size(112, 112)
                            }
                        }
                        ColumnLayout {
                            spacing: 3
                            Layout.fillWidth: true
                            Text { text: Tema.nombre; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 16; font.weight: Font.Bold }
                            Text { text: "Gentoo · Hyprland"; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            Row {
                                spacing: 6
                                Icono { text: ""; tam: 10; color: Tema.tenue; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Encendido " + dash.encendido; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            }
                        }
                    }
                }

                Tarjeta {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    relleno: 14
                    ColumnLayout {
                        width: parent.width
                        spacing: 8
                        visible: dash.tiempo !== null
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            Icono {
                                text: dash.tiempo ? dash.iconoTiempo(dash.tiempo.codigo) : ""
                                tam: 34
                            }
                            ColumnLayout {
                                spacing: 0
                                Text { text: dash.tiempo ? dash.tiempo.temp + "°" : ""; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 34; font.weight: Font.Bold }
                                Text { text: dash.tiempo ? "Sensación " + dash.tiempo.sensacion + "°" : ""; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 10 }
                            }
                            Item { Layout.fillWidth: true }
                            ColumnLayout {
                                spacing: 2
                                Text { Layout.alignment: Qt.AlignRight; text: dash.tiempo ? "↑ " + dash.tiempo.max + "°" : ""; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11 }
                                Text { Layout.alignment: Qt.AlignRight; text: dash.tiempo ? "↓ " + dash.tiempo.min + "°" : ""; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            }
                        }
                        Text {
                            Layout.fillWidth: true; elide: Text.ElideRight
                            text: dash.tiempo ? dash.tiempo.desc : ""
                            color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 12; font.weight: Font.Bold
                        }
                        Row {
                            spacing: 6
                            Icono { text: ""; tam: 10; color: Tema.tenue; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: dash.tiempo ? dash.tiempo.lugar : ""; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            Item { width: 6; height: 1 }
                            Icono { text: ""; tam: 10; color: Tema.tenue; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: dash.tiempo ? dash.tiempo.humedad + "%" : ""; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                            Item { width: 6; height: 1 }
                            Icono { text: ""; tam: 10; color: Tema.tenue; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: dash.tiempo ? dash.tiempo.viento + " km/h" : ""; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                        }
                        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Tema.borde }
                        RowLayout {
                            Layout.fillWidth: true
                            Repeater {
                                model: dash.tiempo ? dash.tiempo.horas : []
                                ColumnLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 5
                                    Text { Layout.alignment: Qt.AlignHCenter; text: String(modelData.hora).padStart(2, "0") + "h"; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 10 }
                                    Icono { Layout.alignment: Qt.AlignHCenter; text: dash.iconoTiempo(modelData.codigo, modelData.hora); tam: 13 }
                                    Text { Layout.alignment: Qt.AlignHCenter; text: modelData.temp + "°"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                                }
                            }
                        }
                    }
                    Text {
                        visible: dash.tiempo === null
                        text: "Cargando el tiempo…"
                        color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 12
                    }
                }
            }

            // ---------- Columna 2: hora + calendario ----------
            Tarjeta {
                Layout.preferredWidth: 270
                Layout.maximumWidth: 270
                Layout.fillHeight: true
                relleno: 14
                ColumnLayout {
                    width: parent.width
                    spacing: 6

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(reloj.date, "HH:mm")
                        color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 42; font.weight: Font.ExtraBold
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: dash.mayus(reloj.date.toLocaleDateString(Qt.locale("es_ES"), "dddd, d 'de' MMMM"))
                        color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11
                    }
                    Item { implicitHeight: 4 }
                    RowLayout {
                        Layout.fillWidth: true
                        Boton { implicitWidth: 28; implicitHeight: 28; color: "transparent"; icono: ""; tamIcono: 10; onPulsado: dash.moverMes(-1) }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: dash.mayus(Qt.locale("es_ES").standaloneMonthName(dash.mesVisto)) + " " + dash.anioVisto
                            color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { dash.mesVisto = reloj.date.getMonth(); dash.anioVisto = reloj.date.getFullYear() } }
                        }
                        Item { Layout.fillWidth: true }
                        Boton { implicitWidth: 28; implicitHeight: 28; color: "transparent"; icono: ""; tamIcono: 10; onPulsado: dash.moverMes(1) }
                    }
                    Grid {
                        Layout.alignment: Qt.AlignHCenter
                        columns: 7
                        columnSpacing: 2; rowSpacing: 1
                        Repeater {
                            model: ["L", "M", "X", "J", "V", "S", "D"]
                            Text {
                                required property var modelData
                                width: 32; height: 22
                                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                text: modelData; color: Tema.tenue
                                font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold
                            }
                        }
                        Repeater {
                            model: dash.diasMes
                            Rectangle {
                                required property var modelData
                                width: 32; height: 28; radius: 14
                                color: modelData.hoy ? Tema.activo : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.dia
                                    color: modelData.hoy ? Tema.textoActivo : (modelData.delMes ? (modelData.finde ? Tema.tenue : Tema.texto) : Qt.rgba(1, 1, 1, 0.2))
                                    font.family: Tema.fuente; font.pixelSize: 12; font.weight: modelData.hoy ? Font.Bold : Font.Normal
                                }
                            }
                        }
                    }
                }
            }

            // ---------- Columna 3: sistema ----------
            Tarjeta {
                Layout.fillWidth: true
                Layout.fillHeight: true
                relleno: 14
                ColumnLayout {
                    width: parent.width
                    spacing: 10
                    Text { text: "Sistema"; color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 13; font.weight: Font.Bold }
                    GridLayout {
                        Layout.alignment: Qt.AlignHCenter
                        columns: 2
                        columnSpacing: 22; rowSpacing: 6
                        Anillo { valor: dash.cpu; etiqueta: "CPU"; icono: "" }
                        Anillo { valor: dash.gpu; etiqueta: "GPU"; icono: ""; texto: dash.gpuMhz > 0 ? dash.gpu + "%" : "reposo" }
                        Anillo { valor: dash.ram; etiqueta: "RAM " + dash.ramUsadaG.toFixed(1) + "G"; icono: "" }
                        Anillo { valor: Math.min(100, dash.temp); etiqueta: "TEMP"; icono: ""; texto: dash.temp + "°" }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5
                        RowLayout {
                            Layout.fillWidth: true
                            Icono { text: ""; tam: 11; color: Tema.tenue }
                            Text { text: "Disco"; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold }
                            Item { Layout.fillWidth: true }
                            Text { text: dash.discoTexto; color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11 }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 6; radius: 3
                            color: Qt.rgba(1, 1, 1, 0.09)
                            Rectangle {
                                width: parent.width * dash.disco / 100; height: parent.height; radius: 3
                                color: Tema.activo
                                Behavior on width { NumberAnimation { duration: 500 } }
                            }
                        }
                    }
                }
            }
        }
    }
}
