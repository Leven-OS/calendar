// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

FocusScope {
    id: overlay
    required property Month small_calendar
    property date den
    readonly property var events: { Calendar.version; return visible ? Calendar.occurrences(den, den) : [] }
    readonly property var freshOne: Calendar.quick(pole.text, den)
    signal calendarEvent(var u)
    signal detailed(var z)
    signal added(string label)
    signal unavailable(string text)
    anchors.fill: parent
    visible: false; z: 50
    function open_up(when, kde) {
        den = when; pole.text = ""; visible = true
        const p = kde.mapToItem(overlay, 0, 0)
        card.x = p.x + kde.width + 6 + card.width <= width - 8 ? p.x + kde.width + 6 : Math.max(8, p.x - card.width - 6)
        anchor = p.y
        pole.takeFocus()
    }
    property real anchor: 0
    function closeUp() { visible = false }
    function save() {
        if (!freshOne.label) return
        const label = freshOne.label, error = Calendar.save(freshOne, false)
        if (error) { unavailable(error); return }
        closeUp(); added(label)
    }
    Keys.onEscapePressed: closeUp()
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: overlay.closeUp(); onWheel: overlay.closeUp() }
    Rectangle {
        id: card
        width: 320; height: column.height + 2 * Tokens.space4
        y: Math.max(8, Math.min(overlay.anchor, overlay.height - height - 8))
        radius: Tokens.radiusL; color: Tokens.raised; border { width: 1; color: Tokens.edge }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: k => k.accepted = true }
        Column {
            id: column
            x: Tokens.space4; y: Tokens.space4; width: parent.width - 2 * x; spacing: Tokens.space2
            TextLabel { width: parent.width; elide: Text.ElideRight; styleName: "headline"; text: { const t = overlay.den.toLocaleDateString(Qt.locale(), "dddd d. MMMM"); return t.charAt(0).toUpperCase() + t.slice(1) } }
            TextLabel { visible: text !== ""; width: parent.width; elide: Text.ElideRight; color: Tokens.text2; text: overlay.small_calendar.holiday(overlay.den) }
            ListView {
                id: list
                visible: count > 0
                x: -6; width: parent.width + 12; height: Math.min(contentHeight, 240)
                clip: true; boundsBehavior: Flickable.StopAtBounds; spacing: 2
                model: overlay.events.length
                delegate: CalendarEvent { required property int index; width: list.width; height: 30; u: overlay.events[index] || ({ od: overlay.den }); den: overlay.den; activeFocusOnTab: true; onTapped: { const x = u; overlay.closeUp(); overlay.calendarEvent(x) } }
                Offset { parent: list; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } place: list.contentY; total: list.contentHeight; window: list.height; onTo: p => list.contentY = p }
            }
            Field { id: pole; width: parent.width; hint: qsTr("New event, for example Dentist 14:30"); onConfirmed: overlay.save(); onCancelled: overlay.closeUp() }
            TextLabel {
                visible: !!overlay.freshOne.label; width: parent.width; wrapMode: Text.Wrap; styleName: "male"
                text: !visible ? "" : overlay.freshOne.allDay ? qsTr("%1, all day. You will be reminded the day before.").arg(overlay.freshOne.label)
                    : qsTr("%1 from %2 to %3. You will be reminded an hour before.").arg(overlay.freshOne.label).arg(overlay.freshOne.od.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)).arg(overlay.freshOne.do.toLocaleTimeString(Qt.locale(), Locale.ShortFormat))
            }
            Row {
                anchors.right: parent.right; spacing: Tokens.space2
                TextButton { text: qsTr("More options"); onTapped: { const z = overlay.freshOne.label ? overlay.freshOne : null; overlay.closeUp(); overlay.detailed(z) } }
                TextButton { text: qsTr("Add"); main: true; enabled: !!overlay.freshOne.label; onTapped: overlay.save() }
            }
        }
    }
}
