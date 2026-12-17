#!/bin/bash
# Ajoute, pour l'essai seulement, un programme qui ouvre la vraie fenêtre (QuickAuthDialog.cpp) sans service polkit
[ "$1" = executer ] && sed -i 's/    auto item = qobject_cast<QQuickItem \*>(obj);/    for (const auto \&e : component.errors()) qWarning() << "FAUTE" << e.toString();\n&/' $2/krunner/view.cpp
[ "$1" = motdepasse ] || exit 0
cat > $2/essai.cpp <<'C'
#include "QuickAuthDialog.h"
#include "IdentitiesModel.h"
#include <KLocalizedString>
#include <PolkitQt1/ActionDescription>
#include <QApplication>
#include <QTimer>
#include <QtQml>
int main(int c, char **v) { // action, message, pid, uid…
    QApplication a(c, v); KLocalizedString::setApplicationDomain("polkit-kde-authentication-agent-1");
    qmlRegisterType<IdentitiesModel>("org.kde.polkitkde", 1, 0, "IdentitiesModel");
    PolkitQt1::Details d; d.insert("polkit.subject-pid", v[3]); PolkitQt1::Identity::List l; for (int i = 4; i < c; ++i) l << PolkitQt1::UnixUserIdentity(uid_t(atoi(v[i])));
    QuickAuthDialog f(v[1], QString::fromUtf8(v[2]), d, l);
    QObject::connect(&f, &QuickAuthDialog::okClicked, [&] { qWarning("ACCEPTE"); QTimer::singleShot(300, &f, [&] { f.authenticationFailure(); }); });
    QObject::connect(&f, &QuickAuthDialog::rejected, [&] { qWarning("REFUSE"); a.exit(); });
    f.show(); return a.exec(); }
C
sed -i 's/^install(TARGETS polkit-kde.*/&\nadd_executable(essai-motdepasse essai.cpp QuickAuthDialog.cpp QuickAuthDialog.qrc IdentitiesModel.cpp)\ntarget_link_libraries(essai-motdepasse KF6::ConfigCore KF6::WindowSystem KF6::CoreAddons KF6::I18n KF6::I18nQml KF6::Notifications Qt::Qml Qt::Quick Qt::Widgets PolkitQt6-1::Agent)\ninstall(TARGETS essai-motdepasse DESTINATION bin)/' $2/CMakeLists.txt
