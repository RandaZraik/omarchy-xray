import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import "../cards"
import "../controls"
import "../DetailDomains.js" as DetailDomains

Item {
    id: root

    required property var theme
    property var snapshot: ({})
    property bool busy: false
    property bool windowMode: false
    readonly property bool compact: windowMode && width < theme.dashboardCompactWidth

    signal processSelected(int pid)
    signal detailsRequested(string domain)

    Flickable {
        id: viewport
        objectName: "xrayDashboardViewport"
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: root.windowMode ? Math.max(height, cards.Layout.minimumHeight) : height
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }

        ColumnLayout {
            id: cards
            width: viewport.width
            height: viewport.contentHeight
            spacing: root.theme.consoleGap

            GridLayout {
                columns: root.compact ? 2 : 4
                Layout.fillWidth: true
                Layout.preferredHeight: root.theme.consoleTopRowHeight * (root.compact ? 2 : 1)
                Layout.minimumHeight: Layout.preferredHeight
                Layout.maximumHeight: Layout.preferredHeight
                rowSpacing: root.theme.consoleGap
                columnSpacing: root.theme.consoleGap

                IdentityCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 3
                    Layout.minimumWidth: 0
                    Layout.minimumHeight: 0
                    theme: root.theme
                    snapshot: root.snapshot
                }

                CauseCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 4
                    Layout.minimumHeight: 0
                    theme: root.theme
                    snapshot: root.snapshot
                    onDetailsRequested: root.detailsRequested(DetailDomains.Cause)
                }
                DevicesCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 4
                    Layout.minimumHeight: 0
                    theme: root.theme
                    snapshot: root.snapshot
                    onDetailsRequested: root.detailsRequested(DetailDomains.Devices)
                }
                RuntimeCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 3
                    Layout.minimumHeight: 0
                    theme: root.theme
                    snapshot: root.snapshot
                    onDetailsRequested: root.detailsRequested(DetailDomains.Runtime)
                }
            }

            GridLayout {
                columns: root.compact ? 1 : 2
                Layout.minimumHeight: root.windowMode ? root.theme.consoleTopRowHeight * (root.compact ? 3 : 2) : 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                rowSpacing: root.theme.consoleGap
                columnSpacing: root.theme.consoleGap

                ProcessConsole {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 11
                    Layout.preferredHeight: root.compact ? root.theme.consoleTopRowHeight : -1
                    Layout.minimumWidth: 0
                    Layout.minimumHeight: 0
                    theme: root.theme
                    snapshot: root.snapshot
                    onProcessSelected: function(pid) { root.processSelected(pid) }
                    onDetailsRequested: root.detailsRequested(DetailDomains.Processes)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 9
                    Layout.preferredHeight: root.compact ? 2 * root.theme.consoleTopRowHeight : -1
                    Layout.minimumWidth: 0
                    Layout.minimumHeight: 0
                    spacing: root.theme.consoleGap

                    ConnectionsCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: 11
                        Layout.minimumHeight: 0
                        theme: root.theme
                        snapshot: root.snapshot
                        onDetailsRequested: root.detailsRequested(DetailDomains.Connections)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: 9
                        Layout.minimumHeight: 0
                        spacing: root.theme.consoleGap

                        FilesCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 11
                            Layout.minimumWidth: 0
                            Layout.minimumHeight: 0
                            theme: root.theme
                            snapshot: root.snapshot
                            onDetailsRequested: root.detailsRequested(DetailDomains.Files)
                        }
                        ExplanationsCard {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 8
                            Layout.minimumWidth: 0
                            Layout.minimumHeight: 0
                            theme: root.theme
                            snapshot: root.snapshot
                            onDetailsRequested: root.detailsRequested(DetailDomains.Explanations)
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        visible: !!(root.snapshot.target && root.snapshot.target.error)
        anchors.fill: parent
        radius: root.theme.consoleRadius
        color: root.theme.surfaceHigh
        border.color: root.theme.danger
        border.width: root.theme.borderWidth

        Column {
            anchors.centerIn: parent
            spacing: root.theme.smallGap
            PlainText {
                width: Math.min(520, root.width - 40)
                text: root.snapshot.target ? root.snapshot.target.error : ""
                color: root.theme.text
                font.family: root.theme.dataFont
                font.pixelSize: root.theme.labelFontSize
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
            PlainText {
                width: Math.min(520, root.width - 40)
                text: "Try an app, PID, :port, file, service, or device query."
                color: root.theme.muted
                font.family: root.theme.dataFont
                font.pixelSize: root.theme.captionFontSize
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    Rectangle {
        visible: root.busy
        anchors.fill: parent
        radius: root.theme.consoleRadius
        color: root.theme.busyScrim
        PlainText {
            anchors.centerIn: parent
            text: "SCANNING TARGET…"
            color: root.theme.accent
            font.family: root.theme.dataFont
            font.pixelSize: root.theme.labelFontSize
            font.bold: true
            font.letterSpacing: root.theme.utilityTracking
        }
    }
}
