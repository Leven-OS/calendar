// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

Form {
    id: preview
    property var u: ({})
    readonly property var calendar: Calendar.links.find(o => o.id === u.link) || ({ label: "", tint: "" })
    function reveal(calendarEvent) { u = calendarEvent; open_up() }
    headline: u.label || qsTr("Untitled")
    cancelButton: qsTr("Close")
    Column {
        width: parent.width; spacing: Tokens.space4
        WhenWhere { u: preview.u; withHeading: false }
        Flickable {
            visible: note.text !== ""
            x: Tokens.space5; width: parent.width - 2 * x; height: Math.min(note.height, 180); contentHeight: note.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            id: scrollTarget
            TextLabel { id: note; width: parent.width - Tokens.space3; wrapMode: Text.Wrap; text: preview.u.note || "" }
            Offset { parent: scrollTarget; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } place: scrollTarget.contentY; total: scrollTarget.contentHeight; window: scrollTarget.height; onTo: p => scrollTarget.contentY = p }
        }
        Row {
            x: Tokens.space5; width: parent.width - 2 * x; spacing: Tokens.space2
            Dot { id: dot; y: 6; tint: preview.calendar.tint }
            TextLabel { width: parent.width - dot.width - Tokens.space2; wrapMode: Text.Wrap; styleName: "male"; text: qsTr("From the calendar “%1”. You can change it only where the calendar comes from.").arg(preview.calendar.label) }
        }
    }
}
