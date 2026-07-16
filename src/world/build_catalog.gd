## Catálogo de bloques / paredes / muebles construibles.
class_name BuildCatalog
extends RefCounted

# item_id → BlockType (enteros = WorldMap.BlockType). -1 = no es bloque sólido.
const ITEM_TO_BLOCK: Dictionary = {
	"tierra":          0,
	"piedra":          1,
	"carbon":          2,
	"hierro":          3,
	"cobre":           7,
	"oro":             4,
	"obsidiana":       13,
	"arena":           14,
	"nieve":           16,
	"tabla":           11,
	"ladrillo":        6,
	"plataforma":      23,
	"lingote_hierro":  3,
	"lingote_cobre":   7,
	"lingote_oro":     4,
	"estano":          24,
	"plomo":           25,
	"plata":           26,
	"tungsteno":       27,
	"platino":         28,
	"demonita":        29,
	"carmesí":        30,
	"meteorito":       31,
	"piedra_infernal": 32,
	"ceniza":          33,
	"lingote_estano":  24,
	"lingote_plomo":   25,
	"lingote_plata":   26,
	"lingote_tungsteno": 27,
	"lingote_platino": 28,
	"lingote_demonita": 29,
	"lingote_carmesí": 30,
	"lingote_meteorito": 31,
	"lingote_infernal": 32,
	"cuerda":          11,
	# Nota: pared_piedra/ladrillo antiguas ahora son bloques sólidos;
	# las de fondo usan pared_*_fondo / pared_madera.
	"pared_piedra":    1,
	"pared_ladrillo":  6,
}

const HOTBAR_ORDER: Array[String] = [
	"tierra", "piedra", "arena", "nieve", "ceniza", "carbon",
	"plataforma", "tabla", "ladrillo", "cuerda",
	"pared_madera", "pared_piedra_fondo", "pared_ladrillo_fondo", "pared_tierra_fondo",
	"mesa_trabajo", "horno", "yunque", "banco_alquimia", "forja_infierno",
	"cama", "silla", "mesa", "cofre", "antorcha_pared", "farol",
	"cobre", "estano", "hierro", "plomo", "plata", "tungsteno",
	"oro", "platino", "demonita", "carmesí", "meteorito", "piedra_infernal", "obsidiana",
]


static func is_placeable(item_id: String) -> bool:
	return ITEM_TO_BLOCK.has(item_id) or FurnitureSystem.is_furniture_item(item_id)


static func is_solid_block(item_id: String) -> bool:
	return ITEM_TO_BLOCK.has(item_id)


static func is_wall(item_id: String) -> bool:
	return FurnitureSystem.is_wall_item(item_id)


static func is_furniture(item_id: String) -> bool:
	return FurnitureSystem.is_furniture_item(item_id) and not FurnitureSystem.is_wall_item(item_id)


static func get_block_type(item_id: String) -> int:
	return int(ITEM_TO_BLOCK.get(item_id, -1))


static func get_block_color(item_id: String) -> Color:
	if FurnitureSystem.FURNITURE.has(item_id):
		return FurnitureSystem.FURNITURE[item_id].get("color", Color(0.6, 0.5, 0.4))
	var btype: int = get_block_type(item_id)
	if WorldMap.BLOCK_PROPS.has(btype):
		return WorldMap.BLOCK_PROPS[btype]["color"]
	return Color(0.6, 0.6, 0.6)


static func get_display_name(item_id: String) -> String:
	return CraftingRecipes.get_item_display(item_id)


static func get_icon(item_id: String) -> String:
	return CraftingRecipes.get_item_icon(item_id)


static func build_hotbar_from_inventory(inventory: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for id: String in HOTBAR_ORDER:
		if inventory.has(id) and int(inventory[id]) > 0 and is_placeable(id):
			result.append(id)
	for id: String in inventory.keys():
		if is_placeable(id) and int(inventory[id]) > 0 and id not in result:
			result.append(id)
	return result
