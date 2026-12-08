import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import "ui" as UI

ShellRoot {
    id: root
    UI.XRayOverlay { id: overlay }
    TestCase { id: driver; when: false }

    function item(name) {
        const host = driver.findChild(overlay, overlay.windowMode ? "xrayWindow" : "xrayPanel")
        return driver.findChild(host.contentItem, name)
    }

    IpcHandler {
        target: "oracle"
        function open(query: string): void { overlay.open(JSON.stringify({query: query})) }
        function draft(): void {
            const browser = root.item("xrayTargetBrowser")
            browser.synchronizeQuery("unfinished search")
            browser.activeFilter = "processes"
        }
        function move(): void { root.item("xrayWindowModeButton").clicked() }
        function pick(active: bool): void { driver.findChild(overlay, "xrayController").pickingWindow = active }
        function catalog(): void { overlay.toggleBrowser() }
        function state(): string {
            const controller = driver.findChild(overlay, "xrayController")
            const surface = root.item("xraySurface")
            const browser = root.item("xrayTargetBrowser")
            const chart = root.item("xrayTelemetryTrace")
            const metric = root.item("xrayTelemetryMetric0")
            const rail = root.item("xrayIdentityRail")
            const viewport = root.item("xrayDashboardViewport")
            const chartX = chart.mapToItem(surface, 0, 0).x
            return JSON.stringify({
                opened: overlay.opened, windowMode: overlay.windowMode,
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
