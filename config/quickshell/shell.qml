//@ pragma UseQApplication
// Escritorio hecho con Quickshell: barra, panel lateral y menú de apagado.
// Abrir/cerrar el panel desde fuera:  qs ipc call panel toggle
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens
        Barra {}
    }
    Variants {
        model: Quickshell.screens
        Escritorio {}
    }

    Panel {}
    Dashboard { id: dashboardVentana }
    PanelInferior { dash: dashboardVentana }
    MenuApagar {}
    Bloqueo {}
    Aviso {}
    Ventanas { id: vistaVentanas }   // SUPER+TAB
    AltTab { id: altTab }            // ALT+TAB
    LazyLoader { active: Estado.ajustes; Ajustes {} }

    IpcHandler {
        target: "panel"
        function toggle(): void { Estado.alternarPanel() }
        function abrir(): void  { Estado.menuApagar = false; Estado.panelAbierto = true }
        function cerrar(): void { Estado.panelAbierto = false }
    }
    IpcHandler {
        target: "dashboard"
        function toggle(): void { Estado.alternarDashboard() }
    }
    IpcHandler {
        target: "ajustes"
        function abrir(): void { Estado.abrirAjustes() }
        function seccion(n: int): void { Estado.abrirAjustes(n) }
    }
    IpcHandler {
        target: "inferior"
        function toggle(): void { Estado.alternarInferior() }
        function pestana(n: int): void { Estado.pestanaInferior = n; Estado.menuApagar = false; Estado.panelAbierto = false; Estado.dashboard = false; Estado.inferior = true }
    }
    IpcHandler {
        target: "escritorio"
        function toggle(): void { Estado.widgets = !Estado.widgets }
    }
    IpcHandler {
        target: "ventanas"
        function toggle(): void { vistaVentanas.alternar() }
        function elegir(): void { vistaVentanas.elegir() }   // = Enter
    }
    IpcHandler {
        target: "alttab"
        function siguiente(n: real): void { altTab.siguiente(n) }
        function anterior(n: real): void { altTab.anterior(n) }
        function soltar(n: real): void { altTab.soltar(n) }
    }
    IpcHandler {
        target: "apagar"
        function toggle(): void { Estado.panelAbierto = false; Estado.menuApagar = !Estado.menuApagar }
    }
}
