// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

// Subscribed calendars to show or hide, and ways to add more
FocusScope {
    id: menu
    signal edited(string id)
    signal wantsLink()
    signal wantsFile()
    anchors.fill: parent
    visible: false; z: 60
    function open_up(element) { Window.window.tooltip(null); const p = element.mapToItem(menu, element.width, element.height); card.x = Math.max(8, p.x - card.width); card.y = p.y + 6; visible = true; forceActiveFocus() }
    function closeUp() { visible = false }
    Keys.onEscapePressed: closeUp()
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: menu.closeUp(); onWheel: menu.closeUp() }
    Rectangle {
        id: card
        width: 288; height: column.height + 12
        radius: Tokens.radiusM; color: Tokens.raised; border { width: 1; color: Tokens.margin }
        MouseArea { anchors.fill: parent }
        Column {
            id: column
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: Calendar.links.length
                PushButton {
                    id: entry
                    required property int index
                    readonly property var o: Calendar.links[index] || ({ id: "", label: "", tint: "stone", concealed: false, error: "" })
                    width: column.width; height: Tokens.sizeControl; hintLabel: o.label
                    Accessible.role: Accessible.CheckBox
                    Accessible.checkable: true
                    Accessible.checked: !o.concealed
                    Accessible.description: o.error
                    onTapped: Calendar.editLink(o.id, { concealed: !o.concealed })
                    Dot { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 4; tint: entry.o.tint; opacity: entry.o.concealed ? 0.25 : 1 }
                    TextLabel { anchors { left: parent.left; leftMargin: 38; right: prep.left; rightMargin: Tokens.space2; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; color: entry.o.concealed ? Tokens.text3 : Tokens.text; text: entry.o.label }
                    Character { id: prep; anchors { right: more.left; rightMargin: 4; verticalCenter: parent.verticalCenter } name: entry.o.error ? "warnings" : "checkmark"; visible: entry.o.error !== "" || !entry.o.concealed; extent: 16; tint: entry.o.error ? Tokens.warning : Tokens.accent }
                    IconButton { id: more; anchors { right: parent.right; verticalCenter: parent.verticalCenter } character: "following"; extent: 16; hintLabel: qsTr("Calendar settings"); onTapped: { menu.closeUp(); menu.edited(entry.o.id) } }
                }
            }
            Item { visible: Calendar.links.length > 0; width: parent.width; height: 9; Rectangle { y: 4; width: parent.width; height: 1; color: Tokens.line } }
            component Add: PushButton {
                property string character
                width: column.width; height: Tokens.sizeControl
                Character { x: 10; anchors.verticalCenter: parent.verticalCenter; name: parent.parent.character; extent: 16; tint: Tokens.text2 }
                TextLabel { x: 38; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.hintLabel }
            }
            Add { character: "internet"; hintLabel: qsTr("Add from a link"); onTapped: { menu.closeUp(); menu.wantsLink() } }
            Add { character: "downloads"; hintLabel: qsTr("Add from a file"); onTapped: { menu.closeUp(); menu.wantsFile() } }
        }
    }
}
