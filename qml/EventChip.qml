// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

// Event in a month cell or in the all-day strip; whole days have a colored background
PushButton {
    id: chip
    property var u: ({ od: new Date(), do: new Date() })
    property bool solid: u.allDay
    property bool over: false
    property bool two: false
    property bool before: false
    property bool after: false
    property bool shouldRevealTime: false
    readonly property alias tint: bar.color
    function time(d) { return d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) }
    leftRadius: before ? 0 : corner; rightRadius: after ? 0 : corner
    activeFocusOnTab: false; tooltip: true
    backdrop: solid ? Qt.alpha(bar.color, Tokens.dark ? 0.24 : 0.16) : "transparent"
    hintLabel: (u.allDay ? "" : time(u.od) + " ") + (u.label || qsTr("Untitled"))
    Dot { id: bar; visible: !chip.solid; x: 6; y: chip.two ? 4 : (parent.height - height) / 2; width: 3; height: chip.two ? parent.height - 8 : 13; radius: 1.5; opacity: chip.over ? 0.6 : 1; tint: chip.u.link ? Calendar.linkColor(chip.u.link) : Tokens.tint }
    TextLabel {
        anchors { left: parent.left; leftMargin: chip.solid ? 7 : 16; right: hour.visible ? hour.left : parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        height: parent.height; verticalAlignment: Text.AlignVCenter
        styleName: "male"; color: chip.over ? Tokens.text2 : Tokens.text; elide: Text.ElideRight
        wrapMode: chip.two ? Text.WordWrap : Text.NoWrap; maximumLineCount: chip.two ? 2 : 1
        text: chip.u.label || qsTr("Untitled")
    }
    TextLabel { id: hour; visible: chip.shouldRevealTime; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } styleName: "quiet"; font.features: ({ "tnum": 1 }); text: visible ? chip.time(chip.u.od) : "" }
}
