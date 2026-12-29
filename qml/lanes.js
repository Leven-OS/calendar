// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
.pragma library

const day = 86400000
function atStart(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()) }
function add(d, n) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n) }
function between(a, b) { return Math.round((atStart(b) - atStart(a)) / day) }
// Last day the event touches; an end at midnight belongs to the day before
function lastDay(u) { return u.allDay || u.do <= u.od ? u.do : new Date(u.do.getTime() - 1) }
function isOver(u, now) { return u.allDay ? add(u.do, 1) <= now : u.do <= now }

// Places events with day numbers s to t into rows of one week, a long name may take two rows
function week(events, from, most, isLong) {
    const placed = [], used = [], mine = events.filter(e => e.s <= from + 6 && e.t >= from), wide = e => e.t > e.s
    for (const e of mine.filter(wide).sort((x, y) => Math.max(x.s, from) - Math.max(y.s, from) || y.t - y.s - x.t + x.s)) {
        const s = Math.max(e.s, from) - from, t = Math.min(e.t, from + 6) - from
        let l = 0
        while (used[l] && used[l].some(p => p[0] <= t && p[1] >= s)) ++l
        if (!used[l]) used[l] = []
        used[l].push([s, t])
        placed.push({ u: e.u, s: s, t: t, l: l, h: 1, before: e.s < from, after: e.t > from + 6 })
    }
    for (let i = 0; i < 7; ++i) {
        const single = mine.filter(e => !wide(e) && e.s === from + i)
        let l = Math.max(-1, ...placed.filter(p => p.s <= i && p.t >= i).map(p => p.l)) + 1, spare = most - l - single.length
        for (const e of single) {
            const h = spare > 0 && isLong(e.u) ? 2 : 1
            spare -= h - 1
            placed.push({ u: e.u, s: i, t: i, l: l, h: h, before: false, after: false })
            l += h
        }
    }
    const hidden = [0, 0, 0, 0, 0, 0, 0], full = hidden.map((_, i) => placed.some(p => p.s <= i && p.t >= i && p.l + p.h > most))
    const fits = p => { if (p.l >= most) return false; for (let i = p.s; i <= p.t; ++i) if (full[i] && p.l + p.h > most - 1) return false; return true }
    const shown = placed.filter(fits)
    for (const p of placed) if (!shown.includes(p)) for (let i = p.s; i <= p.t; ++i) ++hidden[i]
    return { shown: shown, hidden: hidden, need: Math.max(0, ...placed.map(p => p.l + p.h)) }
}

// Whole month: a full week borrows height from weeks with room, first for every event, then for long names
function month(events, rows, height, head, line, isLong) {
    const even = height / rows, heights = Array(rows).fill(even), room = [() => false, isLong].map(f => heights.map((_, r) => head + 4 + line * week(events, r * 7, 99, f).need))
    for (const want of room) for (let r = 0; r < rows; ++r) for (let q = 0; q < rows && want[r] > heights[r]; ++q) {
        if (q === r) continue
        const give = Math.max(0, Math.min(want[r] - heights[r], heights[q] - Math.max(want[q], head + line)))
        heights[q] -= give; heights[r] += give
    }
    const out = { tops: [], heights: heights, chips: [], more: [] }
    let y = 0
    for (let r = 0; r < rows; ++r) {
        const most = Math.max(1, Math.floor((heights[r] - head + 0.5) / line)), w = week(events, r * 7, most, isLong)
        out.tops.push(y)
        for (const p of w.shown) out.chips.push(Object.assign(p, { row: r }))
        w.hidden.forEach((n, i) => { if (n) out.more.push({ row: r, column: i, l: most - 1, count: n, all: most === 1 }) })
        y += heights[r]
    }
    return out
}

// Events of one day side by side where they overlap
function columns(events) {
    const ends = [], v = events.map(u => { let c = 0; while (ends[c] > u.od) ++c; ends[c] = u.do; return { u: u, c: c, k: 1 } })
    for (const p of v) p.k = Math.max(...v.filter(o => o.u.od < p.u.do && o.u.do > p.u.od).map(o => o.c)) + 1
    return v
}
