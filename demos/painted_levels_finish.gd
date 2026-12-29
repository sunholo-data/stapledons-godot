extends RefCounted
## D-165 combined painted deck review, retaining native mechanics, sky and live controls.
const Bridge:=preload("res://demos/bridge_painted_finish.gd")
const Commons:=preload("res://demos/commons_painted_finish.gd")
const ROOT:="res://assets/levels/painted/"
## D-242 VF2 (Mark, 2026-12-23): the medic and the chief engineer keep watch either side of the helm.
const WATCH:=[
 {"name":"watch_engineer","crew":"engineer","activity":"conversation","facing":0.,"ship_m":[-4.6,14.6,82.]},
 {"name":"watch_medic","crew":"medic","activity":"conversation","facing":0.,"ship_m":[4.6,14.6,82.]}]
static func install(demo:Node,npc_catalog:String="res://assets/characters/npcs/manifest.json")->Dictionary:
 var out:={"ok":false,"errors":[],"bridge":{},"commons":{},"people":{}}
 if demo.geometry.has_meta("painted_levels_finish"):
  out.errors.append("painted levels already installed");return out
 var bridge:=Bridge.install(demo,ROOT+"bridge/manifest.json")
 if not bridge.ok:out.errors.append_array(bridge.errors);return out
 var commons:=Commons.install(demo,ROOT+"commons/manifest.json")
 if not commons.ok:Bridge.remove(bridge);out.errors.append_array(commons.errors);return out
 var doc:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(str(demo.civic_art.source_config)))
 var people:Dictionary=preload("res://demos/painted_npc_pilot.gd").install(demo,doc.residents,["medic","engineer"],npc_catalog,WATCH)
 if not people.ok:
  Commons.remove(commons);Bridge.remove(bridge);out.errors.append_array(people.errors);return out
 var proxies:Node3D=demo.civic_art.node.find_child("CommonsLifePilot",true,false)
 var proxy_visibility:bool=proxies.visible if proxies!=null else false
 if proxies!=null:proxies.visible=false
 # D-139/D-141: residents are painted, and those with a rigged walk stroll (D-242 V1); hiding the proxy crowd pauses its walk loops.
 demo.geometry.set_meta("painted_levels_finish",true)
 var meshes:Array=commons.changes.map(func(row:Dictionary)->MeshInstance3D:return row.node)
 out.landing=CommonsLanding.install(meshes,demo.geometry)
 if demo.get("director")!=null:demo.director.commons_sight=CommonsSight.new(meshes.filter(func(n:MeshInstance3D)->bool:return n.visible)+CommonsLanding.prop_meshes(out.landing))
 out.ok=true;out.demo=demo;out.bridge=bridge;out.commons=commons;out.people=people;out.proxies=proxies;out.proxy_visibility=proxy_visibility
 print("painted-levels: ",bridge.changes.size()," bridge meshes, ",commons.changes.size()," Commons meshes, ",people.residents.size()," painted residents")
 return out
static func remove(result:Dictionary)->void:
 if not result.get("ok",false):return
 if is_instance_valid(result.demo) and result.demo.get("director")!=null:result.demo.director.commons_sight=null
 CommonsLanding.remove(result.get("landing",{}))
 if is_instance_valid(result.people.node):result.people.node.free()
 if is_instance_valid(result.get("proxies")):result.proxies.visible=result.proxy_visibility
 Commons.remove(result.commons);Bridge.remove(result.bridge)
 result.bridge.host.remove_meta("painted_levels_finish")
