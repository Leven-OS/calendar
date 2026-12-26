// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

ListView {
    id: list
    required property Month small_calendar
    required property date today
    property string query
    signal calendarEvent(var u)
    readonly property var found: {
        Calendar.version
        if (!visible) return []
        if (query) return Calendar.search(query)
        const v = small_calendar.chosenOne
        return Calendar.occurrences(v, new Date(v.getFullYear() + 1, v.getMonth(), v.getDate()))
    }
    readonly property var lines: {
        const v = []; let lastOne = ""
        for (const u of found) {
            // An ongoing event goes under the first shown day
            const d = !query && u.od < small_calendar.chosenOne ? small_calendar.chosenOne : u.od, k = small_calendar.key(d)
            if (k !== lastOne) v.push({ den: d })
            lastOne = k
            v.push({ u: u })
        }
        return v
    }
    function headline(d) {
        const o = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(today.getFullYear(), today.getMonth(), today.getDate())) / 86400000)
        const t = d.toLocaleDateString(Qt.locale(), d.getFullYear() === today.getFullYear() ? "dddd d. MMMM" : "dddd d. MMMM yyyy")
        return o === 0 ? qsTr("Today, %1").arg(t) : o === 1 ? qsTr("Tomorrow, %1").arg(t) : t.charAt(0).toUpperCase() + t.slice(1)
    }
    onQueryChanged: contentY = 0
    clip: true; boundsBehavior: Flickable.StopAtBounds
    model: lines.length
    delegate: Item {
        id: line
        required property int index
        readonly property var r: list.lines[index] || ({})
        readonly property var u: r.u || null
        width: Math.min(list.width - Tokens.space3, 880); height: u ? 52 : 44
        TextLabel { visible: !line.u; anchors { left: parent.left; leftMargin: Tokens.space2; bottom: parent.bottom; bottomMargin: 8 } styleName: "emphasis"; text: line.r.den ? list.headline(line.r.den) : "" }
        PushButton {
            visible: !!line.u
            anchors.fill: parent; anchors.bottomMargin: 4
            backdrop: Tokens.card
            hintLabel: line.u ? line.u.label : ""
            onTapped: list.calendarEvent(line.u)
            TextLabel {
                x: Tokens.space4; width: 116; anchors.verticalCenter: parent.verticalCenter; color: Tokens.text2; font.features: ({ "tnum": 1 })
                text: !line.u ? "" : line.u.allDay ? qsTr("All day") : line.u.od.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) + " – " + line.u.do.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
            }
            TextLabel { id: label; x: 144; width: Math.min(implicitWidth, parent.width - x - Tokens.space4); elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; styleName: "emphasis"; text: line.u ? line.u.label || qsTr("Untitled") : "" }
            TextLabel { anchors { left: label.right; leftMargin: Tokens.space3; right: repeatIcon.left; rightMargin: Tokens.space2; verticalCenter: parent.verticalCenter } color: Tokens.text2; elide: Text.ElideRight; text: line.u ? line.u.spot : "" }
            Character { id: repeatIcon; visible: !!line.u && line.u.repeatIcon; anchors { right: parent.right; rightMargin: Tokens.space4; verticalCenter: parent.verticalCenter } name: "repeat"; extent: 16; tint: Tokens.text2 }
        }
    }
    Column {
        visible: list.count === 0; anchors.centerIn: parent; spacing: Tokens.space2
        TextLabel { anchors.horizontalCenter: parent.horizontalCenter; styleName: "headline"; text: list.query ? qsTr("Nothing found") : qsTr("Nothing planned") }
        TextLabel { anchors.horizontalCenter: parent.horizontalCenter; color: Tokens.text2; text: list.query ? qsTr("Try a shorter word or a part of the name.") : qsTr("Add an event with the New event button.") }
    }
    Offset { parent: list; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } place: list.contentY; total: list.contentHeight; window: list.height; onTo: p => list.contentY = p }
}
