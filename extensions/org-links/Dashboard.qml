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

        UiText {
            role: "muted"
            text: "Portal: " + pluginSettings.value("portalHost", "intranet.example.org")
        }

        UiText {
            role: "muted"
            text: "Handbook: " + pluginSettings.value("docsHost", "handbook.example.org")
        }

        UiText {
            role: "muted"
            text: "Helpdesk: " + pluginSettings.value("helpdeskHost", "support.example.org")
        }
    }
}
