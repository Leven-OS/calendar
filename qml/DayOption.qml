// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design

TextButton {
    id: option
    property date den
    property string label
    signal chosenCount(date den)
    text: den.toLocaleDateString(Qt.locale(), qsTr("ddd M/d/yyyy"))
    hintLabel: label + ": " + text
    onTapped: { month.year = den.getFullYear(); month.month = den.getMonth(); month.chosenOne = den; card.open_up() }
    Form {
        id: card
        breadth: 368; headline: option.label
        Month { id: month; x: Tokens.space2; width: parent.width - 2 * x; height: implicitHeight; loose: true; onPicked: { card.closeUp(); option.chosenCount(chosenOne) } }
    }
}
