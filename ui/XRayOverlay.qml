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

    property alias opened: controller.opened
    property var appLibrary: null
    property var inspectionScreen: null
    property string currentQuery: ""
    property bool browserOpen: true
    // Window mode hosts the same console in a regular Omarchy window, so the
    // compositor can tile, scroll, or move it like any other window. The
    // header button switches between the two hosts.
    property bool windowMode: false
    // Bumped whenever something asks the target browser to take the keyboard,
    // so whichever surface is in the visible window focuses its search field.
    property int browserFocusRequest: 0
    // Unshadowed handles for the console surfaces, whose own `theme` and
    // `controller` properties would otherwise bind to themselves.
    readonly property var surfaceTheme: theme
    readonly property var surfaceController: controller
    readonly property var actionShortcuts: ({
        "pause": "Ctrl+P",
        "resume": "Ctrl+P",
        "terminate": "Ctrl+Shift+X"
    })
    readonly property bool dashboardInteractive: controller.drawer === ""
        && !controller.pendingAction

    function open(payloadJson) {
        inspectionScreen = focusedScreen();
        browserOpen = true;
        controller.open(payloadJson);
    }
    function close() { controller.close(); }

    function toggleWindowMode() {
        windowMode = !windowMode;
    }

    function browse() {
        browserOpen = true;
        browserFocusRequest += 1;
    }

    function toggleBrowser() {
        if (browserOpen) {
            browserOpen = false;
            return;
        }
        browse();
    }

    function showDetails(domain) {
        if (domain) controller.showDetails(domain);
    }

    function availableAction(actionIds) {
        if (controller.offline || controller.interactionBlocked) return null;
        return (controller.snapshot.actions || []).find(function(action) {
            return action.available === true && actionIds.indexOf(action.id) >= 0;
        }) || null;
    }

    function requestAvailableAction(actionIds) {
        var action = availableAction(actionIds);
        if (action) controller.requestAction(action);
    }

    function dismissTopLayer() {
        if (controller.pendingAction) controller.cancelActionAfterPointer();
        else if (controller.drawer) controller.closeDrawer();
        else controller.close();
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
        id: controller
        objectName: "xrayController"
        onClosed: root.inspectionScreen = null
        onQuerySynchronized: function(query) {
            root.currentQuery = query;
        }
        onClipboardRequested: function(text) { Quickshell.clipboardText = text; }
    }

    XRayTheme { id: theme }
    XRayContract { id: contract }

    PanelWindow {
        id: panel
        objectName: "xrayPanel"
        visible: controller.opened && !root.windowMode && !controller.capturingPreview
            && !controller.pickingWindow && !controller.yieldingFocus
        screen: root.inspectionScreen || root.focusedScreen()
        anchors { top: true; bottom: true; left: true; right: true }
        color: theme.transparent
        WlrLayershell.namespace: contract.layerNamespace
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore

        Rectangle { anchors.fill: parent; color: theme.scrim }
        MouseArea {
            objectName: "xrayBackdropDismissArea"
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.dismissTopLayer()
        }

        Rectangle {
            width: desk.width + theme.gap * 2
            height: desk.height + theme.gap * 2
            anchors.centerIn: parent
            radius: theme.panelRadius + theme.gap
            color: theme.transparent
            border.color: theme.accentGlow
            border.width: theme.borderWidth
            opacity: 0.48
        }

        BorderSurface {
            id: desk
            objectName: "xrayDesk"
            width: Math.min(theme.panelMaxWidth, panel.width - theme.outerGap * 2)
            height: Math.min(theme.panelMaxHeight, panel.height - theme.outerGap * 2)
            anchors.centerIn: parent
            radius: theme.panelRadius
            borderSpec: Commons.Border.flat(theme.accentBorder, theme.borderWidth)
            padding: theme.panelPadding
            color: theme.panel

            MouseArea {
                objectName: "xrayDeskInputBarrier"
                anchors.fill: parent
                onClicked: function(mouse) { mouse.accepted = true; }
            }

            // Only the active host instantiates the console, so object names
            // stay unique and the hidden host does no work.
            Loader {
                anchors.fill: parent
                anchors.topMargin: desk.contentTopInset
                anchors.rightMargin: desk.contentRightInset
                anchors.bottomMargin: desk.contentBottomInset
                anchors.leftMargin: desk.contentLeftInset
                active: !root.windowMode
                focus: true
                sourceComponent: XRaySurface {
                    theme: root.surfaceTheme
                    controller: root.surfaceController
                    overlay: root
                    windowVisible: panel.visible
                    browserFocusRequest: root.browserFocusRequest
                }
            }
        }
    }

    FloatingWindow {
        id: appWindow
        objectName: "xrayWindow"
        visible: controller.opened && root.windowMode
        title: "X-Ray"
        color: theme.panel
        implicitWidth: Math.min(theme.panelMaxWidth, 1400)
        implicitHeight: Math.min(theme.panelMaxHeight, 860)
        minimumSize: Qt.size(720, 480)
        onVisibleChanged: {
            if (visible) {
                Qt.callLater(function() { windowLoader.forceActiveFocus(); });
                return;
            }
            // Closed by the compositor (e.g. Super+W): end the inspection and
            // restore the binding so the next open shows the window again.
            if (root.windowMode && controller.opened) controller.close();
            visible = Qt.binding(function() { return controller.opened && root.windowMode; });
        }

        Loader {
            id: windowLoader
            anchors.fill: parent
            anchors.margins: theme.panelPadding
            active: root.windowMode
            focus: true
            sourceComponent: XRaySurface {
                theme: root.surfaceTheme
                controller: root.surfaceController
                overlay: root
                windowVisible: appWindow.visible
                browserFocusRequest: root.browserFocusRequest
            }
        }
    }
}
