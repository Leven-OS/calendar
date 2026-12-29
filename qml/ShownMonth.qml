// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import Design

// Shown month and chosen day, shared by all views
Month {
    visible: false
    function choose(d) { year = d.getFullYear(); month = d.getMonth(); chosenOne = d }
    // The chosen day goes along, so a new event lands in the month on screen
    function step(o) {
        const p = new Date(year, month + o, 1), last = new Date(p.getFullYear(), p.getMonth() + 1, 0).getDate()
        choose(p.getFullYear() === today.getFullYear() && p.getMonth() === today.getMonth() ? today : new Date(p.getFullYear(), p.getMonth(), Math.min(chosenOne.getDate(), last)))
    }
}
