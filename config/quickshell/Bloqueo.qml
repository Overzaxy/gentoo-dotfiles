// Bloqueo de sesión (protocolo seguro de Wayland) + comprobación de contraseña con PAM.
// Bloquear desde fuera:  qs ipc call bloqueo bloquear
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

Scope {
    id: bloqueoRaiz

    property bool bloqueado: false
    property string clave: ""
    property string mensaje: ""
    property bool comprobando: false
    property string fondo: ""       // imagen que awww está mostrando al bloquear
    signal fallo()

    function bloquear() {
        if (bloqueado) return
        mensaje = ""
        clave = ""
        consultaFondo.running = true   // averigua el fondo actual y luego bloquea
    }

    // Pregunta a awww qué fondo hay ahora mismo; bloquea aunque falle.
    Process {
        id: consultaFondo
        command: ["sh", "-c", "awww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1; cat \"$HOME/.cache/fondo-actual\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lineas = text.split("\n").map(l => l.trim()).filter(l => l !== "")
                bloqueoRaiz.fondo = lineas.length ? lineas[0] : ""
                bloqueoRaiz.bloqueado = true
            }
        }
        onExited: if (!bloqueoRaiz.bloqueado) bloqueoRaiz.bloqueado = true
    }

    function probar() {
        console.log("[bloqueo] probar: longitud", clave.length, "comprobando", comprobando)
        if (clave === "" || comprobando) return
        comprobando = true
        mensaje = ""
        const ok = pam.start()
        console.log("[bloqueo] pam.start() =", ok)
        if (!ok) {
            comprobando = false
            mensaje = "Error de PAM (mira qs log)"
            fallo()
        }
    }

    PamContext {
        id: pam
        config: "hyprlock"      // /etc/pam.d/hyprlock (= mismo control que el login)
        onPamMessage: {
            console.log("[bloqueo] PAM dice:", pam.message, "pide respuesta:", pam.responseRequired)
            if (pam.responseRequired) pam.respond(bloqueoRaiz.clave)
        }
        onError: e => console.log("[bloqueo] PAM error", e)
        onCompleted: resultado => {
            console.log("[bloqueo] PAM resultado", resultado)
            bloqueoRaiz.comprobando = false
            if (resultado === PamResult.Success) {
                bloqueoRaiz.clave = ""
                bloqueoRaiz.bloqueado = false
            } else {
                bloqueoRaiz.mensaje = "Contraseña incorrecta"
                bloqueoRaiz.clave = ""
                bloqueoRaiz.fallo()
            }
        }
    }

    // Marcador en /run: si Quickshell se reinicia estando bloqueado, vuelve a bloquear al arrancar
    readonly property string marcador: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-bloqueado"
    onBloqueadoChanged: {
        console.log("[bloqueo] bloqueado =", bloqueado)
        Quickshell.execDetached(["sh", "-c", bloqueado ? "touch \"$1\"" : "rm -f \"$1\"", "sh", marcador])
    }
    Process {
        running: true
        command: ["test", "-e", bloqueoRaiz.marcador]
        onExited: codigo => { if (codigo === 0) { console.log("[bloqueo] estaba bloqueado: vuelvo a bloquear"); bloqueoRaiz.bloquear() } }
    }

    WlSessionLock {
        id: sesion
        locked: bloqueoRaiz.bloqueado
        onLockedChanged: console.log("[bloqueo] locked =", locked)

        WlSessionLockSurface {
            color: "#141416"
            PantallaBloqueo {
                anchors.fill: parent
                control: bloqueoRaiz
            }
        }
    }

    IpcHandler {
        target: "bloqueo"
        function bloquear(): void { bloqueoRaiz.bloquear() }
        function estaBloqueado(): bool { return bloqueoRaiz.bloqueado }
    }
}
