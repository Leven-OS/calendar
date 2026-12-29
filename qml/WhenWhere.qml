// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design

Column {
    id: whenWhere
    property var u: ({})
    property bool withHeading: true
    function when() {
        if (!u.od) return ""
        const den = d => d.toLocaleDateString(Qt.locale(), qsTr("dddd, MMMM d, yyyy")), time = d => d.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
        const one = u.od.toDateString() === u.do.toDateString()
        if (u.allDay) return one ? den(u.od) : den(u.od) + " – " + den(u.do)
        return den(u.od) + ", " + time(u.od) + " – " + (one ? "" : den(u.do) + ", ") + time(u.do)
    }
    x: Tokens.space5; width: parent.width - 2 * x; spacing: 2
    TextLabel { visible: whenWhere.withHeading; width: parent.width; wrapMode: Text.Wrap; styleName: "emphasis"; text: whenWhere.u.label || qsTr("Untitled") }
    TextLabel { width: parent.width; wrapMode: Text.Wrap; color: Tokens.text2; text: whenWhere.when() }
    TextLabel { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; color: Tokens.text2; text: whenWhere.u.spot || "" }
}
