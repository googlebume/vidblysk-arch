// Sliders and buttons of Qt apps, drawn like the widgets of the shell. Everything else is Kvantum with the theme from
// scripts/colors/apple_kvantum.py. The formulas are those of glassRim.frag and liquidLens.frag of the Kit,
// StyledSlider.qml, LiquidKnob.qml and DialogButton.qml.
// Windows also get close, minimize and zoom, like WindowControls.qml.
#include <QtWidgets>
#include <cmath>

namespace {

struct Vec {
    double x, y;
    Vec operator*(double k) const { return {x * k, y * k}; }
    Vec operator-(Vec o) const { return {x - o.x, y - o.y}; }
    double dot(Vec o) const { return x * o.x + y * o.y; }
    double length() const { return std::hypot(x, y); }
};
struct Rgb {
    double r, g, b;
};

double clamp01(double v) { return std::clamp(v, 0.0, 1.0); }
double mix(double a, double b, double t) { return a + (b - a) * t; }
double smooth(double from, double to, double v)
{
    const double t = clamp01((v - from) / (to - from));
    return t * t * (3 - 2 * t);
}
double capsule(Vec p, Vec h) // Distance to the edge, < 0 inside
{
    const double r = std::min(h.x, h.y);
    const Vec q{std::abs(p.x) - h.x + r, std::abs(p.y) - h.y + r};
    return std::hypot(std::max(q.x, 0.0), std::max(q.y, 0.0)) + std::min(std::max(q.x, q.y), 0.0) - r;
}
Vec normalTo(Vec p, Vec h)
{
    const Vec n{capsule({p.x + .5, p.y}, h) - capsule({p.x - .5, p.y}, h) + 1e-5,
                capsule({p.x, p.y + .5}, h) - capsule({p.x, p.y - .5}, h) + 1e-5};
    return n * (1 / n.length());
}
const Vec LIGHT = Vec{-.45, -1} * (1 / std::hypot(.45, 1.0)); // From the top left

// A picture with one call of `shade` per physical pixel. shade(x, y) takes logical coordinates from the center.
template<typename Shade> QImage render(QSizeF size, double dpr, Shade shade)
{
    QImage image((size * dpr).toSize().expandedTo({1, 1}), QImage::Format_ARGB32_Premultiplied);
    for (int y = 0; y < image.height(); y++) {
        auto line = reinterpret_cast<QRgb *>(image.scanLine(y));
        for (int x = 0; x < image.width(); x++)
            line[x] = shade(Vec{(x + .5) / dpr - size.width() / 2, (y + .5) / dpr - size.height() / 2});
    }
    image.setDevicePixelRatio(dpr);
    return image;
}
QRgb premultiplied(double r, double g, double b, double a)
{
    const auto part = [a](double v) { return int(std::lround(std::clamp(v, 0.0, a) * 255)); };
    return qRgba(part(r), part(g), part(b), int(std::lround(a * 255)));
}

QColor withAlpha(QColor c, double a)
{
    c.setAlphaF(float(a));
    return c;
}
QColor blend(const QColor &a, const QColor &b, double t)
{
    return QColor::fromRgbF(float(mix(a.redF(), b.redF(), t)), float(mix(a.greenF(), b.greenF(), t)),
                            float(mix(a.blueF(), b.blueF(), t)), float(mix(a.alphaF(), b.alphaF(), t)));
}

struct Look { // Written by scripts/colors/apple_apps.py
    bool dark = false, specular = true, contrast = false, motion = true, controls = true;
    QColor accent{0, 122, 255}, onAccent{Qt::white}, ink{29, 29, 31}, window{242, 242, 245}, outline{91, 91, 97}, error{215, 0, 21}, alert{Qt::white};

    static QString path()
    {
        return QStandardPaths::writableLocation(QStandardPaths::GenericStateLocation)
            + QStringLiteral("/quickshell/user/generated/apple_style.json");
    }
    static Look load()
    {
        Look l;
        QFile file(path());
        if (!file.open(QIODevice::ReadOnly))
            return l;
        const QJsonObject o = QJsonDocument::fromJson(file.readAll()).object();
        const auto flag = [&o](const char *key, bool &to) { to = o.value(QLatin1String(key)).toBool(to); };
        const auto color = [&o](const char *key, QColor &to) {
            const QColor c = QColor::fromString(o.value(QLatin1String(key)).toString());
            if (c.isValid())
                to = c;
        };
        flag("dark", l.dark), flag("specular", l.specular), flag("contrast", l.contrast), flag("motion", l.motion), flag("controls", l.controls);
        color("accent", l.accent), color("onAccent", l.onAccent), color("ink", l.ink);
        color("window", l.window), color("outline", l.outline), color("error", l.error), color("alert", l.alert);
        return l;
    }
    QColor fill() const { return withAlpha(ink, contrast ? .16 : dark ? .12 : .08); }
    QColor fillHover() const { return withAlpha(ink, contrast ? .22 : dark ? .17 : .12); }
    QColor fillActive() const { return withAlpha(ink, contrast ? .3 : dark ? .24 : .2); }
    QColor clear() const { return withAlpha(ink, 0); }
    QColor segment() const { return dark ? QColor(0x6b, 0x6b, 0x70) : QColor(Qt::white); }
    QColor separator() const { return contrast ? outline : withAlpha(ink, dark ? .16 : .12); }
    double rimOnFill() const { return dark ? .3 : .45; }
    double rimOnSegment() const { return dark ? .42 : .9; }
};

struct Spring {
    double now = 0, speed = 0;
    // Returns whether it still moves
    bool step(double goal, double stiffness, double damping, double time, double close)
    {
        const int steps = std::max(1, int(std::ceil(time / .006)));
        for (int i = 0; i < steps; i++) {
            speed += ((goal - now) * stiffness - speed * damping) * time / steps;
            now += speed * time / steps;
        }
        if (std::abs(goal - now) > close || std::abs(speed) > close * 20)
            return true;
        now = goal, speed = 0;
        return false;
    }
};

struct Motion { // Of one control
    double hover = 0, on = 0;
    bool hovered = false, checked = false, held = false;
    Spring glass, stretch;
    double knob = 0, lastKnob = 0;
};

struct Flow { // The selected segment on its way to another button of the toolbar
    Spring left, right;
    double goalLeft = 0, goalRight = 0;
    bool moving = false;
};

using Buttons = QList<QToolButton *>;

// ---- Close, minimize and zoom

class WindowControls : public QWidget
{
public:
    explicit WindowControls(const QColor &idle, QWidget *parent = nullptr) : QWidget(parent), idle(idle)
    {
        setObjectName(QStringLiteral("appleWindowControls"));
        setFixedSize(EDGE * 2 + SIZE + PITCH * 2, 28);
        setAttribute(Qt::WA_Hover);
        const auto name = [](const char *context, const char *text) { return QCoreApplication::translate(context, text).remove(QLatin1Char('&')); };
        const QString names[]{name("QMdiSubWindow", "&Close"), name("QMdiSubWindow", "Mi&nimize"), name("QMdiSubWindow", "Ma&ximize")};
        for (int i = 0; i < 3; i++)
            new Light(this, i, names[i]);
    }

private:
    static constexpr int EDGE = 6, SIZE = 16, PITCH = 24; // As in WindowControls.qml
    QColor idle;

    bool event(QEvent *event) override
    {
        if (event->type() == QEvent::HoverEnter || event->type() == QEvent::HoverLeave || event->type() == QEvent::WindowActivate
            || event->type() == QEvent::WindowDeactivate) {
            for (auto child : findChildren<QWidget *>())
                child->update();
        }
        return QWidget::event(event);
    }

    struct Light : QAbstractButton {
        Light(WindowControls *row, int place, const QString &name) : QAbstractButton(row), row(row), place(place)
        {
            setAccessibleName(name);
            setFocusPolicy(Qt::NoFocus);
            const int left = place == 0 ? 0 : EDGE + PITCH * place - 4, right = place == 2 ? row->width() : EDGE + PITCH * place + SIZE + 4;
            setGeometry(left, 0, right - left, row->height());
            connect(this, &QAbstractButton::clicked, this, &Light::act);
        }
        WindowControls *row;
        int place;

        bool usable() const
        {
            const QWidget *w = window();
            return place == 0 || (!w->isModal() && (place == 1 || w->minimumSize() != w->maximumSize()));
        }
        void act()
        {
            if (!usable())
                return;
            if (place == 0) {
                window()->close();
                return;
            }
            // Hyprland tells windows that it can't do these. The shell minimizes, see modules/ii/minimize
            const QString action = place == 1 ? QStringLiteral("global(\"quickshell:windowMinimize\")")
                                              : QStringLiteral("window.fullscreen({ mode = \"maximized\", action = \"toggle\" })");
            QProcess::startDetached(QStringLiteral("hyprctl"), {QStringLiteral("dispatch"), QStringLiteral("hl.dsp.") + action});
        }
        void paintEvent(QPaintEvent *) override
        {
            static const QColor fills[]{{0xff, 0x5f, 0x57}, {0xfe, 0xbc, 0x2e}, {0x28, 0xc8, 0x40}};
            static const QColor inks[]{{0x4d, 0, 0}, {0x5c, 0x3d, 0}, {0, 0x4d, 0x0f}};
            const bool hovered = row->underMouse(), lit = usable() && (isActiveWindow() || hovered);
            QPainter p(this);
            p.setRenderHint(QPainter::Antialiasing);
            const QRectF disc(EDGE + PITCH * place - x(), (height() - SIZE) / 2., SIZE, SIZE);
            p.setPen(Qt::NoPen);
            p.setBrush(!lit ? row->idle : isDown() ? fills[place].darker(130) : fills[place]);
            p.drawEllipse(disc);
            if (!hovered || !usable())
                return;
            const QPointF m = disc.center();
            const double r = SIZE * .2;
            p.setPen(QPen(inks[place], SIZE * .11, Qt::SolidLine, Qt::RoundCap));
            if (place == 0) {
                p.drawLine(m - QPointF(r, r), m + QPointF(r, r));
                p.drawLine(m + QPointF(r, -r), m + QPointF(-r, r));
            } else if (place == 1) {
                p.drawLine(m - QPointF(r * 1.35, 0), m + QPointF(r * 1.35, 0));
            } else {
                const double a = r * 1.25, side = r * 1.9;
                p.setPen(Qt::NoPen);
                p.setBrush(inks[place]);
                p.drawPolygon(QPolygonF{m + QPointF(-a, -a), m + QPointF(side - a, -a), m + QPointF(-a, side - a)});
                p.drawPolygon(QPolygonF{m + QPointF(a, a), m + QPointF(a - side, a), m + QPointF(a, a - side)});
            }
        }
    };
};

class TitleStrip : public QWidget // For windows without a menu bar and a toolbar at the top
{
public:
    explicit TitleStrip(const QColor &idle, QWidget *parent = nullptr) : QWidget(parent)
    {
        setObjectName(QStringLiteral("appleTitleStrip"));
        setFixedHeight(34);
        setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Fixed);
        (new WindowControls(idle, this))->move(6, 3);
    }

private:
    void paintEvent(QPaintEvent *) override
    {
        QPainter p(this);
        QFont bold = font();
        bold.setWeight(QFont::DemiBold);
        p.setFont(bold);
        p.setPen(palette().color(isActiveWindow() ? QPalette::Active : QPalette::Disabled, QPalette::WindowText));
        const QRect room = rect().adjusted(90, 0, -90, 0);
        p.drawText(room, Qt::AlignCenter, QFontMetrics(bold).elidedText(window()->windowTitle().remove(QStringLiteral("[*]")), Qt::ElideRight, room.width()));
    }
    void mousePressEvent(QMouseEvent *event) override
    {
        if (event->button() == Qt::LeftButton && window()->windowHandle())
            window()->windowHandle()->startSystemMove();
    }
};

} // namespace

class AppleGlassStyle : public QProxyStyle
{
    Q_OBJECT
public:
    explicit AppleGlassStyle(QStyle *base) : QProxyStyle(base), look(Look::load())
    {
        clock.setTimerType(Qt::PreciseTimer);
        connect(&clock, &QTimer::timeout, this, &AppleGlassStyle::tick);
    }

    using QProxyStyle::polish;
    using QProxyStyle::unpolish;
    void polish(QWidget *widget) override
    {
        QProxyStyle::polish(widget);
        if (auto label = qobject_cast<QLabel *>(widget); label && qobject_cast<QMessageBox *>(label->window()))
            polishAlert(label);
        if (toolbarOf(widget) || qobject_cast<QDialog *>(widget))
            widget->installEventFilter(this); // After Kvantum, so it runs before that of Kvantum
        if (wantsControls(widget)) {
            widget->installEventFilter(this);
            if (widget->isVisible()) // The style was changed
                QTimer::singleShot(0, widget, [this, widget] { placeControls(widget); });
        }
    }
    void unpolish(QWidget *widget) override
    {
        widget->removeEventFilter(this);
        if (widget->property(ALERT).isValid()) {
            widget->setFont(QFont());
            widget->setPalette(QPalette());
            widget->setProperty(ALERT, QVariant());
        }
        if (placed.contains(widget))
            removeControls(widget, true); // QApplication::setStyle goes through a list of widgets now, none may disappear
        QProxyStyle::unpolish(widget);
    }
    QList<QWidget *> leave() // Before another style comes. Returns the windows that had the buttons
    {
        const QList<QWidget *> windows = placed.keys();
        for (auto window : windows)
            removeControls(window);
        placing = true; // No more of them
        return windows;
    }
    bool eventFilter(QObject *object, QEvent *event) override
    {
        if ((event->type() == QEvent::Show || event->type() == QEvent::LayoutRequest || event->type() == QEvent::WindowTitleChange)
            && object->isWidgetType()) {
            if (auto widget = static_cast<QWidget *>(object); wantsControls(widget)) {
                if (event->type() == QEvent::WindowTitleChange) {
                    if (auto strip = widget->findChild<QWidget *>(QStringLiteral("appleTitleStrip")))
                        strip->update();
                } else {
                    placeControls(widget);
                }
            }
        }
        // Kvantum makes every window glass, but Hyprland blurs only behind the apps of KDE. An alert is solid everywhere, like in GTK
        if (event->type() == QEvent::Paint) {
            if (auto dialog = qobject_cast<QDialog *>(object); dialog && dialog->isWindow()) {
                const bool alert = qobject_cast<QMessageBox *>(dialog);
                if (alert || !kdeApp()) {
                    QPainter(dialog).fillRect(static_cast<QPaintEvent *>(event)->rect(), alert ? look.alert : look.window);
                    object->event(event); // Past the filter of Kvantum, which would clear this
                    return true;
                }
            }
        }
        switch (event->type()) {
        case QEvent::Move:
        case QEvent::Resize:
        case QEvent::Show:
        case QEvent::Hide:
            if (auto bar = toolbarOf(qobject_cast<QWidget *>(object)))
                bar->update(); // It draws the tracks behind its buttons
            break;
        default:
            break;
        }
        return QProxyStyle::eventFilter(object, event);
    }

    void drawControl(ControlElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const override
    {
        if (element == CE_ToolBar) {
            QProxyStyle::drawControl(element, option, painter, widget);
            if (auto bar = qobject_cast<const QToolBar *>(widget))
                drawTracks(bar, painter);
            return;
        }
        if (auto button = qstyleoption_cast<const QStyleOptionButton *>(option)) {
            if (element == CE_PushButtonBevel)
                return drawPushButton(button, painter, widget);
            if (element == CE_PushButtonLabel && (colored(button) || destructive(button, widget)))
                return drawColoredLabel(button, painter, widget);
            if (element == CE_PushButton) {
                proxy()->drawControl(CE_PushButtonBevel, option, painter, widget);
                QStyleOptionButton label = *button;
                label.rect = proxy()->subElementRect(SE_PushButtonContents, button, widget);
                proxy()->drawControl(CE_PushButtonLabel, &label, painter, widget);
                return;
            }
        }
        QProxyStyle::drawControl(element, option, painter, widget);
    }

    void drawPrimitive(PrimitiveElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const override
    {
        if (element == PE_PanelButtonCommand) {
            if (auto button = qstyleoption_cast<const QStyleOptionButton *>(option))
                return drawPushButton(button, painter, widget);
        }
        if (element == PE_PanelButtonTool && !inToolButton)
            return drawToolPanel(option, painter, widget);
        QProxyStyle::drawPrimitive(element, option, painter, widget);
    }

    void drawComplexControl(ComplexControl control, const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const override
    {
        if (control == CC_Slider) {
            if (auto slider = qstyleoption_cast<const QStyleOptionSlider *>(option))
                return drawSlider(slider, painter, widget);
        }
        if (control == CC_ToolButton) {
            drawToolPanel(option, painter, widget);
            const QScopedValueRollback guard(inToolButton, true);
            return QProxyStyle::drawComplexControl(control, option, painter, widget); // The theme has no panel of its own here
        }
        QProxyStyle::drawComplexControl(control, option, painter, widget);
    }

    QRect subControlRect(ComplexControl control, const QStyleOptionComplex *option, SubControl part, const QWidget *widget) const override
    {
        if (control == CC_Slider && (part == SC_SliderHandle || part == SC_SliderGroove)) {
            if (auto slider = qstyleoption_cast<const QStyleOptionSlider *>(option))
                return part == SC_SliderHandle ? knobRect(slider).toRect() // A click is mapped to a value along the groove
                    : slider->orientation == Qt::Horizontal ? slider->rect.adjusted(EDGE, 0, -EDGE, 0) : slider->rect.adjusted(0, EDGE, 0, -EDGE);
        }
        return QProxyStyle::subControlRect(control, option, part, widget);
    }

    int pixelMetric(PixelMetric metric, const QStyleOption *option, const QWidget *widget) const override
    {
        if (metric == PM_SliderLength)
            return KNOB_LENGTH;
        if (metric == PM_SliderSpaceAvailable) {
            if (auto slider = qstyleoption_cast<const QStyleOptionSlider *>(option))
                return (slider->orientation == Qt::Horizontal ? slider->rect.width() : slider->rect.height()) - KNOB_LENGTH - EDGE * 2;
        }
        return QProxyStyle::pixelMetric(metric, option, widget);
    }

    QSize sizeFromContents(ContentsType type, const QStyleOption *option, const QSize &size, const QWidget *widget) const override
    {
        QSize result = QProxyStyle::sizeFromContents(type, option, size, widget);
        if (type == CT_PushButton && widget && qobject_cast<const QMessageBox *>(widget->window()))
            result = result.expandedTo(QSize(0, 34)); // The size "large" of SButton.qml
        if (type == CT_Slider) { // Enough for the swollen knob
            if (auto slider = qstyleoption_cast<const QStyleOptionSlider *>(option))
                result = result.expandedTo(slider->orientation == Qt::Horizontal ? QSize(0, 26) : QSize(26, 0));
        }
        return result;
    }

private:
    // SAlert.qml: the title is bold, the text below it is dimmer. Without that text the title itself is the message
    static constexpr const char *ALERT = "appleAlertLabel";
    void polishAlert(QLabel *label) const
    {
        const bool title = label->objectName() == QLatin1String("qt_msgbox_label");
        if (!title && label->objectName() != QLatin1String("qt_msgbox_informativelabel"))
            return;
        if (title) {
            if (static_cast<QMessageBox *>(label->window())->informativeText().isEmpty())
                return;
            QFont font = label->font();
            font.setWeight(QFont::DemiBold); // Bolder than that Qt draws a variable font bold once more
            label->setFont(font);
        } else {
            QPalette palette = label->palette();
            palette.setColor(QPalette::WindowText, withAlpha(look.ink, look.contrast ? .85 : look.dark ? .66 : .64));
            label->setPalette(palette);
        }
        label->setProperty(ALERT, true);
    }

    static constexpr int KNOB_LENGTH = 22, KNOB_THICKNESS = 16, EDGE = 3; // EDGE is room for the shadow at the ends
    static constexpr double TRACK = 6, SHADOW = 8, INSET = 2;
    const Look look;
    mutable bool inToolButton = false;
    mutable QHash<QObject *, Motion> motions;
    mutable QHash<QObject *, Flow> flows; // By toolbar button group
    mutable QTimer clock;
    mutable QElapsedTimer sinceTick;

    // ---- Movement. The clock only runs while something moves

    static void repaint(QObject *object)
    {
        if (auto widget = qobject_cast<QWidget *>(object))
            widget->update();
        else // The item that Qt Quick Controls paint through the style with
            QMetaObject::invokeMethod(object, "updateItem");
    }
    static QObject *ownerOf(const QStyleOption *option, const QWidget *widget)
    {
        return widget ? const_cast<QWidget *>(widget) : option->styleObject;
    }
    void start() const
    {
        if (clock.isActive())
            return;
        const auto screen = QGuiApplication::primaryScreen();
        clock.start(std::clamp(int(1000 / std::max(30.0, screen ? screen->refreshRate() : 60.0)), 5, 33));
        sinceTick.start();
    }
    template<typename Value> void forgetLater(QHash<QObject *, Value> &from, QObject *object) const
    {
        connect(object, &QObject::destroyed, this, [&from](QObject *gone) { from.remove(gone); });
    }
    Motion motionOf(QObject *object, bool hovered, bool checked, bool held = false, double knob = 0) const
    {
        Motion now;
        now.hovered = hovered, now.checked = checked, now.held = held, now.knob = now.lastKnob = knob;
        now.hover = hovered, now.on = checked, now.glass.now = held;
        if (!object || !look.motion) {
            now.glass.now = 0; // No swelling
            return now;
        }
        auto it = motions.find(object);
        if (it == motions.end()) {
            forgetLater(motions, object);
            now.glass.now = 0;
            it = motions.insert(object, now);
        }
        if (it->hovered != hovered || it->checked != checked || it->held != held || (held && it->knob != knob))
            start();
        it->hovered = hovered, it->checked = checked, it->held = held, it->knob = knob;
        if (!held && !clock.isActive())
            it->lastKnob = knob;
        return *it;
    }
    void tick()
    {
        const double time = std::min(sinceTick.restart() / 1000.0, .05);
        bool busy = false;
        QList<QObject *> changed;
        for (auto it = motions.begin(); it != motions.end(); ++it) {
            Motion &m = *it;
            const auto fade = [time](double &value, bool goal, double duration) {
                if (value == goal)
                    return false;
                value = goal ? std::min(1.0, value + time / duration) : std::max(0.0, value - time / duration);
                return true;
            };
            bool moved = fade(m.hover, m.hovered, .12);
            moved |= fade(m.on, m.checked, .16);
            if (m.held || m.glass.now != 0 || m.stretch.now != 0 || m.lastKnob != m.knob) {
                const double pull = time > 0 ? std::min(KNOB_LENGTH * .35, std::abs(m.knob - m.lastKnob) / time * .02) : 0;
                m.lastKnob = m.knob;
                const bool swells = m.glass.step(m.held, m.held ? 520 : 300, m.held ? 30 : 20, time, .004);
                const bool stretches = m.stretch.step(pull, 420, 20, time, .05);
                moved |= swells || stretches || pull > .05 || (!m.held && m.glass.now != 0);
            }
            if (moved)
                changed << it.key();
        }
        for (auto it = flows.begin(); it != flows.end(); ++it) {
            Flow &f = *it;
            if (!f.moving)
                continue;
            const bool right = f.goalLeft + f.goalRight > f.left.now + f.right.now; // The leading edge is faster
            const bool a = f.left.step(f.goalLeft, right ? 230 : 520, right ? 25 : 32, time, .05);
            const bool b = f.right.step(f.goalRight, right ? 520 : 230, right ? 32 : 25, time, .05);
            f.moving = a || b;
            busy = true;
            if (auto group = qobject_cast<QActionGroup *>(it.key())) {
                for (auto action : group->actions()) {
                    for (auto object : action->associatedObjects()) {
                        if (auto bar = qobject_cast<QToolBar *>(object))
                            bar->update();
                    }
                }
            }
        }
        for (auto object : std::as_const(changed)) {
            repaint(object);
            if (auto bar = toolbarOf(qobject_cast<QWidget *>(object)))
                bar->update();
        }
        if (!busy && changed.isEmpty())
            clock.stop();
    }

    // ---- Close, minimize and zoom

    static bool kdeApp()
    {
        // The same list is in services/WindowActions.qml: these windows have no buttons in the menu bar of the shell
        static const bool kde = [] {
            static const QRegularExpression apps(QStringLiteral(
                "^(org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde|org\\.kde\\..+|systemsettings|kcm_.*|pavucontrol-qt|qt6ct)$"));
            const QString id = QGuiApplication::desktopFileName();
            return qEnvironmentVariableIsSet("HYPRLAND_INSTANCE_SIGNATURE")
                && apps.match(id.isEmpty() ? QFileInfo(QCoreApplication::applicationFilePath()).fileName() : id).hasMatch();
        }();
        return kde;
    }
    bool wantsControls(const QWidget *widget) const
    {
        if (!kdeApp() || !look.controls || !widget->isWindow())
            return false;
        const auto type = widget->windowType();
        return (type == Qt::Window || type == Qt::Dialog) && !(widget->windowFlags() & Qt::FramelessWindowHint)
            && !qobject_cast<const QMessageBox *>(widget) && (qobject_cast<const QMainWindow *>(widget) || widget->layout());
    }
    // In the top row of the window: the menu bar, else the toolbar, else a row of its own. Called again when the layout changes
    void placeControls(QWidget *window)
    {
        if (placing)
            return;
        const QScopedValueRollback guard(placing, true);
        auto main = qobject_cast<QMainWindow *>(window);
        QMenuBar *menu = main ? qobject_cast<QMenuBar *>(main->menuWidget()) : nullptr;
        QWidget *host = nullptr;
        if (menu && !menu->isHidden() && !menu->actions().isEmpty()) {
            host = menu;
        } else if (main) {
            for (auto bar : main->findChildren<QToolBar *>(Qt::FindDirectChildrenOnly)) {
                if (bar->isHidden() || bar->isFloating() || bar->objectName() == QLatin1String("appleTitleBar") || main->toolBarArea(bar) != Qt::TopToolBarArea)
                    continue;
                if (!host || bar->y() < host->y() || (bar->y() == host->y() && bar->x() < host->x()))
                    host = bar;
            }
        }
        const Placed was = placed.value(window);
        auto bar = qobject_cast<QToolBar *>(host);
        if (was.widget && was.host == (host ? host : window) && (!host || host->actions().value(0) == was.action))
            return;
        removeControls(window);
        Placed now;
        now.host = host ? host : window;
        const QColor idle = look.fillActive();
        if (bar) {
            now.widget = new WindowControls(idle);
            now.action = bar->insertWidget(bar->actions().value(0), now.widget);
        } else if (menu && host) {
            // Room for them is an empty item: QMenuBar doesn't move its items for a corner widget on the left
            now.widget = new WindowControls(idle, menu);
            const QFontMetrics metrics(menu->font());
            const QString blank(1 + now.widget->width() / std::max(1, metrics.horizontalAdvance(QChar(0x2003))), QChar(0x2003));
            now.action = new QAction(blank, now.widget);
            now.action->setEnabled(false);
            menu->insertAction(menu->actions().value(0), now.action);
            now.widget->move(4, std::max(0, (menu->height() - now.widget->height()) / 2));
            now.widget->show();
        } else if (main) {
            auto own = new QToolBar(main);
            own->setObjectName(QStringLiteral("appleTitleBar"));
            own->setMovable(false);
            own->toggleViewAction()->setVisible(false);
            own->addWidget(new TitleStrip(idle));
            main->addToolBar(Qt::TopToolBarArea, own);
            now.widget = own;
        } else {
            if (!window->layout() || window->layout()->menuBar())
                return;
            now.widget = new TitleStrip(idle, window);
            window->layout()->setMenuBar(now.widget);
            now.widget->show();
        }
        if (!placed.contains(window))
            connect(window, &QObject::destroyed, this, [this, window] { placed.remove(window); });
        placed.insert(window, now);
    }
    void removeControls(QWidget *window, bool later = false)
    {
        Placed &old = placed[window];
        if (old.widget) {
            if (window->layout() && window->layout()->menuBar() == old.widget)
                window->layout()->setMenuBar(nullptr);
            if (later) {
                if (auto bar = qobject_cast<QToolBar *>(old.host); bar && old.action)
                    bar->removeAction(old.action);
                for (QObject *gone : {static_cast<QObject *>(old.action), static_cast<QObject *>(old.widget)}) {
                    if (gone)
                        gone->deleteLater();
                }
                if (old.widget)
                    old.widget->hide();
            } else {
                delete old.action; // Together with its widget
                delete old.widget;
            }
        }
        old = {};
    }
    struct Placed {
        QPointer<QWidget> host, widget;
        QPointer<QAction> action;
    };
    QHash<QWidget *, Placed> placed;
    bool placing = false;

    // ---- Glass

    void drawRim(QPainter *painter, const QRectF &rect, double strength) const // glassRim.frag for a capsule
    {
        if (!look.specular || look.contrast || rect.width() < 2 || rect.height() < 2)
            return;
        const double dpr = painter->device()->devicePixelRatioF();
        const QString key = QStringLiteral("appleglass-rim-%1-%2-%3-%4").arg(rect.width()).arg(rect.height()).arg(strength).arg(dpr);
        QPixmap pixmap;
        if (!QPixmapCache::find(key, &pixmap)) {
            const Vec h{rect.width() / 2, rect.height() / 2};
            pixmap = QPixmap::fromImage(render(rect.size(), dpr, [&](Vec p) {
                const double d = capsule(p, h), facing = normalTo(p, h).dot(LIGHT);
                const double light = .28 + .72 * std::max(facing, 0.0) + .34 * std::max(-facing, 0.0);
                const double inside = 1 - smooth(-.5, .1, d);
                const double thin = 1 - smooth(7, 14, std::min(rect.width(), rect.height()));
                const double line = inside * clamp01(d + 1.6) * (1 - thin);
                const double glow = inside * (std::exp(d / 5) * .16 * (1 - thin) + thin * .75 * (1 - smooth(-.8, .35, p.y / h.y)));
                const double a = clamp01((line + glow) * light * strength);
                return premultiplied(a, a, a, a);
            }));
            QPixmapCache::insert(key, pixmap);
        }
        painter->drawPixmap(rect.topLeft(), pixmap);
    }
    void drawCapsule(QPainter *painter, const QRectF &rect, const QColor &color, double rim, bool outlined = false) const
    {
        if (color.alpha() == 0 || rect.isEmpty())
            return;
        const double r = std::min(rect.width(), rect.height()) / 2;
        painter->setPen(Qt::NoPen);
        painter->setBrush(color);
        painter->drawRoundedRect(rect, r, r);
        QRectF inner = rect;
        if (outlined) {
            painter->setPen(QPen(look.separator(), 1));
            painter->setBrush(Qt::NoBrush);
            painter->drawRoundedRect(rect.adjusted(.5, .5, -.5, -.5), r - .5, r - .5);
            inner.adjust(1, 1, -1, -1);
        }
        drawRim(painter, inner, rim);
    }
    void drawFocus(QPainter *painter, const QRectF &rect) const
    {
        const double r = std::min(rect.width(), rect.height()) / 2;
        painter->setPen(QPen(withAlpha(look.accent, .6), 3));
        painter->setBrush(Qt::NoBrush);
        painter->drawRoundedRect(rect.adjusted(1.5, 1.5, -1.5, -1.5), r - 1.5, r - 1.5);
    }
    static bool showsFocus(const QStyleOption *option)
    {
        return (option->state & State_HasFocus) && (option->state & State_KeyboardFocusChange);
    }

    // ---- Push buttons: DialogButton.qml

    static bool colored(const QStyleOptionButton *option)
    {
        return (option->state & State_Enabled) && !(option->features & QStyleOptionButton::Flat)
            && ((option->features & QStyleOptionButton::DefaultButton) || (option->state & State_On));
    }
    static bool destructive(const QStyleOptionButton *option, const QWidget *widget) // Its text is red, and as the default one it is red itself
    {
        const auto box = widget ? qobject_cast<const QDialogButtonBox *>(widget->parentWidget()) : nullptr;
        const auto button = qobject_cast<const QPushButton *>(widget);
        return box && button && (option->state & State_Enabled) && box->buttonRole(const_cast<QPushButton *>(button)) == QDialogButtonBox::DestructiveRole;
    }
    void drawPushButton(const QStyleOptionButton *option, QPainter *painter, const QWidget *widget) const
    {
        const bool enabled = option->state & State_Enabled, held = enabled && (option->state & State_Sunken);
        const Motion m = motionOf(ownerOf(option, widget), enabled && (option->state & State_MouseOver), option->state & State_On);
        QColor color;
        if (colored(option)) {
            const QColor main = destructive(option, widget) ? look.error : look.accent;
            const auto shade = [&](double part) { return blend(look.ink, main, part); };
            color = held ? shade(.82) : blend(main, shade(.92), m.hover);
        } else {
            const bool flat = (option->features & QStyleOptionButton::Flat) && !(option->state & State_On);
            color = held ? look.fillActive() : blend(flat ? look.clear() : look.fill(), look.fillHover(), m.hover);
        }
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        if (!enabled)
            painter->setOpacity(painter->opacity() * .4);
        const QRectF rect = QRectF(option->rect).adjusted(1, 1, -1, -1);
        drawCapsule(painter, rect, color, colored(option) ? .55 : look.rimOnFill());
        if (showsFocus(option))
            drawFocus(painter, option->rect);
        painter->restore();
    }
    void drawColoredLabel(const QStyleOptionButton *option, QPainter *painter, const QWidget *widget) const
    {
        const bool mnemonic = proxy()->styleHint(SH_UnderlineShortcut, option, widget);
        QRect rect = option->rect;
        painter->save();
        const QColor ink = !destructive(option, widget) ? look.onAccent : colored(option) ? QColor(Qt::white) : look.error;
        painter->setPen(ink);
        if (option->features & QStyleOptionButton::HasMenu) {
            const QPointF c(option->direction == Qt::RightToLeft ? rect.left() + 15 : rect.right() - 14, rect.center().y() + .5);
            painter->setRenderHint(QPainter::Antialiasing);
            painter->setPen(QPen(ink, 1.6, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
            painter->drawPolyline(QPolygonF{c + QPointF(-4, -2), c + QPointF(0, 2), c + QPointF(4, -2)});
            option->direction == Qt::RightToLeft ? rect.setLeft(rect.left() + 16) : rect.setRight(rect.right() - 16);
        }
        if (option->text.isEmpty() && !option->icon.isNull()) {
            option->icon.paint(painter, QStyle::alignedRect(option->direction, Qt::AlignCenter, option->iconSize, rect), Qt::AlignCenter, QIcon::Selected);
        } else {
            painter->drawText(rect, int(Qt::AlignCenter | Qt::TextSingleLine | (mnemonic ? Qt::TextShowMnemonic : Qt::TextHideMnemonic)), option->text);
        }
        painter->restore();
    }

    // ---- Toolbars: segmented controls. The toolbar draws the track and the selected segment, so that it can flow
    // between the buttons, and a button draws only its hover

    static QToolBar *toolbarOf(const QWidget *widget)
    {
        return qobject_cast<const QToolButton *>(widget) && widget->objectName() != QLatin1String("qt_toolbar_ext_button")
            ? qobject_cast<QToolBar *>(widget->parentWidget()) : nullptr;
    }
    static QList<Buttons> groupsOf(const QToolBar *bar)
    {
        const bool horizontal = bar->orientation() == Qt::Horizontal;
        Buttons all;
        for (auto button : bar->findChildren<QToolButton *>(Qt::FindDirectChildrenOnly)) {
            if (toolbarOf(button) && !button->isHidden() && !button->geometry().isEmpty())
                all << button;
        }
        const auto from = [horizontal](QToolButton *b) { return horizontal ? b->x() : b->y(); };
        std::sort(all.begin(), all.end(), [&](auto a, auto b) { return from(a) < from(b); });
        QList<Buttons> groups;
        int end = INT_MIN;
        for (auto button : std::as_const(all)) {
            if (groups.isEmpty() || from(button) - end > 2)
                groups << Buttons();
            groups.last() << button;
            end = from(button) + (horizontal ? button->width() : button->height());
        }
        return groups;
    }
    void drawTracks(const QToolBar *bar, QPainter *painter) const
    {
        const bool horizontal = bar->orientation() == Qt::Horizontal;
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        for (const auto &group : groupsOf(bar)) {
            QRect track;
            for (auto button : group)
                track |= button->geometry();
            drawCapsule(painter, QRectF(track), look.fill(), look.rimOnFill());
            for (auto button : group) {
                const QRectF own = QRectF(button->geometry()).adjusted(INSET, INSET, -INSET, -INSET);
                QActionGroup *choice = horizontal && button->defaultAction() ? button->defaultAction()->actionGroup() : nullptr;
                if (choice && choice->isExclusive()) {
                    if (button->isChecked())
                        drawCapsule(painter, flowTo(choice, own), look.segment(), look.rimOnSegment(), true);
                    continue;
                }
                const double on = motionOf(button, button->isEnabled() && button->underMouse(), button->isChecked()).on;
                if (on > 0) {
                    const double opacity = painter->opacity();
                    painter->setOpacity(opacity * on);
                    drawCapsule(painter, own, look.segment(), look.rimOnSegment(), true);
                    painter->setOpacity(opacity);
                }
            }
        }
        painter->restore();
    }
    QRectF flowTo(QActionGroup *choice, QRectF target) const
    {
        auto it = flows.find(choice);
        if (it == flows.end()) {
            forgetLater(flows, choice);
            it = flows.insert(choice, {});
            it->left.now = it->goalLeft = target.left();
            it->right.now = it->goalRight = target.right();
        }
        if (it->goalLeft != target.left() || it->goalRight != target.right()) {
            it->goalLeft = target.left(), it->goalRight = target.right();
            if (look.motion) {
                it->moving = true;
                start();
            } else {
                it->left.now = it->goalLeft, it->right.now = it->goalRight;
            }
        }
        const double thinner = std::max(0.0, it->right.now - it->left.now - target.width()) * .03;
        return QRectF(QPointF(it->left.now, target.top() + thinner), QPointF(std::max(it->left.now, it->right.now), target.bottom() - thinner));
    }
    void drawToolPanel(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
    {
        const bool enabled = option->state & State_Enabled, held = enabled && (option->state & State_Sunken), on = option->state & State_On;
        QToolBar *bar = toolbarOf(widget);
        if (bar) {
            const auto known = motions.constFind(const_cast<QWidget *>(widget));
            if (known != motions.cend() && known->checked != on)
                bar->update();
        }
        const Motion m = motionOf(ownerOf(option, widget), enabled && (option->state & State_MouseOver), on);
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        if (bar) {
            if (!on) // The selected segment doesn't react to the pointer
                drawCapsule(painter, QRectF(option->rect).adjusted(INSET, INSET, -INSET, -INSET),
                            held ? look.fillActive() : blend(look.clear(), look.fill(), m.hover), 0);
        } else {
            const bool raised = !(option->state & State_AutoRaise);
            const QColor idle = on ? look.fillActive() : raised ? look.fill() : look.clear();
            if (!enabled)
                painter->setOpacity(painter->opacity() * .4);
            drawCapsule(painter, option->rect, held ? look.fillActive() : on ? idle : blend(idle, raised ? look.fillHover() : look.fill(), m.hover),
                        raised || on ? look.rimOnFill() : 0);
        }
        if (showsFocus(option))
            drawFocus(painter, option->rect);
        painter->restore();
    }

    // ---- Sliders: StyledSlider.qml with LiquidKnob.qml

    static QRectF knobRect(const QStyleOptionSlider *option)
    {
        const bool horizontal = option->orientation == Qt::Horizontal;
        const QRectF r = option->rect;
        const int travel = std::max(0, int(horizontal ? r.width() : r.height()) - KNOB_LENGTH - EDGE * 2);
        const int at = sliderPositionFromValue(option->minimum, option->maximum, option->sliderPosition, travel, option->upsideDown);
        return horizontal ? QRectF(r.x() + EDGE + at, r.center().y() - KNOB_THICKNESS / 2., KNOB_LENGTH, KNOB_THICKNESS)
                          : QRectF(r.center().x() - KNOB_THICKNESS / 2., r.y() + EDGE + at, KNOB_THICKNESS, KNOB_LENGTH);
    }
    void drawSlider(const QStyleOptionSlider *option, QPainter *painter, const QWidget *widget) const
    {
        const bool horizontal = option->orientation == Qt::Horizontal, enabled = option->state & State_Enabled;
        const bool held = enabled && (option->state & State_Sunken) && (option->activeSubControls & SC_SliderHandle);
        const QRectF all = option->rect, knob = knobRect(option);
        const QPointF c = knob.center();
        const Motion m = motionOf(ownerOf(option, widget), false, false, held, horizontal ? c.x() : c.y());
        if (!enabled) { // Faded as a whole, or the track would show through the knob
            const double dpr = painter->device()->devicePixelRatioF();
            QImage layer((all.size() * dpr).toSize().expandedTo({1, 1}), QImage::Format_ARGB32_Premultiplied);
            layer.setDevicePixelRatio(dpr);
            layer.fill(Qt::transparent);
            QStyleOptionSlider inner = *option;
            inner.rect.moveTo(0, 0);
            inner.state |= State_Enabled;
            inner.state &= ~State_HasFocus;
            {
                QPainter p(&layer);
                drawSlider(&inner, &p, widget);
            }
            const double opacity = painter->opacity();
            painter->setOpacity(opacity * .4);
            painter->drawImage(all.topLeft(), layer);
            painter->setOpacity(opacity);
            return;
        }
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);

        const QRectF track = horizontal ? QRectF(all.x(), c.y() - TRACK / 2, all.width(), TRACK)
                                        : QRectF(c.x() - TRACK / 2, all.y(), TRACK, all.height());
        drawCapsule(painter, track, look.fillActive(), 0);
        QRectF filled = track; // The part between the smallest value and the knob
        if (horizontal)
            option->upsideDown ? filled.setLeft(c.x()) : filled.setRight(c.x());
        else
            option->upsideDown ? filled.setTop(c.y()) : filled.setBottom(c.y());
        if (option->sliderPosition > option->minimum)
            drawCapsule(painter, filled, look.accent, .55);

        // The knob swells while held, as far as the slider has room for it
        const double room = (horizontal ? all.height() : all.width()) - KNOB_THICKNESS;
        const double swell = std::max(0.0, m.glass.now), stretch = m.stretch.now;
        const double length = KNOB_LENGTH + 22 * swell + stretch, thickness = KNOB_THICKNESS + std::clamp(room, 0.0, 12.0) * swell - stretch * .3;
        QPointF at = c; // The swollen knob stays inside
        const auto keep = [length](double v, double from, double to) {
            const double half = std::min(length / 2 + EDGE, (to - from) / 2);
            return std::clamp(v, from + half, to - half);
        };
        horizontal ? at.setX(keep(c.x(), all.left(), all.right())) : at.setY(keep(c.y(), all.top(), all.bottom()));
        drawKnob(painter, at, horizontal ? QSizeF(length, thickness) : QSizeF(thickness, length), clamp01(swell), horizontal, option->upsideDown);
        if (showsFocus(option))
            drawFocus(painter, knob.adjusted(-3, -3, 3, 3));
        painter->restore();
    }
    Rgb behind(Vec s, bool horizontal, bool reversed) const // What the lens shows: the track, computed
    {
        const double along = (horizontal ? s.x : s.y) * (reversed ? -1 : 1), across = horizontal ? s.y : s.x;
        const QColor c = blend(look.accent, look.fillActive(), smooth(-2.5, 2.5, along));
        const double a = c.alphaF() * smooth(-.9, .9, TRACK / 2 - std::abs(across));
        return {mix(look.window.redF(), c.redF(), a), mix(look.window.greenF(), c.greenF(), a), mix(look.window.blueF(), c.blueF(), a)};
    }
    void drawKnob(QPainter *painter, QPointF center, QSizeF size, double glass, bool horizontal, bool reversed) const // liquidLens.frag
    {
        const Vec h{size.width() / 2, size.height() / 2};
        const double r = std::min(h.x, h.y);
        const QSizeF full(size.width() + SHADOW * 2, size.height() + SHADOW * 2);
        const QImage image = render(full, painter->device()->devicePixelRatioF(), [&](Vec p) {
            const double d = capsule(p, h);
            const double drop = capsule({p.x, p.y - 1 - glass * 1.5}, h), t = clamp01(1 - drop / (SHADOW - 2.5));
            const double inside = clamp01(.5 - d), shadow = t * t * mix(.2, .3, glass) * (1 - inside);
            if (inside <= 0)
                return premultiplied(0, 0, 0, shadow);
            const Vec n = normalTo(p, h);
            const double edge = clamp01(1 + d / (r * .75)), facing = std::max(n.dot(LIGHT), 0.0), away = std::max(-n.dot(LIGHT), 0.0);
            const double solid = 1 - .05 * smooth(.2, 1, p.y / r), outline = 1 - .12 * clamp01(1 - std::abs(d)) * (1 - glass * .5);
            Rgb body{solid, solid, solid};
            if (glass > 0) {
                const double bend = edge * edge * edge * r * .32, line = smooth(-2.4, -.6, d);
                const auto at = [&](double k) { return behind(p * .62 - n * (bend * k), horizontal, reversed); };
                const double light = clamp01(line * (.25 + .75 * facing + .5 * away) + .35 * edge * edge * facing);
                const double shade = 1 - .16 * smooth(.55, 1, edge) * (1 - line) * (1 - facing);
                const auto lens = [&](double v) { return mix(solid, mix(mix(v, 1, look.dark ? .08 : .18), 1, light) * shade, glass); };
                body = {lens(at(.7).r), lens(at(1).g), lens(at(1.3).b)};
            }
            const double k = inside * outline;
            return premultiplied(body.r * k, body.g * k, body.b * k, inside + shadow);
        });
        painter->drawImage(center - QPointF(full.width() / 2, full.height() / 2), image);
    }
};

// Open windows follow the shell: when apple_apps.py has written a new look, the app gets a new style. It reads the look and
// the Kvantum theme again. The file is replaced, not rewritten, so the folder is watched
class Reloader : public QObject
{
    Q_OBJECT
public:
    static void start()
    {
        static QPointer<Reloader> only;
        if (!only && qobject_cast<QApplication *>(QCoreApplication::instance()) && QThread::currentThread() == qApp->thread())
            only = new Reloader(qApp);
    }

private:
    QFileSystemWatcher watcher;
    QTimer soon;
    QByteArray seen = read();

    explicit Reloader(QObject *parent) : QObject(parent)
    {
        watcher.addPath(QFileInfo(Look::path()).path());
        soon.setSingleShot(true);
        soon.setInterval(15);
        connect(&watcher, &QFileSystemWatcher::directoryChanged, &soon, qOverload<>(&QTimer::start));
        connect(&soon, &QTimer::timeout, this, &Reloader::reload);
    }
    static QByteArray read()
    {
        QFile file(Look::path());
        return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
    }
    void reload()
    {
        const QByteArray now = read();
        if (now.isEmpty() || now == seen)
            return;
        seen = now;
        auto old = qobject_cast<AppleGlassStyle *>(QApplication::style());
        QStyle *style = old ? QStyleFactory::create(QStringLiteral("AppleGlass")) : nullptr;
        if (!style)
            return;
        // Without a frame in which the buttons of the window are missing
        for (auto window : old->leave()) {
            window->setUpdatesEnabled(false);
            QTimer::singleShot(20, window, [window] { window->setUpdatesEnabled(true); });
        }
        QApplication::setStyle(style);
    }
};

class AppleGlassPlugin : public QStylePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QStyleFactoryInterface_iid FILE "appleglass.json")
public:
    QStyle *create(const QString &key) override
    {
        if (key.compare(QLatin1String("AppleGlass"), Qt::CaseInsensitive) != 0)
            return nullptr;
        Reloader::start();
        QStyle *base = QStyleFactory::create(Look::load().dark ? QStringLiteral("kvantum-dark") : QStringLiteral("kvantum"));
        return new AppleGlassStyle(base ? base : QStyleFactory::create(QStringLiteral("Fusion")));
    }
};

#include "appleglass.moc"
