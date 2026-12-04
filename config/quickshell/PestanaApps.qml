// Pestaña "Apps" del panel inferior (primera pestaña; SUPER solo o SUPER+C).
//  - Izquierda: favoritas en grande.  Derecha: buscador + todas las apps en cuadrícula.
//  - Al escribir, la cuadrícula se filtra (búsqueda aproximada; las que más abres, primero).
//    Una cuenta (2*15+3) muestra el resultado; Enter lo copia.
//  - Teclas: escribir busca · flechas se mueven · Enter abre · Esc borra / cierra.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

RowLayout {
    id: pa
    spacing: 12

    // Favoritas: nombre del .desktop sin la extensión (las mismas que el panel lateral)
    readonly property var favoritas: ["kitty", "thunar", "firefox-bin", "com.spotify.Client", "com.valvesoftware.Steam", "com.discordapp.Discord", "virtualbox", "ajustes"]

    property bool activa: false        // la pestaña se ve (la pone PanelInferior)
    property int sel: 0
    property string consulta: ""
    readonly property bool buscando: consulta.trim() !== ""
    property var usos: ({})

    // Al mostrarse: limpiar búsqueda, foco al buscador y animar la entrada
    onActivaChanged: if (activa) {
        buscador.text = ""
        sel = 0
        rejilla.positionViewAtBeginning()
        buscador.forceActiveFocus()
        entrada = 0; animEntrada.restart()
    }
    property real entrada: 1
    NumberAnimation { id: animEntrada; target: pa; property: "entrada"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }

    // ================= Recuento de uso =================
    FileView {
        id: ficheroUsos
        path: Quickshell.env("HOME") + "/.local/state/menu-apps-usos.json"
        printErrors: false
        onLoaded: { try { pa.usos = JSON.parse(text()) } catch (e) { pa.usos = {} } }
    }
    function contarUso(id) {
        const u = Object.assign({}, usos)
        u[id] = (u[id] ?? 0) + 1
        usos = u
        Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.local/state"])
        ficheroUsos.setText(JSON.stringify(u))
    }

    // ================= Datos =================
    readonly property var apps: DesktopEntries.applications.values
        .filter(a => !a.noDisplay)
        .sort((x, y) => x.name.localeCompare(y.name))
    readonly property var fijadas: favoritas.map(id => apps.find(a => a.id === id)).filter(a => a)

    function puntuar(texto, q) {
        const t = (texto ?? "").toLowerCase()
        if (t.startsWith(q)) return 100
        if (t.split(/[\s\-_.]+/).some(p => p.startsWith(q))) return 80
        if (t.includes(q)) return 60
        let i = 0
        for (const ch of t) if (ch === q[i]) i++
        return i === q.length ? 30 : 0
    }
    function calcular(q) {
        if (!/^[0-9+\-*/().,%^\s]+$/.test(q) || !/[0-9]/.test(q) || !/[+\-*/%^]/.test(q)) return null
        try {
            const v = Function('"use strict"; return (' + q.replace(/,/g, ".").replace(/\^/g, "**") + ")")()
            return (typeof v === "number" && isFinite(v)) ? Math.round(v * 1e10) / 1e10 : null
        } catch (e) { return null }
    }
    readonly property var resultadoCalc: buscando ? calcular(consulta.trim()) : null

    // Lo que enseña la cuadrícula de la derecha
    readonly property var lista: {
        const q = consulta.trim().toLowerCase()
        if (q === "") return apps
        const enc = []
        for (const a of apps) {
            const p = Math.max(puntuar(a.name, q), 0.8 * puntuar(a.genericName, q),
                               0.7 * puntuar((a.keywords ?? []).join(" "), q), 0.5 * puntuar(a.comment, q))
            if (p > 0) enc.push({ a: a, p: p + Math.min(25, 4 * (usos[a.id] ?? 0)) })
        }
        enc.sort((x, y) => y.p - x.p || x.a.name.localeCompare(y.a.name))
        return enc.map(e => e.a)
    }

    function lanzar(app) {
        if (!app) return
        contarUso(app.id)
        app.execute()
        Estado.inferior = false
    }
    function intro() {
        if (resultadoCalc !== null) {
            Quickshell.execDetached(["wl-copy", String(resultadoCalc)])
            Estado.inferior = false
            return
        }
        lanzar(lista[sel])
    }
    function mover(d) {
        if (lista.length === 0) return
        sel = Math.max(0, Math.min(lista.length - 1, sel + d))
        rejilla.positionViewAtIndex(sel, GridView.Contain)
    }

    // ================= Izquierda: fijadas =================
    Rectangle {
        Layout.preferredWidth: 300
        Layout.fillHeight: true
        radius: 18
        color: Tema.tarjeta
        border.width: 1; border.color: Tema.borde

        Text {
            id: tituloFijadas
            x: 16; y: 14
            text: "FIJADAS"
            color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1
        }
        Grid {
            id: gridFijadas
            anchors { top: tituloFijadas.bottom; topMargin: 10; bottom: parent.bottom; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
            columns: 4
            readonly property real cw: (parent.width - 20) / 4
            readonly property real ch: height / 2
            Repeater {
                model: pa.fijadas
                Item {
                    id: fav
                    required property var modelData
                    required property int index
                    width: gridFijadas.cw; height: gridFijadas.ch

                    // entrada en cascada al abrir la pestaña
                    readonly property real e: Math.max(0, Math.min(1, pa.entrada * 2.2 - index * 0.12))
                    opacity: e
                    transform: Translate { y: 18 * (1 - fav.e) }

                    Rectangle {
                        anchors.fill: parent; anchors.margins: 3
                        radius: 14
                        color: zonaFav.containsMouse ? Tema.tarjetaHover : "transparent"
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }
                    Column {
                        anchors.centerIn: parent
                        spacing: 7
                        IconImage {
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitSize: 40
                            source: Quickshell.iconPath(fav.modelData.icon, "application-x-executable")
                            scale: zonaFav.pressed ? 0.9 : zonaFav.containsMouse ? 1.15 : 1
                            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                        }
                        Text {
                            width: gridFijadas.cw - 8
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: fav.modelData.name
                            color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 10
                        }
                    }
                    MouseArea { id: zonaFav; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pa.lanzar(fav.modelData) }
                }
            }
        }
    }

    // ================= Derecha: buscador + todas =================
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 18
        color: Tema.tarjeta
        border.width: 1; border.color: Tema.borde

        // ---------- Buscador ----------
        Rectangle {
            id: barra
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            height: 40
            radius: 14
            color: Qt.rgba(1, 1, 1, 0.07)
            border.width: 1
            border.color: buscador.activeFocus ? Qt.rgba(1, 1, 1, 0.3) : Tema.borde
            Behavior on border.color { ColorAnimation { duration: 200 } }

            Icono { id: lupa; x: 14; anchors.verticalCenter: parent.verticalCenter; text: ""; tam: 13; color: Tema.tenue }
            Text {
                anchors { left: lupa.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                visible: buscador.text === ""
                text: "Buscar apps o calcular…  (" + pa.apps.length + " apps)"
                color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 13
            }
            TextInput {
                id: buscador
                anchors { left: lupa.right; leftMargin: 10; right: calc.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                color: Tema.texto; font.family: Tema.fuente; font.pixelSize: 14
                selectionColor: Qt.rgba(1, 1, 1, 0.25)
                clip: true
                onTextChanged: { pa.consulta = text; pa.sel = 0; rejilla.positionViewAtBeginning() }
                Keys.onPressed: ev => {
                    const cols = Math.max(1, Math.floor(rejilla.width / rejilla.cellWidth))
                    switch (ev.key) {
                    case Qt.Key_Escape: if (text !== "") text = ""; else Estado.inferior = false; break
                    case Qt.Key_Return: case Qt.Key_Enter: pa.intro(); break
                    case Qt.Key_Down: pa.mover(cols); break
                    case Qt.Key_Up: pa.mover(-cols); break
                    case Qt.Key_Right: pa.mover(1); break
                    case Qt.Key_Left: pa.mover(-1); break
                    default: return
                    }
                    ev.accepted = true
                }
            }
            // resultado de la calculadora
            Rectangle {
                id: calc
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                height: 28; radius: 10
                width: pa.resultadoCalc !== null ? textoCalc.implicitWidth + 24 : 0
                visible: width > 0
                color: Tema.activo
                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                clip: true
                Text {
                    id: textoCalc
                    anchors.centerIn: parent
                    text: "= " + (pa.resultadoCalc ?? "") + "   ⏎ copiar"
                    color: Tema.textoActivo; font.family: Tema.fuente; font.pixelSize: 12; font.bold: true
                }
            }
        }

        // ---------- Cuadrícula ----------
        GridView {
            id: rejilla
            anchors { top: barra.bottom; topMargin: 8; bottom: parent.bottom; bottomMargin: 8; left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8 }
            readonly property int columnas: Math.max(1, Math.floor(width / 92))
            cellWidth: width / columnas
            cellHeight: 82
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: pa.lista
            currentIndex: pa.sel
            opacity: pa.entrada
            transform: Translate { y: 14 * (1 - pa.entrada) }

            delegate: Item {
                id: casilla
                required property var modelData
                required property int index
                readonly property bool elegida: index === pa.sel
                width: rejilla.cellWidth; height: rejilla.cellHeight

                Rectangle {
                    anchors.fill: parent; anchors.margins: 3
                    radius: 14
                    color: casilla.elegida ? Tema.tarjetaHover : (zona.containsMouse ? Tema.tarjeta : "transparent")
                    border.width: 1
                    border.color: casilla.elegida ? Qt.rgba(1, 1, 1, 0.28) : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    IconImage {
                        anchors.horizontalCenter: parent.horizontalCenter
                        implicitSize: 34
                        source: Quickshell.iconPath(casilla.modelData.icon, "application-x-executable")
                        scale: casilla.elegida ? 1.12 : 1
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                    }
                    Text {
                        width: rejilla.cellWidth - 10
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: casilla.modelData.name
                        color: casilla.elegida ? Tema.texto : Tema.tenue
                        font.family: Tema.fuente; font.pixelSize: 10
                    }
                }
                MouseArea {
                    id: zona
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: pa.sel = casilla.index
                    onClicked: pa.lanzar(casilla.modelData)
                }
            }

            Text {
                anchors.centerIn: parent
                visible: pa.lista.length === 0 && pa.resultadoCalc === null
                text: "Nada encontrado para «" + pa.consulta.trim() + "»"
                color: Tema.tenue; font.family: Tema.fuente; font.pixelSize: 13
            }
        }
    }
}
