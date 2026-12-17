var places = { "adwaita": [40, 40, 900, 640], "essai3": [980, 40, 900, 640], "zenity": [460, 250, 1000, 640], "gnome-disks": [980, 420, 900, 620], "calculator": [40, 40, 560, 620], "xournal": [640, 40, 1240, 520], "chrome": [340, 90, 1240, 800] };
function placer(w) {
  print("SONDE " + w.resourceClass + " | " + w.caption + " | " + JSON.stringify(w.frameGeometry) + " ssd " + !w.noBorder);
  if (w.caption == "fond") { w.keepBelow = true; w.noBorder = true; w.frameGeometry = { x: 0, y: 0, width: 1920, height: 1080 }; return; }
  for (var k in places) if (("" + w.resourceClass + w.desktopFileName).toLowerCase().indexOf(k) >= 0 && w.normalWindow && !w.transient) { var p = places[k]; w.frameGeometry = { x: p[0], y: p[1], width: p[2], height: p[3] }; break; }
}
workspace.windowAdded.connect(placer);
