import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Text {
    id: root

    property string iface: ""
    property double lastRx: 0
    property double lastTx: 0
    property double downSpeed: 0
    property double upSpeed: 0

    text: "↓ " + formatSpeed(downSpeed) + "  ↑ " + formatSpeed(upSpeed)
    font.pixelSize: 12
    color: "#ffffff"
    verticalAlignment: Text.AlignVCenter

    function formatSpeed(bytes) {
        if (bytes < 1024)
            return Math.round(bytes) + " B/s"
        if (bytes < 1024 * 1024)
            return (bytes / 1024).toFixed(0) + " KB/s"
        return (bytes / 1024 / 1024).toFixed(1) + " MB/s"
    }

    Process {
        id: ifaceProc
        command: ["bash", "-c", "ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i==\"dev\") print $(i+1)}' | head -1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.iface = text.trim()
                if (root.iface.length > 0)
                    readProc.running = true
            }
        }
    }

    Process {
        id: readProc
        command: ["bash", "-c", root.iface.length > 0 ? "cat /sys/class/net/" + root.iface + "/statistics/rx_bytes /sys/class/net/" + root.iface + "/statistics/tx_bytes 2>/dev/null" : "echo 0; echo 0"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                if (lines.length < 2)
                    return

                const rx = Number(lines[0])
                const tx = Number(lines[1])

                if (root.lastRx > 0 && root.lastTx > 0) {
                    root.downSpeed = Math.max(0, rx - root.lastRx)
                    root.upSpeed = Math.max(0, tx - root.lastTx)
                }

                root.lastRx = rx
                root.lastTx = tx
            }
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (root.iface.length === 0)
                ifaceProc.running = true
            else
                readProc.running = true
        }
    }
}
