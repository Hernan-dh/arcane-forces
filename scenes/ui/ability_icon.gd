extends Control

const Spell = preload("res://scenes/spells/spell_definition.gd")

enum Glyph { FROST, PULSE, MEND, TARGET, CHANNEL, COMET, EMPTY, LIGHTNING, SINGULARITY, LOTUS, SOLAR, ASHWING }

@export var glyph := Glyph.FROST
@export var ink := Color("#8ddff5")

func set_spell(spell: Spell):
	glyph = _glyph_for(spell)
	ink = spell.accent if spell != null else Color("#8994aa")
	queue_redraw()

func _glyph_for(spell: Spell) -> Glyph:
	if spell == null:
		return Glyph.EMPTY
	if spell.icon_style == Spell.IconStyle.LIGHTNING:
		return Glyph.LIGHTNING
	if spell.icon_style == Spell.IconStyle.SINGULARITY:
		return Glyph.SINGULARITY
	if spell.icon_style == Spell.IconStyle.LOTUS:
		return Glyph.LOTUS
	if spell.icon_style == Spell.IconStyle.SOLAR:
		return Glyph.SOLAR
	if spell.icon_style == Spell.IconStyle.ASHWING:
		return Glyph.ASHWING
	if spell.is_channeled():
		return Glyph.CHANNEL
	if spell.aim_mode == Spell.AimMode.DIRECTIONAL and spell.aim_at_cursor_point:
		return Glyph.COMET
	match spell.aim_mode:
		Spell.AimMode.TARGETED: return Glyph.TARGET
		Spell.AimMode.DIRECTIONAL: return Glyph.FROST
		Spell.AimMode.AREA: return Glyph.PULSE
	return Glyph.MEND

func _draw():
	var center := size * 0.5
	var frame := PackedVector2Array([
		center + Vector2(0, -18), center + Vector2(17, -8), center + Vector2(17, 8),
		center + Vector2(0, 18), center + Vector2(-17, 8), center + Vector2(-17, -8),
		center + Vector2(0, -18),
	])
	draw_colored_polygon(frame, Color("#192c40"))
	draw_polyline(frame, ink.darkened(0.55), 1.2, true)
	match glyph:
		Glyph.FROST:
			var shard := PackedVector2Array([
				center + Vector2(0, -11), center + Vector2(7, 1),
				center + Vector2(0, 11), center + Vector2(-6, 1),
			])
			draw_colored_polygon(shard, ink.darkened(0.20))
			draw_line(shard[0], shard[2], ink.lightened(0.48), 1.3, true)
			draw_line(shard[3], shard[1], ink.lightened(0.30), 1.0, true)
		Glyph.PULSE:
			draw_arc(center, 9, 0.33, TAU - 0.32, 24, ink, 1.65, true)
			draw_arc(center, 5.7, 3.5, TAU + 3.12, 20, ink.lightened(0.24), 1.3, true)
			draw_circle(center, 2.0, ink)
		Glyph.MEND:
			draw_line(center + Vector2(-8, 0), center + Vector2(8, 0), ink, 3.0, true)
			draw_line(center + Vector2(0, -8), center + Vector2(0, 8), ink, 3.0, true)
			draw_circle(center + Vector2(8.0, -7.5), 1.35, ink.lightened(0.28))
		Glyph.TARGET:
			draw_arc(center, 8, 0, TAU, 24, ink, 1.4, true)
			for axis: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				draw_line(center + axis * 6.0, center + axis * 12.0, ink, 1.6, true)
			draw_circle(center, 1.4, ink.lightened(0.28))
		Glyph.CHANNEL:
			for i in range(3):
				var angle := TAU * i / 3.0
				draw_arc(center, 8.5, angle, angle + 1.48, 12, ink, 1.6, true)
			draw_circle(center, 2.5, ink.lightened(0.32))
		Glyph.COMET:
			var head := center + Vector2(5, -5)
			draw_line(center + Vector2(-10, 10), head, ink.darkened(0.14), 2.8, true)
			draw_line(center + Vector2(-6, 11), center + Vector2(2, 3), ink, 1.1, true)
			draw_circle(head, 4.0, ink.lightened(0.35))
		Glyph.LIGHTNING:
			var bolt := PackedVector2Array([
				center + Vector2(2, -12), center + Vector2(-8, 1),
				center + Vector2(-1, 1), center + Vector2(-5, 12),
				center + Vector2(9, -3), center + Vector2(2, -3),
				center + Vector2(6, -12),
			])
			draw_colored_polygon(bolt, ink.lightened(0.62))
			bolt.append(bolt[0])
			draw_polyline(bolt, ink, 1.2, true)
		Glyph.SINGULARITY:
			var spiral := PackedVector2Array()
			for index in 65:
				var angle := float(index) * TAU * 2.1 / 64.0
				var radius := 2.0 + float(index) * 0.14
				spiral.append(center + Vector2(cos(angle), sin(angle)) * radius)
			draw_polyline(spiral, ink, 1.7, true)
			draw_circle(center, 3.3, Color("#140b24"))
			draw_arc(center, 3.8, 0, TAU, 20, ink.lightened(0.6), 1.3, true)
		Glyph.LOTUS:
			for index in 5:
				var angle := -PI * 0.5 + (index - 2) * 0.52
				var tip := center + Vector2(cos(angle), sin(angle)) * 13
				var side := Vector2(-sin(angle), cos(angle)) * 3.8
				var middle := center.lerp(tip, 0.5)
				var petal := PackedVector2Array([center + Vector2(0, 7), middle - side, tip, middle + side])
				draw_colored_polygon(petal, ink.darkened(0.2))
				petal.append(petal[0])
				draw_polyline(petal, ink.lightened(0.5), 1.0, true)
		Glyph.SOLAR:
			draw_arc(center + Vector2(0, 5), 10, PI, TAU, 24, ink, 2.0, true)
			draw_line(center + Vector2(-12,5), center + Vector2(12,5), ink, 1.8, true)
			draw_circle(center + Vector2(0,-1), 3.0, ink.lightened(0.4))
			for index in 5:
				var direction := Vector2(cos(PI + index * PI / 4), sin(PI + index * PI / 4))
				draw_line(center + Vector2(0,5) + direction*13, center + Vector2(0,5) + direction*16, ink, 1.2, true)
		Glyph.ASHWING:
			for side in [-1.0, 1.0]:
				var wing := PackedVector2Array([center + Vector2(0,4), center + Vector2(side*13,-9), center + Vector2(side*9,2), center + Vector2(side*4,0)])
				draw_colored_polygon(wing, ink)
				draw_line(center, center + Vector2(side*13,-9), ink.lightened(0.5), 1.2, true)
		Glyph.EMPTY:
			draw_line(center + Vector2(-6, 0), center + Vector2(6, 0), ink, 1.25, true)
			draw_line(center + Vector2(0, -6), center + Vector2(0, 6), ink, 1.25, true)
