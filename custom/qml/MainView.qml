import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Controllers
import QGroundControl.FactControls
import QGroundControl.FactSystem
import QGroundControl.Palette
import QGroundControl.ScreenTools
import QGroundControl.FlightDisplay
import QGroundControl.FlightMap
import QGroundControl.Vehicle
import "HUD"
import "Video"

ApplicationWindow {
    id: mainWindow
    visible: true
    title: QGroundControl.appName
    width: ScreenTools.isMobile ? Screen.width : Math.min(Screen.width, 1280)
    height: ScreenTools.isMobile ? Screen.height : Math.min(Screen.height, 800)
    onClosing: Qt.quit()

    readonly property var activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
    property bool showCustomSettingsPanel: false
    property bool showPipUrlPanel: false
    readonly property bool _hasVideoHandler: typeof videoHandler !== "undefined" && videoHandler !== null
    readonly property bool _displaySwapped: _hasVideoHandler ? videoHandler.displaySwapped : false
    readonly property bool _pipVisible: _hasVideoHandler && videoHandler.subUrl !== ""
    readonly property real _topHudInset: ScreenTools.isMobile ? ScreenTools.defaultFontPixelHeight * 0.6 : 0
    readonly property real _topHudExtraHeight: ScreenTools.isMobile ? ScreenTools.defaultFontPixelHeight * 0.4 : 0
    readonly property real _topHudHeight: ScreenTools.toolbarHeight + _topHudExtraHeight
    readonly property real _topHudOffset: _topHudInset + _topHudHeight
    readonly property real _topHudSideInset: ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth * 1.2 : 0

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    // Globals used by stock widgets and controllers
    QtObject {
        id: globals
        readonly property var activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
        readonly property real defaultTextHeight: ScreenTools.defaultFontPixelHeight
        readonly property real defaultTextWidth: ScreenTools.defaultFontPixelWidth
        property int validationErrorCount: 0
        property bool commingFromRIDIndicator: false
    }

    function allowViewSwitch() { return true }
    function showIndicatorDrawer(component, indicatorItem) {
        indicatorDrawer.sourceComponent = component
        indicatorDrawer.indicatorItem = indicatorItem
        indicatorDrawer.open()
    }
    function closeIndicatorDrawer() { indicatorDrawer.close() }
    function closeCustomSettingsPanel() {
        showCustomSettingsPanel = false
        showPipUrlPanel = false
    }
    function showToolSelectDialog() {
        if (allowViewSwitch()) {
            showIndicatorDrawer(toolSelectComponent, null)
        }
    }
    function showTool(toolTitle, toolSource, settingsPage) {
        if (!allowViewSwitch()) {
            return
        }
        rootStack.push(toolPageComponent, {
            toolTitle: toolTitle,
            toolSource: toolSource,
            initialSettingsPage: settingsPage ? settingsPage : ""
        })
    }
    function showAnalyzeTool() {
        showTool(qsTr("Analyze Tools"), "qrc:/qml/AnalyzeView.qml")
    }
    function showVehicleConfig() {
        showTool(qsTr("Vehicle Configuration"), "qrc:/qml/SetupView.qml")
    }
    function showSettingsTool(settingsPage) {
        showTool(qsTr("Application Settings"), "qrc:/qml/AppSettings.qml", settingsPage)
    }
    function showPlanView() {
        showTool(qsTr("Plan Flight"), "qrc:/qml/PlanView.qml")
    }

    function showMessageDialog(dialogTitle, dialogText, buttons = Dialog.Ok, acceptFunction = null, closeFunction = null) {
        simpleMessageDialogComponent.createObject(mainWindow, {
            title: dialogTitle,
            text: dialogText,
            buttons: buttons,
            acceptFunction: acceptFunction,
            closeFunction: closeFunction
        }).open()
    }

    function _showMessageDialog(dialogTitle, dialogText) {
        showMessageDialog(dialogTitle, dialogText)
    }

    Component {
        id: simpleMessageDialogComponent

        QGCSimpleMessageDialog {
        }
    }

    function recStatColor(recStatValue) {
        switch (recStatValue) {
        case 0:
            return "#ff4d4f"
        case 1:
        case 2:
        case 9:
        case 10:
            return "#f5c542"
        case 3:
        case 4:
        case 5:
            return "#3bc46b"
        case 6:
        case 7:
        case 8:
            return "#ff4d4f"
        default:
            return "#9aa5b1"
        }
    }
    function recStatDisplayText(recStatValue) {
        switch (recStatValue) {
        case 1:
            return qsTr("ソフトウェアの初期化中です")
        case 2:
            return qsTr("時刻を同期中です")
        case 3:
            return qsTr("録画可能です")
        case 4:
            return qsTr("録画が可能です")
        case 5:
            return qsTr("録画しています")
        case 6:
            return qsTr("空き容量が不足しています")
        case 7:
            return qsTr("ストレージ確認に失敗しました")
        case 8:
            return qsTr("ソフトウェアが停止しています")
        case 9:
            return qsTr("録画準備処理中です")
        case 10:
            return qsTr("録画停止処理中です")
        case 0:
        default:
            return qsTr("録画状態がわかりません")
        }
    }
    function recStatShortText(recStatValue) {
        switch (recStatValue) {
        case 4:
            return qsTr("録画可能")
        case 5:
            return qsTr("録画中")
        case 9:
            return qsTr("録画準備中")
        case 10:
            return qsTr("録画停止中")
        case 6:
        case 7:
        case 8:
            return qsTr("録画不可")
        case 0:
            return qsTr("録画不可")
        case 3:
            return qsTr("録画可能")
        case 1:
        case 2:
        default:
            return qsTr("録画待機")
        }
    }
    function recStatCompactColor(recStatValue) {
        switch (recStatValue) {
        case 9:
        case 10:
            return "#f5c542"
        case 3:
        case 4:
            return "#3bc46b"
        case 5:
            return "#ff4d4f"
        case 0:
        case 1:
        case 2:
        case 6:
        case 7:
        case 8:
        default:
            return "#ffffff"
        }
    }
    function recStatCompactText(recStatValue) {
        switch (recStatValue) {
        case 3:
        case 4:
            return qsTr("録画可能")
        case 5:
            return qsTr("録画中")
        case 9:
            return qsTr("録画準備中")
        case 10:
            return qsTr("録画停止中")
        case 0:
        case 1:
        case 2:
        case 6:
        case 7:
        case 8:
        default:
            return qsTr("録画不可")
        }
    }

    Component {
        id: toolPageComponent
        Rectangle {
            color: qgcPal.window

            property string toolTitle: ""
            property var toolSource
            property string initialSettingsPage: ""

            function _applyInitialSettingsPage() {
                if (initialSettingsPage !== "" && toolLoader.item && toolLoader.item.showSettingsPage) {
                    toolLoader.item.showSettingsPage(initialSettingsPage)
                    initialSettingsPage = ""
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                Rectangle {
                    Layout.fillWidth: true
                    height: ScreenTools.toolbarHeight
                    color: qgcPal.toolbarBackground
                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: ScreenTools.defaultFontPixelWidth
                        spacing: ScreenTools.defaultFontPixelWidth

                        QGCLabel {
                            font.pointSize: ScreenTools.largeFontPointSize
                            text: "<"
                            color: qgcPal.text
                        }

                        QGCLabel {
                            text: qsTr("Exit") + " " + toolTitle
                            font.pointSize: ScreenTools.largeFontPointSize
                            color: qgcPal.text
                        }
                    }
                    QGCMouseArea {
                        anchors.fill: parent
                        onClicked: rootStack.pop()
                    }
                }
                Loader {
                    id: toolLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    source: typeof toolSource === "string" ? toolSource : ""
                    sourceComponent: typeof toolSource === "string" ? null : toolSource
                    onLoaded: _applyInitialSettingsPage()
                }
            }
        }
    }

    Component {
        id: toolSelectComponent

        ToolIndicatorPage {
            id: toolSelectDialog

            property real _toolButtonHeight: ScreenTools.defaultFontPixelHeight * 3
            property real _margins: ScreenTools.defaultFontPixelWidth

            contentComponent: Component {
                ColumnLayout {
                    spacing: ScreenTools.defaultFontPixelWidth

                    SubMenuButton {
                        height: toolSelectDialog._toolButtonHeight
                        Layout.fillWidth: true
                        text: qsTr("Plan Flight")
                        imageResource: "/qmlimages/Plan.svg"
                        onClicked: {
                            if (allowViewSwitch()) {
                                closeIndicatorDrawer()
                                showPlanView()
                            }
                        }
                    }

                    SubMenuButton {
                        height: toolSelectDialog._toolButtonHeight
                        Layout.fillWidth: true
                        text: qsTr("Analyze Tools")
                        imageResource: "/qmlimages/Analyze.svg"
                        onClicked: {
                            if (allowViewSwitch()) {
                                closeIndicatorDrawer()
                                showAnalyzeTool()
                            }
                        }
                    }

                    SubMenuButton {
                        height: toolSelectDialog._toolButtonHeight
                        Layout.fillWidth: true
                        text: qsTr("Vehicle Configuration")
                        imageResource: "/qmlimages/Gears.svg"
                        onClicked: {
                            if (allowViewSwitch()) {
                                closeIndicatorDrawer()
                                showVehicleConfig()
                            }
                        }
                    }

                    SubMenuButton {
                        height: toolSelectDialog._toolButtonHeight
                        Layout.fillWidth: true
                        text: qsTr("Application Settings")
                        imageResource: "/res/QGCLogoFull.svg"
                        imageColor: "transparent"
                        onClicked: {
                            if (allowViewSwitch()) {
                                closeIndicatorDrawer()
                                showSettingsTool()
                            }
                        }
                    }

                    SubMenuButton {
                        height: toolSelectDialog._toolButtonHeight
                        Layout.fillWidth: true
                        text: qsTr("映像・通信設定")
                        imageResource: "/qmlimages/camera_video.svg"
                        onClicked: {
                            if (allowViewSwitch()) {
                                closeIndicatorDrawer()
                                mainWindow.showCustomSettingsPanel = true
                            }
                        }
                    }

                    SubMenuButton {
                        height: toolSelectDialog._toolButtonHeight
                        Layout.fillWidth: true
                        text: qsTr("Close %1").arg(QGroundControl.appName)
                        imageResource: "/res/cancel.svg"
                        visible: true
                        onClicked: Qt.quit()
                    }

                    Item { Layout.fillWidth: true; Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 0.5 }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        spacing: 0

                        QGCLabel {
                            text: qsTr("%1 Version").arg(QGroundControl.appName)
                            font.pointSize: ScreenTools.smallFontPointSize
                            wrapMode: QGCLabel.WordWrap
                            Layout.maximumWidth: parent.width
                            Layout.alignment: Qt.AlignHCenter
                            horizontalAlignment: Text.AlignHCenter
                        }
                        QGCLabel {
                            text: QGroundControl.qgcVersion
                            font.pointSize: ScreenTools.smallFontPointSize
                            wrapMode: QGCLabel.WrapAnywhere
                            Layout.maximumWidth: parent.width
                            Layout.alignment: Qt.AlignHCenter
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }
            }
        }
    }

    Popup {
        id: indicatorDrawer
        x: calcXPosition()
        y: _topHudOffset + _margins
        leftInset: 0
        rightInset: 0
        topInset: 0
        bottomInset: 0
        padding: _margins * 2
        visible: false
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        property var sourceComponent
        property var indicatorItem
        property bool _expanded: false
        property real _margins: ScreenTools.defaultFontPixelHeight / 4

        function calcXPosition() {
            if (indicatorItem) {
                var xCenter = indicatorItem.mapToItem(mainWindow.contentItem, indicatorItem.width / 2, 0).x
                return Math.max(_margins, Math.min(xCenter - (contentItem.implicitWidth / 2), mainWindow.contentItem.width - contentItem.implicitWidth - _margins - (indicatorDrawer.padding * 2) - (ScreenTools.defaultFontPixelHeight / 2)))
            } else {
                return _margins
            }
        }

        onOpened: {
            _expanded = false
            indicatorDrawerLoader.sourceComponent = indicatorDrawer.sourceComponent
        }
        onClosed: {
            _expanded = false
            indicatorItem = undefined
            indicatorDrawerLoader.sourceComponent = undefined
        }

        background: Item {
            Rectangle {
                id: backgroundRect
                anchors.fill: parent
                color: qgcPal.window
                radius: indicatorDrawer._margins
                opacity: 0.85
            }

            Rectangle {
                anchors.horizontalCenter: backgroundRect.right
                anchors.verticalCenter: backgroundRect.top
                width: ScreenTools.largeFontPixelHeight
                height: width
                radius: width / 2
                color: qgcPal.button
                border.color: qgcPal.buttonText
                visible: indicatorDrawerLoader.item && indicatorDrawerLoader.item.showExpand && !indicatorDrawer._expanded

                QGCLabel {
                    anchors.centerIn: parent
                    text: ">"
                    color: qgcPal.buttonText
                }

                QGCMouseArea {
                    fillItem: parent
                    onClicked: indicatorDrawer._expanded = true
                }
            }
        }

        contentItem: QGCFlickable {
            id: indicatorDrawerLoaderFlickable
            implicitWidth: Math.min(mainWindow.contentItem.width - (2 * indicatorDrawer._margins) - (indicatorDrawer.padding * 2), indicatorDrawerLoader.width)
            implicitHeight: Math.min(mainWindow.contentItem.height - _topHudOffset - (2 * indicatorDrawer._margins) - (indicatorDrawer.padding * 2), indicatorDrawerLoader.height)
            contentWidth: indicatorDrawerLoader.width
            contentHeight: indicatorDrawerLoader.height

            Loader {
                id: indicatorDrawerLoader

                Binding {
                    target: indicatorDrawerLoader.item
                    property: "expanded"
                    value: indicatorDrawer._expanded
                }

                Binding {
                    target: indicatorDrawerLoader.item
                    property: "drawer"
                    value: indicatorDrawer
                }
            }
        }
    }

    StackView {
        id: rootStack
        anchors.fill: parent
        initialItem: mainPageComponent
    }

    Rectangle {
        id: statusTextOverlay
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: _topHudOffset + ScreenTools.defaultFontPixelHeight * 0.5
        z: 100
        visible: typeof customApp !== "undefined" && customApp.statusOverlayVisible
        color: Qt.rgba(0.84, 0, 0, 0.55)
        radius: 0
        width: Math.min(parent.width * 0.53, Math.max(ScreenTools.defaultFontPixelWidth * 32, statusTextOverlayLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 3))
        height: statusTextOverlayLabel.implicitHeight + ScreenTools.defaultFontPixelHeight

        QGCLabel {
            id: statusTextOverlayLabel
            anchors.centerIn: parent
            width: parent.width - ScreenTools.defaultFontPixelWidth * 2
            text: typeof customApp !== "undefined" ? customApp.statusOverlayMessage : ""
            color: "#ffffff"
            font.pixelSize: ScreenTools.defaultFontPixelHeight * 1.08
            font.bold: true
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WrapAnywhere
        }
    }

    Component {
        id: mainPageComponent
        Rectangle {
            color: qgcPal.window

            property bool _videoSurfacesBound: false
            // Dimensions are in Qt logical pixels. Keep space for the camera controls above PiP.
            readonly property real _hudUnit: Math.min(ScreenTools.defaultFontPixelHeight, mainVideo.height / 22)
            readonly property real _hudEdgeInset: Math.round(_hudUnit * 1.1)
            readonly property real _hudGap: Math.round(_hudUnit * 0.6)
            readonly property real _footerHeight: ScreenTools.defaultFontPixelHeight * 2.6
            readonly property real _cameraHeight: cameraStorageBadge.visible ? cameraStorageBadge.height * cameraStorageBadge.scale : 0
            readonly property real _pipMaxHeight: Math.max(0, Math.min(mainVideo.height * 0.36,
                mainVideo.height - _cameraHeight - 2 * _hudEdgeInset - _hudGap))
            readonly property real _pipWidth: Math.max(0, Math.min(width * 0.24, (_pipMaxHeight - pipVideo.footerHeight) * 4 / 3))
            readonly property real _pipHeight: _pipWidth * 3 / 4 + pipVideo.footerHeight

            function _tryBindVideoSurfaces() {
                if (_videoSurfacesBound || !_hasVideoHandler || !mainVideo || !pipVideo) {
                    return
                }
                if (!mainVideo.surfaceItem || !mainVideo.surfaceItem.window) {
                    videoBindRetry.start()
                    return
                }
                videoHandler.bindSurfaces(mainVideo.surfaceItem, pipVideo.surfaceItem)
                _videoSurfacesBound = true
            }

            Component.onCompleted: _tryBindVideoSurfaces()

            Timer {
                id: videoBindRetry
                interval: 200
                repeat: false
                onTriggered: _tryBindVideoSurfaces()
            }

            Connections {
                target: mainVideo ? mainVideo.surfaceItem : null
                function onWindowChanged() { _tryBindVideoSurfaces() }
            }

            Connections {
                target: pipVideo ? pipVideo.surfaceItem : null
                function onWindowChanged() { _tryBindVideoSurfaces() }
            }

                // Top HUD / toolbar (fixed height)
                Item {
                    id: topHUD
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: _topHudInset
                    height: _topHudHeight
                    z: 15

                    FlyViewToolBar {
                        id: flyToolbar
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        contentLeftMargin: _topHudSideInset
                    }
                }

                // Use a single center and even diameters for both controls. Only scale the disc.
                Component {
                    id: roundButtonFace
                    Rectangle {
                        implicitWidth: Math.round(ScreenTools.defaultFontPixelHeight) * 2
                        implicitHeight: implicitWidth
                        radius: width / 2
                        color: "#b3000000"
                        border.color: "white"
                        border.width: 2
                        antialiasing: true

                        function pulse() { pressPulse.restart() }

                        Rectangle {
                            id: disc
                            anchors.centerIn: parent
                            anchors.alignWhenCentered: false
                            width: Math.round(parent.width * 0.37) * 2
                            height: width
                            radius: width / 2
                            color: "white"
                            antialiasing: true
                            transformOrigin: Item.Center

                            SequentialAnimation {
                                id: pressPulse
                                NumberAnimation { target: disc; property: "scale"; to: 0.82; duration: 70; easing.type: Easing.OutQuad }
                                PauseAnimation { duration: 40 }
                                NumberAnimation { target: disc; property: "scale"; to: 1; duration: 150; easing.type: Easing.OutQuad }
                            }
                        }
                    }
                }

                // Main video area
                VideoMain {
                    id: mainVideo
                    hudInset: _hudEdgeInset
                    footerClearance: _hudEdgeInset + displayControls.height * displayControls.scale + _hudGap
                    anchors.top: topHUD.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    url: _hasVideoHandler ? (_displaySwapped ? videoHandler.subUrl : videoHandler.mainUrl) : ""
                    receiver: _hasVideoHandler ? (_displaySwapped ? videoHandler.subReceiver : videoHandler.mainReceiver) : null
                    label: _displaySwapped ? qsTr("PiP") : qsTr("Main")
                    z: 0
                }

                // HUD overlay layer on top of video
                Item {
                    id: hudLayer
                    anchors.fill: mainVideo
                    z: 10

                    readonly property real footerRight: _pipVisible ? pipVideo.x : width - _hudEdgeInset
                    readonly property real footerCenter: _hudEdgeInset + infoToggle.height * displayControls.scale / 2

                    Column {
                        id: displayControls
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: _hudEdgeInset
                        spacing: _hudGap
                        width: Math.round(Math.max(ScreenTools.defaultFontPixelHeight * 5.6, cameraStorageBadge.brakeMinimumWidth))
                        transformOrigin: Item.BottomLeft
                        scale: Math.min(1, hudLayer.width * 0.19 / width, hudLayer.height * 0.33 / Math.max(1, height))
                        z: 21

                        component ControlFrame: Rectangle {
                            radius: cameraControlBackground.radius
                            color: cameraControlBackground.color
                            border.color: cameraControlBackground.border.color
                            border.width: cameraControlBackground.border.width
                        }

                        ControlFrame {
                            id: guideControl
                            width: parent.width
                            height: cameraControlBackground.implicitHeight

                            Row {
                                id: guideRow
                                anchors.centerIn: parent
                                spacing: cameraControlRow.spacing
                                QGCLabel {
                                    id: guideLabel
                                    width: ScreenTools.defaultFontPixelHeight * 1.8
                                    anchors.verticalCenter: parent.verticalCenter
                                    horizontalAlignment: Text.AlignHCenter
                                    text: "UI"
                                    color: "white"
                                    font.bold: true
                                    font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.8
                                }
                                Loader {
                                    id: guideButton
                                    sourceComponent: roundButtonFace
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onPressed: guideButton.item.pulse()
                                onClicked: mainVideo.cycleGuide()
                            }
                        }

                        Switch {
                            id: infoToggle
                            width: parent.width
                            height: guideControl.height
                            padding: 0
                            checked: true
                            text: qsTr("情報")
                            onToggled: cameraStorageBadge.recStatusPopupVisible = false
                            background: ControlFrame {}
                            contentItem: QGCLabel {
                                text: infoToggle.text
                                color: guideLabel.color
                                font: guideLabel.font
                                rightPadding: infoToggle.width - 2 * guideRow.x - guideLabel.width
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            indicator: Rectangle {
                                x: guideRow.x + guideButton.x + (guideButton.width - width) / 2
                                y: (infoToggle.height - height) / 2
                                width: Math.round(guideButton.width * 1.15)
                                height: Math.round(guideButton.height * 0.65)
                                radius: height / 2
                                color: infoToggle.checked ? "#27976b" : "#555b61"
                                border.color: "#bbffffff"
                                border.width: 1
                                Rectangle {
                                    x: 2 + infoToggle.visualPosition * (parent.width - parent.height)
                                    y: 2
                                    width: parent.height - 4
                                    height: width
                                    radius: width / 2
                                    color: "white"
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: localPositionBadge
                        anchors.left: parent.left
                        anchors.leftMargin: _hudEdgeInset + displayControls.width * displayControls.scale + _hudGap
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: hudLayer.footerCenter - height / 2
                        visible: infoToggle.checked && !!mainWindow.activeVehicle
                        radius: _hudUnit * 0.42
                        color: Qt.rgba(0, 0, 0, 0.58)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.28)

                        readonly property var _localPosition: mainWindow.activeVehicle ? mainWindow.activeVehicle.localPosition : null
                        readonly property bool _hasLocalPosition: !!_localPosition && _localPosition.telemetryAvailable
                        readonly property real _padding: _hudUnit * 0.55

                        function _factValue(fact) {
                            if (!_hasLocalPosition || !fact) {
                                return NaN
                            }

                            const numeric = Number(fact.value)
                            return isFinite(numeric) ? numeric : NaN
                        }

                        function _formatValue(value, unit) {
                            return isFinite(value) ? value.toFixed(1) + unit : "--"
                        }

                        function _horizontalDistanceValue() {
                            const x = _factValue(_localPosition ? _localPosition.x : null)
                            const y = _factValue(_localPosition ? _localPosition.y : null)
                            return isFinite(x) && isFinite(y) ? Math.sqrt(x * x + y * y) : NaN
                        }

                        function _horizontalSpeedValue() {
                            const vx = _factValue(_localPosition ? _localPosition.vx : null)
                            const vy = _factValue(_localPosition ? _localPosition.vy : null)
                            return isFinite(vx) && isFinite(vy) ? Math.sqrt(vx * vx + vy * vy) : NaN
                        }

                        function _heightValue() {
                            const z = _factValue(_localPosition ? _localPosition.z : null)
                            return isFinite(z) ? -z : NaN
                        }

                        // Keep the figures on the bottom edge, clear of the ToF sensor and PiP.
                        readonly property real availableRight: tofSensor.visible ? tofSensor.x : hudLayer.footerRight
                        width: Math.max(0, Math.min(availableRight - x - _hudGap, localPositionGrid.implicitWidth + 2 * _padding))
                        height: _footerHeight

                        component Reading: QGCLabel {
                            id: reading
                            required property string sample
                            font.pixelSize: Math.round(ScreenTools.defaultFontPixelHeight * 0.8)
                            font.bold: true
                            color: "white"
                            width: Math.ceil(Math.max(implicitWidth, reserved.advanceWidth))
                            TextMetrics {
                                id: reserved
                                font: reading.font
                                text: reading.sample
                            }
                        }

                        Row {
                            id: localPositionGrid
                            anchors.centerIn: parent
                            spacing: _hudUnit * 0.8
                            scale: Math.min(1, (parent.width - 2 * localPositionBadge._padding) / Math.max(1, implicitWidth))

                            Reading {
                                sample: "S: 00.0m/s"
                                text: qsTr("S: %1").arg(localPositionBadge._formatValue(localPositionBadge._horizontalSpeedValue(), "m/s"))
                            }
                            Reading {
                                sample: "D: 000.0m"
                                text: qsTr("D: %1").arg(localPositionBadge._formatValue(localPositionBadge._horizontalDistanceValue(), "m"))
                            }
                            Reading {
                                sample: "H: -00.0m"
                                text: qsTr("H: %1").arg(localPositionBadge._formatValue(localPositionBadge._heightValue(), "m"))
                            }
                            Reading {
                                id: cpuTempBadge
                                visible: !!mainWindow.activeVehicle && mainWindow.activeVehicle.cpuTempAvailable
                                sample: "CPU: 00.0°C"
                                text: qsTr("CPU: %1°C").arg(visible ? Number(mainWindow.activeVehicle.cpuTempCelsius).toFixed(1) : "--")
                            }
                        }
                    }

                    // Camera and brake indicators share the same right edge as PiP.
                    Item {
                        id: cameraStorageBadge
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: _hudEdgeInset
                        visible: !!activeCamera
                        transformOrigin: Item.TopRight
                        scale: Math.min(1, hudLayer.height * 0.42 / Math.max(1, height), hudLayer.width * 0.23 / Math.max(1, width))
                        z: 20
                        readonly property var activeVehicle: globals.activeVehicle
                        readonly property var cameraManager: globals.activeVehicle ? globals.activeVehicle.cameraManager : null
                        readonly property var activeCamera: cameraManager ? cameraManager.currentCameraInstance : null
                        property bool recStatusPopupVisible: false
                        readonly property real badgeHorizontalPadding: ScreenTools.defaultFontPixelWidth * 0.9
                        readonly property real cameraIconOffsetX: -ScreenTools.defaultFontPixelWidth * 0.18
                        readonly property real cameraIconOffsetY: 0
                        readonly property real cameraControlExtraWidth: Screen.pixelDensity * 6
                        readonly property real cameraControlExtraHeight: Screen.pixelDensity * 2.5
                        readonly property string brakeParamName: "CP_DIST"
                        readonly property bool brakeParamControllerActive: !!activeVehicle && activeVehicle.parameterManager && activeVehicle.parameterManager.parametersReady
                        readonly property var brakeParamController: brakeParamControllerLoader.item ? brakeParamControllerLoader.item.controller : null
                        property Fact brakeParamFact: brakeParamController && brakeParamController.parameterExists(-1, brakeParamName) ? brakeParamController.getParameterFact(-1, brakeParamName, false) : null
                        readonly property bool brakeParamAvailable: brakeParamFact !== null
                        readonly property bool brakeEnabled: brakeParamAvailable && Number(brakeParamFact.rawValue) >= 0
                        readonly property color brakeActiveBackground: "#f5c84c"
                        readonly property color brakeInactiveBackground: Qt.rgba(0.34, 0.34, 0.34, 0.88)
                        readonly property color brakeActiveTextColor: "#1f1f1f"
                        readonly property color brakeInactiveTextColor: Qt.rgba(255, 255, 255, 0.48)
                        readonly property real brakeMinimumWidth: ScreenTools.defaultFontPixelWidth * 14.4
                        readonly property real brakeInnerMargin: ScreenTools.defaultFontPixelHeight * 0.34
                        readonly property real brakeLabelWidth: Math.max(brakeStatusLabel.implicitWidth, ScreenTools.defaultFontPixelWidth * 3.5)
                        readonly property real badgeWidth: Math.max(
                            storageLabel.implicitWidth + badgeHorizontalPadding * 2 + ScreenTools.defaultFontPixelWidth * 0.3,
                            recStatusColumn.implicitWidth + badgeHorizontalPadding * 2,
                            cameraControlRow.implicitWidth + badgeHorizontalPadding * 2 + cameraControlExtraWidth,
                            brakeMinimumWidth
                        )
                        onActiveCameraChanged: recStatusPopupVisible = false
                        width: badgeWidth
                        height: badgeStack.implicitHeight

                        Loader {
                            id: brakeParamControllerLoader
                            active: cameraStorageBadge.brakeParamControllerActive
                            sourceComponent: brakeParamControllerComponent
                        }

                        Component {
                            id: brakeParamControllerComponent

                            Item {
                                property alias controller: brakeParamController

                                FactPanelController { id: brakeParamController }
                            }
                        }

                        // Keep the shutter fixed when its surrounding readouts are hidden.
                        Item {
                            id: badgeStack
                            anchors.right: parent.right
                            anchors.top: parent.top
                            readonly property real spacing: ScreenTools.defaultFontPixelHeight * 0.3
                            implicitHeight: brakeStatusBackground.y + brakeStatusBackground.height
                            width: cameraStorageBadge.badgeWidth

                            Rectangle {
                                id: storageBadgeBackground
                                visible: infoToggle.checked && !!cameraStorageBadge.activeCamera
                                width: cameraStorageBadge.badgeWidth
                                radius: ScreenTools.defaultFontPixelHeight * 0.45
                                color: Qt.rgba(0, 0, 0, 0.42)
                                border.width: 1
                                border.color: Qt.rgba(255, 255, 255, 0.28)
                                implicitHeight: storageLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.55

                                QGCLabel {
                                    id: storageLabel
                                    anchors.left: parent.left
                                    anchors.leftMargin: cameraStorageBadge.badgeHorizontalPadding
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("空き容量: %1").arg(cameraStorageBadge.activeCamera ? cameraStorageBadge.activeCamera.storageFreeStr : "--")
                                    color: qgcPal.text
                                    font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.72
                                    font.bold: true
                                }
                            }

                            Rectangle {
                                id: recStatusBackground
                                anchors.top: storageBadgeBackground.bottom
                                anchors.topMargin: badgeStack.spacing
                                visible: infoToggle.checked && !!cameraStorageBadge.activeCamera
                                width: cameraStorageBadge.badgeWidth
                                radius: ScreenTools.defaultFontPixelHeight * 0.45
                                color: Qt.rgba(0, 0, 0, 0.42)
                                border.width: 1
                                border.color: Qt.rgba(255, 255, 255, 0.28)
                                readonly property bool isRecording: !!cameraStorageBadge.activeVehicle && cameraStorageBadge.activeVehicle.recStatValue === 5
                                implicitHeight: recStatusColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.55

                                Column {
                                    id: recStatusColumn
                                    anchors.centerIn: parent
                                    spacing: ScreenTools.defaultFontPixelHeight * 0.12

                                    Row {
                                        id: recStatusRow
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        spacing: ScreenTools.defaultFontPixelWidth * 0.45

                                        QGCColoredImage {
                                            id: recStatusIcon
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: ScreenTools.defaultFontPixelHeight * 0.95
                                            height: width
                                            source: "/qmlimages/camera_video.svg"
                                            color: recStatCompactColor(cameraStorageBadge.activeVehicle ? cameraStorageBadge.activeVehicle.recStatValue : 0)
                                        }

                                        QGCLabel {
                                            id: recStatusLabel
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: recStatCompactText(cameraStorageBadge.activeVehicle ? cameraStorageBadge.activeVehicle.recStatValue : 0)
                                            color: recStatCompactColor(cameraStorageBadge.activeVehicle ? cameraStorageBadge.activeVehicle.recStatValue : 0)
                                            font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.72
                                            font.bold: true
                                        }
                                    }

                                    QGCLabel {
                                        id: recStatusElapsedLabel
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        visible: recStatusBackground.isRecording
                                        text: cameraStorageBadge.activeVehicle ? cameraStorageBadge.activeVehicle.recStatRecordingElapsedText : ""
                                        color: "#ff4d4f"
                                        font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.64
                                        font.bold: true
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: cameraStorageBadge.recStatusPopupVisible = !cameraStorageBadge.recStatusPopupVisible
                                }
                            }

                            Rectangle {
                                id: cameraControlBackground
                                anchors.top: recStatusBackground.bottom
                                anchors.topMargin: badgeStack.spacing
                                width: cameraStorageBadge.badgeWidth
                                radius: ScreenTools.defaultFontPixelHeight * 0.45
                                color: Qt.rgba(0, 0, 0, 0.42)
                                border.width: 1
                                border.color: Qt.rgba(255, 255, 255, 0.28)
                                visible: !!cameraStorageBadge.activeCamera && cameraStorageBadge.activeCamera.capturesPhotos
                                implicitHeight: cameraControlRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.45 + cameraStorageBadge.cameraControlExtraHeight

                                Row {
                                    id: cameraControlRow
                                    anchors.centerIn: parent
                                    spacing: ScreenTools.defaultFontPixelWidth * 1.2

                                    Rectangle {
                                        id: cameraIconContainer
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: ScreenTools.defaultFontPixelHeight * 1.45
                                        height: width
                                        radius: ScreenTools.defaultFontPixelHeight * 0.22
                                        color: Qt.rgba(0, 0, 0, 0)

                                        QGCColoredImage {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.horizontalCenterOffset: cameraStorageBadge.cameraIconOffsetX
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.verticalCenterOffset: cameraStorageBadge.cameraIconOffsetY
                                            width: parent.width * 0.74
                                            height: width
                                            source: "/qmlimages/camera_photo.svg"
                                            color: qgcPal.colorGreen
                                        }
                                    }

                                    Loader {
                                        id: shutterButton
                                        anchors.verticalCenter: parent.verticalCenter
                                        sourceComponent: roundButtonFace

                                        MouseArea {
                                            id: shutterButtonMouseArea
                                            anchors.fill: parent
                                            enabled: !!cameraStorageBadge.activeCamera
                                            onPressed: shutterButton.item.pulse()
                                            onClicked: {
                                                cameraStorageBadge.activeCamera.setCameraModePhoto()
                                                if (cameraStorageBadge.activeCamera.photoCaptureStatus === MavlinkCameraControl.PHOTO_CAPTURE_INTERVAL_IN_PROGRESS) {
                                                    cameraStorageBadge.activeCamera.stopTakePhoto()
                                                } else {
                                                    cameraStorageBadge.activeCamera.takePhoto()
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                id: brakeStatusBackground
                                anchors.top: cameraControlBackground.bottom
                                anchors.topMargin: badgeStack.spacing
                                width: cameraStorageBadge.badgeWidth
                                radius: ScreenTools.defaultFontPixelHeight * 0.45
                                color: Qt.rgba(0, 0, 0, 0.42)
                                border.width: 1
                                border.color: Qt.rgba(255, 255, 255, 0.28)
                                visible: infoToggle.checked && cameraControlBackground.visible
                                implicitHeight: storageLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.55

                                QGCLabel {
                                    id: brakeStatusLabel
                                    anchors.left: parent.left
                                    anchors.leftMargin: cameraStorageBadge.badgeHorizontalPadding
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: cameraStorageBadge.brakeLabelWidth
                                    text: qsTr("BRK")
                                    color: qgcPal.text
                                    font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.68
                                    font.bold: true
                                }

                                Item {
                                    id: brakeSegments
                                    anchors.left: brakeStatusLabel.right
                                    anchors.leftMargin: ScreenTools.defaultFontPixelWidth * 0.75
                                    anchors.right: parent.right
                                    anchors.rightMargin: cameraStorageBadge.brakeInnerMargin
                                    anchors.top: parent.top
                                    anchors.topMargin: cameraStorageBadge.brakeInnerMargin
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: cameraStorageBadge.brakeInnerMargin

                                    Rectangle {
                                        id: brakeOnSegment
                                        anchors.left: parent.left
                                        anchors.right: parent.horizontalCenter
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        readonly property bool selected: cameraStorageBadge.brakeParamAvailable && cameraStorageBadge.brakeEnabled
                                        radius: ScreenTools.defaultFontPixelHeight * 0.2
                                        color: selected ? cameraStorageBadge.brakeActiveBackground : cameraStorageBadge.brakeInactiveBackground

                                        QGCLabel {
                                            anchors.centerIn: parent
                                            text: qsTr("ON")
                                            color: brakeOnSegment.selected ? cameraStorageBadge.brakeActiveTextColor : cameraStorageBadge.brakeInactiveTextColor
                                            font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.64
                                            font.bold: brakeOnSegment.selected
                                        }
                                    }

                                    QGCLabel {
                                        id: brakeSeparator
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("｜")
                                        color: Qt.rgba(255, 255, 255, 0.58)
                                        font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.66
                                        font.bold: true
                                        z: 1
                                    }

                                    Rectangle {
                                        id: brakeOffSegment
                                        anchors.left: parent.horizontalCenter
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        readonly property bool selected: cameraStorageBadge.brakeParamAvailable && !cameraStorageBadge.brakeEnabled
                                        radius: ScreenTools.defaultFontPixelHeight * 0.2
                                        color: selected ? cameraStorageBadge.brakeActiveBackground : cameraStorageBadge.brakeInactiveBackground

                                        QGCLabel {
                                            anchors.centerIn: parent
                                            text: qsTr("OFF")
                                            color: brakeOffSegment.selected ? cameraStorageBadge.brakeActiveTextColor : cameraStorageBadge.brakeInactiveTextColor
                                            font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.64
                                            font.bold: brakeOffSegment.selected
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: recStatusPopup
                            z: 21
                            visible: cameraStorageBadge.recStatusPopupVisible
                            x: recStatusBackground.x - width - ScreenTools.defaultFontPixelWidth * 0.6
                            y: Math.max(0, recStatusBackground.y + (recStatusBackground.height - height) / 2)
                            readonly property real horizontalPadding: ScreenTools.defaultFontPixelHeight * 0.38
                            readonly property real verticalPadding: ScreenTools.defaultFontPixelHeight * 0.3
                            width: Math.min(hudLayer.width * 0.34, recStatusPopupText.implicitWidth + horizontalPadding * 2)
                            height: recStatusPopupText.implicitHeight + verticalPadding * 2
                            radius: ScreenTools.defaultFontPixelHeight * 0.45
                            color: Qt.rgba(0, 0, 0, 0.58)
                            border.width: 1
                            border.color: recStatCompactColor(cameraStorageBadge.activeVehicle ? cameraStorageBadge.activeVehicle.recStatValue : 0)

                            QGCLabel {
                                id: recStatusPopupText
                                anchors.centerIn: parent
                                width: parent.width - recStatusPopup.horizontalPadding * 2
                                text: recStatDisplayText(cameraStorageBadge.activeVehicle ? cameraStorageBadge.activeVehicle.recStatValue : 0)
                                color: qgcPal.text
                                font.pixelSize: ScreenTools.defaultFontPixelHeight * 0.82
                                font.bold: true
                                wrapMode: Text.WrapAnywhere
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        z: 19
                        visible: cameraStorageBadge.visible && cameraStorageBadge.recStatusPopupVisible
                        enabled: visible
                        onClicked: cameraStorageBadge.recStatusPopupVisible = false
                    }

                    // ToF distance
                    ToFSensor {
                        id: tofSensor
                        visible: infoToggle.checked && tofHandler && tofHandler.hasDistanceData
                        // Stay centered unless more room is needed for long readings.
                        x: Math.min(hudLayer.footerRight - width - _hudGap, Math.max((parent.width - width) / 2,
                                    localPositionBadge.x + localPositionGrid.implicitWidth + localPositionBadge._padding * 2 + _hudGap))
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: hudLayer.footerCenter - height / 2
                        vehicle: mainWindow.activeVehicle
                    }

                }

                // PiP window
                VideoPiP {
                    id: pipVideo
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: _hudEdgeInset
                    width: _pipWidth
                    height: _pipHeight
                    url: _hasVideoHandler ? (_displaySwapped ? videoHandler.mainUrl : videoHandler.subUrl) : ""
                    receiver: _hasVideoHandler ? (_displaySwapped ? videoHandler.mainReceiver : videoHandler.subReceiver) : null
                    label: _displaySwapped ? qsTr("Main") : qsTr("PiP")
                    z: 5

                    onSwapRequested: customApp.swapCamera()
                }

                MouseArea {
                    anchors.fill: parent
                    visible: showCustomSettingsPanel
                    enabled: visible
                    z: 899
                    onClicked: closeCustomSettingsPanel()
                }

                Item {
                    id: customSettingsContainer
                    anchors.top: topHUD.bottom
                    anchors.topMargin: _hudEdgeInset
                    anchors.left: parent.horizontalCenter
                    anchors.leftMargin: ScreenTools.defaultFontPixelHeight * 1.8
                    anchors.right: parent.right
                    anchors.rightMargin: _hudEdgeInset
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: _hudEdgeInset + (_pipVisible ? _pipHeight + _hudGap :
                                                         (localPositionBadge.visible ? _footerHeight + _hudGap : 0))
                    visible: showCustomSettingsPanel
                    z: 900

                    Rectangle {
                        id: settingsPanel
                        readonly property real panelPadding: ScreenTools.defaultFontPixelHeight * 0.55
                        readonly property real naturalHeight: settingsPanelContent.implicitHeight + 2 * panelPadding
                        // Keep camera controls accessible when there is little space above PiP.
                        readonly property bool besideCamera: cameraStorageBadge.visible &&
                            (_pipVisible || parent.height - _cameraHeight < ScreenTools.defaultFontPixelHeight * 24)
                        anchors.right: parent.right
                        anchors.rightMargin: besideCamera ? cameraStorageBadge.width * cameraStorageBadge.scale + _hudGap : 0
                        anchors.bottom: parent.bottom
                        width: Math.min(ScreenTools.defaultFontPixelWidth * 46, Math.max(0, parent.width - anchors.rightMargin))
                        height: Math.min(naturalHeight, parent.height)
                        radius: 8
                        color: "#202020"
                        border.color: "#4a4a4a"
                        border.width: 1
                        opacity: 0.95
                        z: 999

                        Flickable {
                            id: settingsScroll
                            anchors.fill: parent
                            anchors.margins: settingsPanel.panelPadding
                            contentWidth: width
                            contentHeight: settingsPanelContent.implicitHeight
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true
                            ScrollBar.vertical: ScrollBar {}
                            onVisibleChanged: if (!visible) contentY = 0
                            onContentHeightChanged: returnToBounds()

                            ColumnLayout {
                                id: settingsPanelContent
                                width: settingsScroll.width
                                readonly property real settingsButtonTextPixelSize: Math.min(ScreenTools.defaultFontPixelHeight * 0.85, width / 13)
                                spacing: ScreenTools.defaultFontPixelHeight * 0.35

                                RowLayout {
                                    Layout.fillWidth: true

                                    QGCLabel {
                                        text: qsTr("設定")
                                        color: qgcPal.text
                                        font.bold: true
                                        font.pointSize: ScreenTools.defaultFontPointSize
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Rectangle {
                                        color: "#343434"
                                        radius: 5
                                        border.color: "#5a5a5a"
                                        border.width: 1
                                        Layout.preferredWidth: ScreenTools.defaultFontPixelHeight * 1.75
                                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.75
                                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter

                                        QGCLabel {
                                            anchors.fill: parent
                                            text: qsTr("×")
                                            color: qgcPal.text
                                            font.bold: true
                                            font.pixelSize: ScreenTools.defaultFontPixelHeight * 1.05
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: closeCustomSettingsPanel()
                                        }
                                    }
                                }

                                Rectangle {
                                    color: "#3d3d3d"
                                    height: 1
                                    Layout.fillWidth: true
                                }

                                Rectangle {
                                    color: "#262626"
                                    radius: 6
                                    border.color: "#555555"
                                    border.width: 1
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.max(primaryLinkColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.25,
                                                                     ScreenTools.defaultFontPixelHeight * 4.2)

                                    ColumnLayout {
                                        id: primaryLinkColumn
                                        anchors.fill: parent
                                        anchors.margins: ScreenTools.defaultFontPixelHeight * 0.65
                                        spacing: ScreenTools.defaultFontPixelHeight * 0.25

                                        QGCLabel {
                                            text: qsTr("通信リンク")
                                            color: "#b0bec5"
                                            font.pointSize: ScreenTools.defaultFontPointSize
                                            Layout.fillWidth: true
                                        }

                                        QGCLabel {
                                            text: customApp.primaryLinkEndpoint && customApp.primaryLinkEndpoint.length > 0
                                                  ? customApp.primaryLinkEndpoint
                                                  : qsTr("未接続")
                                            color: customApp.primaryLinkEndpoint && customApp.primaryLinkEndpoint.length > 0
                                                   ? qgcPal.text
                                                   : "#ffcc80"
                                            font.bold: true
                                            font.pointSize: ScreenTools.mediumFontPointSize
                                            wrapMode: QGCLabel.WrapAnywhere
                                            Layout.fillWidth: true
                                        }
                                    }
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: settingsScroll.width < ScreenTools.defaultFontPixelHeight * 19 ? 1 : 2
                                    columnSpacing: ScreenTools.defaultFontPixelWidth

                                    QGCButton {
                                        text: showPipUrlPanel ? qsTr("RTSP設定を閉じる") : qsTr("RTSP設定")
                                        enabled: _hasVideoHandler
                                        Layout.fillWidth: true
                                        onClicked: {
                                            showPipUrlPanel = !showPipUrlPanel
                                            if (showPipUrlPanel && _hasVideoHandler) {
                                                pipUrlInput.text = videoHandler.subUrl
                                            }
                                        }
                                    }

                                    QGCButton {
                                        text: qsTr("PiPをクリア")
                                        visible: _hasVideoHandler && videoHandler.subUrl !== ""
                                        Layout.fillWidth: true
                                        onClicked: {
                                            videoHandler.subUrl = ""
                                            pipUrlInput.text = ""
                                            showPipUrlPanel = false
                                        }
                                    }
                                }

                                ColumnLayout {
                                    visible: showPipUrlPanel
                                    Layout.fillWidth: true
                                    spacing: ScreenTools.defaultFontPixelHeight * 0.45

                                    QGCLabel {
                                        text: qsTr("PiP URL")
                                        color: "#b0bec5"
                                        Layout.fillWidth: true
                                    }

                                    TextField {
                                        id: pipUrlInput
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2.5
                                        text: _hasVideoHandler ? videoHandler.subUrl : ""
                                        placeholderText: qsTr("rtsp://...")
                                        color: qgcPal.text
                                        selectByMouse: true
                                        onAccepted: {
                                            if (_hasVideoHandler) {
                                                videoHandler.subUrl = text
                                                showPipUrlPanel = false
                                            }
                                        }
                                        background: Rectangle {
                                            radius: 6
                                            color: "#222222"
                                            border.color: "#555555"
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: settingsScroll.width < ScreenTools.defaultFontPixelHeight * 12 ? 1 : 2
                                        columnSpacing: ScreenTools.defaultFontPixelWidth

                                        QGCButton {
                                            text: qsTr("適用")
                                            Layout.fillWidth: true
                                            onClicked: {
                                                if (_hasVideoHandler) {
                                                    videoHandler.subUrl = pipUrlInput.text
                                                }
                                                showPipUrlPanel = false
                                            }
                                        }

                                        QGCButton {
                                            text: qsTr("キャンセル")
                                            Layout.fillWidth: true
                                            onClicked: {
                                                if (_hasVideoHandler) {
                                                    pipUrlInput.text = videoHandler.subUrl
                                                }
                                                showPipUrlPanel = false
                                            }
                                        }
                                    }
                                }

                                QGCButton {
                                    text: customApp.safeShutdownPending ? qsTr("確認中...") : qsTr("VOXLをシャットダウン")
                                    enabled: activeVehicle !== null && !customApp.safeShutdownPending
                                    Layout.fillWidth: true
                                    onClicked: {
                                        showMessageDialog(
                                            qsTr("VOXLシャットダウン"),
                                            qsTr("シャットダウンします。飛行中や作業中でないことを確認してください。"),
                                            Dialog.Ok | Dialog.Cancel,
                                            function() { customApp.requestSafeShutdown() }
                                        )
                                    }
                                }

                                Rectangle {
                                    visible: customApp.safeShutdownStatus && customApp.safeShutdownStatus.length > 0
                                    color: "#202020"
                                    radius: 6
                                    border.width: 1
                                    border.color: customApp.safeShutdownStatusError
                                                  ? "#ff8a80"
                                                  : (customApp.safeShutdownPending ? "#ffd166" : "#8bd49c")
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: safeShutdownStatusLabel.implicitHeight + ScreenTools.defaultFontPixelHeight

                                    QGCLabel {
                                        id: safeShutdownStatusLabel
                                        anchors.fill: parent
                                        anchors.margins: ScreenTools.defaultFontPixelHeight * 0.5
                                        text: customApp.safeShutdownStatus
                                        color: customApp.safeShutdownStatusError
                                               ? "#ff8a80"
                                               : (customApp.safeShutdownPending ? "#ffd166" : "#8bd49c")
                                        font.pointSize: ScreenTools.smallFontPointSize
                                        wrapMode: QGCLabel.WordWrap
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }
                    }
                }

            }
        }
    }
