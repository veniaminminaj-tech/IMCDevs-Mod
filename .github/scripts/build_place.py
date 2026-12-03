#!/usr/bin/env python3
"""Build a Roblox XML place from every Lua source file in src/."""
from pathlib import Path
from xml.sax.saxutils import escape
import re

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "src"
OUT = ROOT / "dist" / "IMCDevs-Mod.rbxlx"

def cdata(value):
    return "<![CDATA[" + value.replace("]]>", "]]]]><![CDATA[>") + "]]>"

def prop_string(name, value):
    return f'<string name="{name}">{escape(value)}</string>'

def prop_bool(name, value):
    return f'<bool name="{name}">{"true" if value else "false"}</bool>'

def vec3(name, x, y, z):
    return (f'<Vector3 name="{name}"><X>{x}</X><Y>{y}</Y><Z>{z}</Z></Vector3>')

def part(name, x, y, z, sx, sy, sz, color):
    r, g, b = color
    props = [
        prop_string("Name", name),
        prop_bool("Anchored", True),
        prop_bool("CanCollide", True),
        prop_bool("CanTouch", True),
        prop_bool("CanQuery", True),
        vec3("Size", sx, sy, sz),
        f'<CoordinateFrame name="CFrame"><X>{x}</X><Y>{y}</Y><Z>{z}</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>',
        f'<Color3 name="Color"><R>{r}</R><G>{g}</G><B>{b}</B></Color3>',
        '<token name="Material">256</token>',
        '<token name="Shape">1</token>',
    ]
    return f'<Item class="Part" referent="RBX_PART_{re.sub("[^A-Za-z0-9]", "_", name)}"><Properties>{"".join(props)}</Properties></Item>'

def script_item(class_name, name, source, referent):
    props = [
        prop_string("Name", name),
        prop_bool("Disabled", False),
        f'<ProtectedString name="Source">{cdata(source)}</ProtectedString>',
    ]
    return f'<Item class="{class_name}" referent="{referent}"><Properties>{"".join(props)}</Properties></Item>'

def service(class_name, name, children=""):
    return f'<Item class="{class_name}" referent="RBX_SERVICE_{name}"><Properties>{prop_string("Name", name)}</Properties>{children}</Item>'

def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    scripts = sorted(SRC.rglob("*.lua"))
    server_items, client_items = [], []
    for index, path in enumerate(scripts):
        rel = path.relative_to(SRC).as_posix()
        source = path.read_text(encoding="utf-8")
        if rel.startswith("ServerScriptService/"):
            class_name = "ModuleScript" if path.name.endswith(".module.lua") else "Script"
            server_items.append(script_item(class_name, path.name.removesuffix(".lua"), source, f"RBX_SERVER_{index}"))
        elif rel.startswith("StarterPlayer/StarterPlayerScripts/"):
            class_name = "ModuleScript" if path.name.endswith(".module.lua") else "LocalScript"
            client_items.append(script_item(class_name, path.name.removesuffix(".lua"), source, f"RBX_CLIENT_{index}"))

    # Simple, safe starter plaza. This is a clean starter map, not a conversion of the earlier custom map.
    world = "".join([
        part("IMCDevs Baseplate", 0, -1, 0, 512, 2, 512, (0.28, 0.34, 0.31)),
        part("Lobby Platform", 0, 0.15, 0, 64, 0.3, 64, (0.42, 0.48, 0.48)),
        part("Welcome Sign Back", 0, 9, -29, 30, 12, 1, (0.18, 0.25, 0.23)),
        part("Build Zone Floor", 85, 0.1, 0, 80, 0.2, 80, (0.35, 0.42, 0.39)),
        part("Park Floor", -85, 0.1, 0, 80, 0.2, 80, (0.30, 0.42, 0.31)),
    ])
    workspace = service("Workspace", "Workspace", world)
    sss = service("ServerScriptService", "ServerScriptService", "".join(server_items))
    starter_scripts = service("StarterPlayerScripts", "StarterPlayerScripts", "".join(client_items))
    starter_player = service("StarterPlayer", "StarterPlayer", starter_scripts)
    replicated = service("ReplicatedStorage", "ReplicatedStorage")
    lighting = service("Lighting", "Lighting")
    # Standard Roblox XML place structure.
    xml = '<?xml version="1.0" encoding="utf-8"?>\n<roblox version="4">\n' + workspace + sss + starter_player + replicated + lighting + '\n</roblox>\n'
    OUT.write_text(xml, encoding="utf-8")
    print(f"Built {OUT} from {len(scripts)} Lua source files ({len(server_items)} server, {len(client_items)} client).")

if __name__ == "__main__":
    main()
