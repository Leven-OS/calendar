// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

// Event in a day cell or card; all-day has a background, others show the time first
PushButton {
    id: element
    property var u: ({})
    // Day it is shown in; a multi-day event shows time only on the first
    property date den: u.od ?? new Date()
    readonly property bool withTime: !u.allDay && u.od.toDateString() === den.toDateString()
    height: 22; corner: Tokens.radiusS
    backdrop: u.allDay || !withTime ? Tokens.button : "transparent"
    activeFocusOnTab: false
    hintLabel: (withTime ? u.od.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) + " " : "") + (u.label || qsTr("Untitled"))
    readonly property string tint: u.link ? Calendar.linkColor(u.link) : ""
    Dot { id: dot; visible: element.tint !== ""; x: 6; anchors.verticalCenter: parent.verticalCenter; tint: element.tint }
    TextLabel { id: time; visible: element.withTime; x: dot.visible ? 19 : 6; anchors.verticalCenter: parent.verticalCenter; styleName: "male"; text: element.withTime ? element.u.od.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) : ""; font.features: ({ "tnum": 1 }) }
    TextLabel {
        anchors { left: element.withTime ? time.right : dot.visible ? dot.right : parent.left; leftMargin: element.withTime || !dot.visible ? 6 : 5; right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        styleName: "male"; color: Tokens.text; elide: Text.ElideRight; text: element.u.label || qsTr("Untitled")
    }
}
