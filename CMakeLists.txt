# SPDX-FileCopyrightText: 2026 Project authors
# SPDX-License-Identifier: GPL-3.0-or-later
cmake_minimum_required(VERSION 3.24)
project(calendar VERSION 26.12.8 LANGUAGES C CXX)
if(PROJECT_IS_TOP_LEVEL)
    set(PLATFORM_CASTI "services;calendar")
    include(cmake/parts.cmake)
    parts(platform design)
    enable_testing()
endif()

# SPDX-FileCopyrightText: 2026 Leven OS contributors
# SPDX-License-Identifier: GPL-3.0-or-later
# No Rust core: events are handled by platform/calendar/ on top of the C++ KCalendarCore
apps(calendar CalendarApp
    FILES src/main.cpp src/calendar-window.cpp src/calendar-window.h
    QML qml/Main.qml qml/ShownMonth.qml qml/MonthView.qml qml/MonthSheet.qml qml/WeekView.qml qml/WeekSheet.qml qml/EventChip.qml qml/DayPanel.qml qml/CalendarsMenu.qml qml/lanes.js qml/List.qml qml/Adjustment.qml qml/DayOption.qml qml/TimeField.qml qml/Upload.qml qml/WhenWhere.qml qml/Preview.qml qml/AddLink.qml qml/LinkEdit.qml
    LIBRARIES services events downloading)
