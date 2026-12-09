import QtQuick
import "ui"

Item {
    id: root
    objectName: "xrayEntry"

    property var shell: null
    property var manifest: null
    readonly property bool opened: overlay !== null && overlay.opened
    property XRayOverlay overlay: null

    function inspector() {
        if (!overlay)
            overlay = overlayComponent.createObject(root);
        return overlay;
    }

    function open(payloadJson) {
        inspector().open(payloadJson || "{}");
    }

    function close() {
        if (overlay) overlay.close();
    }

    function toggle(payloadJson) {
        opened ? close() : open(payloadJson || "{}");
    }

    function browse() {
        inspector().browse();
    }

    function details(domain) {
        inspector().showDetails(String(domain || ""));
    }

    // Omarchy preloads the entry asynchronously. Build the inspector on first use.
    Component {
        id: overlayComponent
        XRayOverlay {
            appLibrary: root.shell ? root.shell.appLibrary : null
        }
    }
}
