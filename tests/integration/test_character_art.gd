extends "res://tests/support/city_test.gd"
## Character art: the 3D-baked people are how everybody looks from the start (20 degrees, 90 %),
## each in an appearance chosen by who they are or by their painted look; the sheet's row follows
## the facing and the column the pose (walk, the gun held out, seated, lying); collision is
## untouched; the developer tools still compare with the painted sprites. Focused checks only.


func after_each() -> void:
	super()
	PilotLook.on_danny = true
	PilotLook.on_everyone = true
	PilotLook.size = 0.9


func _col(w: Walker) -> int:
	return w.sprite.frame % w.sprite.hframes


func _row(w: Walker) -> int:
	return w.sprite.frame / w.sprite.hframes


func test_everybody_is_baked_by_default() -> void:
	await at_the_streetcar_stop()
	var w := walker()
	assert_not_null(w.pilot, "Danny in the baked look without any switch")
	assert_eq(w.appearance, "mercer")
	assert_eq(w.sprite.texture, main.resolver.get_texture("people/mercer"))
	assert_eq(w.sprite.vframes, PilotLook.DIRS)
	assert_almost_eq(w.sprite.scale.x, PilotLook.BASE_WORLD / PilotLook.CELL * 0.9, 0.001, "90 %")
	var shape: CollisionShape2D = w.get_children().filter(func(c: Node) -> bool: return c is CollisionShape2D)[0]
	assert_eq((shape.shape as CircleShape2D).radius, Walker.RADIUS, "the same footprint")
	var cop: PoliceOfficer = main.officer
	assert_eq(cop.body.appearance, "cop", "the beat cop in uniform")
	assert_eq(main.rival.body.appearance, "lefty", "Lefty Moran in his own suit")
	assert_eq(main.interiors.person("copper_owl", "augie").appearance, "bartender")
	assert_eq(main.interiors.person("copper_owl", "rourke").appearance, "boss")
	var bird: Walker = main.interiors.person("copper_owl", "bird")
	assert_null(bird.pilot, "the Bird keeps her painted act")
	assert_eq(bird.sprite.texture, main.resolver.get_texture("characters/singer"))


func test_armed_strangers_are_never_lefty_and_people_vary() -> void:
	var seen := {}
	for k in 40:
		var a := Appearances.pick("characters/rival", "", k)
		assert_ne(a, "lefty", "an armed driver is a hood, not Lefty")
		seen[a] = true
		seen[Appearances.pick("characters/worker", "", k)] = true
		seen[Appearances.pick("characters/lady", "", k)] = true
	assert_true(seen.has("hood_a") and seen.has("hood_b"))
	assert_true(seen.size() >= 8, "several working men, women and hoods")
	for look in AssetCatalog.SPECS:
		if String(look).begins_with("characters/") and look != "characters/singer":
			assert_ne(Appearances.pick(look, "", 1), "", "%s has a baked stand-in" % look)
	for id in Appearances.ALL:
		assert_true(AssetCatalog.SPECS.has("people/" + id) and AssetCatalog.SPECS.has("people/%s_down" % id), id)
		for extra in Appearances.ALL[id]:
			assert_true(AssetCatalog.SPECS.has("people/%s_%s" % [id, extra]), "%s_%s" % [id, extra])


func test_poses_follow_the_facing_and_the_gun() -> void:
	await at_the_streetcar_stop()
	var w := walker()
	await hold(Vector2.RIGHT, 40)
	cmd = PlayerCommand.make(Vector2.RIGHT, false, false, w.global_position + Vector2(200, 0))
	await wait_physics_frames(6)
	assert_eq(_row(w), 0, "facing east: the first row")
	assert_between(_col(w), 1, 8, "a walking frame")
	assert_eq(w.sprite.rotation, 0.0, "never turned")
	cmd = PlayerCommand.make(Vector2.ZERO, false, false, w.global_position + Vector2(0, 200))
	await draw_gun()
	await wait_physics_frames(12)
	assert_eq(w.sprite.texture, main.resolver.get_texture("people/mercer_aim"), "the .45 held out")
	assert_eq(w.sprite.hframes, 9)
	assert_eq(_row(w), 4, "facing south: row 4")
	assert_eq(_col(w), 0, "standing")
	assert_false(w.pistol.visible, "the gun is in the baked figure's hand")


func test_sitting_and_lying() -> void:
	await at_the_streetcar_stop()
	var w := walker()
	var at := w.global_position
	player().sit({"pos": at, "facing": PI * 0.5, "stand": at + Vector2(0, 20)})
	await wait_physics_frames(3)
	assert_true(w.seated)
	assert_eq(_col(w), PilotLook.SEATED, "the seated pose")
	player().stand()
	await wait_physics_frames(3)
	assert_false(w.seated)
	assert_eq(_col(w), 0)
	var cop: PoliceOfficer = main.officer
	cop.body.lie_down()
	assert_eq(cop.body.sprite.texture, main.resolver.get_texture("people/cop_down"), "lying on his back")
	assert_eq(cop.body.sprite.hframes, 1)
	cop.body.revive()
	assert_eq(cop.body.sprite.texture, main.resolver.get_texture("people/cop"), "up again")


func test_painted_comparison_and_the_line_up() -> void:
	await at_the_streetcar_stop()
	main.dev.run("pilot_danny")
	assert_null(walker().pilot, "Danny painted")
	assert_eq(walker().sprite.texture, main.resolver.get_texture("characters/gangster"))
	main.dev.run("pilot_danny")
	assert_not_null(walker().pilot, "baked again")
	main.dev.run("pilot_everyone")
	assert_null(main.officer.body.pilot, "the painted copper")
	main.dev.run("pilot_everyone")
	assert_not_null(main.officer.body.pilot)
	main.dev.run("pilot_size_100")
	assert_almost_eq(walker().sprite.scale.x, PilotLook.BASE_WORLD / PilotLook.CELL, 0.001)
	main.dev.run("pilot_lineup")
	var l: PilotLineup = main.dev.lineup
	assert_eq(l._figures.size(), Appearances.ALL.size() + PilotLineup.OLD.size())
	for m in PilotLineup.MODES.size():
		l.next_mode()
		await wait_frames(3)
	main.dev.run("pilot_lineup_clear")
	await wait_frames(2)
	assert_false(is_instance_valid(l), "gone")


## Depth: a man just behind a Copper Owl table has its front drawn over his legs (a copy of the
## table's near part, over the figure only); in front of it, nothing covers him.
func test_a_table_in_front_covers_the_legs() -> void:
	await at_the_streetcar_stop()
	var plan: InteriorPlan = main.interiors.plan_named("copper_owl")
	var table: Dictionary = {}
	for f in plan.furniture:
		if String(f.kind).get_file() == "table_club":
			table = f
			break
	var size := AssetCatalog.display_size(table.kind)
	walker().place((table.pos as Vector2) + Vector2(60, 40), 0.0)  # Danny in the room: it shows
	await wait_physics_frames(30)
	var w := Walker.create(main.resolver, "characters/worker")
	w.rng.seed = 5
	main.add_child(w)
	w.place((table.pos as Vector2) + Vector2(0, -size.y * 0.3), PI * 0.5)
	await wait_physics_frames(2)
	var covers := w.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("InFront") and c.visible)
	assert_eq(covers.size(), 1, "the table in front of his legs")
	var c: Sprite2D = covers[0]
	assert_true(c.region_enabled and c.region_rect.size.y < size.y, "only its near part")
	w.place((table.pos as Vector2) + Vector2(0, size.y * 0.6), -PI * 0.5)
	await wait_physics_frames(2)
	covers = w.get_children().filter(func(c2: Node) -> bool: return c2.name.begins_with("InFront") and c2.visible)
	assert_eq(covers.size(), 0, "in front of the table: nothing over him")
	w.queue_free()
