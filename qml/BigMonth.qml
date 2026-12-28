// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import Design.Core
import CalendarApp.Core

Item {
    id: cast
    required property Month small_calendar
    required property date today
    signal day(date when, Item kde)
    signal calendarEvent(var u)
    readonly property date first: new Date(small_calendar.year, small_calendar.month, 1)
    readonly property int weekStart: Settings.firstDayOfWeek > 0 ? Settings.firstDayOfWeek : Qt.locale().firstDayOfWeek
    readonly property date beginning: new Date(small_calendar.year, small_calendar.month, 1 - (first.getDay() - weekStart + 7) % 7)
    readonly property int weekCount: Math.ceil((Math.round((first - beginning) / 86400000) + new Date(small_calendar.year, small_calendar.month + 1, 0).getDate()) / 7)
    readonly property var days: { Calendar.version; return Calendar.days(beginning, new Date(beginning.getFullYear(), beginning.getMonth(), beginning.getDate() + 41)) }
    readonly property int breadth: Math.floor((width - 6 * between) / 7)
    readonly property int tallness: Math.floor((height - head.height - (weekCount - 1) * between) / weekCount)
    readonly property int between: 4
    readonly property int digitPlaces: Math.max(1, Math.floor((tallness - 36) / 24))
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; property real o: 0; onWheel: k => { o += k.angleDelta.y; if (Math.abs(o) >= 120) { cast.small_calendar.offset(o > 0 ? -1 : 1); o = 0 } } }
    Row {
        id: head
        height: 28; spacing: cast.between
        Repeater { model: 7; TextLabel { required property int index; width: cast.breadth; height: 28; leftPadding: 10; verticalAlignment: Text.AlignVCenter; styleName: "male"; text: Qt.locale().standaloneDayName((cast.weekStart + index) % 7, Locale.LongFormat); elide: Text.ElideRight } }
    }
    Repeater {
        model: cast.weekCount * 7
        Item {
            id: popupWindow
            required property int index
            readonly property date dayDate: new Date(cast.beginning.getFullYear(), cast.beginning.getMonth(), cast.beginning.getDate() + index)
            readonly property bool isToday: cast.small_calendar.same(dayDate, cast.today)
            readonly property bool isThisMonth: dayDate.getMonth() === cast.small_calendar.month
            readonly property string holiday: cast.small_calendar.holiday(dayDate)
            readonly property var events: cast.days[cast.small_calendar.key(dayDate)] || []
            readonly property int shouldReveal: events.length > digitPlaces ? digitPlaces - 1 : events.length
            readonly property int digitPlaces: Math.max(1, cast.digitPlaces - (holiday ? 1 : 0))
            x: index % 7 * (cast.breadth + cast.between); y: head.height + Math.floor(index / 7) * (cast.tallness + cast.between)
            width: cast.breadth; height: cast.tallness
            opacity: isThisMonth ? 1 : 0.5
            PushButton {
                anchors.fill: parent
                backdrop: popupWindow.isThisMonth ? Tokens.card : "transparent"
                quiet: true; chosen: cast.small_calendar.same(popupWindow.dayDate, cast.small_calendar.chosenOne)
                hintLabel: popupWindow.dayDate.toLocaleDateString(Qt.locale(), "d. MMMM") + (popupWindow.holiday ? ", " + popupWindow.holiday : "") + (popupWindow.events.length ? ", " + qsTr("%n event(s)", "", popupWindow.events.length) : "")
                onTapped: { cast.small_calendar.chosenOne = popupWindow.dayDate; cast.day(popupWindow.dayDate, popupWindow) }
            }
            Rectangle { visible: popupWindow.isToday; x: 5; y: 5; width: Math.max(26, number.implicitWidth + 12); height: 26; radius: Tokens.radiusS; color: Tokens.fill }
            TextLabel { id: number; x: popupWindow.isToday ? 5 + (Math.max(26, implicitWidth + 12) - implicitWidth) / 2 : 10; y: 5; height: 26; verticalAlignment: Text.AlignVCenter; styleName: popupWindow.isToday ? "emphasis" : "text"; color: popupWindow.isToday ? Tokens.fillText : Tokens.text; text: popupWindow.dayDate.getDate() }
            Column {
                x: 4; y: 34; width: parent.width - 8; spacing: 2
                TextLabel { visible: text !== ""; x: 6; width: parent.width - 8; height: 20; verticalAlignment: Text.AlignVCenter; styleName: "male"; elide: Text.ElideRight; text: popupWindow.holiday }
                Repeater {
                    model: popupWindow.shouldReveal
                    CalendarEvent { required property int index; width: parent.width; u: popupWindow.events[index] || ({ od: popupWindow.dayDate }); den: popupWindow.dayDate; onTapped: cast.calendarEvent(u) }
                }
                TextLabel { visible: popupWindow.events.length > popupWindow.shouldReveal; x: 6; height: 22; verticalAlignment: Text.AlignVCenter; styleName: "male"; text: popupWindow.shouldReveal ? qsTr("and %n more", "", popupWindow.events.length - popupWindow.shouldReveal) : qsTr("%n event(s)", "", popupWindow.events.length) }
            }
        }
    }
}
