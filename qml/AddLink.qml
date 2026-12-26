// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Design
import CalendarApp.Core

// Calendar from Google, Outlook, iCloud or school by URL
Form {
    id: addButton
    property string origin: "google"
    property bool waiting: false
    signal done(string label)
    function reveal(address) { error.text = ""; waiting = false; pole.text = address; open_up(); pole.takeFocus() }
    breadth: 520; closeItself: false
    headline: qsTr("Add a calendar from a link")
    text: qsTr("Its events will show here and update by themselves. They can't be changed here.")
    confirmButton: waiting ? qsTr("Loading…") : qsTr("Add")
    canConfirm: !waiting && pole.text.trim() !== ""
    onConfirmed: { error.text = ""; waiting = true; Calendar.addLink(pole.text) }
    Connections {
        target: Calendar
        enabled: addButton.waiting
        function onLinkAdded(text, label) {
            addButton.waiting = false
            if (text) { error.text = text; pole.takeFocus(); return }
            addButton.closeUp(); addButton.done(label)
        }
    }
    Column {
        x: Tokens.space5; width: parent.width - 2 * x; spacing: Tokens.space3
        Field { id: pole; width: parent.width; character: "internet"; error: error.text !== ""; hint: qsTr("Paste the link here"); onConfirmed: addButton.confirm(); onCancelled: addButton.closeUp() }
        TextLabel { id: error; visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; color: Tokens.error; text: "" }
        TextLabel { topPadding: Tokens.space1; styleName: "emphasis"; text: qsTr("Where to find the link") }
        Switching { options: [["google", "Google"], ["outlook", "Outlook"], ["icloud", "iCloud"], ["differs", qsTr("Other")]]; value: addButton.origin; onChosenCount: h => addButton.origin = h }
        TextLabel {
            width: parent.width; height: 84; wrapMode: Text.Wrap; color: Tokens.text2; lineHeight: 1.15
            text: addButton.origin === "google" ? qsTr("On the computer, open Google Calendar, then Settings, and click the name of your calendar. Under “Integrate calendar”, copy the “Secret address in iCal format”.")
                : addButton.origin === "outlook" ? qsTr("Open Outlook on the web, then Settings, Calendar, Shared calendars. Under “Publish a calendar”, choose the calendar, publish it and copy the ICS link.")
                : addButton.origin === "icloud" ? qsTr("On the iPhone, open Calendar, tap Calendars and the “i” next to yours. Turn on Public Calendar and tap Share Link.")
                : qsTr("Look on the page of the school, club or app for a link to subscribe to the calendar. It is often called iCal, ICS or webcal.")
        }
        TextLabel { width: parent.width; wrapMode: Text.Wrap; styleName: "male"; text: qsTr("Anyone who has the link can see the whole calendar. Don't send it to anyone.") }
    }
}
