extends TestCase
## Tests for the original design tokens, fonts and glass style boxes (index.html/CSS).


func after_each() -> void:
	UIStyle.clear_font_cache()


func test_palette_matches_design_tokens() -> void:
	check_eq(UIStyle.BG, Color("#0b1018"))
	check_eq(UIStyle.TEXT, Color("#e8eef5"))
	check_eq(UIStyle.TEXT_SOFT, Color("#b8c9da"))
	check_eq(UIStyle.EYEBROW, Color("#9fc2e6"))
	check_eq(UIStyle.CREDITS, Color("#ffd76a"))
	check_eq(UIStyle.LIVES, Color("#ff9c9c"))
	check_eq(UIStyle.WAVE, Color("#8fd4ff"))
	check_eq(UIStyle.ACCENT, Color("#f5d142"))
	check_eq(UIStyle.WAVE_BTN_TOP, Color("#2a6a3d"))
	check_eq(UIStyle.WAVE_BTN_BOTTOM, Color("#1f4a2c"))
	check_eq(UIStyle.WAVE_BTN_BORDER, Color("#3f8a52"))
	check_eq(UIStyle.WAVE_BTN_TEXT, Color("#e4ffe4"))
	check_eq(UIStyle.PRIMARY_TOP, Color("#2d86bf"))
	check_eq(UIStyle.PRIMARY_BOTTOM, Color("#1b5584"))
	check_almost_eq(UIStyle.DOCK_TOP.a, 0.90, 0.001)
	check_almost_eq(UIStyle.DOCK_BOTTOM.a, 0.86, 0.001)
	check_almost_eq(UIStyle.DOCK_BORDER.a, 0.34, 0.001)
	check_almost_eq(UIStyle.DOCK_BORDER.r, 140.0 / 255.0, 0.001)
	check_almost_eq(UIStyle.DOCK_BORDER.g, 186.0 / 255.0, 0.001)
	check_almost_eq(UIStyle.DOCK_BORDER.b, 230.0 / 255.0, 0.001)
	check_eq(UIStyle.OVERLAY_BG, Color("#141e2c"))
	check_eq(UIStyle.OVERLAY_BORDER, Color("#3a5675"))


func test_fonts_are_system_fonts_named_like_the_original() -> void:
	var body := UIStyle.body_font(400)
	check(body is SystemFont)
	check_eq((body as SystemFont).font_names[0], "Segoe UI")
	check_eq((body as SystemFont).font_weight, 400)
	check(UIStyle.body_font(400) == body, "fonts are cached")
	check(UIStyle.body_font(700) != body)
	var display := UIStyle.display_font(700)
	check(display is SystemFont)
	check_eq((display as SystemFont).font_names[0], "Bahnschrift")
	check_eq((display as SystemFont).font_weight, 700)
	check(UIStyle.display_font(300) != display)

	var spaced := UIStyle.spaced(body, 2.0) as FontVariation
	check_not_null(spaced)
	check(spaced.base_font == body)
	check_eq(spaced.spacing_glyph, 2)
	check(UIStyle.spaced(body, 2.0) == spaced, "spaced fonts are cached")


func test_glass_styleboxes_carry_the_original_values() -> void:
	var dock := UIStyle.dock_box()
	check(dock is GlassStyleBox)
	check_almost_eq(dock.corner_radius, 16.0)
	check_almost_eq(dock.border_width, 1.0)
	check_eq(dock.border_color, UIStyle.DOCK_BORDER)
	check_almost_eq(dock.fill_top.a, 0.90, 0.001)
	check_almost_eq(dock.fill_bottom.a, 0.86, 0.001)
	check(dock.shadow_size > 0.0)
	check(dock.highlight_color.a > 0.0)

	var wave := UIStyle.wave_button_box()
	check_eq(wave.border_color, UIStyle.WAVE_BTN_BORDER)
	check_almost_eq(wave.corner_radius, 9.0)
	var wave_hover := UIStyle.wave_button_box(true)
	check_eq(wave_hover.fill_top, UIStyle.WAVE_BTN_HOVER_TOP)
	check_eq(wave_hover.fill_bottom, UIStyle.WAVE_BTN_HOVER_BOTTOM)
	var wave_disabled := UIStyle.wave_button_box(false, true)
	check(wave_disabled.fill_top.a < wave.fill_top.a, "disabled wave button is dimmed")

	var primary := UIStyle.menu_button_box(true)
	check_eq(primary.accent_left_color, UIStyle.ACCENT, "primary menu button has the yellow bar")
	check_almost_eq(primary.accent_left_width, 3.0)
	check_eq(primary.fill_top, UIStyle.PRIMARY_TOP)
	check_eq(primary.fill_bottom, UIStyle.PRIMARY_BOTTOM)
	check_almost_eq(primary.corner_radius, 14.0)

	var quiet := UIStyle.menu_button_box(false, false, false, true)
	check_eq(quiet.accent_left_color.a, 0.0)
	var disabled_menu := UIStyle.menu_button_box(false, false, true)
	check_eq(disabled_menu.fill_top, UIStyle.MENU_DISABLED_TOP)
	check_almost_eq(disabled_menu.shadow_size, 0.0)

	var selected := UIStyle.card_selected_box()
	check_eq(selected.border_color, UIStyle.ACCENT)
	check(selected.glow_size > 0.0 and selected.glow_color.a > 0.0)
	check_almost_eq(selected.corner_radius, 12.0)
	check_eq(selected.accent_top_color, UIStyle.ACCENT, "ausgewählte Karte hat den gelben Balken oben")
	var typed_card := UIStyle.card_box(Color("#58c7ff"))
	check_eq(typed_card.border_color, UIStyle.CARD_BORDER)
	check(typed_card.accent_top_color.a > 0.5, "Baukarte trägt den Farbstreifen des Turmtyps")
	var accent_dock := UIStyle.dock_accent_box(UIStyle.WAVE)
	check(accent_dock.accent_top_color.r > 0.5 and accent_dock.accent_top_width > 0.0, "HUD-Dock hat einen Akzentbalken oben")
	check_eq(UIStyle.card_box().border_color, UIStyle.CARD_BORDER)
	check_eq(UIStyle.card_hover_box().border_color, UIStyle.FOCUS_BLUE)

	var icon := UIStyle.icon_button_box()
	check_almost_eq(icon.corner_radius, 15.0)
	check_eq(UIStyle.icon_button_box(15.0, true).fill_top, UIStyle.ICON_HOVER_BG)

	check_eq(UIStyle.big_button_box("green").fill_top, UIStyle.BIG_GREEN_BG)
	check_eq(UIStyle.big_button_box("upgrade").fill_top, UIStyle.BIG_UPGRADE_BG)
	check_eq(UIStyle.big_button_box("danger").fill_top, UIStyle.BIG_DANGER_BG)
	check_eq(UIStyle.dialog_button_box("primary").fill_top, Color("#3494d2"))
	check_eq(UIStyle.dialog_box().border_color, UIStyle.DIALOG_BORDER)


func test_padding_and_label_helpers() -> void:
	var box := UIStyle.padded(UIStyle.dock_box(), 12.0, 10.0, 12.0, 11.0)
	check_almost_eq(box.get_minimum_size().x, 24.0)
	check_almost_eq(box.get_minimum_size().y, 21.0)

	var title := UIStyle.eyebrow("Türme bauen")
	check_eq(title.text, "TÜRME BAUEN")
	check_eq(title.get_theme_font_size("font_size"), 11)
	check_eq(title.get_theme_color("font_color"), UIStyle.EYEBROW)
	var title_font := title.get_theme_font("font")
	check(title_font is FontVariation, "eyebrow uses letter spacing")
	check_eq((title_font as FontVariation).spacing_glyph, 1)

	var value := UIStyle.label("200", 19, UIStyle.CREDITS, 700)
	check_eq(value.text, "200")
	check_eq(value.get_theme_font_size("font_size"), 19)
	check_eq(value.get_theme_color("font_color"), UIStyle.CREDITS)
	var value_font := value.get_theme_font("font") as SystemFont
	check_not_null(value_font)
	check_eq(value_font.font_weight, 700)

	var caption := UIStyle.label("Credits", 10, UIStyle.MUTED, 600, false, true, 0.9)
	check_eq(caption.text, "CREDITS")
	check(caption.get_theme_font("font") is FontVariation)
	title.free()
	value.free()
	caption.free()


func test_apply_button_assigns_native_theme_overrides() -> void:
	var button := Button.new()
	UIStyle.apply_button(
		button,
		UIStyle.wave_button_box(),
		UIStyle.wave_button_box(true),
		UIStyle.wave_button_box(false, true),
		UIStyle.wave_button_box(false, true),
		UIStyle.WAVE_BTN_TEXT,
		14,
		600
	)
	check(button.get_theme_stylebox("normal") is GlassStyleBox)
	check(button.get_theme_stylebox("focus") is GlassStyleBox)
	check_eq(button.get_theme_color("font_color"), UIStyle.WAVE_BTN_TEXT)
	check_eq(button.get_theme_font_size("font_size"), 14)
	check_eq(button.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)
	button.free()


func test_glass_styleboxes_draw_inside_native_controls() -> void:
	var holder := Control.new()
	holder.size = Vector2(260, 140)
	root.add_child(holder)
	var stack := VBoxContainer.new()
	stack.position = Vector2(10, 10)
	stack.add_theme_constant_override("separation", 6)
	holder.add_child(stack)

	var boxes: Array[StyleBox] = [
		UIStyle.padded(UIStyle.dock_box(), 10, 8, 10, 8),
		UIStyle.padded(UIStyle.card_selected_box(), 10, 8, 10, 8),
		UIStyle.padded(UIStyle.menu_button_box(true, true), 12, 8, 12, 8),
		UIStyle.padded(UIStyle.wave_button_box(), 10, 6, 10, 6),
		UIStyle.padded(UIStyle.icon_button_box(), 6, 4, 6, 4),
	]
	for box in boxes:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(200, 22)
		panel.add_theme_stylebox_override("panel", box)
		var label := UIStyle.label("Echo Base", 12)
		panel.add_child(label)
		stack.add_child(panel)
	await tree.process_frame
	await tree.process_frame
	check_eq(stack.get_child_count(), boxes.size())
	root.remove_child(holder)
	holder.free()
