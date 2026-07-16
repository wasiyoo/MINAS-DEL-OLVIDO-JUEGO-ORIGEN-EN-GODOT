## Narrativa de "Minas del Olvido: La Veta del Diablo"
## Intro histórica, voz de El Tío, actos y dos finales (moralidad).
class_name StoryManager
extends CanvasLayer

signal intro_finished
signal ending_finished

var player: Node2D = null
var world: WorldMap = null
var _overlay: ColorRect
var _title: Label
var _body: Label
var _hint: Label
var _blocking: bool = false
var _intro_done: bool = false
var _tio_entered: bool = false
var _ending_done: bool = false
var _page: int = 0
var _pages: Array[String] = []
var _mode: String = ""  # intro | dialogue | ending


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS  # diálogos funcionan aunque haya pausa accidental
	_build_ui()
	visible = false


func setup(p: Node2D, w: WorldMap) -> void:
	player = p
	world = w


func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.02, 0.01, 0.02, 0.92)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.35))
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_title.add_theme_constant_override("outline_size", 4)
	_title.anchor_left = 0.1
	_title.anchor_right = 0.9
	_title.offset_top = 80
	_title.offset_bottom = 130
	add_child(_title)

	_body = Label.new()
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 16)
	_body.add_theme_color_override("font_color", Color(0.92, 0.90, 0.85))
	_body.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_body.add_theme_constant_override("outline_size", 2)
	_body.anchor_left = 0.12
	_body.anchor_right = 0.88
	_body.anchor_top = 0.28
	_body.anchor_bottom = 0.72
	add_child(_body)

	_hint = Label.new()
	_hint.text = "[Espacio / Click] Continuar"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", Color(0.7, 0.68, 0.55))
	_hint.anchor_left = 0.2
	_hint.anchor_right = 0.8
	_hint.offset_top = -60
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	add_child(_hint)


func start_intro() -> void:
	_mode = "intro"
	_page = 0
	_pages = [
		"En 1545, el pastor Diego Huallpa descubrió plata en el Cerro Rico de Potosí.\n\nEn los siglos siguientes, más de ocho millones de personas murieron en sus minas bajo el sistema colonial de la mit'a.",
		"Se dice que con la plata extraída del Cerro Rico se podría haber construido un puente de Potosí a Madrid.\n\nSe dice también que con los huesos de los muertos se podría haber construido otro de vuelta.",
		"Tú eres Tito Quispe Condori, 19 años, del barrio de San Cristóbal.\n\nTu madre está enferma. Tu hermana te espera en la superficie.\nLa cooperativa cerró la bocamina… pero existe un pozo olvidado:\n«La Boca del Olvido».",
		"Has entrado de noche, sin ch'allar, sin ofrenda, sin permiso.\n\nAhora la mina te debe… o tú le debes a ella.\n\nDesciende. Cava. Sobrevive.\nY decide: ¿respetarás al Tío, o serás devorado por la codicia?"
	]
	_title.text = "MINAS DEL OLVIDO"
	_hint.text = "[Espacio / Click] Continuar"
	_show_page()
	_blocking = true
	visible = true
	GameManager.ui_blocks_world = true


func show_tio_entrance() -> void:
	if _tio_entered:
		return
	_tio_entered = true
	_mode = "dialogue"
	_page = 0
	_pages = [
		"«Has entrado a mis dominios sin ch'allar la tierra,\nsin hojas de coca, sin un trago para mi sed…\n\n¿Crees que el Cerro Rico regala su corazón?\nLlena mis manos de oro, minerito,\no quédate picando piedra hasta que tus huesos\nsean polvo como los de los mit'ayos.»"
	]
	_title.text = "EL TÍO DE LA MINA"
	_title.add_theme_color_override("font_color", Color(0.85, 0.25, 0.2))
	_hint.text = "[Espacio] …"
	_show_page()
	_blocking = true
	visible = true
	GameManager.ui_blocks_world = true
	GameManager.change_morality(-5)  # entró sin permiso


func show_dialogue(title: String, pages: Array[String], title_color: Color = Color(0.95, 0.78, 0.35)) -> void:
	_mode = "dialogue"
	_page = 0
	_pages = pages
	_title.text = title
	_title.add_theme_color_override("font_color", title_color)
	_hint.text = "[Espacio / Click] Continuar"
	_show_page()
	_blocking = true
	visible = true
	GameManager.ui_blocks_world = true


func trigger_ending() -> void:
	if _ending_done:
		return
	_ending_done = true
	var high: bool = GameManager.morality >= 55
	_mode = "ending"
	_page = 0
	if high:
		_title.text = "FINAL A — EL HIJO DE LA MINA"
		_title.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0))
		_pages = [
			"Ante el Gran Altar de El Tío, dejas todo el oro que cargabas.\nNo como soborno… como ofrenda.\n\n«Has peleado con honor, minerito. Tu ofrenda me satisface.\nVete. Dile al sol que El Tío aún cuida lo que es suyo.»",
			"El antiguo elevador ruge. La luz del día te quema los ojos.\nEn la superficie, tu madre respira mejor.\nTu hermana corre hacia ti.\n\nNo traes fortuna… pero la mina te dejó vivir.\nY el Cerro Rico, por una noche, duerme en paz."
		]
		GameManager.ending_reached = "A"
	else:
		_title.text = "FINAL B — LA VETA DEL DIABLO"
		_title.add_theme_color_override("font_color", Color(1.0, 0.35, 0.2))
		_pages = [
			"Intentas arrancar el oro del altar.\n\n«¡CODICIOSO! ¡Igual que los españoles!\n¡La mina te tragará como los tragó a ellos!»",
			"Corres por el elevador con las manos llenas de metal.\nAl salir, el sol está pálido… y el tiempo, roto.\n\nHas envejecido décadas. Tu familia ya no está.\nDetrás de ti, el cerro se traga el pozo.\n\nLa plata fue la maldición. El oro, tu tumba."
		]
		GameManager.ending_reached = "B"
	_show_page()
	_blocking = true
	visible = true
	GameManager.ui_blocks_world = true


func _show_page() -> void:
	if _page < 0 or _page >= _pages.size():
		_close()
		return
	_body.text = _pages[_page]
	if _mode == "intro" and _page == 0:
		_title.text = "MINAS DEL OLVIDO"
		_body.text = "«La Veta del Diablo»\n\n" + _pages[_page] + "\n\nDesciende al corazón del Cerro Rico.\nLa plata fue la maldición.\nEl oro será tu salvación… o tu tumba."


func _unhandled_input(event: InputEvent) -> void:
	if not _blocking or not visible:
		return
	var advance := false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
			advance = true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	if advance:
		_page += 1
		if _page >= _pages.size():
			_close()
		else:
			_show_page()
		get_viewport().set_input_as_handled()


func _close() -> void:
	visible = false
	_blocking = false
	GameManager.ui_blocks_world = false
	if _mode == "intro":
		_intro_done = true
		intro_finished.emit()
		# Tras intro: voz de El Tío
		await get_tree().create_timer(1.2).timeout
		show_tio_entrance()
	elif _mode == "ending":
		ending_finished.emit()
		GameManager.toast_message.emit(
			"Fin — Gracias por jugar Minas del Olvido",
			Color(0.95, 0.85, 0.45)
		)
	_mode = ""
