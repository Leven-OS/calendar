// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Dialogs
import Design
import Design.Core
import CalendarApp.Core
import "lanes.js" as Lanes

AppWindow {
    id: window
    title: qsTr("Calendar")
    defaults: Qt.size(1180, 760)
    minimumWidth: 820; minimumHeight: 560
    visible: true
    ownHeader: true
    property date now: new Date()
    property string view: "month"
    property bool shouldRevealDay: true
    readonly property string query: search.opened ? search.text.trim() : ""
    Timer { interval: 20000; repeat: true; running: true; onTriggered: { window.now = new Date(); if (!shown.same(window.now, shown.today)) shown.today = window.now } }
    ShownMonth { id: shown }

    function goToDay(d) { shown.choose(Lanes.atStart(d)); search.closeUp() }
    function freshOne(z) {
        const v = shown.chosenOne
        adjustment.populate(z || { label: "", allDay: true, od: Lanes.atStart(v), do: Lanes.atStart(v), recurrence: 0, remind: 360 })
    }
    function reveal(u) { preview.reveal(u) }
    function erase(u) {
        // Repeating events ask which ones in the form
        if (Calendar.assignment(u.uid, u.original).recurrence !== 0) { edit(u); return }
        const error = Calendar.erase(u.uid, u.original, false)
        if (error) message.error(error); else notify(qsTr("Deleted: %1").arg(u.label))
    }
    function edit(u) { adjustment.populate(Calendar.assignment(u.uid, u.original)) }
    function write() { shouldRevealDay = true; panel.write() }
    function move(u, days, minutes) {
        const z = Calendar.assignment(u.uid, u.original), offset = d => new Date(d.getFullYear(), d.getMonth(), d.getDate() + days, d.getHours(), d.getMinutes() + minutes)
        // One occurrence of a series moves alone
        z.od = offset(u.od); z.do = offset(u.do)
        const error = Calendar.save(z, z.recurrence !== 0)
        if (error) { message.error(error); return }
        const day = z.od.toLocaleDateString(Qt.locale(), qsTr("dddd, MMMM d"))
        notify(qsTr("Moved to %1").arg(u.allDay ? day : day + ", " + z.od.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)))
    }
    function notify(text) { message.notify(text, qsTr("Undo"), () => window.undo()) }
    function undo() { const ch = Calendar.undo(); if (ch) message.error(ch); else message.closeUp() }
    Connections {
        target: Calendar
        function onWantsDay(den) { window.goToDay(den) }
        function onWantsLink(address) { addLink.reveal(address) }
        function onFileError(text) { message.error(text) }
    }
    readonly property bool writes: activeFocusItem instanceof TextInput || activeFocusItem instanceof TextEdit
    Shortcut { sequences: [StandardKey.New]; onActivated: window.write() }
    Shortcut { sequences: [StandardKey.Find]; onActivated: search.open_up() }
    Shortcut { sequences: [StandardKey.Undo]; enabled: Calendar.canUndo && !window.writes; onActivated: window.undo() }
    Shortcut { sequence: "Alt+P"; onActivated: window.shouldRevealDay = !window.shouldRevealDay }
    Shortcut { sequence: "PgUp"; enabled: !window.writes; onActivated: header.offset(-1) }
    Shortcut { sequence: "PgDown"; enabled: !window.writes; onActivated: header.offset(1) }
    Shortcut { sequence: "Home"; enabled: !window.writes; onActivated: shown.goToToday() }

    Item {
        id: header
        width: parent.width; height: 60; z: 2
        readonly property bool moves: window.view !== "list" && window.query === ""
        function offset(o) { if (!moves) return; if (window.view === "week") shown.choose(Lanes.add(shown.chosenOne, 7 * o)); else shown.step(o) }
        WindowHandle { anchors.fill: parent }
        Row {
            anchors { left: parent.left; leftMargin: Tokens.space3; verticalCenter: parent.verticalCenter } spacing: Tokens.space1
            // Arrows point where the view travels
            IconButton { enabled: header.moves; character: window.view === "month" ? "up" : "toLeft"; hintLabel: window.view === "week" ? qsTr("Previous week") : qsTr("Previous month"); onTapped: header.offset(-1) }
            IconButton { enabled: header.moves; character: window.view === "month" ? "down" : "toRight"; hintLabel: window.view === "week" ? qsTr("Next week") : qsTr("Next month"); onTapped: header.offset(1) }
            Item { width: Tokens.space1; height: 1 }
            Row {
                anchors.verticalCenter: parent.verticalCenter; spacing: Tokens.space2
                readonly property date start: Lanes.add(shown.chosenOne, -(shown.chosenOne.getDay() - (Settings.firstDayOfWeek || Qt.locale().firstDayOfWeek) + 7) % 7)
                function monthName(m) { const t = Qt.locale().standaloneMonthName(m); return t.charAt(0).toUpperCase() + t.slice(1) }
                TextLabel {
                    id: heading
                    styleName: "big"; font.weight: Tokens.weightStrong; Accessible.role: Accessible.Heading; Accessible.name: text
                    text: {
                        if (window.query) return qsTr("Search results")
                        if (window.view === "list") return qsTr("Coming days")
                        if (window.view === "month") return parent.monthName(shown.month)
                        const a = parent.start.getMonth(), b = Lanes.add(parent.start, 6).getMonth()
                        return a === b ? parent.monthName(a) : parent.monthName(a) + " – " + Qt.locale().standaloneMonthName(b)
                    }
                }
                TextLabel { visible: header.moves && header.width > 900; styleName: "big"; font.weight: Tokens.weightDisplay; color: Tokens.text2; text: window.view === "week" ? Lanes.add(parent.start, 6).getFullYear() : shown.year }
            }
            Item { width: Tokens.space1; height: 1 }
            TextButton { visible: !shown.same(shown.chosenOne, shown.today) || window.view === "month" && (shown.month !== shown.today.getMonth() || shown.year !== shown.today.getFullYear()); text: qsTr("Today"); onTapped: shown.goToToday() }
        }
        Row {
            anchors { right: controls.left; rightMargin: Tokens.space2; verticalCenter: parent.verticalCenter } spacing: Tokens.space1
            IconButton { opacity: enabled ? 1 - search.progress : 0; enabled: Calendar.canUndo && !search.opened; character: "back"; hintLabel: qsTr("Undo the last change"); onTapped: window.undo() }
            Switching { enabled: !search.opened; opacity: 1 - search.progress; options: [["month", qsTr("Month")], ["week", qsTr("Week")], ["list", qsTr("List")]]; value: window.view; onChosenCount: h => window.view = h }
            GrowingSearch { id: search; hint: qsTr("Search events") }
            IconButton {
                id: calendars
                hintLabel: qsTr("Calendars"); onTapped: calendarsMenu.open_up(calendars)
                Grid { anchors.centerIn: parent; columns: 2; spacing: 3; Repeater { model: ["mint", "apricot", "blue", "purple"]; Dot { required property string modelData; width: 7; height: 7; radius: 2.5; tint: modelData } } }
            }
            IconButton { quiet: true; chosen: window.shouldRevealDay; character: "paneRight"; hintLabel: qsTr("Day overview (Alt+P)"); onTapped: window.shouldRevealDay = !window.shouldRevealDay }
        }
        WindowControls { id: controls; anchors { right: parent.right; rightMargin: Tokens.space1; verticalCenter: parent.verticalCenter } }
    }
    Item {
        id: body
        anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom }
        Notice { id: brokenNotice; x: Tokens.space4; width: parent.width - 2 * x; kind: "warning"; property bool dismissed: false; text: Calendar.brokenCount && !dismissed ? qsTr("%n event(s) can't be read. The files stay as they are.", "", Calendar.brokenCount) : ""; onClosed: dismissed = true }
        Item {
            id: area
            anchors { top: brokenNotice.bottom; left: parent.left; right: panel.visible ? panel.left : parent.right; bottom: parent.bottom; leftMargin: Tokens.space4; rightMargin: panel.visible ? Tokens.space3 : Tokens.space4; bottomMargin: Tokens.space3 }
            component Fade: NumberAnimation { duration: Tokens.durationMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Tokens.moveCurve }
            MonthView {
                anchors.fill: parent; visible: opacity > 0; opacity: window.view === "month" && !window.query ? 1 : 0; enabled: opacity === 1
                small_calendar: shown; now: window.now
                onCalendarEvent: u => window.reveal(u); onMoved: (u, days) => window.move(u, days, 0); onWrite: window.write()
                Behavior on opacity { Fade {} }
            }
            WeekView {
                anchors.fill: parent; visible: opacity > 0; opacity: window.view === "week" && !window.query ? 1 : 0; enabled: opacity === 1
                small_calendar: shown; now: window.now
                onCalendarEvent: u => window.reveal(u); onMoved: (u, days, minutes) => window.move(u, days, minutes); onWrite: window.write()
                onDrawn: (od, to_) => window.freshOne({ label: "", allDay: false, od: od, do: to_, recurrence: 0, remind: 60 })
                Behavior on opacity { Fade {} }
            }
            List {
                anchors.fill: parent; visible: opacity > 0; opacity: window.view === "list" || window.query !== "" ? 1 : 0
                small_calendar: shown; now: window.now; query: window.query
                onCalendarEvent: u => window.reveal(u)
                Behavior on opacity { Fade {} }
            }
        }
        DayPanel {
            id: panel
            visible: window.shouldRevealDay
            anchors { top: parent.top; right: parent.right; bottom: parent.bottom; rightMargin: Tokens.space4; bottomMargin: Tokens.space4 }
            width: window.width < 900 ? 256 : window.width < 1000 ? 272 : 296
            small_calendar: shown; now: window.now; shouldRevealNext: window.view !== "list"
            onCalendarEvent: u => window.reveal(u)
            onDetailed: z => window.freshOne(z)
            onAdded: label => window.notify(qsTr("Added: %1").arg(label))
            onUnavailable: text => message.error(text)
        }
    }
    Message { id: message; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Tokens.space5 } }
    CalendarsMenu { id: calendarsMenu; onEdited: id => linkEdit.populate(id); onWantsLink: addLink.reveal(""); onWantsFile: file.open() }
    FileDialog {
        id: file
        title: qsTr("Add events from a file")
        nameFilters: [qsTr("Calendars") + " (*.ics *.ical *.ifb)", qsTr("All files") + " (*)"]
        onAccepted: Calendar.openFile(selectedFile)
    }
    Adjustment { id: adjustment; onDone: (co, label) => window.notify((co === "added" ? qsTr("Added: %1") : co === "erased" ? qsTr("Deleted: %1") : qsTr("Saved: %1")).arg(label)) }
    Preview { id: preview; onConfirmed: window.edit(u); onWantsErase: u => window.erase(u) }
    AddLink { id: addLink; onDone: label => message.notify(qsTr("Added: %1").arg(label)) }
    LinkEdit { id: linkEdit; onUnavailable: text => message.error(text); onRemoved: label => message.notify(qsTr("Removed: %1").arg(label), qsTr("Undo"), () => Calendar.restoreLink()) }
    Upload { onDone: text => window.notify(text); onUnavailable: text => message.error(text) }
}
