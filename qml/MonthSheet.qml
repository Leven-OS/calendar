// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import Design.Core
import CalendarApp.Core
import "lanes.js" as Lanes

// Weeks of one month with events; MonthView slides two of these
Item {
    id: sheet
    required property ShownMonth small_calendar
    required property date now
    property int year
    property int month
    // Week drawn by the other sheet during a slide
    property int hiddenRow: -1
    signal calendarEvent(var u)
    signal moved(var u, int days)
    signal write()
    readonly property date beginning: { const p = new Date(year, month, 1); return Lanes.add(p, -(p.getDay() - (Settings.firstDayOfWeek || Qt.locale().firstDayOfWeek) + 7) % 7) }
    readonly property int weekCount: Math.ceil((Lanes.between(beginning, new Date(year, month + 1, 0)) + 1) / 7)
    readonly property real cell: width / 7
    readonly property bool airy: height / weekCount > 126
    readonly property int chipHeight: airy ? 25 : 22
    readonly property int line: chipHeight + (airy ? 4 : 2)
    readonly property int head: airy ? 40 : 34
    readonly property var events: {
        Calendar.version
        return Calendar.occurrences(beginning, Lanes.add(beginning, weekCount * 7 - 1)).map(u => ({ u: u, s: Lanes.between(beginning, u.od), t: Lanes.between(beginning, Lanes.lastDay(u)) }))
    }
    readonly property var plan: Lanes.month(events, weekCount, Math.max(1, height), head, line, u => isLong(u.label))
    readonly property int gap: cell < 100 ? 2 : 5
    // Two rows only when breaking between words really helps
    function isLong(text) { const room = cell - 2 * gap - 22; return metrics.advanceWidth(text) > room && text.split(" ").every(w => metrics.advanceWidth(w) <= room) }
    function rowTop(row) { return plan.tops[row] ?? height }
    // Day number at a point, -1 outside
    function dayAt(x, y) { let r = plan.tops.length - 1; while (r > 0 && y < plan.tops[r]) --r; return x < 0 || y < 0 || x >= width || y >= height ? -1 : r * 7 + Math.floor(x / cell) }
    FontMetrics { id: metrics; font.family: Tokens.fontFamily; font.pixelSize: Tokens.fontSmall }

    // One highlight travels to the chosen day
    Rectangle {
        readonly property int place: Lanes.between(sheet.beginning, sheet.small_calendar.chosenOne)
        readonly property int row: Math.floor(place / 7)
        visible: place >= 0 && row < sheet.weekCount
        x: (place - row * 7) * sheet.cell + 1; y: visible ? sheet.rowTop(row) + 2 : 0
        width: sheet.cell - 2; height: visible ? sheet.plan.heights[row] - 3 : 0
        radius: Tokens.radiusM; color: Tokens.is_active
        Behavior on x { enabled: glide.on; Glide {} }
        Behavior on y { enabled: glide.on; Glide {} }
    }
    component Glide: NumberAnimation { duration: Tokens.durationMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Tokens.moveCurve }
    // Only a click glides, a new month or size does not
    QtObject { id: glide; property bool on: false }
    function pick(d) { glide.on = true; small_calendar.choose(d); glide.on = false }

    // A second click on the same day starts a new event
    Timer { id: second; property int day: -1; interval: Application.styleHints.mouseDoubleClickInterval }
    Repeater {
        model: sheet.weekCount * 7
        PushButton {
            id: den
            required property int index
            readonly property int row: Math.floor(index / 7)
            readonly property date dayDate: Lanes.add(sheet.beginning, index)
            readonly property bool isToday: sheet.small_calendar.same(dayDate, sheet.now)
            readonly property bool isThisMonth: dayDate.getMonth() === sheet.month
            readonly property string holiday: sheet.small_calendar.holiday(dayDate)
            readonly property bool isChosen: sheet.small_calendar.same(dayDate, sheet.small_calendar.chosenOne)
            x: index % 7 * sheet.cell + 1; y: sheet.rowTop(row) + 2; width: sheet.cell - 2; height: (sheet.plan.heights[row] ?? 0) - 3
            opacity: row === sheet.hiddenRow ? 0 : 1
            activeFocusOnTab: isChosen
            hintLabel: dayDate.toLocaleDateString(Qt.locale(), qsTr("dddd, MMMM d")) + (holiday ? ", " + holiday : "")
            onTapped: { const again = second.running && second.day === index; second.day = index; second.restart(); if (again) sheet.write(); else sheet.pick(dayDate) }
            Keys.onReturnPressed: sheet.write()
            Rectangle { visible: den.isToday; x: number.x - 6; y: number.y; width: number.width + 12; height: number.height; radius: Tokens.radiusS; color: Tokens.fill }
            TextLabel {
                id: number
                x: 12; y: sheet.airy ? 8 : 5; height: 24; verticalAlignment: Text.AlignVCenter; styleName: "emphasis"; font.features: ({ "tnum": 1 })
                color: den.isToday ? Tokens.fillText : !den.isThisMonth ? Tokens.text3 : den.index % 7 > 4 ? Tokens.text2 : Tokens.text
                text: den.dayDate.getDate()
            }
            TextLabel { visible: sheet.cell > 96; anchors { left: number.right; leftMargin: 10; right: parent.right; rightMargin: 4; verticalCenter: number.verticalCenter } styleName: "quiet"; elide: Text.ElideRight; text: den.holiday }
        }
    }
    Repeater {
        model: sheet.weekCount
        Rectangle { required property int index; y: Math.round(sheet.rowTop(index)); width: sheet.width; height: 1; color: Tokens.line; opacity: index === sheet.hiddenRow ? 0 : 1 }
    }
    Repeater {
        model: sheet.plan.chips.length
        EventChip {
            id: chip
            required property int index
            readonly property var p: sheet.plan.chips[index] || ({ u: { od: sheet.now, do: sheet.now }, s: 0, t: 0, l: 0, h: 1, row: 0 })
            u: p.u; two: p.h > 1; before: !!p.before; after: !!p.after; solid: u.allDay || p.t > p.s || before || after
            over: Lanes.isOver(u, sheet.now)
            shouldRevealTime: !solid && !two && metrics.advanceWidth(u.label + "  00:00") < sheet.cell - 40
            x: p.s * sheet.cell + (before ? 0 : sheet.gap); y: sheet.rowTop(p.row) + sheet.head - 3 + p.l * sheet.line
            width: (p.t - p.s + 1) * sheet.cell - (before ? 0 : sheet.gap) - (after ? 0 : sheet.gap); height: p.h * sheet.line - (sheet.line - sheet.chipHeight)
            opacity: p.row === sheet.hiddenRow ? 0 : drag.active ? 0.35 : 1
            onTapped: sheet.calendarEvent(u)
            data: DragHandler {
                id: drag
                property int grabbed: 0
                target: null; enabled: !chip.u.link
                onActiveChanged: {
                    if (active) { const p = chip.mapToItem(sheet, centroid.pressPosition); grabbed = sheet.dayAt(p.x, p.y); ghost.chip = chip }
                    else { const o = ghost.goal < 0 ? 0 : ghost.goal - grabbed, u = chip.u; ghost.chip = null; if (o) sheet.moved(u, o) }
                }
                onCentroidChanged: if (active) { const p = chip.mapToItem(sheet, centroid.position); ghost.x = p.x - ghost.width / 2; ghost.y = p.y - ghost.height / 2; ghost.goal = sheet.dayAt(p.x, p.y) }
            }
        }
    }
    Repeater {
        model: sheet.plan.more.length
        PushButton {
            id: more
            required property int index
            readonly property var p: sheet.plan.more[index] || ({ row: 0, column: 0, l: 0, count: 0 })
            x: p.column * sheet.cell + sheet.gap; y: sheet.rowTop(p.row) + sheet.head - 3 + p.l * sheet.line; width: sheet.cell - 2 * sheet.gap; height: sheet.chipHeight
            opacity: p.row === sheet.hiddenRow ? 0 : 1; activeFocusOnTab: false
            hintLabel: textLabel.text
            onTapped: sheet.pick(Lanes.add(sheet.beginning, p.row * 7 + p.column))
            TextLabel { id: textLabel; x: 6; anchors.verticalCenter: parent.verticalCenter; styleName: "male"; text: more.p.all ? qsTr("%n event(s)", "", more.p.count) : qsTr("and %n more", "", more.p.count) }
        }
    }
    // Target day and the event under the pointer while dragging
    Rectangle {
        visible: ghost.visible && ghost.goal >= 0; z: 8
        readonly property int row: Math.max(0, Math.floor(ghost.goal / 7))
        x: (ghost.goal - row * 7) * sheet.cell + 1; y: sheet.rowTop(row) + 2; width: sheet.cell - 2; height: (sheet.plan.heights[row] ?? 0) - 3
        radius: Tokens.radiusM; color: "transparent"; border { width: Tokens.focusWidth; color: Tokens.accent }
    }
    Rectangle {
        id: ghost
        property var chip: null
        property int goal: -1
        visible: chip !== null; z: 9
        width: Math.min(240, sheet.cell); height: 30; radius: Tokens.radiusM; color: Tokens.raised; border { width: 1; color: Tokens.margin }
        TextLabel { anchors { fill: parent; leftMargin: 10; rightMargin: 8 } verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; styleName: "male"; color: Tokens.text; text: ghost.chip ? ghost.chip.u.label : "" }
    }
}
