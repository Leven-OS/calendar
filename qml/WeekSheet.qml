// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core
import "lanes.js" as Lanes

// Seven days with hours; WeekView slides two of these
Item {
    id: sheet
    required property ShownMonth small_calendar
    required property date now
    property date beginning: new Date(2000, 0, 1)
    readonly property int hourHeight: 48
    readonly property int edge: 60
    readonly property real cell: (width - edge) / 7
    readonly property alias scroll: hours
    signal calendarEvent(var u)
    signal moved(var u, int days, int minutes)
    signal drawn(date od, date to_)
    signal write()
    readonly property var events: { Calendar.version; return Calendar.occurrences(beginning, Lanes.add(beginning, 6)) }
    readonly property var wide: events.filter(u => u.allDay || Lanes.between(u.od, Lanes.lastDay(u)) > 0).map(u => ({ u: u, s: Lanes.between(beginning, u.od), t: Lanes.between(beginning, Lanes.lastDay(u)) }))
    readonly property var strip: Lanes.week(wide, 0, 3, () => false)
    readonly property var blocks: { let v = []; for (let i = 0; i < 7; ++i) v = v.concat(Lanes.columns(events.filter(u => !u.allDay && Lanes.between(beginning, u.od) === i && Lanes.between(u.od, Lanes.lastDay(u)) <= 0)).map(p => Object.assign(p, { day: i }))); return v }
    function minuteAt(y) { return Math.max(0, Math.min(1425, Math.round(y / hourHeight * 4) * 15)) }
    function at(day, minutes) { const d = Lanes.add(beginning, day); return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 0, minutes) }
    function time(d) { return d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) }
    Row {
        id: names
        x: sheet.edge; height: 48
        Repeater {
            model: 7
            PushButton {
                id: den
                required property int index
                readonly property date dayDate: Lanes.add(sheet.beginning, index)
                readonly property bool isToday: sheet.small_calendar.same(dayDate, sheet.now)
                width: sheet.cell; height: 44
                hintLabel: dayDate.toLocaleDateString(Qt.locale(), qsTr("dddd, MMMM d"))
                onTapped: sheet.small_calendar.choose(dayDate)
                Rectangle { visible: den.isToday; anchors { fill: number; leftMargin: -7; rightMargin: -7; topMargin: -1; bottomMargin: -1 } radius: Tokens.radiusS; color: Tokens.fill }
                TextLabel { id: number; x: 13; anchors.verticalCenter: parent.verticalCenter; styleName: "headline"; font.features: ({ "tnum": 1 }); color: den.isToday ? Tokens.fillText : Tokens.text; text: den.dayDate.getDate() }
                TextLabel { anchors { left: number.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter } styleName: "quiet"; elide: Text.ElideRight; text: Qt.locale().standaloneDayName(den.dayDate.getDay(), sheet.width > 760 ? Locale.LongFormat : Locale.ShortFormat) }
            }
        }
    }
    Item {
        id: allDay
        anchors.top: names.bottom; x: sheet.edge; width: parent.width - x; height: Math.min(3, sheet.strip.need) * 27 + 8
        Repeater {
            model: sheet.strip.shown.length
            EventChip {
                required property int index
                readonly property var p: sheet.strip.shown[index] || ({ u: { od: sheet.now, do: sheet.now }, s: 0, t: 0, l: 0 })
                u: p.u; solid: true; before: !!p.before; after: !!p.after; over: Lanes.isOver(u, sheet.now)
                x: p.s * sheet.cell + (before ? 0 : 3); y: p.l * 27; width: (p.t - p.s + 1) * sheet.cell - (before ? 0 : 3) - (after ? 0 : 3); height: 24
                onTapped: sheet.calendarEvent(u)
            }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Tokens.line }
    }
    Flickable {
        id: hours
        anchors { top: allDay.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: 24 * sheet.hourHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        // Dragging draws an event, the wheel scrolls
        interactive: false
        WheelHandler { onWheel: k => hours.contentY = Math.max(0, Math.min(hours.contentHeight - hours.height, hours.contentY - k.angleDelta.y / 2)) }
        Repeater {
            model: 23
            Item {
                required property int index
                y: (index + 1) * sheet.hourHeight; width: sheet.width
                Rectangle { x: sheet.edge; width: parent.width - x; height: 1; color: Tokens.line }
                TextLabel { width: sheet.edge - 10; horizontalAlignment: Text.AlignRight; y: -height / 2; styleName: "quiet"; font.features: ({ "tnum": 1 }); text: sheet.time(new Date(2000, 0, 1, parent.index + 1)) }
            }
        }
        Rectangle {
            readonly property int day: Lanes.between(sheet.beginning, sheet.small_calendar.chosenOne)
            visible: day >= 0 && day < 7; x: sheet.edge + day * sheet.cell + 1; width: sheet.cell - 2; height: hours.contentHeight; radius: Tokens.radiusM; color: Tokens.card
        }
        MouseArea {
            id: free
            x: sheet.edge; width: parent.width - x; height: hours.contentHeight
            property int day: 0
            property int from: 0
            property int to_: 0
            property bool draws: false
            onPressed: m => { day = Math.min(6, Math.floor(m.x / sheet.cell)); from = to_ = sheet.minuteAt(m.y); draws = false }
            onPositionChanged: m => { to_ = sheet.minuteAt(m.y); if (Math.abs(to_ - from) >= 15) draws = true }
            onReleased: { if (draws && from !== to_) sheet.drawn(sheet.at(day, Math.min(from, to_)), sheet.at(day, Math.max(from, to_))); else sheet.small_calendar.choose(Lanes.add(sheet.beginning, day)); draws = false }
            onCanceled: draws = false
            onDoubleClicked: sheet.write()
            Rectangle {
                visible: free.draws; x: free.day * sheet.cell + 2; width: sheet.cell - 4; radius: Tokens.radiusM; color: Tokens.chosenCount
                y: Math.min(free.from, free.to_) / 60 * sheet.hourHeight; height: Math.max(12, Math.abs(free.to_ - free.from) / 60 * sheet.hourHeight)
                TextLabel { x: 10; y: 4; styleName: "male"; color: Tokens.text; text: sheet.time(sheet.at(0, Math.min(free.from, free.to_))) + " – " + sheet.time(sheet.at(0, Math.max(free.from, free.to_))) }
            }
        }
        Repeater {
            model: sheet.blocks.length
            PushButton {
                id: block
                required property int index
                readonly property var p: sheet.blocks[index] || ({ u: { od: sheet.now, do: sheet.now }, c: 0, k: 1, day: 0 })
                readonly property var u: p.u
                readonly property int start: u.od.getHours() * 60 + u.od.getMinutes()
                readonly property int len: Math.max(15, (u.do - u.od) / 60000)
                readonly property bool over: Lanes.isOver(u, sheet.now)
                // Where the drag would leave it
                property int toDay: p.day
                property int toStart: start
                x: sheet.edge + (move.active ? toDay * sheet.cell : (p.day + p.c / p.k) * sheet.cell) + 2; width: (move.active ? sheet.cell : sheet.cell / p.k) - 4
                y: (move.active ? toStart : start) / 60 * sheet.hourHeight + 1; height: Math.max(22, len / 60 * sheet.hourHeight - 2)
                z: move.active ? 5 : 1; tooltip: true
                backdrop: move.active ? Tokens.raised : Qt.alpha(bar.color, (over ? 0.5 : 1) * (Tokens.dark ? 0.24 : 0.16))
                hintLabel: sheet.time(u.od) + " – " + sheet.time(u.do) + " " + (u.label || qsTr("Untitled"))
                onTapped: sheet.calendarEvent(u)
                Dot { id: bar; x: 4; y: 5; width: 3; height: parent.height - 10; radius: 1.5; opacity: block.over ? 0.5 : 1; tint: block.u.link ? Calendar.linkColor(block.u.link) : Tokens.tint }
                TextLabel { id: label; anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 5 } y: block.height < 30 ? (parent.height - height) / 2 : 4; styleName: "male"; color: block.over ? Tokens.text2 : Tokens.text; elide: Text.ElideRight; wrapMode: block.height < 60 ? Text.NoWrap : Text.Wrap; maximumLineCount: block.height < 60 ? 1 : 2; text: block.u.label || qsTr("Untitled") }
                TextLabel { visible: block.height > 38; anchors { left: label.left; right: label.right; top: label.bottom } styleName: "male"; elide: Text.ElideRight; font.features: ({ "tnum": 1 }); text: sheet.time(sheet.at(0, block.drag ? block.toStart : block.start)) + (block.width > 110 ? " – " + sheet.time(sheet.at(0, (block.drag ? block.toStart : block.start) + block.len)) : "") }
                readonly property bool drag: move.active
                data: DragHandler {
                    id: move
                    target: null; enabled: !block.u.link
                    property real grabbed: 0
                    onActiveChanged: {
                        if (active) { grabbed = centroid.pressPosition.y; return }
                        const days = block.toDay - block.p.day, minutes = block.toStart - block.start, u = block.u
                        block.toDay = Qt.binding(() => block.p.day); block.toStart = Qt.binding(() => block.start)
                        if (days || minutes) sheet.moved(u, days, minutes)
                    }
                    onCentroidChanged: if (active) {
                        const p = block.mapToItem(free, centroid.position)
                        block.toDay = Math.max(0, Math.min(6, Math.floor(p.x / sheet.cell))); block.toStart = Math.min(1440 - block.len, sheet.minuteAt(p.y - grabbed))
                    }
                }
            }
        }
        Rectangle {
            readonly property int day: Lanes.between(sheet.beginning, sheet.now)
            visible: day >= 0 && day < 7; z: 4; x: sheet.edge + day * sheet.cell; width: sheet.cell; height: 2; color: Tokens.accent
            y: (sheet.now.getHours() * 60 + sheet.now.getMinutes()) / 60 * sheet.hourHeight - 1
            Rectangle { x: -3; y: -3; width: 8; height: 8; radius: 4; color: Tokens.accent }
        }
    }
    Offset { anchors { right: parent.right; top: hours.top; bottom: hours.bottom } place: hours.contentY; total: hours.contentHeight; window: hours.height; onTo: p => hours.contentY = p }
}
