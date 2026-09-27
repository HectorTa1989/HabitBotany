"""Static project validation for Windows. This does not replace an Xcode build."""
from pathlib import Path
import json
import plistlib
import sys
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / ".tools"))
from tree_sitter import Language, Parser
import tree_sitter_swift
from openstep_parser import OpenStepDecoder

parser = Parser(Language(tree_sitter_swift.language()))
errors=[]
swift_files = [p for p in root.rglob("*.swift") if ".tools" not in p.parts and ".build" not in p.parts]
for path in swift_files:
    data=path.read_bytes()
    tree=parser.parse(data)
    def walk(node):
        if node.type == "ERROR" or node.is_missing:
            errors.append(f"{path.relative_to(root)}:{node.start_point.row+1}:{node.start_point.column+1}: {node.type}: {data[node.start_byte:node.end_byte][:160]!r}")
        for child in node.children:
            walk(child)
    walk(tree.root_node)
print(f"Parsed {len(swift_files)} Swift files.")
for path in list(root.rglob("*.plist"))+list(root.rglob("*.entitlements"))+list(root.rglob("*.xcprivacy")):
    plistlib.loads(path.read_bytes())
for path in root.rglob("Contents.json"):
    data=json.loads(path.read_text())
    for item in data.get("images",[]):
        if item.get("filename") and not (path.parent/item["filename"]).is_file():
            errors.append(f"Missing asset {path.parent/item['filename']}")
for path in list(root.rglob("*.xcscheme"))+list(root.rglob("contents.xcworkspacedata")):
    ET.parse(path)
with (root/"HabitBotany.xcodeproj/project.pbxproj").open(encoding="utf-8") as f:
    project=OpenStepDecoder.ParseFromFile(f)
objects=project["objects"]
for key, obj in objects.items():
    if obj["isa"]=="PBXFileReference" and obj.get("sourceTree")=="<group>":
        if not (root/obj["path"]).exists():
            errors.append(f"Missing project reference {obj['path']}")
    for field in ["fileRef","productRef","target","targetProxy","buildConfigurationList","productReference","mainGroup","productRefGroup","baseConfigurationReference","package"]:
        if field in obj and obj[field] not in objects:
            errors.append(f"Broken {field} reference in {key}")
    for field in ["children","files","buildPhases","dependencies","buildConfigurations","targets","packageReferences","packageProductDependencies"]:
        for value in obj.get(field,[]):
            if value not in objects:
                errors.append(f"Broken {field} reference {value}")
targets=[o for o in objects.values() if o["isa"]=="PBXNativeTarget"]
assert {o["name"] for o in targets}=={"HabitBotany","HabitBotanyWidget","HabitBotanyUITests"}
app=next(o for o in targets if o["name"]=="HabitBotany")
assert any(objects[p]["isa"]=="PBXCopyFilesBuildPhase" for p in app["buildPhases"])
assert len(app["dependencies"])==1
for target in targets:
    compiled=set()
    for phase in target["buildPhases"]:
        if objects[phase]["isa"]=="PBXSourcesBuildPhase":
            compiled={objects[objects[f]["fileRef"]]["path"] for f in objects[phase]["files"]}
    expected=set(p.relative_to(root).as_posix() for p in (root/target["name"]).glob("*.swift"))
    if target["name"]!="HabitBotanyUITests":
        expected.update(p.relative_to(root).as_posix() for p in (root/"Shared").glob("*.swift"))
    if compiled!=expected:
        errors.append(f"Source membership differs for {target['name']}: {compiled.symmetric_difference(expected)}")
print(f"Validated {len(objects)} Xcode objects, source membership, app-extension embedding, plists, schemes and asset references.")
if errors:
    print("\n".join(errors)); sys.exit(1)
print("PASS: static syntax and project validation. Apple SDK typechecking/runtime tests still require macOS/Xcode.")
