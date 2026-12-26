// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

Form {
    id: adjustment
    property string which
    property bool showEvents: true
    property bool shouldRemind: false
    readonly property var o: Calendar.links.find(x => x.id === which) || ({ label: "", tint: "", status: "", error: "", shouldRemind: false, concealed: false })
    signal removed(string label)
    signal unavailable(string text)
    // Not "reveal", Notice looks that name up on ancestors
    function populate(id) { which = id; label.text = o.label; showEvents = !o.concealed; shouldRemind = o.shouldRemind; open_up() }
    headline: qsTr("Calendar from a link")
    confirmButton: qsTr("Save"); canConfirm: label.text.trim() !== ""
    onConfirmed: { const ch = Calendar.editLink(which, { label: label.text.trim(), concealed: !showEvents, shouldRemind: shouldRemind }); if (ch) unavailable(ch) }
    Column {
        width: parent.width
        Field { id: label; x: Tokens.space5; width: parent.width - 2 * x; hint: qsTr("Name"); onCancelled: adjustment.closeUp(); onConfirmed: adjustment.confirm() }
        Notice { x: Tokens.space5; width: parent.width - 2 * x; kind: "warning"; closable: false; text: adjustment.o.error }
        Item { width: 1; height: Tokens.space2 }
        Item {
            x: Tokens.space2; width: parent.width - 2 * x; height: lines.height
            Column {
                id: lines
                width: parent.width
                SwitcherRow { prominent: false; clickable: false; label: qsTr("Show in the calendar"); is_on: adjustment.showEvents; onChange: yes => adjustment.showEvents = yes }
                SwitcherRow { prominent: false; clickable: false; label: qsTr("Remind me"); description: qsTr("An hour before, all-day events the evening before"); is_on: adjustment.shouldRemind; onChange: yes => adjustment.shouldRemind = yes }
                CardRow {
                    prominent: false; clickable: false; label: qsTr("Last updated"); description: adjustment.o.status
                    TextButton { text: Calendar.isDownloading ? qsTr("Loading…") : qsTr("Update now"); enabled: !Calendar.isDownloading; onTapped: Calendar.refreshLink(adjustment.which) }
                }
                Item { width: 1; height: Tokens.space2 }
                TextButton { x: Tokens.space4; character: "eraseAfter"; text: qsTr("Remove from here"); onTapped: { const n = adjustment.o.label, ch = Calendar.eraseLink(adjustment.which); adjustment.closeUp(); if (ch) adjustment.unavailable(ch); else adjustment.removed(n) } }
            }
        }
    }
}
