import QtQuick
import QtTest
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root
    Loader { id: entry; source: "XRay.qml"; asynchronous: true }
    TestCase { id: driver; when: false }

    function overlay() { return driver.findChild(entry.item, "xrayOverlay") }

    function item(name) {
        const overlay = root.overlay()
        const host = driver.findChild(overlay, overlay.windowMode ? "xrayWindow" : "xrayPanel")
        return driver.findChild(host.contentItem, name)
    }

    IpcHandler {
        target: "oracle"
        function preload(): string {
            if (entry.status !== Loader.Ready) return "loading"
            return root.overlay() ? "inspector" : "entry"
        }
        function open(query: string): void { entry.item.open(JSON.stringify({query: query})) }
        function draft(): void {
            const browser = root.item("xrayTargetBrowser")
            browser.synchronizeQuery("unfinished search")
            browser.activeFilter = "processes"
        }
        function move(): void { root.item("xrayWindowModeButton").clicked() }
        function pick(active: bool): void { driver.findChild(root.overlay(), "xrayController").pickingWindow = active }
        function catalog(): void { root.overlay().toggleBrowser() }
        function state(): string {
            const overlay = root.overlay()
            const controller = driver.findChild(overlay, "xrayController")
            const surface = root.item("xraySurface")
            const browser = root.item("xrayTargetBrowser")
            const chart = root.item("xrayTelemetryTrace")
            const metric = root.item("xrayTelemetryMetric0")
            const rail = root.item("xrayIdentityRail")
            const viewport = root.item("xrayDashboardViewport")
            const chartX = chart.mapToItem(surface, 0, 0).x
            return JSON.stringify({
                opened: entry.item.opened, windowMode: overlay.windowMode,
                pid: controller.busy ? 0 : (controller.snapshot.target || {}).ownerPid,
                search: browser.queryText, filter: browser.activeFilter,
                chartFits: chart.width > 0 && chartX >= 0 && chartX + chart.width <= surface.width,
                metricFits: !!metric && metric.height >= metric.children[0].implicitHeight
                    && metric.mapToItem(rail, 0, metric.height).y <= rail.height + 1,
                scrollable: !!viewport && viewport.contentHeight > viewport.height && viewport.interactive
            })
        }
    }
}
