// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import Design.Core

// Months scroll as one long sheet, the week two months share stays in place
Item {
    id: view
    required property ShownMonth small_calendar
    required property date now
    signal calendarEvent(var u)
    signal moved(var u, int days)
    signal write()
    property MonthSheet front: one
    readonly property int wanted: small_calendar.year * 12 + small_calendar.month
    onWantedChanged: Qt.callLater(turn)
    function turn() {
        const old = front, by = wanted - (old.year * 12 + old.month)
        if (!by) return
        const fresh = old === one ? two : one
        motion.stop(); fresh.hiddenRow = -1
        fresh.year = small_calendar.year; fresh.month = small_calendar.month
        const above = by > 0 ? old : fresh, below = by > 0 ? fresh : old
        const shared = Math.round((below.beginning - above.beginning) / 604800000), touches = Math.abs(by) === 1 && shared < above.weekCount
        const distance = touches ? above.rowTop(shared) : view.height - head.height
        if (touches) old.hiddenRow = by > 0 ? shared : 0
        front = fresh; fresh.visible = true
        if (!visible) { old.visible = false; fresh.y = 0; return }
        const start = old.y
        leave.target = old; leave.from = start; leave.to = by > 0 ? -distance : distance
        come.target = fresh; come.from = start + (by > 0 ? distance : -distance)
        motion.start()
    }
    ParallelAnimation {
        id: motion
        component Slide: NumberAnimation { property: "y"; duration: Tokens.reduceMotion ? 0 : Tokens.durationLarge; easing.type: Easing.BezierSpline; easing.bezierCurve: Tokens.moveCurve }
        Slide { id: leave }
        Slide { id: come; to: 0 }
        onFinished: { const old = view.front === one ? two : one; old.visible = false; old.hiddenRow = -1 }
    }
    Row {
        id: head
        height: 36
        Repeater { model: 7; TextLabel { required property int index; width: view.width / 7; height: 36; leftPadding: 13; verticalAlignment: Text.AlignVCenter; styleName: "quiet"; elide: Text.ElideRight; text: Qt.locale().standaloneDayName(((Settings.firstDayOfWeek || Qt.locale().firstDayOfWeek) + index) % 7, view.width > 770 ? Locale.LongFormat : Locale.ShortFormat) } }
    }
    Item {
        anchors { top: head.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        component Sheet: MonthSheet { width: parent.width; height: parent.height; small_calendar: view.small_calendar; now: view.now; onCalendarEvent: u => view.calendarEvent(u); onMoved: (u, days) => view.moved(u, days); onWrite: view.write() }
        Sheet { id: one; Component.onCompleted: { year = view.small_calendar.year; month = view.small_calendar.month } }
        Sheet { id: two; visible: false; year: 2000 }
        WheelHandler { property real o: 0; property double before: 0; onWheel: k => { const t = Date.now(); if (t - before < Tokens.durationMedium) return; o += k.angleDelta.y; if (Math.abs(o) >= 120) { view.small_calendar.step(o > 0 ? -1 : 1); o = 0; before = t } } }
    }
}
