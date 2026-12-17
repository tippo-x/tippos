import QtQuick
import QtQuick.Window
Window { visible: true; width: 600; height: 400
  Component { id: c; Text { font.family: "Google Sans Flex"; font.hintingPreference: Font.PreferNoHinting } }
  Component.onCompleted: {
    const T = [["Sinon, un clic sélectionne et deux ouvrent", 13.5, 500], ["Ouvrir d’un seul clic", 15.5, 620], ["Souris et pavé tactile", 14.5, 500], ["Réglages rapides", 27, 700], ["Appareils", 12.5, 650]]
    for (const [t, px, w] of T) {
      const a = c.createObject(contentItem, { text: t, "font.pointSize": px * .75, "font.weight": w })
      const b = c.createObject(contentItem, { text: t, "font.pointSize": px * .75, "font.weight": w, "font.variableAxes": { "opsz": px } })
      const d = c.createObject(contentItem, { text: t, "font.pointSize": px * .75, "font.weight": w, "font.variableAxes": { "opsz": px, "wght": w } })
      console.log("LARG", t, px, w, a.implicitWidth.toFixed(2), b.implicitWidth.toFixed(2), d.implicitWidth.toFixed(2), a.fontInfo.pixelSize, a.fontInfo.weight)
    } } }
