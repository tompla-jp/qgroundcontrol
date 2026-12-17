import QtQuick
import QtQuick.Controls
import QGroundControl
import QGroundControl.Vehicle
import QGroundControl.FactSystem
import QGroundControl.FlightDisplay
import "Video"

ApplicationWindow {
    id: mainWindow
    visible: true
    title: "QGC Tablet"
    width: Screen.width
    height: Screen.height
    color: "#05090d"
    onClosing: Qt.quit()

    readonly property real unit: Math.max(12, Math.min(width / 65, height / 35, 32))
    readonly property var activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
    readonly property var vehicle: activeVehicle && !activeVehicle.vehicleLinkManager.communicationLost ? activeVehicle : null
    readonly property var positionData: vehicle ? vehicle.localPosition : null
    readonly property var batteries: vehicle ? vehicle.batteries : null
    readonly property var battery: batteries && batteries.count ? batteries.get(0) : null
    readonly property var camera: vehicle && vehicle.cameraManager ? vehicle.cameraManager.currentCameraInstance : null
    readonly property int stamp: vehicle ? vehicle.wifiRSSITimeBootMs : 0
    readonly property real signalDb: vehicle ? vehicle.wifiRSSI : NaN
    readonly property real quality: vehicle && typeof qvioHandler !== "undefined" && qvioHandler ? qvioHandler.quality : NaN
    onStampChanged: freshness.restart()
    onVehicleChanged: freshness.stop()
    Timer { id: freshness; interval: 2000 }

    function percent(v) {
        return isFinite(v) && v >= 0 && v <= 100 ? Math.round(v) + "%" : "—"
    }
    function signalPercent(db) {
        if (!freshness.running || !isFinite(db)) return "—"
        const p = db <= -65 ? (db + 85) * 3 : 60 + (db + 65) * 2
        return percent(Math.max(0, Math.min(100, Math.round(p / 5) * 5)))
    }
    function local(key) {
        const data = positionData
        return data && data.telemetryAvailable && data[key] ? Number(data[key].rawValue) : NaN
    }
    function metric(v, suffix) {
        return isFinite(v) ? v.toFixed(1) + " " + suffix : "—"
    }

    component Reading: Column {
        required property string caption
        required property string reading
        width: telemetry.width / 6
        anchors.verticalCenter: parent.verticalCenter
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: parent.caption
            color: "#a4bfcc"
            font.pixelSize: unit * 0.78
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: parent.reading
            color: "#f6fbff"
            font.pixelSize: unit * 1.2
            font.weight: Font.DemiBold
            minimumPixelSize: 10
            fontSizeMode: Text.HorizontalFit
        }
    }

    Rectangle {
        id: bar
        width: parent.width
        height: unit * 3.8
        color: "#101b24"
        Row {
            id: telemetry
            anchors.fill: parent
            Reading { caption: "バッテリー"; reading: battery ? percent(battery.percentRemaining.rawValue) : "—" }
            Reading { caption: "通信品質"; reading: signalPercent(signalDb) }
            Reading { caption: "QVIO"; reading: percent(quality) }
            Reading { caption: "速度"; reading: metric(Math.hypot(local("vx"), local("vy")), "m/s") }
            Reading { caption: "高度"; reading: metric(-local("z"), "m") }
            Reading { caption: "距離"; reading: metric(Math.hypot(local("x"), local("y")), "m") }
        }
    }

    VideoMain {
        id: video
        anchors.top: bar.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        guideCenterX: Math.max(unit * 5, width * 0.075)
        receiver: videoHandler.mainReceiver
        url: videoHandler.mainUrl
    }
    // The existing native video binder expects a second sink, even without a PiP view.
    FlightDisplayViewGStreamer {
        objectName: "pipVideoSurface"
        visible: false
        width: 1
        height: 1
    }
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: unit * 1.4
        anchors.verticalCenter: video.verticalCenter
        visible: !streamDialog.visible
        width: unit * 4.6
        height: width
        radius: width / 2
        color: "#72000000"
        border.width: 3
        border.color: "white"
        opacity: capture.enabled ? 1 : 0.38
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * (capture.pressed ? 0.65 : 0.79)
            height: width
            radius: width / 2
            color: "white"
        }
        MouseArea {
            id: capture
            anchors.fill: parent
            enabled: !!mainWindow.camera && !cooldown.running
            Accessible.name: "写真を撮影"
            Accessible.role: Accessible.Button
            onClicked: {
                cooldown.start()
                mainWindow.camera.setCameraModePhoto()
                mainWindow.camera.takePhoto()
            }
        }
        Timer { id: cooldown; interval: 600 }
    }

    Button {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: unit
        text: "映像接続"
        font.pixelSize: unit
        width: unit * 7
        height: unit * 3
        contentItem: Text {
            text: parent.text
            font: parent.font
            color: "white"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: unit * 0.6
            color: parent.down ? "#255065" : "#d81b2c39"
            border.color: "#647f90"
        }
        onClicked: {
            streamUrl.text = videoHandler.mainUrl
            streamDialog.open()
        }
    }

    Dialog {
        id: streamDialog
        title: "映像接続"
        modal: true
        width: Math.min(mainWindow.width * 0.8, unit * 31)
        x: (mainWindow.width - width) / 2
        y: Math.max(unit, (mainWindow.height - height) * 0.32)
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: TextField {
            id: streamUrl
            placeholderText: "rtsp://…"
            font.pixelSize: unit
            inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoPredictiveText
            selectByMouse: true
        }
        onAccepted: {
            const nextUrl = streamUrl.text.trim()
            if (!nextUrl) return
            if (nextUrl === videoHandler.mainUrl) videoHandler.restartMainStream()
            else videoHandler.mainUrl = nextUrl
        }
    }
}
