import QtQuick
import QtQuick.Layouts
import qs.Ui
import "controllers"
import "drawers"
import "views"
import "DetailDomains.js" as DetailDomains

// The X-Ray console. XRayOverlay hosts it either in the fullscreen layer-shell
// overlay or in a regular window, so the surface itself never owns a window,
// a backdrop, or window placement.
FocusScope {
    id: surface
    objectName: "xraySurface"

    required property var theme
    required property var controller
    required property var overlay
    property bool windowVisible: false
    property int browserFocusRequest: 0

    focus: true

    function focusBrowserSearch() {
        if (!windowVisible || !overlay.browserOpen) return;
        Qt.callLater(function() { targetBrowser.focusSearch(true); });
    }

    onBrowserFocusRequestChanged: focusBrowserSearch()

    function showCapsuleStatus(message) { capsuleDrawer.status = message; }
    Component.onCompleted: controller.capsuleStatusChanged.connect(showCapsuleStatus)
    Component.onDestruction: controller.capsuleStatusChanged.disconnect(showCapsuleStatus)

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: surface.windowVisible
        onActivated: surface.overlay.dismissTopLayer()
    }

    Shortcut {
        sequence: "Ctrl+K"
        context: Qt.WindowShortcut
        enabled: surface.windowVisible && surface.overlay.dashboardInteractive
        onActivated: surface.overlay.browse()
    }

    Shortcut {
        sequence: "Ctrl+R"
        context: Qt.WindowShortcut
        enabled: surface.windowVisible && !controller.offline
            && controller.drawer === "" && !controller.pendingAction
            && !controller.refreshInFlight
        onActivated: controller.refresh()
    }

    Shortcut {
        sequence: surface.overlay.actionShortcuts.pause
        context: Qt.WindowShortcut
        enabled: surface.windowVisible
            && !!surface.overlay.availableAction(["pause", "resume"])
        onActivated: surface.overlay.requestAvailableAction(["pause", "resume"])
    }

    Shortcut {
        sequence: surface.overlay.actionShortcuts.terminate
        context: Qt.WindowShortcut
        enabled: surface.windowVisible
            && !!surface.overlay.availableAction(["terminate"])
        onActivated: surface.overlay.requestAvailableAction(["terminate"])
    }

    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
            surface.overlay.dismissTopLayer();
            event.accepted = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: surface.theme.consoleGap

        AppHeader {
            id: appHeader
            objectName: "xrayAppHeader"
            theme: surface.theme
            capabilities: controller.capabilities
            snapshot: controller.snapshot
            browserOpen: surface.overlay.browserOpen
            windowMode: surface.overlay.windowMode
            offline: controller.offline
            interactionEnabled: !controller.interactionBlocked
            onBrowserRequested: surface.overlay.toggleBrowser()
            onPickRequested: controller.pickWindow()
            onPauseRequested: controller.toggleSampling()
            onCapsuleRequested: controller.toggleDrawer(controller.capsuleDrawer)
            onWindowModeRequested: surface.overlay.toggleWindowMode()
            onSettingsRequested: {
                settingsDrawer.openWith(controller.currentSettings);
                controller.toggleDrawer(controller.settingsDrawer);
            }
            onCloseRequested: controller.close()
        }

        Item {
            id: workspace
            Layout.fillWidth: true
            Layout.fillHeight: true

            TargetBrowser {
                id: targetBrowser
                z: 1
                visible: surface.overlay.browserOpen
                enabled: surface.overlay.dashboardInteractive
                width: surface.theme.targetBrowserWidth
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                theme: surface.theme
                catalog: controller.catalog
                target: controller.snapshot.target || ({})
                currentQuery: surface.overlay.currentQuery
                interactionEnabled: !controller.interactionBlocked
                catalogLoading: controller.catalogRequested
                closable: true
                onSelected: function(query) { controller.inspect(query); }
                onCatalogRequested: controller.requestCatalog()
                onCloseRequested: surface.overlay.browserOpen = false
            }

            ColumnLayout {
                id: dashboardColumn
                enabled: surface.overlay.dashboardInteractive
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.leftMargin: surface.overlay.browserOpen
                    ? surface.theme.targetBrowserWidth + surface.theme.consoleGap : 0
                spacing: surface.theme.consoleGap

                IdentityBar {
                    Layout.fillWidth: true
                    enabled: !controller.interactionBlocked
                    theme: surface.theme
                    appLibrary: surface.overlay.appLibrary
                    snapshot: controller.snapshot
                    performanceSamples: controller.performanceSamples
                    performanceWindowSeconds: controller.performanceWindowSeconds
                    onPerformanceRequested: controller.showDetails(DetailDomains.Performance)
                    onAlternativesRequested: controller.showDetails(DetailDomains.Alternatives)
                    onCoverageRequested: if (controller.snapshot.coverage) controller.showDetails(DetailDomains.Coverage)
                }

                DashboardGrid {
                    objectName: "xrayDashboard"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    theme: surface.theme
                    snapshot: controller.snapshot
                    busy: controller.busy
                    onProcessSelected: function(pid) { controller.focusProcess(pid); }
                    onDetailsRequested: function(domain) { controller.showDetails(domain); }
                }

                FooterBar {
                    objectName: "xrayFooter"
                    Layout.fillWidth: true
                    theme: surface.theme
                    snapshot: controller.snapshot
                    offline: controller.offline
                    actionsEnabled: !controller.interactionBlocked
                    actionShortcuts: surface.overlay.actionShortcuts
                    onResetRequested: controller.resetBaseline()
                    onActionRequested: function(action) { controller.requestAction(action); }
                }
            }
        }
    }

    Rectangle {
        visible: controller.drawer !== ""
        z: 40
        anchors.fill: parent
        color: surface.theme.drawerScrim
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: controller.dismissDrawerAfterPointer()
        }
    }

    DetailDrawer {
        id: detailDrawer
        objectName: "xrayDetailDrawer"
        visible: controller.drawer === controller.detailsDrawer
        z: 41
        width: controller.detailDomain === DetailDomains.Processes
            ? Math.min(720, parent.width * 0.52)
            : controller.detailDomain === DetailDomains.Connections
                ? Math.min(surface.theme.networkDrawerWidth, parent.width - surface.theme.drawerMargin * 2)
            : controller.detailDomain === DetailDomains.Performance
                ? Math.min(620, parent.width - surface.theme.drawerMargin * 2)
            : Math.min(580, parent.width * 0.42)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.topMargin: surface.theme.drawerMargin
        anchors.bottomMargin: surface.theme.drawerMargin
        anchors.rightMargin: surface.theme.drawerMargin
        theme: surface.theme
        snapshot: controller.detailSnapshot
        domain: controller.detailDomain
        selectionEnabled: !controller.offline
        networkBusy: controller.networkBusy
        onVisibleChanged: if (visible) filterText = ""
        onClosed: controller.dismissDrawerAfterPointer()
        onProcessSelected: function(pid) { controller.selectProcessAfterPointer(pid); }
        onNetworkConfigured: function(options) { controller.configureNetwork(options); }
        onNetworkOwnerSelected: function(owner) {
            controller.selectProcessAfterPointer(Number(owner.pid), owner);
        }
        onCopyRequested: function(text) { controller.clipboardRequested(text); }
    }

    SettingsDrawer {
        id: settingsDrawer
        objectName: "xraySettingsDrawer"
        visible: controller.drawer === controller.settingsDrawer
        z: 41
        width: Math.min(520, parent.width * 0.44)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.topMargin: surface.theme.drawerMargin
        anchors.bottomMargin: surface.theme.drawerMargin
        anchors.rightMargin: surface.theme.drawerMargin
        theme: surface.theme
        schema: controller.settingsSpec
        defaults: controller.defaultSettings
        onClosed: controller.dismissDrawerAfterPointer()
        onApplied: function(values) { controller.configure(values); }
    }

    CapsuleDrawer {
        id: capsuleDrawer
        objectName: "xrayCapsuleDrawer"
        visible: controller.drawer === controller.capsuleDrawer
        z: 41
        width: Math.min(520, parent.width * 0.44)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.topMargin: surface.theme.drawerMargin
        anchors.bottomMargin: surface.theme.drawerMargin
        anchors.rightMargin: surface.theme.drawerMargin
        theme: surface.theme
        offline: controller.offline
        onClosed: controller.dismissDrawerAfterPointer()
        onExportRequested: controller.exportCapsule()
        onReportRequested: controller.copyReport()
        onOpenRequested: function(path) { controller.openCapsule(path); }
        onCompareRequested: function(path) { controller.compareCapsule(path); }
    }

    ConfirmationOverlay {
        z: 60
        anchors.fill: parent
        theme: surface.theme
        action: controller.pendingAction
        onCancelled: controller.cancelActionAfterPointer()
        onConfirmed: function(actionId) {
            controller.confirmActionAfterPointer(
                actionId,
                Number((controller.pendingAction || {}).expectedInspectionId || 0)
            );
        }
    }

    NoticeToast {
        z: 70
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        theme: surface.theme
        message: controller.notice
    }
}
