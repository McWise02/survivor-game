extends Label


func setup(message: String, is_local: bool):
	print(is_local)
	text = message
	
	var style = get_theme_stylebox('normal').duplicate()
	style.bg_color = Color(0.6, 0.9, 0.6) if is_local else Color(0.9, 0.9, 0.9)

	# Optional: add padding and rounded corners
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6

	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8

	add_theme_stylebox_override("normal", style)
