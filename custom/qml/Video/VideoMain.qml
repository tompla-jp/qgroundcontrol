import QtQuick
import QGroundControl.FlightDisplay
import QGroundControl.Controls
import QGroundControl.ScreenTools
import QtQuick.Controls

Item {
    id: root
    property string url: ""
    property string label: ""
    property var receiver: null
    property alias surfaceItem: videoSurface
    readonly property bool _hasHandler: typeof videoHandler !== "undefined" && videoHandler !== null
    readonly property bool _displaySwapped: _hasHandler ? videoHandler.displaySwapped : false
    readonly property bool _streaming: _hasHandler ? (_displaySwapped ? videoHandler.subStreaming : videoHandler.mainStreaming) : false
    readonly property bool _hasUrl: url && url.length > 0
    readonly property int _retryDelayMinMs: 10000
    readonly property int _retryDelayMaxMs: 30000
    property int _retryDelayMs: _retryDelayMinMs
    // Crosshair → off → thirds → thirds with diagonals
    property int guideStep: 0
    required property real guideCenterX

    on_StreamingChanged: {
        if (_streaming) {
            _retryDelayMs = _retryDelayMinMs
        }
    }

    on_HasUrlChanged: _retryDelayMs = _retryDelayMinMs

    FlightDisplayViewGStreamer {
        id: videoSurface
        objectName: "mainVideoSurface"
        anchors.fill: parent
        receiver: root.receiver
    }

    Item {
        id: crosshairOverlay
        anchors.centerIn: parent
        width: ScreenTools.defaultFontPixelHeight * 2.7
        height: width
        visible: root._streaming && root.guideStep === 0

        readonly property real _armThickness: Math.max(2, ScreenTools.defaultFontPixelWidth * 0.28)
        readonly property real _armLength: width * 0.36
        readonly property real _centerGap: width * 0.14
        readonly property color _strokeColor: "#f7f7f7"
        readonly property color _shadowColor: "#66000000"

        Rectangle {
            width: parent._armLength
            height: parent._armThickness
            radius: height / 2
            color: parent._shadowColor
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.horizontalCenter
            anchors.rightMargin: parent._centerGap / 2 - 1
            anchors.verticalCenterOffset: 1
        }
        Rectangle {
            width: parent._armLength
            height: parent._armThickness
            radius: height / 2
            color: parent._strokeColor
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.horizontalCenter
            anchors.rightMargin: parent._centerGap / 2
        }

        Rectangle {
            width: parent._armLength
            height: parent._armThickness
            radius: height / 2
            color: parent._shadowColor
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.horizontalCenter
            anchors.leftMargin: parent._centerGap / 2 + 1
            anchors.verticalCenterOffset: 1
        }
        Rectangle {
            width: parent._armLength
            height: parent._armThickness
            radius: height / 2
            color: parent._strokeColor
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.horizontalCenter
            anchors.leftMargin: parent._centerGap / 2
        }

        Rectangle {
            width: parent._armThickness
            height: parent._armLength
            radius: width / 2
            color: parent._shadowColor
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.verticalCenter
            anchors.bottomMargin: parent._centerGap / 2 - 1
            anchors.horizontalCenterOffset: 1
        }
        Rectangle {
            width: parent._armThickness
            height: parent._armLength
            radius: width / 2
            color: parent._strokeColor
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.verticalCenter
            anchors.bottomMargin: parent._centerGap / 2
        }

        Rectangle {
            width: parent._armThickness
            height: parent._armLength
            radius: width / 2
            color: parent._shadowColor
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.verticalCenter
            anchors.topMargin: parent._centerGap / 2 + 1
            anchors.horizontalCenterOffset: 1
        }
        Rectangle {
            width: parent._armThickness
            height: parent._armLength
            radius: width / 2
            color: parent._strokeColor
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.verticalCenter
            anchors.topMargin: parent._centerGap / 2
        }
    }

    Item {
        id: gridOverlay
        readonly property bool hasSize: videoSurface.implicitWidth > 0 && videoSurface.implicitHeight > 0
        readonly property real aspect: hasSize ? videoSurface.implicitWidth / videoSurface.implicitHeight : 1
        readonly property bool fitVideo: hasSize && videoSurface.forceAspectRatio
        width: fitVideo ? Math.floor(Math.min(parent.width, parent.height * aspect)) : parent.width
        height: fitVideo ? Math.floor(Math.min(parent.height, parent.width / aspect)) : parent.height
        x: Math.floor((parent.width - width) / 2)
        y: Math.floor((parent.height - height) / 2)
        clip: true
        visible: root.guideStep >= 2 && hasSize

        component GuideLine: Rectangle {
            color: "#b3ffffff"
            Rectangle {
                anchors.fill: parent
                transform: Translate { x: 1; y: 1 }
                color: "#66000000"
                z: -1
            }
        }

        Repeater {
            model: 4
            delegate: GuideLine {
                required property int index
                readonly property bool vertical: index < 2
                readonly property real fraction: (index % 2 + 1) / 3
                width: vertical ? 2 : parent.width
                height: vertical ? parent.height : 2
                x: vertical ? Math.round(parent.width * fraction - width / 2) : 0
                y: vertical ? 0 : Math.round(parent.height * fraction - height / 2)
            }
        }

        // Rotate about the exact center of the fitted video, including odd-sized frames.
        Repeater {
            model: root.guideStep === 3 ? 2 : 0
            delegate: GuideLine {
                required property int index
                x: (parent.width - width) / 2
                y: (parent.height - height) / 2
                width: Math.hypot(parent.width, parent.height)
                height: 2
                rotation: (index === 0 ? 1 : -1) * Math.atan2(parent.height, parent.width) * 180 / Math.PI
                antialiasing: true
            }
        }
    }

    // 映像が未受信時の待機メッセージ（やや上寄せ）
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -parent.height * 0.18
        visible: !_streaming
        spacing: 6

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#00000080"
            radius: 6
            border.color: "#444"
            border.width: 1

            QGCLabel {
                id: waitLabel
                text: qsTr("映像待機中")
                color: "#ffffff"
                font.pointSize: ScreenTools.defaultFontPointSize
                horizontalAlignment: Text.AlignHCenter
                anchors.centerIn: parent
            }

            implicitWidth: waitLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 2
            implicitHeight: waitLabel.implicitHeight + ScreenTools.defaultFontPixelHeight
        }
    }

    // ストリームが落ちている場合の再起動リトライ
    Timer {
        interval: root._retryDelayMs
        running: _hasHandler && _hasUrl && !_streaming
        repeat: true
        onTriggered: {
            if (_hasHandler) {
                if (_displaySwapped) {
                    videoHandler.restartSubStream()
                } else {
                    videoHandler.restartMainStream()
                }
            }
            root._retryDelayMs = Math.min(root._retryDelayMaxMs, root._retryDelayMs * 2)
        }
    }

    Rectangle {
        id: guideControl
        x: root.guideCenterX - width / 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: ScreenTools.defaultFontPixelHeight * 0.55
        readonly property real padding: ScreenTools.defaultFontPixelHeight * 0.3
        width: guideRow.width + padding * 2
        height: guideRow.height + padding * 2
        radius: padding
        color: "#80000000"

        Row {
            id: guideRow
            anchors.centerIn: parent
            spacing: guideControl.padding
            QGCLabel {
                anchors.verticalCenter: parent.verticalCenter
                text: "UI"
                color: "white"
            }
            Rectangle {
                width: ScreenTools.defaultFontPixelHeight * 1.95
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: "white"
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.74
                    height: width
                    radius: width / 2
                    color: "white"
                    scale: guideTap.pressed ? 0.82 : 1
                    Behavior on scale { NumberAnimation { duration: 70 } }
                }
            }
        }
        MouseArea {
            id: guideTap
            anchors.fill: parent
            onClicked: root.guideStep = (root.guideStep + 1) % 4
        }
    }

    Rectangle {
        anchors.left: guideControl.right
        anchors.bottom: parent.bottom
        anchors.margins: 8
        radius: 4
        color: "#000000"
        opacity: 0.55

        Row {
            spacing: 6
            anchors.margins: 6
            anchors.fill: parent
            QGCLabel {
                text: label.length ? label : qsTr("Main")
                color: "#ffffff"
            }
            QGCLabel {
                text: url
                color: "#b0bec5"
            }
        }
    }
}
