#include "queststate.h"

#include <QCoreApplication>
#include <QFile>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonValue>
#include <QtGlobal>
#include <algorithm>

namespace {

constexpr auto stateKey = "lighthouse/state";

QJsonArray toArray(const QSet<QString> &values)
{
    QStringList list(values.begin(), values.end());
    list.sort();
    QJsonArray array;
    for (const QString &value : list)
        array.append(value);
    return array;
}

QJsonArray toArray(const QSet<int> &values)
{
    QList<int> list(values.begin(), values.end());
    std::sort(list.begin(), list.end());
    QJsonArray array;
    for (int value : list)
        array.append(value);
    return array;
}

bool readJson(const QString &path, QJsonDocument &document)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        qWarning() << "cannot open" << path;
        return false;
    }
    QJsonParseError error;
    document = QJsonDocument::fromJson(file.readAll(), &error);
    if (error.error != QJsonParseError::NoError) {
        qWarning() << path << "is not valid json:" << error.errorString();
        return false;
    }
    return true;
}

}

QuestState::QuestState(const QString &settingsPath, QObject *parent)
    : QObject(parent)
{
    if (settingsPath.isEmpty())
        m_settings = std::make_unique<QSettings>();
    else
        m_settings = std::make_unique<QSettings>(settingsPath, QSettings::IniFormat);

    m_saveTimer.setSingleShot(true);
    m_saveTimer.setInterval(saveDelayMs);
    connect(&m_saveTimer, &QTimer::timeout, this, &QuestState::save);

    if (auto *gui = qobject_cast<QGuiApplication *>(QCoreApplication::instance())) {
        connect(gui, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState state) {
            if (state != Qt::ApplicationActive)
                save();
        });
    }
}

QuestState::~QuestState()
{
    save();
}

QuestState::Condition QuestState::parseCondition(const QString &text)
{
    Condition condition;
    const int at = text.indexOf(QStringLiteral(">="));
    if (at < 0) {
        condition.name = text.trimmed();
        return condition;
    }
    condition.name = text.left(at).trimmed();
    condition.threshold = text.mid(at + 2).trimmed().toInt();
    condition.counter = true;
    return condition;
}

bool QuestState::loadData(const QString &floorsPath, const QString &textsPath)
{
    QJsonDocument floorsDoc;
    QJsonDocument textsDoc;
    if (!readJson(floorsPath, floorsDoc) || !readJson(textsPath, textsDoc))
        return false;
    if (!floorsDoc.isArray() || !textsDoc.isObject()) {
        qWarning() << "unexpected story data layout";
        return false;
    }

    auto conditions = [](const QJsonValue &value) {
        std::vector<Condition> out;
        for (const QJsonValue &entry : value.toArray())
            out.push_back(parseCondition(entry.toString()));
        return out;
    };

    m_floors.clear();
    m_targets.clear();
    for (const QJsonValue &value : floorsDoc.array()) {
        const QJsonObject object = value.toObject();
        Floor floor;
        floor.index = object.value("index").toInt();
        floor.id = object.value("id").toString();
        floor.name = object.value("name").toString();
        floor.intro = object.value("intro").toString();
        floor.theme = object.value("theme").toString();
        floor.entrySide = object.value("entrySide").toInt();
        floor.stairsSide = object.value("stairsSide").toInt();
        floor.stairs = conditions(object.value("stairs"));
        floor.done = conditions(object.value("done"));
        for (const QJsonValue &stepValue : object.value("steps").toArray()) {
            const QJsonObject stepObject = stepValue.toObject();
            Step step;
            step.id = stepObject.value("id").toString();
            step.produces = stepObject.value("produces").toString();
            step.hint = stepObject.value("hint").toString();
            step.element = stepObject.value("element").toString();
            step.needs = conditions(stepObject.value("requires"));
            for (const Condition &condition : step.needs)
                if (condition.counter)
                    m_targets[condition.name] = std::max(m_targets.value(condition.name), condition.threshold);
            floor.steps.push_back(step);
        }
        for (const Condition &condition : floor.stairs)
            if (condition.counter)
                m_targets[condition.name] = std::max(m_targets.value(condition.name), condition.threshold);
        for (const Condition &condition : floor.done)
            if (condition.counter)
                m_targets[condition.name] = std::max(m_targets.value(condition.name), condition.threshold);
        m_floors.push_back(floor);
    }

    m_texts.clear();
    const QJsonObject texts = textsDoc.object();
    for (auto it = texts.begin(); it != texts.end(); ++it)
        m_texts.insert(it.key(), it.value().toObject().toVariantMap());

    restore();
    return true;
}

const QuestState::Floor *QuestState::floorAt(int index) const
{
    if (index < 1 || index > int(m_floors.size()))
        return nullptr;
    return &m_floors[size_t(index - 1)];
}

bool QuestState::has(const QString &flag) const
{
    return m_flags.contains(flag);
}

void QuestState::set(const QString &flag)
{
    if (m_flags.contains(flag))
        return;
    m_flags.insert(flag);
    emit flagSet(flag);
    touch();
}

void QuestState::clear(const QString &flag)
{
    if (!m_flags.remove(flag))
        return;
    touch();
}

int QuestState::count(const QString &name) const
{
    return m_counters.value(name);
}

int QuestState::add(const QString &name, int delta, int max)
{
    const int before = m_counters.value(name);
    int value = before + delta;
    if (max >= 0 && delta > 0)
        value = std::min(value, std::max(max, before));
    value = std::max(value, 0);
    if (value == before)
        return value;
    m_counters.insert(name, value);
    emit counterChanged(name, value);
    touch();
    return value;
}

QString QuestState::itemState(const QString &id) const
{
    if (m_flags.contains(QStringLiteral("used.") + id))
        return QStringLiteral("used");
    if (m_flags.contains(QStringLiteral("item.") + id))
        return QStringLiteral("held");
    return QStringLiteral("none");
}

void QuestState::give(const QString &id)
{
    set(QStringLiteral("item.") + id);
}

void QuestState::use(const QString &id)
{
    set(QStringLiteral("used.") + id);
}

bool QuestState::lightOn(int floor) const
{
    return has(QStringLiteral("light.%1").arg(floor));
}

void QuestState::lightFloor(int floor)
{
    set(QStringLiteral("light.%1").arg(floor));
}

int QuestState::litCount() const
{
    int lit = 0;
    for (int floor = 1; floor <= floorCount(); ++floor)
        if (lightOn(floor))
            ++lit;
    return lit;
}

bool QuestState::conditionMet(const Condition &condition) const
{
    if (condition.counter)
        return count(condition.name) >= condition.threshold;
    return has(condition.name);
}

bool QuestState::allMet(const std::vector<Condition> &conditions) const
{
    return std::all_of(conditions.begin(), conditions.end(), [this](const Condition &condition) { return conditionMet(condition); });
}

bool QuestState::satisfied(const QString &condition) const
{
    return conditionMet(parseCondition(condition));
}

int QuestState::counterTarget(const QString &name) const
{
    return m_targets.value(name);
}

bool QuestState::stepComplete(const Floor &floor, const Step &step) const
{
    const int target = counterTarget(step.produces);
    if (target > 0 ? count(step.produces) >= target : has(step.produces))
        return true;
    const auto named = [&step](const Condition &condition) { return condition.name == step.produces; };
    if (std::any_of(floor.stairs.begin(), floor.stairs.end(), named) || std::any_of(floor.done.begin(), floor.done.end(), named))
        return false;
    bool consumed = false;
    for (const Step &other : floor.steps) {
        if (&other == &step || std::none_of(other.needs.begin(), other.needs.end(), named))
            continue;
        if (!stepComplete(floor, other))
            return false;
        consumed = true;
    }
    return consumed;
}

bool QuestState::stairsOpen(int floor) const
{
    const Floor *info = floorAt(floor);
    return info && !info->stairs.empty() && allMet(info->stairs);
}

bool QuestState::floorDone(int floor) const
{
    const Floor *info = floorAt(floor);
    return info && allMet(info->done);
}

int QuestState::nextStopUp(int floor) const
{
    const int top = floorCount();
    for (int candidate = floor + 1; candidate < top; ++candidate)
        if (!floorDone(candidate))
            return candidate;
    return top;
}

QVariantMap QuestState::nextStep(int floor) const
{
    const Floor *info = floorAt(floor);
    if (!info)
        return {};
    QSet<QString> required;
    for (const Condition &condition : info->stairs)
        required.insert(condition.name);
    for (const Condition &condition : info->done)
        required.insert(condition.name);
    bool grew = true;
    while (grew) {
        grew = false;
        for (const Step &step : info->steps) {
            if (!required.contains(step.produces))
                continue;
            for (const Condition &condition : step.needs)
                if (!required.contains(condition.name)) {
                    required.insert(condition.name);
                    grew = true;
                }
        }
    }

    const Step *chosen = nullptr;
    for (const bool mandatory : { true, false }) {
        const Step *blocked = nullptr;
        for (const Step &step : info->steps) {
            if (required.contains(step.produces) != mandatory || stepComplete(*info, step))
                continue;
            if (allMet(step.needs)) {
                chosen = &step;
                break;
            }
            if (!blocked)
                blocked = &step;
        }
        if (!chosen)
            chosen = blocked;
        if (chosen)
            break;
    }
    if (!chosen)
        return {};
    return { { "id", chosen->id }, { "produces", chosen->produces }, { "hint", chosen->hint }, { "element", chosen->element } };
}

QVariantMap QuestState::step(const QString &id) const
{
    for (const Floor &floor : m_floors)
        for (const Step &step : floor.steps)
            if (step.id == id)
                return { { "id", step.id }, { "produces", step.produces }, { "hint", step.hint }, { "element", step.element },
                         { "floor", floor.index }, { "ready", allMet(step.needs) }, { "done", stepComplete(floor, step) } };
    return {};
}

QVariantMap QuestState::floorInfo(int floor) const
{
    const Floor *info = floorAt(floor);
    if (!info)
        return {};
    return { { "index", info->index }, { "id", info->id }, { "name", info->name }, { "intro", info->intro }, { "theme", info->theme },
             { "entrySide", info->entrySide }, { "stairsSide", info->stairsSide } };
}

bool QuestState::seen(const QString &textId) const
{
    return m_seen.contains(textId);
}

void QuestState::markSeen(const QString &textId)
{
    if (m_seen.contains(textId))
        return;
    m_seen.insert(textId);
    touch();
}

bool QuestState::visited(int floor) const
{
    return m_visited.contains(floor);
}

void QuestState::markVisited(int floor)
{
    if (m_visited.contains(floor))
        return;
    m_visited.insert(floor);
    touch();
}

QVariantMap QuestState::text(const QString &id) const
{
    return m_texts.value(id);
}

void QuestState::setFinaleDone(bool done)
{
    if (m_finaleDone == done)
        return;
    m_finaleDone = done;
    touch();
}

void QuestState::setHighScore(int score)
{
    if (m_highScore == score)
        return;
    m_highScore = score;
    touch();
}

void QuestState::resetNight()
{
    m_flags.clear();
    m_counters.clear();
    m_seen.clear();
    m_visited.clear();
    m_stairsAnnounced.clear();
    m_finaleDone = false;
    touch();
}

void QuestState::grant(const Condition &condition)
{
    if (condition.counter)
        add(condition.name, std::max(0, condition.threshold - count(condition.name)));
    else
        set(condition.name);
}

void QuestState::devGrant(const QString &what)
{
#ifndef QT_NO_DEBUG
    const int dot = what.indexOf('.');
    const QString kind = dot < 0 ? what : what.left(dot);
    const int floor = dot < 0 ? 0 : what.mid(dot + 1).toInt();
    const Floor *info = floorAt(floor);
    if (kind == QLatin1String("items")) {
        for (const Floor &entry : m_floors)
            for (const Step &step : entry.steps)
                if (step.produces.startsWith(QLatin1String("item.")))
                    set(step.produces);
    } else if (kind == QLatin1String("lit") && info) {
        lightFloor(floor);
    } else if (kind == QLatin1String("stairs") && info) {
        for (const Condition &condition : info->stairs)
            grant(condition);
    } else if (kind == QLatin1String("done") && info) {
        for (const Condition &condition : info->done)
            grant(condition);
    } else if (kind == QLatin1String("finale")) {
        setFinaleDone(true);
    } else if (!what.isEmpty()) {
        grant(parseCondition(what));
    }
#else
    Q_UNUSED(what)
#endif
}

void QuestState::touch()
{
    ++m_revision;
    m_dirty = true;
    if (!m_restoring) {
        checkStairs();
        m_saveTimer.start();
    }
    emit changed();
}

void QuestState::checkStairs()
{
    for (const Floor &floor : m_floors) {
        if (floor.stairs.empty() || m_stairsAnnounced.contains(floor.index) || !allMet(floor.stairs))
            continue;
        m_stairsAnnounced.insert(floor.index);
        m_dirty = true;
        emit stairsOpened(floor.index);
    }
}

QJsonObject QuestState::stateObject() const
{
    QJsonObject counters;
    for (auto it = m_counters.begin(); it != m_counters.end(); ++it)
        counters.insert(it.key(), it.value());
    QJsonObject object;
    object.insert("version", stateVersion);
    object.insert("flags", toArray(m_flags));
    object.insert("counters", counters);
    object.insert("seen", toArray(m_seen));
    object.insert("visited", toArray(m_visited));
    object.insert("stairs", toArray(m_stairsAnnounced));
    object.insert("finaleDone", m_finaleDone);
    object.insert("highScore", m_highScore);
    return object;
}

void QuestState::applyStateObject(const QJsonObject &object)
{
    m_flags.clear();
    m_counters.clear();
    m_seen.clear();
    m_visited.clear();
    m_stairsAnnounced.clear();
    for (const QJsonValue &value : object.value("flags").toArray())
        m_flags.insert(value.toString());
    const QJsonObject counters = object.value("counters").toObject();
    for (auto it = counters.begin(); it != counters.end(); ++it)
        m_counters.insert(it.key(), it.value().toInt());
    for (const QJsonValue &value : object.value("seen").toArray())
        m_seen.insert(value.toString());
    for (const QJsonValue &value : object.value("visited").toArray())
        m_visited.insert(value.toInt());
    for (const QJsonValue &value : object.value("stairs").toArray())
        m_stairsAnnounced.insert(value.toInt());
    m_finaleDone = object.value("finaleDone").toBool();
    m_highScore = object.value("highScore").toInt();
}

void QuestState::restore()
{
    m_restoring = true;
    const QByteArray raw = m_settings->value(stateKey).toByteArray();
    const QJsonObject object = QJsonDocument::fromJson(raw).object();
    if (!raw.isEmpty() && object.value("version").toInt() == stateVersion)
        applyStateObject(object);
    else
        applyStateObject({});
    for (const Floor &floor : m_floors)
        if (!floor.stairs.empty() && allMet(floor.stairs))
            m_stairsAnnounced.insert(floor.index);
    m_restoring = false;
    m_dirty = false;
    ++m_revision;
    emit changed();
}

void QuestState::save()
{
    m_saveTimer.stop();
    if (!m_dirty)
        return;
    m_settings->setValue(stateKey, QJsonDocument(stateObject()).toJson(QJsonDocument::Compact));
    m_settings->sync();
    m_dirty = false;
}
