import sys, time  # passe 2
import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi
def walk(n, d, out):
    try:
        st = [s.value_nick for s in n.get_state_set().get_states() if s.value_nick in ("focusable","focused","showing","checked","selected")]
        acts = [n.get_action_name(i) for i in range(n.get_n_actions())] if n.get_action_iface() else []
        out.append("%s%s | %r | %s | %s" % ("  "*d, n.get_role_name(), n.get_name(), ",".join(st), ",".join(acts)))
        for i in range(n.get_child_count()):
            c = n.get_child_at_index(i)
            if c: walk(c, d+1, out)
    except Exception as e:
        out.append("%s! %s" % ("  "*d, e))
time.sleep(float(sys.argv[2]) if len(sys.argv) > 2 else 8)
desk = Atspi.get_desktop(0); out = []
for i in range(desk.get_child_count()):
    a = desk.get_child_at_index(i)
    if a and sys.argv[1] in (a.get_name() or "") or sys.argv[1] == "*":
        walk(a, 0, out)
print("\n".join(out)); print("NOEUDS:", len(out))
