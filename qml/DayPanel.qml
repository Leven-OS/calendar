// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import Design.Core
import CalendarApp.Core
import "lanes.js" as Lanes

// The chosen day: its events, what comes next and one line for a new event
Item {
    id: panel
    required property ShownMonth small_calendar
    required property date now
    property bool shouldRevealNext: true
    readonly property date den: small_calendar.chosenOne
    readonly property bool isToday: small_calendar.same(den, now)
    readonly property var events: { Calendar.version; return Calendar.occurrences(den, den) }
    readonly property var following: isToday ? events.find(u => !u.allDay && u.od > now) : undefined
    readonly property var later: { Calendar.version; const d = Lanes.add(den, 1); return Calendar.occurrences(d, Lanes.add(den, 366)).filter(u => u.od >= d).slice(0, 2) }
    readonly property var freshOne: Calendar.quick(pole.text, den)
    signal calendarEvent(var u)
    signal detailed(var z)
    signal added(string label)
    signal unavailable(string text)
    function write() { pole.takeFocus() }
    function time(d) { return d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) }
    function save() {
        if (!freshOne.label) return
        const label = freshOne.label, error = Calendar.save(freshOne, false)
        if (error) { unavailable(error); return }
        pole.text = ""; added(label)
    }
    function relative() {
        const o = Lanes.between(small_calendar.today, den)
        return o === 0 ? qsTr("today") : o === 1 ? qsTr("tomorrow") : o === -1 ? qsTr("yesterday") : o > 0 ? qsTr("in %n day(s)", "", o) : qsTr("%n day(s) ago", "", -o)
    }
    function soon(d) {
        const m = Math.ceil((d - now) / 60000)
        return m < 60 ? qsTr("in %1 min").arg(m) : m % 60 ? qsTr("in %1 h %2 min").arg(Math.floor(m / 60)).arg(m % 60) : qsTr("in %1 h").arg(m / 60)
    }
    Cutout {
        id: heading
        width: parent.width; height: 144
        Image { anchors.fill: parent; source: Settings.wallpaper.toString() ? Settings.wallpaper : Tokens.wallpaper; sourceSize.width: 1100; fillMode: Image.PreserveAspectCrop; asynchronous: true; onStatusChanged: if (status === Image.Error) source = Tokens.wallpaper }
        // Keeps white text readable on any wallpaper
        Rectangle { anchors.fill: parent; color: Tokens.shadow; opacity: 0.55 }
        TextLabel { id: weekday; x: 20; y: 16; styleName: "emphasis"; color: Tokens.fillText; text: { const t = Qt.locale().standaloneDayName(panel.den.getDay(), Locale.LongFormat); return t.charAt(0).toUpperCase() + t.slice(1) } }
        TextLabel { anchors { right: parent.right; rightMargin: 20; baseline: weekday.baseline } styleName: "male"; color: Tokens.fillText; text: panel.relative() }
        TextLabel { id: number; x: 17; anchors { bottom: parent.bottom; bottomMargin: 10 } font.pixelSize: Tokens.fontDisplay; font.weight: Tokens.weightDisplay; font.features: ({ "tnum": 1 }); color: Tokens.fillText; text: panel.den.getDate() }
        TextLabel { anchors { left: number.right; leftMargin: 12; right: parent.right; rightMargin: 12; baseline: number.baseline } elide: Text.ElideRight; styleName: "headline"; font.weight: Tokens.weightText; color: Tokens.fillText; text: Qt.locale().monthName(panel.den.getMonth()) + (panel.den.getFullYear() === panel.now.getFullYear() ? "" : " " + panel.den.getFullYear()) }
    }
    Flickable {
        id: scrollTarget
        anchors { top: heading.bottom; topMargin: Tokens.space3; bottom: quick.top; bottomMargin: Tokens.space2 }
        width: parent.width; contentHeight: column.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: column
            width: parent.width
            TextLabel { visible: text !== ""; x: Tokens.space2; width: parent.width - 2 * x; height: visible ? 32 : 0; elide: Text.ElideRight; color: Tokens.text2; text: panel.small_calendar.holiday(panel.den) }
            TextLabel { visible: panel.events.length === 0; x: Tokens.space2; height: visible ? 32 : 0; color: Tokens.text2; text: qsTr("Nothing planned") }
            Repeater {
                model: panel.events.length
                PushButton {
                    id: entry
                    required property int index
                    readonly property var u: panel.events[index] || ({ od: panel.den, do: panel.den, label: "", spot: "", allDay: true })
                    readonly property bool over: panel.isToday && Lanes.isOver(u, panel.now)
                    readonly property bool isNext: !!panel.following && panel.following.uid === u.uid && panel.following.od.getTime() === u.od.getTime()
                    readonly property bool manyDays: Lanes.between(u.od, Lanes.lastDay(u)) > 0
                    width: column.width; height: u.allDay ? lines.height + 12 : Math.max(lines.height, 40) + 20
                    hintLabel: (u.allDay ? "" : panel.time(u.od) + " ") + (u.label || qsTr("Untitled"))
                    onTapped: panel.calendarEvent(u)
                    Column {
                        visible: !entry.u.allDay; x: 4; width: 44; y: lines.y
                        TextLabel { width: parent.width; height: entry.isNext ? 24 : 19; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignRight; styleName: entry.over ? "text" : "emphasis"; color: entry.over ? Tokens.text2 : Tokens.text; font.features: ({ "tnum": 1 }); text: panel.time(entry.u.od) }
                        TextLabel { width: parent.width; horizontalAlignment: Text.AlignRight; styleName: "quiet"; font.features: ({ "tnum": 1 }); text: panel.time(entry.u.do) }
                    }
                    Dot { id: bar; x: entry.u.allDay ? 8 : 62; y: lines.y; width: 3; height: lines.height; radius: 1.5; opacity: entry.over ? 0.5 : 1; tint: entry.u.link ? Calendar.linkColor(entry.u.link) : Tokens.tint }
                    Column {
                        id: lines
                        anchors { left: bar.right; leftMargin: 14; right: parent.right; rightMargin: Tokens.space2 } y: entry.u.allDay ? 6 : 10
                        TextLabel { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; styleName: entry.isNext ? "headline" : entry.over ? "text" : "emphasis"; color: entry.over ? Tokens.text2 : Tokens.text; text: entry.u.label || qsTr("Untitled") }
                        TextLabel { visible: text !== ""; width: parent.width; elide: Text.ElideRight; styleName: entry.over ? "quiet" : "male"; text: entry.manyDays ? qsTr("until %1").arg(Lanes.lastDay(entry.u).toLocaleDateString(Qt.locale(), qsTr("MMMM d"))) : entry.u.spot }
                        TextLabel { visible: entry.isNext; styleName: "male"; color: Tokens.accent; text: entry.isNext ? panel.soon(entry.u.od) : "" }
                    }
                }
            }
            Column {
                // Shown only when the day itself leaves room
                visible: panel.shouldRevealNext && panel.later.length > 0 && y + 48 + panel.later.length * 34 <= scrollTarget.height
                width: parent.width
                TextLabel { x: Tokens.space2; height: 48; verticalAlignment: Text.AlignBottom; bottomPadding: 6; styleName: "quiet"; text: qsTr("After that") }
                Repeater {
                    model: panel.later.length
                    PushButton {
                        id: after
                        required property int index
                        readonly property var u: panel.later[index] || ({ od: panel.den, label: "", allDay: true })
                        width: column.width; height: 34; hintLabel: u.label
                        onTapped: panel.small_calendar.choose(Lanes.atStart(u.od))
                        TextLabel { x: 4; width: 44; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; styleName: "male"; text: Lanes.between(panel.den, after.u.od) < 7 ? Qt.locale().standaloneDayName(after.u.od.getDay(), Locale.ShortFormat) : after.u.od.toLocaleDateString(Qt.locale(), qsTr("M/d")) }
                        Dot { x: 62; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 14; radius: 1.5; tint: after.u.link ? Calendar.linkColor(after.u.link) : Tokens.tint }
                        TextLabel { anchors { left: parent.left; leftMargin: 79; right: hour.left; rightMargin: Tokens.space2; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: after.u.label || qsTr("Untitled") }
                        TextLabel { id: hour; anchors { right: parent.right; rightMargin: Tokens.space2; verticalCenter: parent.verticalCenter } styleName: "quiet"; font.features: ({ "tnum": 1 }); text: after.u.allDay ? "" : panel.time(after.u.od) }
                    }
                }
            }
        }
    }
    Offset { anchors { right: parent.right; top: scrollTarget.top; bottom: scrollTarget.bottom } place: scrollTarget.contentY; total: scrollTarget.contentHeight; window: scrollTarget.height; onTo: p => scrollTarget.contentY = p }
    Column {
        id: quick
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom } spacing: Tokens.space2
        TextLabel {
            visible: text !== ""; x: Tokens.space1; width: parent.width - 2 * x; wrapMode: Text.Wrap; styleName: "male"
            text: panel.freshOne.label ? panel.freshOne.allDay ? qsTr("All day. You will be reminded the day before.") : qsTr("%1 to %2. You will be reminded an hour before.").arg(panel.time(panel.freshOne.od)).arg(panel.time(panel.freshOne.do)) : pole.input.activeFocus ? qsTr("Write for example Dentist 14:30") : ""
        }
        TextButton { visible: !!panel.freshOne.label; text: qsTr("More options"); onTapped: { const z = panel.freshOne; pole.text = ""; panel.detailed(z) } }
        Field { id: pole; width: parent.width; height: Tokens.sizeSearch; character: "plus"; hint: qsTr("New event"); onConfirmed: panel.save(); onCancelled: { text = ""; panel.forceActiveFocus() } }
    }
}
