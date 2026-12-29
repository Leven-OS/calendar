// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core
import "lanes.js" as Lanes

// Coming days or search results, the day number stands once beside its events
ListView {
    id: list
    required property ShownMonth small_calendar
    required property date now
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
        const v = []; let day = "", month = small_calendar.today.getFullYear() * 12 + small_calendar.today.getMonth()
        for (const u of found) {
            // An ongoing event goes under the first shown day
            const d = !query && u.od < small_calendar.chosenOne ? small_calendar.chosenOne : u.od, k = small_calendar.key(d), m = d.getFullYear() * 12 + d.getMonth()
            if (m !== month) v.push({ month: d })
            v.push({ u: u, den: d, first: k !== day })
            month = m; day = k
        }
        return v
    }
    function dayName(d) { const o = Lanes.between(small_calendar.today, d); return o === 0 ? qsTr("today") : o === 1 ? qsTr("tomorrow") : Qt.locale().standaloneDayName(d.getDay(), Locale.LongFormat) }
    function mark(text) {
        const safe = t => t.replace(/&/g, "&amp;").replace(/</g, "&lt;"), plain = t => t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
        const i = query && plain(text).length === text.length ? plain(text).indexOf(plain(query)) : -1
        return i < 0 ? safe(text) : safe(text.slice(0, i)) + "<font color=\"" + Tokens.accent + "\">" + safe(text.slice(i, i + query.length)) + "</font>" + safe(text.slice(i + query.length))
    }
    onQueryChanged: contentY = 0
    clip: true; boundsBehavior: Flickable.StopAtBounds
    model: lines.length
    delegate: Item {
        id: line
        required property int index
        readonly property var r: list.lines[index] || ({})
        readonly property var u: r.u || null
        readonly property bool isToday: !!r.den && list.small_calendar.same(r.den, list.now)
        width: Math.min(list.width - Tokens.space3, 860); height: u ? r.first ? 52 : 42 : 60
        TextLabel { visible: !line.u; anchors { left: parent.left; leftMargin: Tokens.space2; bottom: parent.bottom; bottomMargin: Tokens.space2 } styleName: "headline"; text: { const d = line.r.month; if (!d) return ""; const m = Qt.locale().standaloneMonthName(d.getMonth()); return m.charAt(0).toUpperCase() + m.slice(1) + " " + d.getFullYear() } }
        Rectangle { visible: !!line.r.first; y: 4; width: parent.width; height: 1; color: Tokens.line }
        TextLabel { id: number; visible: !!line.r.first; width: 40; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: row.verticalCenter; styleName: "big"; font.weight: Tokens.weightDisplay; color: line.isToday ? Tokens.accent : Tokens.text; font.features: ({ "tnum": 1 }); text: line.r.den ? line.r.den.getDate() : "" }
        TextLabel { visible: number.visible; x: 48; width: 76; elide: Text.ElideRight; anchors.baseline: number.baseline; styleName: "male"; text: line.r.den ? list.dayName(line.r.den) : "" }
        PushButton {
            id: row
            visible: !!line.u
            x: 128; width: parent.width - x; height: 40; anchors.bottom: parent.bottom
            hintLabel: line.u ? line.u.label : ""
            onTapped: list.calendarEvent(line.u)
            Dot { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 18; radius: 1.5; tint: line.u && line.u.link ? Calendar.linkColor(line.u.link) : Tokens.tint }
            TextLabel {
                x: 28; width: 104; anchors.verticalCenter: parent.verticalCenter; styleName: "male"; font.features: ({ "tnum": 1 })
                text: !line.u ? "" : line.u.allDay ? qsTr("all day") : line.u.od.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) + " – " + line.u.do.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
            }
            TextLabel { id: label; x: 140; width: Math.min(implicitWidth, parent.width - x - Tokens.space4); elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; styleName: "emphasis"; textFormat: Text.StyledText; text: line.u ? list.mark(line.u.label || qsTr("Untitled")) : "" }
            TextLabel { anchors { left: label.right; leftMargin: Tokens.space3; right: repeatIcon.left; rightMargin: Tokens.space2; verticalCenter: parent.verticalCenter } styleName: "male"; textFormat: Text.StyledText; elide: Text.ElideRight; text: line.u ? list.mark(line.u.spot) : "" }
            Character { id: repeatIcon; visible: !!line.u && line.u.repeatIcon; anchors { right: parent.right; rightMargin: Tokens.space3; verticalCenter: parent.verticalCenter } name: "repeat"; extent: 16; tint: Tokens.text3 }
        }
    }
    Column {
        visible: list.count === 0; anchors.centerIn: parent; spacing: Tokens.space2
        TextLabel { anchors.horizontalCenter: parent.horizontalCenter; styleName: "headline"; text: list.query ? qsTr("Nothing found") : qsTr("Nothing planned") }
        TextLabel { visible: list.query !== ""; anchors.horizontalCenter: parent.horizontalCenter; color: Tokens.text2; text: qsTr("Try a shorter word or a part of the name.") }
    }
    Offset { parent: list; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } place: list.contentY; total: list.contentHeight; window: list.height; onTo: p => list.contentY = p }
}
