#!/usr/bin/env python3
"""Restore the complete IMCDevs 3.8 place and merge current safe repo scripts."""
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / ".github" / "assets" / "IMCDevs_Mod_3_8_MODELS.rbxlx"
SRC = ROOT / "src"
OUT = ROOT / "dist" / "IMCDevs-Mod.rbxlx"

def name_of(item):
    p = item.find('./Properties/string[@name="Name"]')
    return p.text if p is not None else ""

def make_script(class_name, name, source, ref):
    item = ET.Element("Item", {"class": class_name, "referent": ref})
    props = ET.SubElement(item, "Properties")
    n = ET.SubElement(props, "string", {"name": "Name"})
    n.text = name
    if class_name in ("Script", "LocalScript"):
        disabled = ET.SubElement(props, "bool", {"name": "Disabled"})
        disabled.text = "false"
    src = ET.SubElement(props, "ProtectedString", {"name": "Source"})
    src.text = source
    return item

def find_service(root, class_name):
    for item in root.iter("Item"):
        if item.get("class") == class_name:
            return item
    raise RuntimeError("Missing service: " + class_name)

def replace_named_child(parent, old_name, new_item):
    for child in list(parent):
        if child.tag == "Item" and name_of(child) == old_name:
            parent.remove(child)
    parent.append(new_item)

def main():
    tree = ET.parse(BASE)
    root = tree.getroot()
    server = find_service(root, "ServerScriptService")
    starter_player = find_service(root, "StarterPlayer")
    client = next((x for x in starter_player.iter("Item") if x.get("class") == "StarterPlayerScripts"), None)
    if client is None:
        raise RuntimeError("StarterPlayerScripts not found in restored base place")

    # Replace the older Tickets/admin scripts with their current versions.
    systems_server = (SRC / "ServerScriptService" / "IMCDevsSystems.server.lua").read_text(encoding="utf-8")
    systems_client = (SRC / "StarterPlayer" / "StarterPlayerScripts" / "IMCDevsSystems.client.lua").read_text(encoding="utf-8")
    replace_named_child(server, "IMCDevsExtras", make_script("Script", "IMCDevsSystems", systems_server, "IMCDEVS_SYSTEMS_SERVER"))
    replace_named_child(client, "IMCDevsExtras", make_script("LocalScript", "IMCDevsSystems", systems_client, "IMCDEVS_SYSTEMS_CLIENT"))

    # Add the Christmas cosmetics shop, E pickup and safe physics interaction.
    additions = [
        (server, "Script", "ChristmasShop", SRC / "ServerScriptService" / "ChristmasShop.server.lua"),
        (server, "Script", "IMCDevsPickupPhysics", SRC / "ServerScriptService" / "IMCDevsPickupPhysics.server.lua"),
        (client, "LocalScript", "IMCDevsInventory", SRC / "StarterPlayer" / "StarterPlayerScripts" / "IMCDevsInventory.client.lua"),
        (client, "LocalScript", "IMCDevsPhysicsGun", SRC / "StarterPlayer" / "StarterPlayerScripts" / "IMCDevsPhysicsGun.client.lua"),
        (client, "LocalScript", "IMCDevsRadialTools", SRC / "StarterPlayer" / "StarterPlayerScripts" / "IMCDevsRadialTools.client.lua"),
    ]
    for index, (parent, cls, name, path) in enumerate(additions):
        replace_named_child(parent, name, make_script(cls, name, path.read_text(encoding="utf-8"), f"IMCDEVS_RESTORED_{index}"))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(tree, space="  ")
    tree.write(OUT, encoding="utf-8", xml_declaration=True)
    # Structural verification: preserve the original map and all restored scripts.
    check = ET.parse(OUT).getroot()
    assert any(name_of(x) == "IMCDevsWorld" for x in check.iter("Item"))
    assert any(name_of(x) == "IMCDevsServer" for x in check.iter("Item"))
    for expected in ("IMCDevsSystems", "ChristmasShop", "IMCDevsPickupPhysics"):
        assert any(name_of(x) == expected for x in check.iter("Item")), expected
    for expected in ("IMCDevsInventory", "IMCDevsPhysicsGun", "IMCDevsRadialTools"):
        assert any(name_of(x) == expected for x in check.iter("Item")), expected
    print(f"Restored full 3.8 place + current scripts: {OUT} ({OUT.stat().st_size} bytes)")
    print(f"Roblox instances: {sum(1 for x in check.iter('Item'))}")
if __name__ == "__main__":
    main()
