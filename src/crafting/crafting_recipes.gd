## Sistema de Recetas — progresión de recursos inspirada en Terraria (wiki).
## Nombres y tiers de la wiki; sprites/iconos propios del juego (no assets de Re-Logic).
class_name CraftingRecipes
extends RefCounted


# ─── Categorías de crafteo ───
enum Category {
	HERRAMIENTAS,
	ARMADURAS,
	BLOQUES,
	ILUMINACION,
	POCIONES,
	MUEBLES,
	MATERIALES,
}

# pick_power: potencia del pico (estilo Terraria simplificado)
#   1 madera/cobre · 2 estaño/hierro · 3 plomo/plata · 4 tungsteno/oro
#   5 platino/demonita · 6 meteorito · 7 piedra infernal · 8 obsidiana
const ITEM_INFO: Dictionary = {
	# ── Materiales base ──
	"tierra":          { "display": "Tierra",              "icon": "🟤", "desc": "Bloque de tierra común.", "stack": 999 },
	"piedra":          { "display": "Piedra",              "icon": "⬜", "desc": "Roca sólida gris.", "stack": 999 },
	"carbon":          { "display": "Carbón",              "icon": "⬛", "desc": "Combustible y antorchas.", "stack": 999 },
	"arena":           { "display": "Arena",               "icon": "🏖", "desc": "Arena de desierto y playas.", "stack": 999 },
	"nieve":           { "display": "Nieve",               "icon": "❄",  "desc": "Nieve compacta.", "stack": 999 },
	"ceniza":          { "display": "Ceniza",              "icon": "🌑", "desc": "Ceniza del inframundo.", "stack": 999 },
	"obsidiana":       { "display": "Obsidiana",           "icon": "🟣", "desc": "Vidrio volcánico duro. Requiere pico fuerte.", "stack": 999 },

	# ── Minerales (ores) ──
	"cobre":           { "display": "Mineral de Cobre",    "icon": "🟠", "desc": "Tier 1. Fundir en horno → lingote.", "stack": 999 },
	"estano":          { "display": "Mineral de Estaño",   "icon": "🔘", "desc": "Alternativa al cobre (tier 1).", "stack": 999 },
	"hierro":          { "display": "Mineral de Hierro",   "icon": "🔶", "desc": "Tier 2. Base de herramientas sólidas.", "stack": 999 },
	"plomo":           { "display": "Mineral de Plomo",    "icon": "⬛", "desc": "Alternativa al hierro (tier 2).", "stack": 999 },
	"plata":           { "display": "Mineral de Plata",    "icon": "⚪", "desc": "Tier 3. Mejor que hierro.", "stack": 999 },
	"tungsteno":       { "display": "Mineral de Tungsteno","icon": "🟢", "desc": "Alternativa a la plata (tier 3).", "stack": 999 },
	"oro":             { "display": "Mineral de Oro",      "icon": "ORO", "desc": "Tier 4. Metal precioso.", "stack": 999 },
	"platino":         { "display": "Mineral de Platino",  "icon": "💠", "desc": "Alternativa al oro (tier 4).", "stack": 999 },
	"demonita":        { "display": "Demonita",            "icon": "💜", "desc": "Mineral de la corrupción. Pico de oro+.", "stack": 999 },
	"carmesí":        { "display": "Mineral Carmesí",     "icon": "❤️", "desc": "Alternativa a la demonita.", "stack": 999 },
	"meteorito":       { "display": "Meteorito",           "icon": "☄",  "desc": "Caído del cielo. Pico de plata+.", "stack": 999 },
	"piedra_infernal": { "display": "Piedra Infernal",     "icon": "🔥", "desc": "Inframundo. Pico de demonita+.", "stack": 999 },

	# ── Gemas ──
	"amatista":        { "display": "Amatista",            "icon": "💜", "desc": "Gema violeta. Se encuentra en piedra.", "stack": 99 },
	"topacio":         { "display": "Topacio",             "icon": "🧡", "desc": "Gema naranja.", "stack": 99 },
	"zafiro":          { "display": "Zafiro",              "icon": "💙", "desc": "Gema azul.", "stack": 99 },
	"esmeralda":       { "display": "Esmeralda",           "icon": "💚", "desc": "Gema verde.", "stack": 99 },
	"rubi":            { "display": "Rubí",                "icon": "❤",  "desc": "Gema roja.", "stack": 99 },
	"diamante":        { "display": "Diamante",            "icon": "💎", "desc": "Gema preciosa rara.", "stack": 99 },

	# ── Lingotes (bars) ──
	"lingote_cobre":      { "display": "Lingote de Cobre",     "icon": "🟠", "desc": "3 minerales → 1 lingote.", "stack": 99 },
	"lingote_estano":     { "display": "Lingote de Estaño",    "icon": "🔘", "desc": "3 minerales → 1 lingote.", "stack": 99 },
	"lingote_hierro":     { "display": "Lingote de Hierro",    "icon": "🔩", "desc": "3 minerales → 1 lingote.", "stack": 99 },
	"lingote_plomo":      { "display": "Lingote de Plomo",     "icon": "⛓",  "desc": "3 minerales → 1 lingote.", "stack": 99 },
	"lingote_plata":      { "display": "Lingote de Plata",     "icon": "⬜", "desc": "4 minerales → 1 lingote.", "stack": 99 },
	"lingote_tungsteno":  { "display": "Lingote de Tungsteno", "icon": "🟢", "desc": "4 minerales → 1 lingote.", "stack": 99 },
	"lingote_oro":        { "display": "Lingote de Oro",       "icon": "🏅", "desc": "4 minerales → 1 lingote.", "stack": 99 },
	"lingote_platino":    { "display": "Lingote de Platino",   "icon": "💠", "desc": "4 minerales → 1 lingote.", "stack": 99 },
	"lingote_demonita":   { "display": "Lingote de Demonita",  "icon": "💜", "desc": "3 demonita → 1 lingote.", "stack": 99 },
	"lingote_carmesí":   { "display": "Lingote Carmesí",      "icon": "❤️", "desc": "3 carmesí → 1 lingote.", "stack": 99 },
	"lingote_meteorito":  { "display": "Lingote de Meteorito", "icon": "☄",  "desc": "3 meteorito → 1 lingote.", "stack": 99 },
	"lingote_infernal":   { "display": "Lingote Infernal",     "icon": "🔥", "desc": "3 piedra infernal + 1 obsidiana.", "stack": 99 },

	# ── Procesados ──
	"tabla":           { "display": "Tabla de Madera",     "icon": "🪵", "desc": "Madera procesada (también al talar).", "stack": 999 },
	"ladrillo":        { "display": "Ladrillo",            "icon": "🧱", "desc": "Piedra cocida.", "stack": 999 },
	"cadena":          { "display": "Cadena",              "icon": "⛓",  "desc": "Eslabones de metal.", "stack": 99 },
	"tela":            { "display": "Tela",                "icon": "🧵", "desc": "Fibra tejida.", "stack": 99 },
	"vidrio":          { "display": "Vidrio",              "icon": "🪟", "desc": "Arena fundida.", "stack": 99 },
	"hilo_cobre":      { "display": "Hilo de Cobre",       "icon": "🔌", "desc": "Cable conductor.", "stack": 99 },
	"gel":             { "display": "Gel",                 "icon": "🟢", "desc": "Pegajoso. Combustible de antorchas.", "stack": 999 },

	# ── Picos (pick_power) ──
	"pico_madera":     { "display": "Pico de Madera",      "icon": "⛏",  "desc": "Potencia 1. Inicio.", "stack": 1, "tool": "PICKAXE", "pick_power": 1, "power": 0 },
	"pico_cobre":      { "display": "Pico de Cobre",       "icon": "⛏",  "desc": "Potencia 1. Rápido en tierra.", "stack": 1, "tool": "PICKAXE", "pick_power": 1, "power": 1 },
	"pico_estano":     { "display": "Pico de Estaño",      "icon": "⛏",  "desc": "Potencia 2.", "stack": 1, "tool": "PICKAXE", "pick_power": 2, "power": 1 },
	"pico_hierro":     { "display": "Pico de Hierro",      "icon": "⛏",  "desc": "Potencia 2. Mina 50% más rápido.", "stack": 1, "tool": "PICKAXE", "pick_power": 2, "power": 2 },
	"pico_plomo":      { "display": "Pico de Plomo",       "icon": "⛏",  "desc": "Potencia 3.", "stack": 1, "tool": "PICKAXE", "pick_power": 3, "power": 2 },
	"pico_plata":      { "display": "Pico de Plata",       "icon": "⛏",  "desc": "Potencia 3. Puede minar meteorito.", "stack": 1, "tool": "PICKAXE", "pick_power": 3, "power": 2 },
	"pico_tungsteno":  { "display": "Pico de Tungsteno",   "icon": "⛏",  "desc": "Potencia 4.", "stack": 1, "tool": "PICKAXE", "pick_power": 4, "power": 3 },
	"pico_oro":        { "display": "Pico de Oro",         "icon": "⛏",  "desc": "Potencia 4. Mina demonita.", "stack": 1, "tool": "PICKAXE", "pick_power": 4, "power": 3 },
	"pico_platino":    { "display": "Pico de Platino",     "icon": "⛏",  "desc": "Potencia 5.", "stack": 1, "tool": "PICKAXE", "pick_power": 5, "power": 3 },
	"pico_demonita":   { "display": "Pico Pesadilla",      "icon": "⛏",  "desc": "Potencia 5. Mina piedra infernal.", "stack": 1, "tool": "PICKAXE", "pick_power": 5, "power": 4 },
	"pico_carmesí":   { "display": "Pico Mortífero",      "icon": "⛏",  "desc": "Potencia 5. Mina piedra infernal.", "stack": 1, "tool": "PICKAXE", "pick_power": 5, "power": 4 },
	"pico_meteorito":  { "display": "Pico de Meteorito",   "icon": "⛏",  "desc": "Potencia 6. Muy rápido.", "stack": 1, "tool": "PICKAXE", "pick_power": 6, "power": 4 },
	"pico_infernal":   { "display": "Pico Fundido",        "icon": "⛏",  "desc": "Potencia 7. Pre-Hardmode final.", "stack": 1, "tool": "PICKAXE", "pick_power": 7, "power": 5 },
	"pico_obsidiana":  { "display": "Pico de Obsidiana",   "icon": "⛏",  "desc": "Potencia 8. Destruye casi todo.", "stack": 1, "tool": "PICKAXE", "pick_power": 8, "power": 5 },

	# ── Otras herramientas ──
	"pala_hierro":     { "display": "Pala de Hierro",      "icon": "🪏", "desc": "Excava tierra al instante.", "stack": 1, "tool": "SHOVEL", "power": 4 },
	"pala_oro":        { "display": "Pala de Oro",         "icon": "🪏", "desc": "Pala rápida tier oro.", "stack": 1, "tool": "SHOVEL", "power": 5 },
	"machete_hierro":  { "display": "Hacha de Hierro",     "icon": "🪓", "desc": "Tala y combate +50%.", "stack": 1, "tool": "AXE", "power": 2 },
	"machete_oro":     { "display": "Hacha de Oro",        "icon": "🪓", "desc": "Tala y combate x2.", "stack": 1, "tool": "AXE", "power": 3 },
	"hacha_demonita":  { "display": "Hacha de la Guerra",  "icon": "🪓", "desc": "Tala brutal demonita.", "stack": 1, "tool": "AXE", "power": 4 },
	"espada_cobre":    { "display": "Espada Corta de Cobre","icon": "🗡", "desc": "Arma básica.", "stack": 1, "atk_bonus": 4 },
	"espada_hierro":   { "display": "Espada Ancha de Hierro","icon": "⚔", "desc": "Buen daño melee.", "stack": 1, "atk_bonus": 10 },
	"espada_oro":      { "display": "Espada Ancha de Oro", "icon": "⚔", "desc": "Alto daño pre-Hardmode.", "stack": 1, "atk_bonus": 16 },
	"espada_demonita": { "display": "Destructor de la Luz","icon": "⚔", "desc": "Espada de demonita.", "stack": 1, "atk_bonus": 22 },
	"espada_infernal": { "display": "Furia Fundida",       "icon": "⚔", "desc": "Espada del inframundo.", "stack": 1, "atk_bonus": 28 },

	# ── Armaduras ──
	"casco_cobre":     { "display": "Casco de Cobre",      "icon": "🪖", "desc": "+5 HP máximo.", "stack": 1, "hp_bonus": 5 },
	"casco_hierro":    { "display": "Casco de Hierro",     "icon": "⛑",  "desc": "+15 HP máximo.", "stack": 1, "hp_bonus": 15 },
	"casco_oro":       { "display": "Casco de Oro",        "icon": "👑", "desc": "+20 HP máximo.", "stack": 1, "hp_bonus": 20 },
	"casco_demonita":  { "display": "Casco de Sombra",     "icon": "😈", "desc": "+25 HP máximo.", "stack": 1, "hp_bonus": 25 },
	"casco_infernal":  { "display": "Casco Fundido",       "icon": "🔥", "desc": "+30 HP máximo.", "stack": 1, "hp_bonus": 30 },
	"armadura_cobre":  { "display": "Peto de Cobre",       "icon": "🛡",  "desc": "+10 HP máximo.", "stack": 1, "hp_bonus": 10 },
	"armadura_hierro": { "display": "Peto de Hierro",      "icon": "🛡",  "desc": "+25 HP máximo.", "stack": 1, "hp_bonus": 25 },
	"armadura_oro":    { "display": "Peto de Oro",         "icon": "🛡",  "desc": "+30 HP máximo.", "stack": 1, "hp_bonus": 30 },
	"armadura_demonita":{ "display": "Peto de Sombra",     "icon": "🛡",  "desc": "+35 HP máximo.", "stack": 1, "hp_bonus": 35 },
	"armadura_infernal":{ "display": "Peto Fundido",       "icon": "🛡",  "desc": "+40 HP máximo.", "stack": 1, "hp_bonus": 40 },
	"botas_hierro":    { "display": "Botas de Hierro",     "icon": "🥾", "desc": "+10% velocidad.", "stack": 1, "speed_bonus": 1.1 },
	"botas_oro":       { "display": "Botas de Oro",        "icon": "🥾", "desc": "+15% velocidad.", "stack": 1, "speed_bonus": 1.15 },
	"botas_infernal":  { "display": "Botas Fundidas",      "icon": "🥾", "desc": "+18% velocidad, resiste lava un poco.", "stack": 1, "speed_bonus": 1.18 },

	# ── Iluminación ──
	"antorcha":        { "display": "Antorcha",            "icon": "🔥", "desc": "Ilumina un área pequeña.", "stack": 99 },
	"linterna":        { "display": "Linterna",            "icon": "🔦", "desc": "Luz portátil más brillante.", "stack": 1, "light_bonus": 1.5 },
	"farol":           { "display": "Farol",               "icon": "🏮", "desc": "Ilumina un área grande.", "stack": 99 },

	# ── Pociones ──
	"pocion_vida":     { "display": "Poción de Vida",      "icon": "❤️", "desc": "Restaura 30 HP.", "stack": 30, "heal": 30 },
	"pocion_escudo":   { "display": "Poción de Escudo",    "icon": "💛", "desc": "Inmunidad 5s.", "stack": 10, "shield_time": 5.0 },
	"pocion_mineria":  { "display": "Poción de Minería",   "icon": "⛏",  "desc": "+25% velocidad de minado (pasivo al llevarla).", "stack": 20 },
	"pocion_brillo":   { "display": "Poción de Brillo",    "icon": "✨", "desc": "Más luz del casco temporalmente.", "stack": 20 },

	# ── Estaciones ──
	"mesa_trabajo":    { "display": "Mesa de Trabajo",     "icon": "🔨", "desc": "Desbloquea recetas básicas.", "stack": 1, "station": true },
	"horno":           { "display": "Horno",               "icon": "🔥", "desc": "Funde minerales en lingotes.", "stack": 1, "station": true },
	"yunque":          { "display": "Yunque de Hierro",    "icon": "🔨", "desc": "Forja herramientas y armaduras.", "stack": 1, "station": true },
	"yunque_oricalco": { "display": "Yunque de Mitrilo",   "icon": "⚒",  "desc": "Forja de nivel superior (placeholder).", "stack": 1, "station": true },
	"banco_alquimia":  { "display": "Banco de Alquimia",   "icon": "⚗",  "desc": "Prepara pociones.", "stack": 1, "station": true },
	"forja_infierno":  { "display": "Forja del Infierno",  "icon": "🌋", "desc": "Funde piedra infernal.", "stack": 1, "station": true },

	# ── Bloques sólidos ──
	"pared_piedra":    { "display": "Bloque de Piedra",    "icon": "🧱", "desc": "Bloque sólido de piedra.", "stack": 999 },
	"pared_ladrillo":  { "display": "Bloque de Ladrillo",  "icon": "🧱", "desc": "Bloque sólido de ladrillo.", "stack": 999 },
	"plataforma":      { "display": "Plataforma",          "icon": "➖", "desc": "Piso one-way. S+Salto baja.", "stack": 999 },
	"cuerda":          { "display": "Cuerda",              "icon": "🪢", "desc": "Útil para bajar (colocable como soporte).", "stack": 999 },

	# ── Paredes de fondo (no colisionan) ──
	"pared_madera":         { "display": "Pared de Madera",        "icon": "🪵", "desc": "Pared de fondo. Coloca para decorar casas.", "stack": 999 },
	"pared_piedra_fondo":   { "display": "Pared de Piedra (fondo)", "icon": "🪨", "desc": "Pared de fondo de piedra.", "stack": 999 },
	"pared_ladrillo_fondo": { "display": "Pared de Ladrillo (fondo)","icon": "🧱", "desc": "Pared de fondo de ladrillo.", "stack": 999 },
	"pared_tierra_fondo":   { "display": "Pared de Tierra (fondo)", "icon": "🟤", "desc": "Pared de fondo de tierra.", "stack": 999 },

	# ── Muebles ──
	"cama":            { "display": "Cama",                "icon": "🛏", "desc": "Define tu punto de reaparición.", "stack": 10 },
	"silla":           { "display": "Silla",               "icon": "🪑", "desc": "Mueble de asiento.", "stack": 99 },
	"mesa":            { "display": "Mesa",                "icon": "🪵", "desc": "Mueble de mesa.", "stack": 99 },
	"cofre":           { "display": "Cofre",               "icon": "📦", "desc": "Decorativo (almacenamiento futuro).", "stack": 99 },
	"antorcha_pared":  { "display": "Antorcha de Pared",   "icon": "🕯", "desc": "Luz fija en pared o bloque.", "stack": 99 },

	# ── Progresión (Fase 5) ──
	"cristal_vida":    { "display": "Cristal de Vida",     "icon": "❤",  "desc": "Permanente +20 HP máx. Usa con [G].", "stack": 20, "life_crystal": true },
	"espejo_magico":   { "display": "Espejo Mágico",       "icon": "🪞", "desc": "Teletransporte al spawn/cama [R].", "stack": 1, "mirror": true },
	"gancho":          { "display": "Gancho",              "icon": "🪝", "desc": "Lánzate a bloques [F] manteniendo.", "stack": 1, "hook": true },
	"bota_hermes":     { "display": "Botas de Hermes",     "icon": "👟", "desc": "+25% velocidad de movimiento.", "stack": 1, "speed_bonus": 1.25 },
	"nube_botella":    { "display": "Nube en Botella",     "icon": "☁",  "desc": "Doble salto (en el aire).", "stack": 1, "double_jump": true },
	"herradura":       { "display": "Herradura de la Suerte","icon": "🧲", "desc": "Sin daño por caída.", "stack": 1, "no_fall_dmg": true },

	# ── Cultura potosina / moralidad (GDD) ──
	"ofrenda":         { "display": "Ofrenda Ritual",      "icon": "🙏", "desc": "Oro + alcohol para El Tío. Altares [F].", "stack": 20 },
	"coca":            { "display": "Hojas de Coca",       "icon": "🍃", "desc": "Acullicu. Ch'allar [V] o mate de coca.", "stack": 99 },
	"singani":         { "display": "Singani",             "icon": "🍾", "desc": "Trago potosino. Ch'alla y ofrenda.", "stack": 20 },
	"mate_coca":       { "display": "Mate de Coca",        "icon": "🍵", "desc": "Curación ligera (+15 HP). Usa con [H].", "stack": 20, "heal": 15 },
	"dinamita":        { "display": "Dinamita",            "icon": "💣", "desc": "Explota roca y enemigos [Q]. ¡Cuidado!", "stack": 20 },
}


const RECIPES: Array = [
	# ══════════════ MATERIALES ══════════════
	{
		"result": "tabla", "amount": 4,
		"ingredients": { "tierra": 3 },  # fallback sin madera
		"station": "", "category": Category.MATERIALES,
	},
	{
		"result": "ladrillo", "amount": 4,
		"ingredients": { "piedra": 5 },
		"station": "horno", "category": Category.MATERIALES,
	},
	# Lingotes — ratios tipo Terraria (3 o 4 mineral)
	{ "result": "lingote_cobre", "amount": 1, "ingredients": { "cobre": 3 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_estano", "amount": 1, "ingredients": { "estano": 3 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_hierro", "amount": 1, "ingredients": { "hierro": 3 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_plomo", "amount": 1, "ingredients": { "plomo": 3 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_plata", "amount": 1, "ingredients": { "plata": 4 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_tungsteno", "amount": 1, "ingredients": { "tungsteno": 4 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_oro", "amount": 1, "ingredients": { "oro": 4 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_platino", "amount": 1, "ingredients": { "platino": 4 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_demonita", "amount": 1, "ingredients": { "demonita": 3 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_carmesí", "amount": 1, "ingredients": { "carmesí": 3 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_meteorito", "amount": 1, "ingredients": { "meteorito": 3 }, "station": "horno", "category": Category.MATERIALES },
	{ "result": "lingote_infernal", "amount": 1, "ingredients": { "piedra_infernal": 3, "obsidiana": 1 }, "station": "forja_infierno", "category": Category.MATERIALES },
	# Alternativa: forja del infierno con horno si aún no la tiene (más costosa)
	{ "result": "lingote_infernal", "amount": 1, "ingredients": { "piedra_infernal": 4, "obsidiana": 1, "carbon": 2 }, "station": "horno", "category": Category.MATERIALES },
	{
		"result": "cadena", "amount": 2,
		"ingredients": { "lingote_hierro": 1 },
		"station": "yunque", "category": Category.MATERIALES,
	},
	{
		"result": "cadena", "amount": 2,
		"ingredients": { "lingote_plomo": 1 },
		"station": "yunque", "category": Category.MATERIALES,
	},
	{
		"result": "tela", "amount": 2,
		"ingredients": { "tierra": 5, "carbon": 1 },
		"station": "mesa_trabajo", "category": Category.MATERIALES,
	},
	{
		"result": "vidrio", "amount": 3,
		"ingredients": { "piedra": 4, "carbon": 2 },
		"station": "horno", "category": Category.MATERIALES,
	},
	{
		"result": "vidrio", "amount": 4,
		"ingredients": { "arena": 3, "carbon": 1 },
		"station": "horno", "category": Category.MATERIALES,
	},
	{
		"result": "hilo_cobre", "amount": 3,
		"ingredients": { "lingote_cobre": 1 },
		"station": "yunque", "category": Category.MATERIALES,
	},
	{
		"result": "cuerda", "amount": 10,
		"ingredients": { "tela": 1 },
		"station": "", "category": Category.MATERIALES,
	},

	# ══════════════ ESTACIONES ══════════════
	{ "result": "mesa_trabajo", "amount": 1, "ingredients": { "tabla": 10 }, "station": "", "category": Category.MUEBLES },
	{ "result": "horno", "amount": 1, "ingredients": { "piedra": 20, "carbon": 5, "tabla": 4 }, "station": "mesa_trabajo", "category": Category.MUEBLES },
	{ "result": "yunque", "amount": 1, "ingredients": { "lingote_hierro": 5 }, "station": "mesa_trabajo", "category": Category.MUEBLES },
	{ "result": "yunque", "amount": 1, "ingredients": { "lingote_plomo": 5 }, "station": "mesa_trabajo", "category": Category.MUEBLES },
	{ "result": "banco_alquimia", "amount": 1, "ingredients": { "tabla": 5, "vidrio": 3, "lingote_cobre": 2 }, "station": "mesa_trabajo", "category": Category.MUEBLES },
	{ "result": "forja_infierno", "amount": 1, "ingredients": { "piedra_infernal": 30, "obsidiana": 10, "ceniza": 20 }, "station": "mesa_trabajo", "category": Category.MUEBLES },

	# ══════════════ ILUMINACIÓN ══════════════
	{ "result": "antorcha", "amount": 5, "ingredients": { "carbon": 1, "tabla": 1 }, "station": "", "category": Category.ILUMINACION },
	{ "result": "antorcha", "amount": 5, "ingredients": { "gel": 1, "tabla": 1 }, "station": "", "category": Category.ILUMINACION },
	{ "result": "linterna", "amount": 1, "ingredients": { "lingote_hierro": 2, "vidrio": 3, "carbon": 5 }, "station": "mesa_trabajo", "category": Category.ILUMINACION },
	{ "result": "farol", "amount": 1, "ingredients": { "lingote_hierro": 1, "cadena": 1, "vidrio": 2, "carbon": 3 }, "station": "yunque", "category": Category.ILUMINACION },

	# ══════════════ PICOS ══════════════
	{ "result": "pico_madera", "amount": 1, "ingredients": { "tabla": 8 }, "station": "", "category": Category.HERRAMIENTAS },
	{ "result": "pico_cobre", "amount": 1, "ingredients": { "lingote_cobre": 12, "tabla": 4 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_estano", "amount": 1, "ingredients": { "lingote_estano": 12, "tabla": 4 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_hierro", "amount": 1, "ingredients": { "lingote_hierro": 12, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_plomo", "amount": 1, "ingredients": { "lingote_plomo": 12, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_plata", "amount": 1, "ingredients": { "lingote_plata": 12, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_tungsteno", "amount": 1, "ingredients": { "lingote_tungsteno": 12, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_oro", "amount": 1, "ingredients": { "lingote_oro": 12, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_platino", "amount": 1, "ingredients": { "lingote_platino": 12, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_demonita", "amount": 1, "ingredients": { "lingote_demonita": 12, "tabla": 4 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_carmesí", "amount": 1, "ingredients": { "lingote_carmesí": 12, "tabla": 4 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_meteorito", "amount": 1, "ingredients": { "lingote_meteorito": 20 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_infernal", "amount": 1, "ingredients": { "lingote_infernal": 20 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pico_obsidiana", "amount": 1, "ingredients": { "obsidiana": 20, "lingote_infernal": 5, "cadena": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },

	# Palas / hachas / espadas
	{ "result": "pala_hierro", "amount": 1, "ingredients": { "lingote_hierro": 8, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "pala_oro", "amount": 1, "ingredients": { "lingote_oro": 8, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "machete_hierro", "amount": 1, "ingredients": { "lingote_hierro": 8, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "machete_oro", "amount": 1, "ingredients": { "lingote_oro": 8, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "hacha_demonita", "amount": 1, "ingredients": { "lingote_demonita": 10, "tabla": 3 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "espada_cobre", "amount": 1, "ingredients": { "lingote_cobre": 7 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "espada_hierro", "amount": 1, "ingredients": { "lingote_hierro": 8 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "espada_oro", "amount": 1, "ingredients": { "lingote_oro": 8 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "espada_demonita", "amount": 1, "ingredients": { "lingote_demonita": 10 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "espada_infernal", "amount": 1, "ingredients": { "lingote_infernal": 20 }, "station": "yunque", "category": Category.HERRAMIENTAS },

	# ══════════════ ARMADURAS ══════════════
	{ "result": "casco_cobre", "amount": 1, "ingredients": { "lingote_cobre": 15 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "armadura_cobre", "amount": 1, "ingredients": { "lingote_cobre": 25 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "casco_hierro", "amount": 1, "ingredients": { "lingote_hierro": 20 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "armadura_hierro", "amount": 1, "ingredients": { "lingote_hierro": 30 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "botas_hierro", "amount": 1, "ingredients": { "lingote_hierro": 15 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "casco_oro", "amount": 1, "ingredients": { "lingote_oro": 20 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "armadura_oro", "amount": 1, "ingredients": { "lingote_oro": 30 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "botas_oro", "amount": 1, "ingredients": { "lingote_oro": 15 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "casco_demonita", "amount": 1, "ingredients": { "lingote_demonita": 15 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "armadura_demonita", "amount": 1, "ingredients": { "lingote_demonita": 25 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "casco_infernal", "amount": 1, "ingredients": { "lingote_infernal": 15 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "armadura_infernal", "amount": 1, "ingredients": { "lingote_infernal": 25 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "botas_infernal", "amount": 1, "ingredients": { "lingote_infernal": 15 }, "station": "yunque", "category": Category.ARMADURAS },
	# Sets alternativos con lingotes alt
	{ "result": "casco_hierro", "amount": 1, "ingredients": { "lingote_plomo": 20 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "armadura_hierro", "amount": 1, "ingredients": { "lingote_plomo": 30 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "casco_oro", "amount": 1, "ingredients": { "lingote_platino": 20 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "armadura_oro", "amount": 1, "ingredients": { "lingote_platino": 30 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "casco_demonita", "amount": 1, "ingredients": { "lingote_carmesí": 15 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "armadura_demonita", "amount": 1, "ingredients": { "lingote_carmesí": 25 }, "station": "yunque", "category": Category.ARMADURAS },

	# ══════════════ POCIONES ══════════════
	{ "result": "pocion_vida", "amount": 3, "ingredients": { "gel": 2, "carbon": 1, "vidrio": 1 }, "station": "banco_alquimia", "category": Category.POCIONES },
	{ "result": "pocion_vida", "amount": 2, "ingredients": { "tierra": 5, "carbon": 2, "vidrio": 1 }, "station": "banco_alquimia", "category": Category.POCIONES },
	{ "result": "pocion_escudo", "amount": 1, "ingredients": { "lingote_oro": 1, "obsidiana": 3, "vidrio": 1 }, "station": "banco_alquimia", "category": Category.POCIONES },
	{ "result": "pocion_mineria", "amount": 2, "ingredients": { "antorcha": 1, "carbon": 3, "vidrio": 1 }, "station": "banco_alquimia", "category": Category.POCIONES },
	{ "result": "pocion_brillo", "amount": 2, "ingredients": { "gel": 3, "vidrio": 1 }, "station": "banco_alquimia", "category": Category.POCIONES },

	# ══════════════ BLOQUES ══════════════
	{ "result": "pared_piedra", "amount": 4, "ingredients": { "piedra": 1 }, "station": "mesa_trabajo", "category": Category.BLOQUES },
	{ "result": "pared_ladrillo", "amount": 4, "ingredients": { "ladrillo": 1 }, "station": "mesa_trabajo", "category": Category.BLOQUES },
	{ "result": "plataforma", "amount": 2, "ingredients": { "tabla": 1 }, "station": "", "category": Category.BLOQUES },
	{ "result": "plataforma", "amount": 4, "ingredients": { "tierra": 2 }, "station": "", "category": Category.BLOQUES },

	# ══════════════ PAREDES DE FONDO ══════════════
	{ "result": "pared_madera", "amount": 4, "ingredients": { "tabla": 1 }, "station": "", "category": Category.BLOQUES },
	{ "result": "pared_piedra_fondo", "amount": 4, "ingredients": { "piedra": 1 }, "station": "mesa_trabajo", "category": Category.BLOQUES },
	{ "result": "pared_ladrillo_fondo", "amount": 4, "ingredients": { "ladrillo": 1 }, "station": "mesa_trabajo", "category": Category.BLOQUES },
	{ "result": "pared_tierra_fondo", "amount": 4, "ingredients": { "tierra": 1 }, "station": "", "category": Category.BLOQUES },

	# ══════════════ MUEBLES ══════════════
	{ "result": "cama", "amount": 1, "ingredients": { "tabla": 15, "tela": 5 }, "station": "mesa_trabajo", "category": Category.MUEBLES },
	{ "result": "silla", "amount": 1, "ingredients": { "tabla": 4 }, "station": "mesa_trabajo", "category": Category.MUEBLES },
	{ "result": "mesa", "amount": 1, "ingredients": { "tabla": 8 }, "station": "mesa_trabajo", "category": Category.MUEBLES },
	{ "result": "cofre", "amount": 1, "ingredients": { "tabla": 8, "lingote_hierro": 2 }, "station": "mesa_trabajo", "category": Category.MUEBLES },
	{ "result": "antorcha_pared", "amount": 3, "ingredients": { "antorcha": 1, "tabla": 1 }, "station": "", "category": Category.ILUMINACION },

	# ══════════════ PROGRESIÓN ══════════════
	{ "result": "espejo_magico", "amount": 1, "ingredients": { "vidrio": 10, "oro": 8, "lingote_plata": 3 }, "station": "mesa_trabajo", "category": Category.HERRAMIENTAS },
	{ "result": "espejo_magico", "amount": 1, "ingredients": { "vidrio": 10, "platino": 6, "lingote_tungsteno": 3 }, "station": "mesa_trabajo", "category": Category.HERRAMIENTAS },
	{ "result": "gancho", "amount": 1, "ingredients": { "cadena": 8, "lingote_hierro": 4 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "gancho", "amount": 1, "ingredients": { "cadena": 8, "lingote_plomo": 4 }, "station": "yunque", "category": Category.HERRAMIENTAS },
	{ "result": "bota_hermes", "amount": 1, "ingredients": { "tela": 10, "lingote_oro": 4 }, "station": "yunque", "category": Category.ARMADURAS },
	{ "result": "nube_botella", "amount": 1, "ingredients": { "vidrio": 5, "nieve": 20, "gel": 8 }, "station": "banco_alquimia", "category": Category.HERRAMIENTAS },
	{ "result": "herradura", "amount": 1, "ingredients": { "lingote_oro": 8, "lingote_hierro": 4 }, "station": "yunque", "category": Category.ARMADURAS },

	# ══════════════ OFRENDAS / CULTURA ══════════════
	{ "result": "ofrenda", "amount": 1, "ingredients": { "oro": 1, "singani": 1 }, "station": "", "category": Category.POCIONES },
	{ "result": "ofrenda", "amount": 1, "ingredients": { "oro": 2, "carbon": 2 }, "station": "", "category": Category.POCIONES },
	{ "result": "mate_coca", "amount": 2, "ingredients": { "coca": 3 }, "station": "", "category": Category.POCIONES },
	{ "result": "singani", "amount": 1, "ingredients": { "gel": 2, "vidrio": 1 }, "station": "banco_alquimia", "category": Category.POCIONES },
	{ "result": "dinamita", "amount": 2, "ingredients": { "carbon": 4, "hierro": 1, "tela": 1 }, "station": "mesa_trabajo", "category": Category.HERRAMIENTAS },
	{ "result": "coca", "amount": 3, "ingredients": { "tierra": 2, "gel": 1 }, "station": "", "category": Category.MATERIALES },
]


static func get_item_display(item_id: String) -> String:
	if ITEM_INFO.has(item_id):
		return ITEM_INFO[item_id]["display"]
	return item_id.capitalize()


static func get_item_icon_texture(item_id: String) -> Texture2D:
	## Icono gráfico del pack premium si existe.
	return PremiumCatalog.get_item_icon_texture(item_id)


static func get_item_icon(item_id: String) -> String:
	## Solo texto corto ASCII (Web no renderiza emoji del pack).
	## Preferir get_item_icon_texture() para UI.
	if ITEM_INFO.has(item_id):
		var ic: String = str(ITEM_INFO[item_id].get("icon", ""))
		# Si el "icon" es emoji/símbolo no ASCII, devolver vacío
		if ic.length() > 0 and ic.unicode_at(0) > 127:
			return ""
		return ic
	return ""


static func get_item_desc(item_id: String) -> String:
	if ITEM_INFO.has(item_id):
		return ITEM_INFO[item_id]["desc"]
	return ""


static func get_pick_power(item_id: String) -> int:
	if ITEM_INFO.has(item_id) and ITEM_INFO[item_id].has("pick_power"):
		return int(ITEM_INFO[item_id]["pick_power"])
	return 0


static func get_best_pick_power(inventory: Dictionary) -> int:
	## Mejor pico en inventario (o 1 si tiene al menos pico de madera/crafteable implícito).
	var best: int = 1  # manos + pico base del hotbar
	for id: String in inventory.keys():
		if int(inventory[id]) <= 0:
			continue
		best = maxi(best, get_pick_power(id))
	return best


static func get_category_name(cat: int) -> String:
	## Nombres sin emoji (compatibles con HTML5/Web).
	match cat:
		Category.HERRAMIENTAS: return "Herramientas"
		Category.ARMADURAS:    return "Armaduras"
		Category.BLOQUES:      return "Bloques"
		Category.ILUMINACION:  return "Iluminacion"
		Category.POCIONES:     return "Pociones"
		Category.MUEBLES:      return "Muebles"
		Category.MATERIALES:   return "Materiales"
		_: return "Otros"


static func get_category_icon_item(cat: int) -> String:
	## Item del pack premium representativo de la categoría (para icono de textura).
	match cat:
		Category.HERRAMIENTAS: return "pico_madera"
		Category.ARMADURAS:    return "casco_hierro"
		Category.BLOQUES:      return "piedra"
		Category.ILUMINACION:  return "antorcha"
		Category.POCIONES:     return "pocion_vida"
		Category.MUEBLES:      return "mesa_trabajo"
		Category.MATERIALES:   return "tabla"
		_: return "cofre"


static func get_station_name(station_id: String) -> String:
	if station_id == "":
		return "A Mano"
	if ITEM_INFO.has(station_id):
		return ITEM_INFO[station_id]["display"]
	return station_id.capitalize()


static func can_craft(recipe: Dictionary, inventory: Dictionary) -> bool:
	for item_id: String in recipe["ingredients"]:
		var needed: int = recipe["ingredients"][item_id]
		if not inventory.has(item_id) or inventory[item_id] < needed:
			return false
	return true


static func get_recipes_for_station(station_id: String) -> Array:
	var result: Array = []
	for recipe in RECIPES:
		if recipe["station"] == station_id:
			result.append(recipe)
	return result


static func get_all_available_recipes(inventory: Dictionary, unlocked_stations: Array) -> Array:
	var result: Array = []
	for recipe in RECIPES:
		var station: String = recipe["station"]
		if station == "" or station in unlocked_stations:
			result.append(recipe)
	return result
