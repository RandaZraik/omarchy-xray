import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui
import "controllers"

Item {
    id: root
    objectName: "xrayOverlay"

    property alias opened: inspection.opened
    property var appLibrary: null
    property var inspectionScreen: null
    property string currentQuery: ""
    property bool browserOpen: true
    property bool windowMode: false
    readonly property bool consoleVisible: inspection.opened && !inspection.capturingPreview
        && !inspection.pickingWindow && !inspection.yieldingFocus
    readonly property var actionShortcuts: ({
        "pause": "Ctrl+P",
        "resume": "Ctrl+P",
        "terminate": "Ctrl+Shift+X"
    })
    readonly property bool dashboardInteractive: inspection.drawer === ""
        && !inspection.pendingAction

    function open(payloadJson) {
        inspectionScreen = focusedScreen();
        browserOpen = true;
        inspection.open(payloadJson);
    }
    function close() { inspection.close(); }

    function toggleWindowMode() {
        windowMode = !windowMode;
    }

    function browse() {
        browserOpen = true;
        Qt.callLater(consoleSurface.focusBrowserSearch);
    }

    function toggleBrowser() {
        if (browserOpen) {
            browserOpen = false;
            return;
        }
        browse();
    }

    function showDetails(domain) {
        if (domain) inspection.showDetails(domain);
    }

    function availableAction(actionIds) {
        if (inspection.offline || inspection.interactionBlocked) return null;
        return (inspection.snapshot.actions || []).find(function(action) {
            return action.available === true && actionIds.indexOf(action.id) >= 0;
        }) || null;
    }

    function requestAvailableAction(actionIds) {
        var action = availableAction(actionIds);
        if (action) inspection.requestAction(action);
    }

    function dismissTopLayer() {
        if (inspection.pendingAction) inspection.cancelActionAfterPointer();
        else if (inspection.drawer) inspection.closeDrawer();
        else inspection.close();
    }

    function focusedScreen() {
        var monitor = Hyprland.focusedMonitor;
        if (!monitor) return null;
        for (var index = 0; index < Quickshell.screens.length; index++) {
            var candidate = Quickshell.screens[index];
            if (candidate.name === monitor.name) return candidate;
        }
        return null;
    }

    XRayController {
        id: inspection
        objectName: "xrayController"
        onClosed: root.inspectionScreen = null
        onQuerySynchronized: function(query) {
            root.currentQuery = query;
        }
        onCapsuleStatusChanged: function(message) { consoleSurface.showCapsuleStatus(message); }
        onClipboardRequested: function(text) { Quickshell.clipboardText = text; }
    }

    XRayTheme { id: consoleTheme }
    XRayContract { id: contract }

    PanelWindow {
        id: panel
        objectName: "xrayPanel"
        visible: root.consoleVisible && !root.windowMode
        screen: root.inspectionScreen || root.focusedScreen()
        anchors { top: true; bottom: true; left: true; right: true }
        color: consoleTheme.transparent
        WlrLayershell.namespace: contract.layerNamespace
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore

        Rectangle { anchors.fill: parent; color: consoleTheme.scrim }
        MouseArea {
            objectName: "xrayBackdropDismissArea"
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.dismissTopLayer()
        }

        Rectangle {
            width: desk.width + consoleTheme.gap * 2
            height: desk.height + consoleTheme.gap * 2
            anchors.centerIn: parent
            radius: consoleTheme.panelRadius + consoleTheme.gap
            color: consoleTheme.transparent
            border.color: consoleTheme.accentGlow
            border.width: consoleTheme.borderWidth
            opacity: 0.48
        }

        BorderSurface {
            id: desk
            objectName: "xrayDesk"
            width: Math.min(consoleTheme.panelMaxWidth, panel.width - consoleTheme.outerGap * 2)
            height: Math.min(consoleTheme.panelMaxHeight, panel.height - consoleTheme.outerGap * 2)
            anchors.centerIn: parent
            radius: consoleTheme.panelRadius
            borderSpec: Commons.Border.flat(consoleTheme.accentBorder, consoleTheme.borderWidth)
            padding: consoleTheme.panelPadding
            color: consoleTheme.panel

            MouseArea {
                objectName: "xrayDeskInputBarrier"
                anchors.fill: parent
                onClicked: function(mouse) { mouse.accepted = true; }
            }

            Item {
                id: overlayContent
                anchors.fill: parent
                anchors.topMargin: desk.contentTopInset
                anchors.rightMargin: desk.contentRightInset
                anchors.bottomMargin: desk.contentBottomInset
                anchors.leftMargin: desk.contentLeftInset
            }
        }
    }

    FloatingWindow {
        id: appWindow
        objectName: "xrayWindow"
        visible: root.consoleVisible && root.windowMode && !inspection.resolvingFocusedWindow
        title: "X-Ray"
        color: consoleTheme.panel
        implicitWidth: Math.min(consoleTheme.panelMaxWidth, 1400)
        implicitHeight: Math.min(consoleTheme.panelMaxHeight, 860)
        minimumSize: Qt.size(720, 480)
        onClosed: root.close()

        Item {
            id: windowContent
            anchors.fill: parent
            anchors.margins: consoleTheme.panelPadding
        }
    }

    XRaySurface {
        id: consoleSurface
        parent: root.windowMode ? windowContent : overlayContent
        anchors.fill: parent
        theme: consoleTheme
        controller: inspection
        overlay: root
        windowVisible: root.windowMode ? appWindow.visible : panel.visible
    }
}
