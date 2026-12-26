// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

Form {
    id: adjustment
    property var backSide: ({})
    property bool onlyThis: true
    property date od: new Date()
    property date to_: new Date()
    property bool allDay: true
    property int recurrence: 0
    property var repeatUntil: null
    property int remind: without
    readonly property int without: -2147483648
    readonly property bool freshOne: !backSide.uid
    // Occurrence of a recurring event: ask what the change applies to
    readonly property bool occurrence: !freshOne && backSide.recurrence !== 0
    readonly property bool series: !occurrence || !onlyThis
    signal done(string co, string label)
    breadth: 500; closeItself: false
    headline: freshOne ? qsTr("New event") : qsTr("Edit event")
    confirmButton: qsTr("Save")
    canConfirm: label.text.trim() !== "" && (allDay || timeFrom.valid && timeTo.valid) && to_ >= od
    function den(d, o) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() + (o || 0)) }
    function withTime(d, minutes) { return new Date(d.getFullYear(), d.getMonth(), d.getDate(), Math.floor(minutes / 60), minutes % 60) }
    function dayCount(a, b) { return Math.round((den(b) - den(a)) / 86400000) }
    function time(d) { return d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) }
    function populate(assignment) {
        backSide = assignment; onlyThis = true; error.text = ""
        label.text = backSide.label || ""; spot.text = backSide.spot || ""; note.text = backSide.note || ""
        allDay = backSide.allDay; od = backSide.od; to_ = backSide.do; recurrence = backSide.recurrence; repeatUntil = backSide.repeatUntil || null; remind = backSide.remind
        timeFrom.text = time(od); timeTo.text = time(to_)
        open_up(); label.takeFocus()
        scrollTarget.contentY = 0
    }
    // The end moves with the start, duration stays
    function setFrom(d) {
        const len = to_ - od, o = dayCount(od, to_)
        od = d
        to_ = allDay ? den(d, o) : new Date(d.getTime() + Math.max(0, len))
        if (!allDay) timeTo.text = time(to_)
        if (repeatUntil && repeatUntil < den(od)) repeatUntil = den(od)
    }
    function setTo(d) { to_ = d }
    function toggleAllDay(yes) {
        allDay = yes
        if (yes) { od = den(od); to_ = den(to_) }
        else {
            const t = new Date()
            od = withTime(od, den(od).getTime() === den(t).getTime() ? Math.min(23, t.getHours() + 1) * 60 : 540)
            to_ = new Date(od.getTime() + 3600000 + dayCount(od, to_) * 86400000)
            timeFrom.text = time(od); timeTo.text = time(to_)
        }
        if (remind !== without) remind = yes ? 360 : 60
    }
    function collect() {
        return { uid: backSide.uid || "", original: backSide.original, label: label.text, spot: spot.text, note: note.text, allDay: allDay, od: od, do: to_, recurrence: recurrence, repeatUntil: recurrence ? repeatUntil : null, remind: remind }
    }
    onConfirmed: {
        const ch = Calendar.save(collect(), occurrence && onlyThis)
        if (ch) { error.text = ch; scrollTarget.contentY = 0; return }
        closeUp(); done(freshOne ? "added" : "changed", label.text.trim())
    }
    function erase() {
        const ch = Calendar.erase(backSide.uid, backSide.original, occurrence && onlyThis)
        if (ch) { error.text = ch; scrollTarget.contentY = 0; return }
        closeUp(); done("erased", backSide.label)
    }
    Flickable {
        id: scrollTarget
        x: Tokens.space2; width: parent.width - 2 * x; height: Math.min(contentHeight, adjustment.height - 200)
        contentHeight: column.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        function reveal(p) { contentY = 0 }
        Offset { parent: scrollTarget; anchors { right: parent.right; rightMargin: -Tokens.space2; top: parent.top; bottom: parent.bottom } place: scrollTarget.contentY; total: scrollTarget.contentHeight; window: scrollTarget.height; onTo: p => scrollTarget.contentY = p }
        Column {
            id: column
            width: parent.width
            readonly property int kraj: Tokens.space4
            Notice { id: error; x: column.kraj; width: parent.width - 2 * x; onClosed: text = "" }
            Item {
                visible: adjustment.occurrence; width: parent.width; height: Tokens.sizeControl + Tokens.space3
                Switching { x: column.kraj; options: [["thisOne", qsTr("Only this day")], ["everything", qsTr("All repeats")]]; value: adjustment.onlyThis ? "thisOne" : "everything"; onChosenCount: h => adjustment.onlyThis = h === "thisOne" }
            }
            Field { id: label; x: column.kraj; width: parent.width - 2 * x; hint: qsTr("Name"); onCancelled: adjustment.closeUp() }
            Item { width: 1; height: Tokens.space1 }
            SwitcherRow { height: 48; prominent: false; clickable: false; label: qsTr("All day"); is_on: adjustment.allDay; onChange: yes => adjustment.toggleAllDay(yes) }
            CardRow {
                height: 44; prominent: false; clickable: false; label: adjustment.allDay ? qsTr("From day") : qsTr("From")
                DayOption { label: qsTr("Start day"); den: adjustment.od; onChosenCount: d => adjustment.setFrom(adjustment.withTime(d, adjustment.allDay ? 0 : adjustment.od.getHours() * 60 + adjustment.od.getMinutes())) }
                TimeField { id: timeFrom; visible: !adjustment.allDay; label: qsTr("Start time"); onCancelled: adjustment.closeUp(); onEntered: m => adjustment.setFrom(adjustment.withTime(adjustment.od, m)) }
            }
            CardRow {
                height: 44; prominent: false; clickable: false; label: adjustment.allDay ? qsTr("To day") : qsTr("To")
                description: adjustment.to_ < adjustment.od ? qsTr("Ends before it starts") : ""; descriptionColor: Tokens.error
                DayOption { label: qsTr("End day"); den: adjustment.to_; onChosenCount: d => adjustment.setTo(adjustment.withTime(d, adjustment.allDay ? 0 : adjustment.to_.getHours() * 60 + adjustment.to_.getMinutes())) }
                TimeField {
                    id: timeTo; visible: !adjustment.allDay; label: qsTr("End time"); onCancelled: adjustment.closeUp()
                    // An earlier hour on the same day means past midnight
                    onEntered: m => { const d = adjustment.withTime(adjustment.od, m); adjustment.setTo(adjustment.dayCount(adjustment.od, adjustment.to_) > 1 ? adjustment.withTime(adjustment.to_, m) : d < adjustment.od ? adjustment.withTime(adjustment.den(adjustment.od, 1), m) : d) }
                }
            }
            SelectionRow {
                visible: adjustment.series; height: 48; prominent: false; label: qsTr("Repeat")
                entries: [{ id: "0", label: qsTr("Never") }, { id: "1", label: qsTr("Every day") }, { id: "2", label: qsTr("Every week") }, { id: "3", label: qsTr("Every two weeks") }, { id: "4", label: qsTr("Every month") }, { id: "5", label: qsTr("Every year") }]
                    .concat(adjustment.backSide.recurrence === 6 ? [{ id: "6", label: qsTr("Custom, as it came") }] : [])
                picked: String(adjustment.recurrence); onChosenCount: h => { adjustment.recurrence = Number(h); if (adjustment.recurrence === 0) adjustment.repeatUntil = null }
            }
            CardRow {
                visible: adjustment.series && adjustment.recurrence > 0 && adjustment.recurrence < 6
                height: 48; prominent: false; clickable: false; label: qsTr("Stop repeating")
                DayOption { visible: !!adjustment.repeatUntil; anchors.verticalCenter: parent.verticalCenter; label: qsTr("Last day"); den: adjustment.repeatUntil || adjustment.od; onChosenCount: d => adjustment.repeatUntil = d < adjustment.den(adjustment.od) ? adjustment.den(adjustment.od) : d }
                Switcher { anchors.verticalCenter: parent.verticalCenter; hintLabel: qsTr("Stop repeating"); is_on: !!adjustment.repeatUntil; onToggled: yes => adjustment.repeatUntil = yes ? new Date(adjustment.od.getFullYear(), adjustment.od.getMonth() + (adjustment.recurrence === 5 ? 60 : 6), adjustment.od.getDate()) : null }
            }
            SelectionRow {
                height: 60; prominent: false; label: qsTr("Remind me"); description: qsTr("The computer must be on")
                readonly property var known: adjustment.allDay ? [[360, qsTr("The day before at %1").arg(adjustment.time(adjustment.withTime(adjustment.od, 1080)))], [-540, qsTr("On the day at %1").arg(adjustment.time(adjustment.withTime(adjustment.od, 540)))]]
                    : [[0, qsTr("When it starts")], [10, qsTr("10 minutes before")], [60, qsTr("An hour before")], [1440, qsTr("A day before")]]
                entries: [{ id: String(adjustment.without), label: qsTr("Don't remind") }].concat(known.map(x => ({ id: String(x[0]), label: x[1] })))
                    .concat(adjustment.remind === adjustment.without || known.some(x => x[0] === adjustment.remind) ? [] : [{ id: String(adjustment.remind), label: qsTr("Custom, as it came") }])
                picked: String(adjustment.remind); onChosenCount: h => adjustment.remind = Number(h)
            }
            Item { width: 1; height: Tokens.space1 }
            Field { id: spot; x: column.kraj; width: parent.width - 2 * x; hint: qsTr("Place"); onCancelled: adjustment.closeUp() }
            Item { width: 1; height: Tokens.space2 }
            InputField { id: note; x: column.kraj; width: parent.width - 2 * x; height: 76; hint: qsTr("Note") }
            Item {
                visible: !adjustment.freshOne; width: parent.width; height: Tokens.sizeControl + Tokens.space3
                TextButton { x: column.kraj; anchors.bottom: parent.bottom; character: "eraseAfter"; text: adjustment.occurrence ? adjustment.onlyThis ? qsTr("Delete this day") : qsTr("Delete all repeats") : qsTr("Delete event"); onTapped: adjustment.erase() }
            }
        }
    }
}
