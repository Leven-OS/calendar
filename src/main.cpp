// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
#include "calendar-window.h"
#include "launches.h"
#include "sharing.h"
#include <QTimer>
#include <cstdlib>

int main(int argc, char **argv)
{
    return runApp(argc, argv, "calendar", "CalendarApp", [](QApplication &app, QQmlApplicationEngine &engine) {
        auto *k = new CalendarWindow(&app);
        if (!k->signIn(app.arguments().mid(1)))
            std::quick_exit(0);
        qmlRegisterSingletonInstance("CalendarApp.Core", 1, 0, "Calendar", k);
        auto *sharing = new Sharing(&app);
        qmlRegisterSingletonInstance("CalendarApp.Core", 1, 0, "Sharing", sharing);
        QTimer::singleShot(600, sharing, &Sharing::wake);
        QObject::connect(&engine, &QQmlApplicationEngine::objectCreated, k, [k](QObject *o) { k->setWindow(qobject_cast<QWindow *>(o)); });
    });
}
