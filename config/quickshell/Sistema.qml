// Uso del sistema compartido (CPU, GPU, RAM, temperatura, disco), cada 2 s.
// Lo usan los widgets del escritorio.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: s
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
        id: leer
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
                if (s.cpuAnterior) {
                    const dt = total - s.cpuAnterior.total, dl = libre - s.cpuAnterior.libre
                    s.cpu = dt > 0 ? Math.round(100 * (dt - dl) / dt) : 0
                }
                s.cpuAnterior = { total: total, libre: libre }
                const memT = Number(l[1].split(/\s+/)[1]), memL = Number(l[2].split(/\s+/)[1])
                s.ram = Math.round(100 * (memT - memL) / memT)
                s.ramUsadaG = (memT - memL) / 1048576
                s.ramTotalG = memT / 1048576
                const act = Number(l[3]), max = Number(l[4]) || 1
                s.gpuMhz = act
                s.gpu = Math.round(100 * act / max)
                s.temp = Math.round(Number(l[5]) / 1000)
                const seg = Number(l[6])
                const h = Math.floor(seg / 3600), m = Math.floor(seg % 3600 / 60)
                s.encendido = (h > 0 ? h + " h " : "") + m + " min"
                const d = l[7].trim().split(/\s+/).map(Number)
                s.disco = Math.round(100 * d[0] / d[1])
                s.discoTexto = Math.round(d[0] / 1e9) + " / " + Math.round(d[1] / 1e9) + " GB"
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: leer.running = true }
}
