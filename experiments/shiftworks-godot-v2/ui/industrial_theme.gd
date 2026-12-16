class_name IndustrialTheme
extends RefCounted

const Tokens = preload("res://ui/design_tokens.gd")

static func create() -> Theme:
	var theme := Theme.new()
	theme.set_color("font_color", "Label", Tokens.TEXT)
	theme.set_color("font_color", "Button", Tokens.TEXT)
	theme.set_color("font_hover_color", "Button", Tokens.TEXT)
	theme.set_color("font_focus_color", "Button", Tokens.TEXT)
	theme.set_color("font_pressed_color", "Button", Tokens.TEXT)
	theme.set_color("font_disabled_color", "Button", Tokens.TEXT_MUTED)
	theme.set_stylebox("normal", "Button", _button_style(Tokens.PANEL_RAISED))
	theme.set_stylebox("hover", "Button", _button_style(Tokens.PANEL_HOVER))
	theme.set_stylebox("pressed", "Button", _button_style(Color("#1d675c")))
	theme.set_stylebox("focus", "Button", _focus_style())
	theme.set_stylebox("disabled", "Button", _button_style(Color("#182531")))
	theme.set_constant("separation", "VBoxContainer", Tokens.SPACE_SMALL)
	theme.set_constant("separation", "HBoxContainer", Tokens.SPACE_SMALL)
	return theme

static func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Tokens.BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

static func _focus_style() -> StyleBoxFlat:
	var style := _button_style(Tokens.PANEL_RAISED)
	style.border_color = Tokens.TURQUOISE
	style.set_border_width_all(2)
	return style
