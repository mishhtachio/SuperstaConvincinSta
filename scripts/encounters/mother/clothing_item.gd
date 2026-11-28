class_name ClothingItem
extends Control

signal folded_completed(item: ClothingItem)
signal hover_changed(item: ClothingItem, is_hovered: bool)
signal overfolded(item: ClothingItem)
signal quirk_fault(item: ClothingItem, reason: String)

const SHIRT_TEXTURES: Array[Texture2D] = [preload("res://assets/ui/mother/shirt_tight_0.png"), preload("res://assets/ui/mother/shirt_tight_1.png"), preload("res://assets/ui/mother/shirt_tight_2.png"), preload("res://assets/ui/mother/shirt_tight_3.png"), preload("res://assets/ui/mother/shirt_tight_4.png")]
const PANT_TEXTURES: Array[Texture2D] = [preload("res://assets/ui/mother/pant_tight_0.png"), preload("res://assets/ui/mother/pant_tight_1.png"), preload("res://assets/ui/mother/pant_tight_2.png"), preload("res://assets/ui/mother/pant_tight_3.png"), preload("res://assets/ui/mother/pant_tight_4.png")]
const KURTA_TEXTURES: Array[Texture2D] = [preload("res://assets/ui/mother/kurta_tight_0.png"), preload("res://assets/ui/mother/kurta_tight_1.png"), preload("res://assets/ui/mother/kurta_tight_2.png"), preload("res://assets/ui/mother/kurta_tight_3.png"), preload("res://assets/ui/mother/kurta_tight_4.png")]
const FONT_RES: Font = preload("res://assets/fonts/kenney_pixel.ttf")

const THEME_TOWEL: Dictionary = {"base": Color(0.35, 0.72, 0.85), "border": Color(0.18, 0.45, 0.62), "crease": Color(0.20, 0.50, 0.68, 0.85), "sz": Vector2(60, 44), "fold_sz": Vector2(36, 28)}

@export var item_type: String = "shirt"
@export var display_name: String = "Shirt"
@export var required_scrolls: int = 4

var current_scrolls: int = 0
var is_folded: bool = false
var is_hovered: bool = false
var is_staging_folded: bool = false
var last_scroll_timestamp: float = 0.0
var staging_tween: Tween = null
var warning_tween: Tween = null

@onready var garment_rect: Control = $GarmentContainer
@onready var art_sprite: TextureRect = $ArtSprite
@onready var name_label: Label = $NameLabel
@onready var progress_label: Label = $ProgressLabel
@onready var hover_badge: Label = $HoverBadge
@onready var folded_badge: Label = $FoldedBadge
@onready var warning_badge: Label = $WarningBadge

func is_art_item() -> bool: return item_type in ["shirt", "trousers", "pant", "kurta"]

func get_art_textures() -> Array[Texture2D]:
	return SHIRT_TEXTURES if item_type == "shirt" else (PANT_TEXTURES if item_type in ["trousers", "pant"] else (KURTA_TEXTURES if item_type == "kurta" else []))

func get_quirk_hint() -> String:
	match item_type:
		"kurta": return "SILK (SLOW)"
		"trousers", "pant": return "TROUSERS (DOWN)"
		"towel": return "TOWEL (FAST)"
		_: return "SHIRT (4 FOLDS)"

func _ready() -> void:
	size = custom_minimum_size
	mouse_entered.connect(func(): if not is_folded: set_hovered(true))
	mouse_exited.connect(func(): set_hovered(false))
	for b in [folded_badge, hover_badge, warning_badge]:
		if b: b.visible = false
	_update_appearance()

func set_hovered(hovered: bool) -> void:
	if is_folded: hovered = false
	if is_hovered == hovered: return
	is_hovered = hovered
	hover_changed.emit(self, is_hovered)
	if not hovered and is_staging_folded:
		if staging_tween and staging_tween.is_valid(): staging_tween.kill()
		_finalize_fold()
		return
	_update_label_texts()
	if is_art_item() and art_sprite: art_sprite.modulate = Color(1.2, 1.2, 1.2) if is_hovered else Color.WHITE
	create_tween().bind_node(self).tween_property(self, "scale", Vector2(1.06, 1.06) if is_hovered else Vector2.ONE, 0.08)
	_update_appearance()

func setup(data: Dictionary) -> void:
	item_type = data.get("type", "shirt")
	display_name = data.get("name", "Shirt")
	required_scrolls = data.get("scrolls", 4 if is_art_item() else 2)
	current_scrolls = 0
	is_folded = false
	is_hovered = false
	is_staging_folded = false
	last_scroll_timestamp = 0.0
	scale = Vector2.ONE
	if is_art_item():
		var d: Array = {"shirt": [Vector2(114, 92), Vector2(57, 46)], "kurta": [Vector2(78, 88), Vector2(39, 44)]}.get(item_type, [Vector2(48, 91), Vector2(24, 45.5)])
		custom_minimum_size = d[0]
		pivot_offset = d[1]
		size = custom_minimum_size
		if garment_rect: garment_rect.visible = false
		if art_sprite:
			art_sprite.visible = true
			var texs: Array[Texture2D] = get_art_textures()
			if texs.size() > 0: art_sprite.texture = texs[0]
			art_sprite.modulate = Color.WHITE
	else:
		custom_minimum_size = Vector2(84, 54)
		size = custom_minimum_size
		pivot_offset = Vector2(42, 27)
		if garment_rect: garment_rect.visible = true
		if art_sprite: art_sprite.visible = false
	if name_label: name_label.text = display_name.to_upper()
	if progress_label: progress_label.visible = true
	for b in [hover_badge, folded_badge, warning_badge]:
		if b: b.visible = false
	_update_label_texts()
	_update_appearance()

func advance_fold(direction: int = 0) -> bool:
	if is_folded: return false
	if is_staging_folded:
		if staging_tween and staging_tween.is_valid(): staging_tween.kill()
		is_staging_folded = false
		current_scrolls = maxi(0, current_scrolls - 2)
		_trigger_warning("WRINKLED! -2", Color(1.0, 0.3, 0.3))
		_trigger_shake()
		overfolded.emit(self)
		_update_label_texts()
		_update_appearance()
		return false
	if item_type == "kurta":
		var now: float = Time.get_ticks_msec() / 1000.0
		if last_scroll_timestamp > 0.0 and (now - last_scroll_timestamp) < 0.16:
			last_scroll_timestamp = now
			current_scrolls = maxi(0, current_scrolls - 1)
			_trigger_warning("TOO FAST! (Silk Creased)", Color(1.0, 0.65, 0.2))
			_trigger_shake()
			quirk_fault.emit(self, "TOO FAST! Silk creased!")
			_update_label_texts()
			_update_appearance()
			return false
		last_scroll_timestamp = now
	if (item_type == "trousers" or item_type == "pant") and direction < 0:
		_trigger_warning("DOWN ONLY! ↓", Color(0.4, 0.8, 1.0))
		_trigger_shake(2.5)
		quirk_fault.emit(self, "DOWN ONLY! ↓")
		return false
	current_scrolls += 1
	var target_node: Control = art_sprite if (is_art_item() and art_sprite) else garment_rect
	if is_art_item() and art_sprite:
		var texs: Array[Texture2D] = get_art_textures()
		if texs.size() > 0: art_sprite.texture = texs[clampi(current_scrolls, 0, texs.size() - 1)]
	if target_node:
		var tw: Tween = create_tween()
		tw.tween_property(target_node, "scale", Vector2(0.92, 1.08), 0.04)
		tw.tween_property(target_node, "scale", Vector2.ONE, 0.06)
	_update_appearance()
	_update_label_texts()
	if current_scrolls >= required_scrolls:
		if item_type == "towel":
			_finalize_fold()
			return true
		is_staging_folded = true
		_update_label_texts()
		if staging_tween and staging_tween.is_valid(): staging_tween.kill()
		staging_tween = create_tween()
		staging_tween.tween_interval(0.24)
		staging_tween.tween_callback(_finalize_fold)
	return false

func _finalize_fold() -> void:
	if is_folded: return
	is_staging_folded = false
	is_folded = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_hovered(false)
	for lbl in [name_label, progress_label, hover_badge]:
		if lbl: lbl.visible = false
	if folded_badge:
		folded_badge.visible = true
		folded_badge.scale = Vector2(0.5, 0.5)
		folded_badge.pivot_offset = folded_badge.size / 2.0
		var tw: Tween = create_tween()
		tw.tween_property(folded_badge, "scale", Vector2(1.2, 1.2), 0.10)
		tw.tween_property(folded_badge, "scale", Vector2.ONE, 0.08)
	var tnode: Control = art_sprite if (is_art_item() and art_sprite) else garment_rect
	if tnode:
		var tw2: Tween = create_tween()
		tw2.tween_property(tnode, "modulate", Color(1.4, 1.4, 1.1), 0.08)
		tw2.tween_property(tnode, "modulate", Color.WHITE, 0.12)
	folded_completed.emit(self)

func _update_label_texts() -> void:
	if is_staging_folded:
		if progress_label:
			progress_label.text = "STOP! PERFECT"
			progress_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45))
			progress_label.visible = not is_hovered
		if hover_badge:
			hover_badge.text = "STOP! PERFECT"
			hover_badge.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45))
			hover_badge.visible = is_hovered
		return
	if hover_badge:
		hover_badge.text = "%s %d/%d" % [get_quirk_hint(), current_scrolls, required_scrolls]
		hover_badge.add_theme_color_override("font_color", Color(1.0, 1.0, 0.35))
		hover_badge.visible = is_hovered
	if progress_label:
		progress_label.text = "%d / %d" % [current_scrolls, required_scrolls]
		progress_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
		progress_label.visible = not is_hovered

func _trigger_warning(msg: String, col: Color) -> void:
	if not warning_badge: return
	warning_badge.text = msg
	warning_badge.add_theme_color_override("font_color", col)
	warning_badge.visible = true
	warning_badge.modulate.a = 1.0
	warning_badge.scale = Vector2(0.6, 0.6)
	warning_badge.pivot_offset = warning_badge.size / 2.0
	if warning_tween and warning_tween.is_valid(): warning_tween.kill()
	warning_tween = create_tween()
	warning_tween.tween_property(warning_badge, "scale", Vector2(1.15, 1.15), 0.08)
	warning_tween.tween_property(warning_badge, "scale", Vector2.ONE, 0.06)
	warning_tween.tween_interval(0.40)
	warning_tween.tween_property(warning_badge, "modulate:a", 0.0, 0.15)
	warning_tween.tween_callback(func(): if warning_badge: warning_badge.visible = false)

func _trigger_shake(amount: float = 5.0) -> void:
	var ox: float = position.x
	var tw: Tween = create_tween().bind_node(self)
	tw.tween_property(self, "position:x", ox - amount, 0.03)
	tw.tween_property(self, "position:x", ox + amount, 0.04)
	tw.tween_property(self, "position:x", ox - amount * 0.5, 0.03)
	tw.tween_property(self, "position:x", ox, 0.03)
	var tnode: Control = art_sprite if (is_art_item() and art_sprite) else garment_rect
	if tnode:
		var tw_col: Tween = create_tween()
		tw_col.tween_property(tnode, "modulate", Color(1.8, 0.5, 0.5), 0.05)
		tw_col.tween_property(tnode, "modulate", Color.WHITE, 0.14)

func _update_appearance() -> void:
	if is_art_item():
		if art_sprite:
			var texs: Array[Texture2D] = get_art_textures()
			if texs.size() > 0: art_sprite.texture = texs[clampi(current_scrolls, 0, texs.size() - 1)]
	elif garment_rect: garment_rect.queue_redraw()

func draw_garment(canvas: Control) -> void:
	if is_art_item(): return
	var ratio: float = clampf(float(current_scrolls) / float(maxi(1, required_scrolls)), 0.0, 1.0)
	var cur_w: float = lerp(THEME_TOWEL["sz"].x, THEME_TOWEL["fold_sz"].x, ratio)
	var cur_h: float = lerp(THEME_TOWEL["sz"].y, THEME_TOWEL["fold_sz"].y, ratio)
	var cx: float = canvas.size.x / 2.0
	var cy: float = canvas.size.y / 2.0
	var r: Rect2 = Rect2(cx - cur_w / 2.0, cy - cur_h / 2.0, cur_w, cur_h)
	if is_hovered and not is_folded: canvas.draw_rect(r.grow(3.0), Color(1.0, 0.92, 0.35, 0.95), false, 2.0)
	canvas.draw_rect(r, THEME_TOWEL["border"])
	var inner: Rect2 = Rect2(r.position.x + 2, r.position.y + 2, r.size.x - 4, r.size.y - 4)
	canvas.draw_rect(inner, THEME_TOWEL["base"])
	if ratio > 0.2: canvas.draw_line(Vector2(cx, inner.position.y), Vector2(cx, inner.end.y), THEME_TOWEL["crease"], 2.0)
	if ratio >= 1.0:
		canvas.draw_line(Vector2(inner.position.x + 4, inner.position.y + 4), Vector2(inner.end.x - 4, inner.position.y + 4), THEME_TOWEL["crease"], 1.5)
		canvas.draw_line(Vector2(inner.position.x + 4, inner.end.y - 4), Vector2(inner.end.x - 4, inner.end.y - 4), THEME_TOWEL["crease"], 1.5)
