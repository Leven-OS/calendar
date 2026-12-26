// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

// Typed time: 14:30, 14.30, 1430 or just 14
Field {
    id: pole
    property string label
    readonly property bool valid: Calendar.time(text) >= 0
    signal entered(int minutes)
    width: 76; hint: "14:30"; error: !valid && !input.activeFocus
    input.Accessible.name: label
    input.horizontalAlignment: TextInput.AlignHCenter
    Connections { target: pole.input; function onTextEdited() { const m = Calendar.time(pole.text); if (m >= 0) pole.entered(m) } }
}
