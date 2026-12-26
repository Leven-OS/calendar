// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include "downloading.h"
#include "events.h"
#include <QFileSystemWatcher>
#include <QObject>
#include <QPointer>
#include <QTimer>
#include <QUrl>
#include <QVariantMap>
#include <QWindow>

// Events for the Calendar window; a second launch passes the day or file to the first
class CalendarWindow : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", PROJECT_ID ".calendar")
    Q_PROPERTY(int version READ version NOTIFY changed)
    Q_PROPERTY(bool canUndo READ canUndo NOTIFY changed)
    Q_PROPERTY(int brokenCount READ brokenCount NOTIFY changed)
    // Opened file awaiting consent: kind, newCount, changedCount, timezones, ...
    Q_PROPERTY(QVariantMap upload READ upload NOTIFY uploadChanged)
    // Subscribed calendars: id, label, tint, concealed, shouldRemind, status, error
    Q_PROPERTY(QVariantList links READ links NOTIFY changed)
    Q_PROPERTY(bool isDownloading READ isDownloading NOTIFY isDownloadingChanged)
public:
    explicit CalendarWindow(QObject *parent = nullptr);
    // false = a window already running elsewhere took the task
    bool signIn(const QStringList &co);
    void setWindow(QWindow *window);
    int version() const { return m_version; }
    bool canUndo() const { return m_events.canUndo(); }
    int brokenCount() const { return int(m_events.brokenNotice().size()); }
    QVariantMap upload() const { return m_upload; }

    Q_INVOKABLE QVariantList occurrences(const QDateTime &od, const QDateTime &to_) const;
    // The same split by days, multi-day events in each: { "2027-01-12": [...] }
    Q_INVOKABLE QVariantMap days(const QDateTime &od, const QDateTime &to_) const;
    Q_INVOKABLE QVariantList search(const QString &text) const;
    Q_INVOKABLE QVariantMap assignment(const QString &uid, const QDateTime &original) const;
    // Returns what failed, empty = done
    Q_INVOKABLE QString save(const QVariantMap &z, bool onlyThis);
    Q_INVOKABLE QString erase(const QString &uid, const QDateTime &original, bool onlyThis);
    Q_INVOKABLE QString undo();
    // "dentist 14:30" to a task to save, or empty
    Q_INVOKABLE QVariantMap quick(const QString &text, const QDateTime &den) const;
    // Minutes since midnight, -1 = not a time
    Q_INVOKABLE static int time(const QString &text);
    Q_INVOKABLE void openFile(const QUrl &file);
    Q_INVOKABLE QString receive();
    Q_INVOKABLE void discard();
    QVariantList links() const;
    bool isDownloading() const { return m_downloading.is_running(); }
    Q_INVOKABLE QString linkColor(const QString &id) const;
    // The result arrives in linkAdded
    Q_INVOKABLE void addLink(const QString &address);
    Q_INVOKABLE void refreshLink(const QString &id);
    // Which of label, concealed, shouldRemind should change
    Q_INVOKABLE QString editLink(const QString &id, const QVariantMap &changes);
    Q_INVOKABLE QString eraseLink(const QString &id);
    Q_INVOKABLE void restoreLink();
public Q_SLOTS:
    Q_SCRIPTABLE void reveal(const QString &grant, const QStringList &co);
Q_SIGNALS:
    void changed();
    void uploadChanged();
    void wantsDay(const QDateTime &den);
    void isDownloadingChanged();
    void linkAdded(const QString &error, const QString &label);
    void wantsLink(const QString &address);
    void fileError(const QString &text);
private:
    void take(const QStringList &co);
    void followingUpload();
    void offerLink();
    void restore(const Calendar::LinkItem &o);
    void loadAgain();
    static QString linkError(const QString &code);
    void change();
    QString error(Calendar::Events::Failure ch) const;
    Calendar::Events m_events;
    Calendar::Downloading m_downloading;
    Calendar::LinkItem m_erased;
    QString m_address;
    QFileSystemWatcher m_watcher;
    QTimer m_readAfter;
    QPointer<QWindow> m_window;
    QStringList m_queue;
    QVariantMap m_upload;
    Calendar::Upload m_waiting;
    QDate m_day;
    int m_version = 0;
};
