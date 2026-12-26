// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

Form {
    id: card
    readonly property var n: Calendar.upload
    readonly property string kind: n.kind || ""
    signal done(string text)
    signal unavailable(string text)
    closeItself: false
    headline: kind === "freshOne" ? qsTr("Add to calendar?") : kind === "change" ? qsTr("This event has changed") : kind === "cancellation" ? qsTr("This event was cancelled") : kind === "alreadyIs" ? qsTr("Nothing new here") : qsTr("Add events from the file?")
    text: kind === "alreadyIs" ? qsTr("Everything in this file is already up to date.") : kind === "bulk" ? [n.newCount ? qsTr("%n new event(s).", "", n.newCount) : "", n.changedCount ? qsTr("%n event(s) will be updated.", "", n.changedCount) : ""].join(" ").trim() + " " + qsTr("You can undo it all at once.") : ""
    confirmButton: kind === "freshOne" || kind === "bulk" ? qsTr("Add") : kind === "change" ? qsTr("Update") : kind === "cancellation" ? qsTr("Remove from calendar") : ""
    cancelButton: kind === "alreadyIs" ? qsTr("Close") : kind === "cancellation" ? qsTr("Keep it") : qsTr("Don't add")
    onKindChanged: if (kind) open_up(); else closeUp()
    onClosed: if (kind) Calendar.discard()
    onConfirmed: {
        const t = kind === "cancellation" ? qsTr("The event was removed.") : kind === "change" ? qsTr("The event was updated.") : qsTr("Added to the calendar.")
        const ch = Calendar.receive()
        if (ch) unavailable(ch); else done(t)
    }
    WhenWhere { visible: card.kind !== "" && card.kind !== "bulk" && card.kind !== "alreadyIs"; u: card.n }
    Notice { x: Tokens.space5; width: parent.width - 2 * x; kind: "warning"; closable: false; text: card.n.timezones ? qsTr("We don't know the time zone “%1”. The time may be off, please check it.").arg(card.n.timezones) : "" }
}
