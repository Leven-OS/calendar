// SPDX-FileCopyrightText: 2026 Leven OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
#include "calendar-window.h"
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLocale>
#include <QRegularExpression>
#include <QTextDocument>
#include <QTextDocumentFragment>

using namespace Qt::StringLiterals;
using namespace Calendar;

static const QString Service = QStringLiteral(PROJECT_ID ".calendar");

// Google and Outlook put HTML in notes
static QString plain(const QString &t) { return Qt::mightBeRichText(t) ? QTextDocumentFragment::fromHtml(t).toPlainText() : t; }
static QVariantMap map(const Occurrence &x)
{
    return {{u"uid"_s, x.uid}, {u"label"_s, x.label}, {u"spot"_s, x.spot}, {u"note"_s, plain(x.note)}, {u"allDay"_s, x.allDay}, {u"repeatIcon"_s, x.repeatIcon},
            {u"original"_s, x.original.toLocalTime()}, {u"od"_s, x.od}, {u"do"_s, x.to_}, {u"link"_s, x.link}};
}
static QVariantMap map(const Assignment &z)
{
    return {{u"uid"_s, z.uid}, {u"original"_s, z.original}, {u"label"_s, z.label}, {u"spot"_s, z.spot}, {u"note"_s, z.note}, {u"allDay"_s, z.allDay}, {u"od"_s, z.od}, {u"do"_s, z.to_},
            {u"recurrence"_s, int(z.recurrence)}, {u"repeatUntil"_s, z.repeatUntil.isValid() ? QVariant(z.repeatUntil.startOfDay()) : QVariant()}, {u"remind"_s, z.remind}};
}
static Assignment fromMap(const QVariantMap &m)
{
    const auto t = [&](const QString &k) { return m[k].toDateTime().toLocalTime(); };
    return {m[u"uid"_s].toString(), t(u"original"_s), m[u"label"_s].toString().trimmed(), m[u"spot"_s].toString().trimmed(), m[u"note"_s].toString(), m[u"allDay"_s].toBool(), t(u"od"_s), t(u"do"_s),
            Assignment::Recurrence(qBound(0, m[u"recurrence"_s].toInt(), int(Assignment::Custom))), t(u"repeatUntil"_s).date(), m[u"remind"_s].toInt()};
}

CalendarWindow::CalendarWindow(QObject *parent) : QObject(parent), m_events(Events::defaultFolder()), m_downloading(Events::defaultFolder())
{
    m_readAfter.setSingleShot(true);
    m_readAfter.setInterval(300);
    connect(&m_readAfter, &QTimer::timeout, this, [this] { if (m_events.restore()) change(); });
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, &m_readAfter, qOverload<>(&QTimer::start));
    QDir().mkpath(linkFolder(Events::defaultFolder()));
    m_watcher.addPaths({Events::defaultFolder(), linkFolder(Events::defaultFolder())});
    QTimer::singleShot(1000, this, [this] {
        const auto ted = QDateTime::currentDateTimeUtc();
        for (const auto &o : m_events.links())
            if (!o.downloaded.isValid() || qAbs(o.downloaded.secsTo(ted)) > 600)
                restore(o);
    });
}

bool CalendarWindow::signIn(const QStringList &co)
{
    auto s = QDBusConnection::sessionBus();
    s.registerObject(u"/Calendar"_s, this, QDBusConnection::ExportScriptableSlots);
    if (s.registerService(Service)) {
        take(co);
        return true;
    }
    auto m = QDBusMessage::createMethodCall(Service, u"/Calendar"_s, Service, u"reveal"_s);
    // The path may be relative to the launch folder
    QStringList whole;
    for (const auto &x : co)
        whole << (QFileInfo::exists(x) ? QFileInfo(x).absoluteFilePath() : x);
    m.setArguments({qEnvironmentVariable("XDG_ACTIVATION_TOKEN"), whole});
    return s.call(m, QDBus::Block, 2000).type() == QDBusMessage::ErrorMessage;
}

void CalendarWindow::setWindow(QWindow *window)
{
    m_window = window;
    if (m_day.isValid())
        Q_EMIT wantsDay(m_day.startOfDay());
    followingUpload();
    offerLink();
}

void CalendarWindow::reveal(const QString &grant, const QStringList &co)
{
    take(co);
    if (!m_window)
        return;
    if (m_day.isValid())
        Q_EMIT wantsDay(m_day.startOfDay());
    followingUpload();
    offerLink();
    if (!grant.isEmpty())
        qputenv("XDG_ACTIVATION_TOKEN", grant.toUtf8());
    m_window->show();
    m_window->requestActivate();
}

void CalendarWindow::take(const QStringList &co)
{
    m_day = {};
    for (qsizetype i = 0; i < co.size(); ++i) {
        if (co[i] == u"--den"_s && i + 1 < co.size())
            m_day = QDate::fromString(co[++i], Qt::ISODate);
        else if (co[i].startsWith(u"webcal"_s, Qt::CaseInsensitive) && co[i].contains(u"://"_s))
            m_address = co[i];
        else
            m_queue << (co[i].startsWith(u"file:"_s) ? QUrl(co[i]).toLocalFile() : co[i]);
    }
}

// "Subscribe" link from a browser; only offered, the user must add it
void CalendarWindow::offerLink()
{
    if (!m_address.isEmpty())
        Q_EMIT wantsLink(std::exchange(m_address, {}));
}

QVariantList CalendarWindow::links() const
{
    QVariantList v;
    for (const auto &o : m_events.links()) {
        const auto t = o.downloaded.toLocalTime();
        const QLocale l;
        const QString status = !t.isValid() ? QString() : t.date() == QDate::currentDate() ? tr("Today at %1").arg(l.toString(t.time(), QLocale::ShortFormat)) : l.toString(t.date(), QLocale::LongFormat);
        // A single failure is ignored until the data is a day old
        const bool prior = !t.isValid() || t.secsTo(QDateTime::currentDateTime()) > 86400 || o.error == u"invalid"_s || o.error == u"notCalendar"_s;
        v << QVariantMap{{u"id"_s, o.id}, {u"label"_s, o.label}, {u"tint"_s, o.tint}, {u"concealed"_s, o.concealed}, {u"shouldRemind"_s, o.remindFrom.isValid()}, {u"status"_s, status},
                         {u"error"_s, prior && !o.error.isEmpty() ? linkError(o.error) : QString()}};
    }
    return v;
}
QString CalendarWindow::linkColor(const QString &id) const
{
    for (const auto &o : m_events.links())
        if (o.id == id)
            return o.tint;
    return {};
}
QString CalendarWindow::linkError(const QString &code)
{
    if (code.isEmpty())
        return {};
    return code == u"invalid"_s ? tr("This link doesn't work. It may be incomplete, or its owner has cancelled it.")
        : code == u"notCalendar"_s ? tr("This link leads to a web page, not to a calendar.")
        : code == u"big"_s ? tr("This calendar is too big.")
        : code == u"spot"_s ? tr("The change could not be saved. Check that there is free space on the disk.")
        : tr("The calendar can't be reached. Check that you are online, or try it later.");
}
void CalendarWindow::addLink(const QString &address)
{
    const auto a = calendarAddress(address);
    const auto respond = [this](const QString &error) { QTimer::singleShot(0, this, [=, this] { Q_EMIT linkAdded(error, {}); }); };
    if (!a.isValid())
        return respond(tr("This isn't a link. Copy it whole, it usually starts with https:// or webcal://."));
    static const QStringList colors{u"blue"_s, u"apricot"_s, u"purple"_s, u"raspberry"_s, u"mint"_s, u"stone"_s};
    QHash<QString, int> used;
    for (const auto &o : m_events.links()) {
        if (o.address == a.toString(QUrl::FullyEncoded))
            return respond(tr("You already have this calendar here, it is called “%1”.").arg(o.label));
        ++used[o.tint];
    }
    const QString tint = *std::min_element(colors.cbegin(), colors.cend(), [&](const auto &x, const auto &y) { return used.value(x) < used.value(y); });
    m_downloading.add(a, tint, [this](const QString &error, const LinkItem &o) {
        loadAgain();
        Q_EMIT isDownloadingChanged();
        Q_EMIT linkAdded(linkError(error), o.label);
    });
    Q_EMIT isDownloadingChanged();
}
void CalendarWindow::restore(const LinkItem &o)
{
    m_downloading.restore(o, [this](const QString &, const LinkItem &) {
        loadAgain();
        Q_EMIT isDownloadingChanged();
    });
    Q_EMIT isDownloadingChanged();
}
void CalendarWindow::refreshLink(const QString &id)
{
    for (const auto &o : m_events.links())
        if (o.id == id)
            restore(o);
}
void CalendarWindow::loadAgain()
{
    if (m_events.restore())
        change();
}
QString CalendarWindow::editLink(const QString &id, const QVariantMap &z)
{
    const bool ok = Calendar::editLink(Events::defaultFolder(), id, [&](LinkItem &o) {
        if (z.contains(u"label"_s))
            o.label = z[u"label"_s].toString();
        if (z.contains(u"concealed"_s))
            o.concealed = z[u"concealed"_s].toBool();
        if (z.contains(u"shouldRemind"_s) && z[u"shouldRemind"_s].toBool() != o.remindFrom.isValid())
            o.remindFrom = z[u"shouldRemind"_s].toBool() ? QDateTime::currentDateTimeUtc() : QDateTime();
    });
    loadAgain();
    return ok ? QString() : linkError(u"spot"_s);
}
QString CalendarWindow::eraseLink(const QString &id)
{
    for (const auto &o : m_events.links())
        if (o.id == id)
            m_erased = o;
    const bool ok = Calendar::eraseLink(Events::defaultFolder(), id);
    loadAgain();
    return ok ? QString() : linkError(u"spot"_s);
}
void CalendarWindow::restoreLink()
{
    if (!m_erased.id.isEmpty() && saveLink(Events::defaultFolder(), m_erased)) {
        loadAgain();
        restore(m_erased);
    }
    m_erased = {};
}

void CalendarWindow::openFile(const QUrl &file)
{
    m_queue << file.toLocalFile();
    followingUpload();
}

void CalendarWindow::followingUpload()
{
    while (m_upload.isEmpty() && !m_queue.isEmpty()) {
        const QString path = m_queue.takeFirst();
        QFile f(path);
        if (!f.open(QIODevice::ReadOnly) || f.size() > (20 << 20)) {
            Q_EMIT fileError(tr("“%1” can't be opened.").arg(QFileInfo(path).fileName()));
            continue;
        }
        m_waiting = m_events.read(f.readAll());
        if (m_waiting.kind == Upload::Nothing) {
            Q_EMIT fileError(tr("There are no events in “%1”.").arg(QFileInfo(path).fileName()));
            continue;
        }
        static const QStringList kinds{{}, u"freshOne"_s, u"change"_s, u"cancellation"_s, u"alreadyIs"_s, u"bulk"_s};
        m_upload = map(m_waiting.demo);
        m_upload.insert({{u"kind"_s, kinds[m_waiting.kind]}, {u"newCount"_s, m_waiting.newCount}, {u"changedCount"_s, m_waiting.changedCount}, {u"timezones"_s, m_waiting.unknownTimezones.join(u", "_s)}});
        Q_EMIT uploadChanged();
    }
}
QString CalendarWindow::receive()
{
    const auto den = m_waiting.demo.od;
    const bool shouldReveal = m_waiting.kind == Upload::FreshOne || m_waiting.kind == Upload::Change;
    const auto ch = m_events.receive(m_waiting);
    change();
    discard();
    if (ch == Events::Ok && shouldReveal)
        Q_EMIT wantsDay(den);
    return error(ch);
}
void CalendarWindow::discard()
{
    m_waiting = {};
    m_upload.clear();
    Q_EMIT uploadChanged();
    followingUpload();
}

void CalendarWindow::change()
{
    ++m_version;
    Q_EMIT changed();
}

QString CalendarWindow::error(Events::Failure ch) const
{
    switch (ch) {
    case Events::Ok: return {};
    case Events::CannotSave: return tr("The change could not be saved. Check that there is free space on the disk.");
    case Events::ChangedElsewhere: return tr("Something else has just changed this event. Check it and save it again.");
    case Events::NotThere: return tr("This event no longer exists.");
    }
    return {};
}

QVariantList CalendarWindow::occurrences(const QDateTime &od, const QDateTime &to_) const
{
    QVariantList v;
    for (const auto &x : m_events.occurrences(od.toLocalTime().date(), to_.toLocalTime().date()))
        v << map(x);
    return v;
}
QVariantMap CalendarWindow::days(const QDateTime &od, const QDateTime &to_) const
{
    const QDate first = od.toLocalTime().date(), latest = to_.toLocalTime().date();
    QHash<QString, QVariantList> v;
    for (const auto &x : m_events.occurrences(first, latest)) {
        const auto m = map(x);
        const QDate end = qMin(latest, !x.allDay && x.to_ > x.od ? x.to_.addMSecs(-1).date() : x.to_.date());
        for (QDate d = qMax(first, x.od.date()); d <= end; d = d.addDays(1))
            v[d.toString(Qt::ISODate)] << m;
    }
    QVariantMap r;
    for (auto i = v.cbegin(); i != v.cend(); ++i)
        r.insert(i.key(), i.value());
    return r;
}
QVariantList CalendarWindow::search(const QString &text) const
{
    QVariantList v;
    for (const auto &x : m_events.search(text, QDate::currentDate()))
        v << map(x);
    return v;
}
QVariantMap CalendarWindow::assignment(const QString &uid, const QDateTime &original) const { return map(m_events.assignment(uid, original)); }

QString CalendarWindow::save(const QVariantMap &z, bool onlyThis)
{
    const auto ch = m_events.save(fromMap(z), onlyThis);
    change();
    return error(ch);
}
QString CalendarWindow::erase(const QString &uid, const QDateTime &original, bool onlyThis)
{
    const auto ch = m_events.erase(uid, original, onlyThis);
    change();
    return error(ch);
}
QString CalendarWindow::undo()
{
    const auto ch = m_events.undo();
    change();
    return error(ch);
}

QVariantMap CalendarWindow::quick(const QString &text, const QDateTime &den) const
{
    const auto r = Calendar::quick(text);
    if (r.label.isEmpty())
        return {};
    Assignment z;
    z.label = r.label;
    const QDate d = den.toLocalTime().date();
    z.allDay = !r.od.isValid();
    z.od = z.allDay ? d.startOfDay() : QDateTime(d, r.od);
    z.to_ = z.allDay ? z.od : r.to_.isValid() ? QDateTime(r.to_ > r.od ? d : d.addDays(1), r.to_) : z.od.addSecs(3600);
    z.remind = z.allDay ? DayAhead : 60;
    return map(z);
}

int CalendarWindow::time(const QString &text)
{
    static const QRegularExpression tvar(u"^(\\d{1,2})(?:[:. ]?([0-5]\\d))?$"_s);
    const auto m = tvar.match(text.trimmed());
    return !m.hasMatch() || m.capturedView(1).toInt() > 23 ? -1 : m.capturedView(1).toInt() * 60 + m.capturedView(2).toInt();
}
