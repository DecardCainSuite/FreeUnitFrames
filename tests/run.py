"""Loads Free Unit Frames in a stand-in client (Lua 5.1) and runs a Lua test file.

  python3 -I tests/run.py [test.lua] [saved variables.lua] [out.png]      needs: pip install lupa   (pillow to draw)

The saved variables file, when given, replaces the default settings, as the game does.
"""
import os, re, sys
from lupa.lua51 import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))


def client(root, saved=None, extra=()):
    rt = LuaRuntime(unpack_returned_tuples=True)
    G = rt.globals()
    load = rt.eval("""function(src, name, addon, ns)
        local f, e = loadstring(src, name); if not f then error(e) end
        return f(addon, ns) end""")

    def read(p):
        return open(p, encoding="utf-8-sig").read()

    for f in ("wow_ui.lua", "client.lua", "data.lua"):
        load(read(os.path.join(HERE, f)), "@" + f)

    def addon(d):
        toc = [f for f in os.listdir(d) if f.endswith(".toc")][0]
        name, ns = toc[:-4], rt.table()

        def one(p):
            if p.endswith(".xml"):
                for m in re.findall(r'<(?:Script|Include)\s+file="([^"]+)"', read(os.path.join(d, p))):
                    one(os.path.join(os.path.dirname(p), m.replace("\\", "/")))
            else:
                load(read(os.path.join(d, p)), "@%s/%s" % (name, p), name, ns)
        for l in read(os.path.join(d, toc)).splitlines():
            l = l.strip()
            if l and not l.startswith("#") and "LibDBIcon" not in l:
                one(l.replace("\\", "/"))
        return name, ns
    _, G.NS = addon(root)
    for d in extra:
        n, G[os.path.basename(d).upper() + "NS"] = addon(d)
    if saved:
        load(read(saved), "@saved")
    return rt, G, load


if __name__ == "__main__":
    test = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "test_auras.lua")
    rt, G, load = client(os.path.dirname(HERE), sys.argv[2] if len(sys.argv) > 2 else None)
    load(open(test, encoding="utf-8").read(), "@" + os.path.basename(test))
    sys.exit(1 if G.FAILED else 0)
