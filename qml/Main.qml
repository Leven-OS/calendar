// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Dialogs
import Design
import CalendarApp.Core

AppWindow {
    id: window
    title: qsTr("Calendar")
    defaults: Qt.size(1120, 740)
    minimumWidth: 820; minimumHeight: 560
    visible: true
    sidebar: Tokens.sizeSidebarSettings
    property date today: new Date()
    property string view: "month"
    readonly property string query: searching.text.trim()
    Timer { interval: 20000; repeat: true; running: true; onTriggered: { const t = new Date(); if (!small_calendar.same(t, window.today)) window.today = t } }

    function goToDay(d) { small_calendar.year = d.getFullYear(); small_calendar.month = d.getMonth(); small_calendar.chosenOne = d; searching.text = "" }
    function freshOne(z) {
        const v = small_calendar.chosenOne
        adjustment.populate(z || { label: "", allDay: true, od: new Date(v.getFullYear(), v.getMonth(), v.getDate()), do: new Date(v.getFullYear(), v.getMonth(), v.getDate()), recurrence: 0, remind: 360 })
    }
    function reveal(u) { if (u.link) preview.reveal(u); else adjustment.populate(Calendar.assignment(u.uid, u.original)) }
    function notify(text) { message.notify(text, qsTr("Undo"), () => window.undo()) }
    function undo() { const ch = Calendar.undo(); if (ch) message.error(ch); else message.closeUp() }
    Connections {
        target: Calendar
        function onWantsDay(den) { window.goToDay(den) }
        function onWantsLink(address) { addLink.reveal(address) }
        function onFileError(text) { message.error(text) }
    }
    Shortcut { sequences: [StandardKey.New]; onActivated: window.freshOne(null) }
    Shortcut { sequences: [StandardKey.Find]; onActivated: searching.takeFocus() }
    Shortcut { sequences: [StandardKey.Undo]; enabled: Calendar.canUndo && !(window.activeFocusItem instanceof TextInput) && !(window.activeFocusItem instanceof TextEdit); onActivated: window.undo() }

    Item {
        id: bar
        width: window.sidebar; height: parent.height
        Column {
            id: onTop
            y: Tokens.space3; width: parent.width; spacing: Tokens.space3
            TextButton { x: Tokens.space3; least: parent.width - 2 * x; main: true; text: qsTr("New event"); onTapped: window.freshOne(null) }
            Field { id: searching; x: Tokens.space3; width: parent.width - 2 * x; character: "searchField"; hint: qsTr("Search events"); onCancelled: text = "" }
            Month {
                id: small_calendar
                width: parent.width; height: implicitHeight; loose: true; today: window.today
                days: { Calendar.version; return Calendar.days(new Date(year, month, -6), new Date(year, month + 1, 14)) }
            }
        }
        ListView {
            id: calendars
            anchors { left: parent.left; right: parent.right; top: onTop.bottom; topMargin: Tokens.space3; bottom: below.top }
            clip: true; boundsBehavior: Flickable.StopAtBounds
            model: Calendar.links.length
            delegate: SidebarEntry {
                id: entry
                required property int index
                readonly property var o: Calendar.links[index] || ({ label: "", tint: "stone", concealed: false, error: "" })
                dot: o.tint; text: o.label; opacity: o.concealed ? 0.55 : 1; toRight: o.error ? 32 : 0
                Accessible.role: Accessible.Button
                Accessible.description: o.error
                onTapped: linkEdit.populate(o.id)
                Character { visible: entry.o.error !== ""; anchors { right: parent.right; rightMargin: Tokens.space4; verticalCenter: parent.verticalCenter } name: "warnings"; extent: 16; tint: Tokens.warning }
            }
            Offset { parent: calendars; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } place: calendars.contentY; total: calendars.contentHeight; window: calendars.height; onTo: p => calendars.contentY = p }
        }
        Column {
            id: below
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: Tokens.space2 }
            SidebarEntry { character: "internet"; text: qsTr("Add from a link"); onTapped: addLink.reveal("") }
            SidebarEntry { character: "downloads"; text: qsTr("Add from a file"); onTapped: file.open() }
        }
    }
    FileDialog {
        id: file
        title: qsTr("Add events from a file")
        nameFilters: [qsTr("Calendars") + " (*.ics *.ical *.ifb)", qsTr("All files") + " (*)"]
        onAccepted: Calendar.openFile(selectedFile)
    }
    Item {
        id: body
        anchors { left: bar.right; right: parent.right; top: parent.top; bottom: parent.bottom }
        ToolbarRow {
            id: toolRow
            Row {
                visible: !window.query
                anchors { left: parent.left; leftMargin: Tokens.space1; verticalCenter: parent.verticalCenter } spacing: Tokens.space1
                IconButton { character: "toLeft"; hintLabel: qsTr("Previous month"); onTapped: small_calendar.offset(-1) }
                IconButton { character: "toRight"; hintLabel: qsTr("Next month"); onTapped: small_calendar.offset(1) }
                TextButton { text: qsTr("Today"); onTapped: small_calendar.goToToday() }
            }
            TextLabel {
                anchors { left: parent.left; leftMargin: window.query ? Tokens.space2 : 168; right: toRight.left; rightMargin: Tokens.space2; verticalCenter: parent.verticalCenter }
                styleName: "headline"; elide: Text.ElideRight
                text: { if (window.query) return qsTr("Search results"); const m = Qt.locale().standaloneMonthName(small_calendar.month); return m.charAt(0).toUpperCase() + m.slice(1) + " " + small_calendar.year }
            }
            Row {
                id: toRight
                anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: Tokens.space2
                IconButton { character: "back"; hintLabel: qsTr("Undo the last change"); enabled: Calendar.canUndo; onTapped: window.undo() }
                Switching { visible: !window.query; options: [["month", qsTr("Month")], ["list", qsTr("List")]]; value: window.view; onChosenCount: h => window.view = h }
            }
        }
        Notice { id: brokenNotice; anchors { top: toolRow.bottom; left: parent.left; right: parent.right; leftMargin: Tokens.space3; rightMargin: Tokens.space3 } kind: "warning"; property bool dismissed: false; text: Calendar.brokenCount && !dismissed ? qsTr("%n event(s) can't be read. The files stay as they are.", "", Calendar.brokenCount) : ""; onClosed: dismissed = true }
        Item {
            id: area
            anchors { top: brokenNotice.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Tokens.space3; rightMargin: Tokens.space3; bottomMargin: Tokens.space3 }
            BigMonth {
                anchors.fill: parent; visible: window.view === "month" && !window.query
                small_calendar: small_calendar; today: window.today
                onDay: (when, kde) => dayCard.open_up(when, kde)
                onCalendarEvent: u => window.reveal(u)
            }
            List {
                anchors.fill: parent; visible: window.view === "list" || window.query !== ""
                small_calendar: small_calendar; today: window.today; query: window.query
                onCalendarEvent: u => window.reveal(u)
            }
        }
        Message { id: message; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Tokens.space5 } }
    }
    DayCard {
        id: dayCard
        small_calendar: small_calendar
        onCalendarEvent: u => window.reveal(u)
        onDetailed: z => window.freshOne(z)
        onAdded: label => window.notify(qsTr("Added: %1").arg(label))
        onUnavailable: text => message.error(text)
    }
    Adjustment { id: adjustment; onDone: (co, label) => window.notify((co === "added" ? qsTr("Added: %1") : co === "erased" ? qsTr("Deleted: %1") : qsTr("Saved: %1")).arg(label)) }
    Preview { id: preview }
    AddLink { id: addLink; onDone: label => message.notify(qsTr("Added: %1").arg(label)) }
    LinkEdit { id: linkEdit; onUnavailable: text => message.error(text); onRemoved: label => message.notify(qsTr("Removed: %1").arg(label), qsTr("Undo"), () => Calendar.restoreLink()) }
    Upload { onDone: text => window.notify(text); onUnavailable: text => message.error(text) }
}
