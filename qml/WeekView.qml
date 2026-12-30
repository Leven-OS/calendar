// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import Design.Core
import "lanes.js" as Lanes

// Weeks move sideways as a strip
Item {
    id: view
    required property ShownMonth small_calendar
    required property date now
    signal calendarEvent(var u)
    signal moved(var u, int days, int minutes)
    signal drawn(date od, date to_)
    signal write()
    clip: true
    property WeekSheet front: one
    readonly property date wanted: { const v = small_calendar.chosenOne; return Lanes.add(v, -(v.getDay() - (Settings.firstDayOfWeek || Qt.locale().firstDayOfWeek) + 7) % 7) }
    onWantedChanged: Qt.callLater(turn)
    function turn() {
        const old = front, by = Lanes.between(old.beginning, wanted)
        if (!by) return
        const fresh = old === one ? two : one, way = by > 0 ? 1 : -1, start = old.x
        motion.stop(); fresh.beginning = wanted; front = fresh; fresh.visible = true
        fresh.scroll.contentY = old.scroll.contentY
        if (!visible) { old.visible = false; fresh.x = 0; return }
        leave.target = old; leave.from = start; leave.to = -way * view.width
        come.target = fresh; come.from = start + way * view.width
        motion.start()
    }
    ParallelAnimation {
        id: motion
        component Slide: NumberAnimation { property: "x"; duration: Tokens.reduceMotion ? 0 : Tokens.durationLarge; easing.type: Easing.BezierSpline; easing.bezierCurve: Tokens.moveCurve }
        Slide { id: leave }
        Slide { id: come; to: 0 }
        onFinished: (view.front === one ? two : one).visible = false
    }
    component Sheet: WeekSheet { width: view.width; height: view.height; small_calendar: view.small_calendar; now: view.now; onCalendarEvent: u => view.calendarEvent(u); onMoved: (u, days, minutes) => view.moved(u, days, minutes); onDrawn: (od, to_) => view.drawn(od, to_); onWrite: view.write() }
    Sheet { id: one; Component.onCompleted: beginning = view.wanted }
    Sheet { id: two; visible: false }
    // Opens at the morning, not at midnight
    Component.onCompleted: Qt.callLater(() => one.scroll.contentY = 7.4 * one.hourHeight)
}
