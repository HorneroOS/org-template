import QtQuick
import Hornero.PluginKit

Item {
    id: root

    property string hostOrientation: "horizontal"
    property bool hostCompact: false

    implicitWidth: badge.implicitWidth + Theme.spacing.small * 2
    implicitHeight: badge.implicitHeight

    Settings {
        id: pluginSettings
        pluginId: "org-links"
    }

    UiButton {
        id: badge

        anchors.centerIn: parent
        variant: "quiet"
        glyph: "link"
        text: root.hostCompact ? "" : pluginSettings.value("orgName", "MyOrg")
        tooltipText: "Organization links (" + pluginSettings.value("portalHost", "intranet.example.org") + ")"
        onClicked: Notifications.toast(
            pluginSettings.value("orgName", "MyOrg"),
            "Portal: " + pluginSettings.value("portalHost", "intranet.example.org")
                + " | Docs: " + pluginSettings.value("docsHost", "handbook.example.org")
                + " | Helpdesk: " + pluginSettings.value("helpdeskHost", "support.example.org"),
            "link"
        )
    }
}
