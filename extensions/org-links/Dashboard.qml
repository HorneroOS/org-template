import QtQuick
import QtQuick.Layouts
import Hornero.PluginKit

Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Settings {
        id: pluginSettings
        pluginId: "org-links"
    }

    ColumnLayout {
        id: card

        spacing: Theme.spacing.small

        RowLayout {
            spacing: Theme.spacing.small

            UiIcon {
                name: "briefcase"
                color: Theme.palette.signal
            }

            UiText {
                role: "title"
                text: pluginSettings.value("orgName", "MyOrg") + " Resources"
            }
        }

        Repeater {
            model: [
                {
                    "label": "Portal",
                    "host": pluginSettings.value("portalHost", "intranet.example.org")
                },
                {
                    "label": "Handbook",
                    "host": pluginSettings.value("docsHost", "handbook.example.org")
                },
                {
                    "label": "Helpdesk",
                    "host": pluginSettings.value("helpdeskHost", "support.example.org")
                }
            ]

            delegate: Item {
                id: linkRow

                required property var modelData
                readonly property string href: {
                    const raw = String(modelData.host || "").trim();
                    if (raw.startsWith("https://") || raw.startsWith("http://"))
                        return raw;
                    return "https://" + raw;
                }

                Layout.fillWidth: true
                implicitWidth: linkText.implicitWidth
                implicitHeight: linkText.implicitHeight

                UiText {
                    id: linkText

                    role: linkMouse.containsMouse ? "accent" : "muted"
                    text: linkRow.modelData.label + ": " + linkRow.modelData.host
                    font.underline: linkMouse.containsMouse
                }

                MouseArea {
                    id: linkMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Qt.openUrlExternally(linkRow.href)
                }
            }
        }
    }
}
