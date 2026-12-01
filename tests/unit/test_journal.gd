extends GutTest
## M016 the Journal (Casebook, pure): the same case sheets in three sections -
## work under way, work available (on offer and not yet taken, or only a
## hunch) and completed work - in that order; a sheet moves between them as
## its business moves on; its marks say what kind of work they point to and
## which case they belong to.


func _rackets() -> Rackets:
	var r := Rackets.new(EconomyRules.new())
	r.opportunities.crate = "none"
	r.opportunities.reel = "none"
	return r


func _case(r: Rackets, id: String, minute := 21 * 60.0) -> Dictionary:
	for c in Casebook.cases(r, minute):
		if String(c.id) == id:
			return c
	return {}


func test_a_job_moves_from_available_to_under_way_to_completed() -> void:
	var r := _rackets()
	r.job.stage = RourkeJob.Stage.OFFERED
	var c := _case(r, "rourke_lindqvist")
	assert_eq(c.section, Casebook.AVAILABLE, "offered and not yet taken")
	assert_eq(Casebook.marks([c])[0].kind, Casebook.AVAILABLE)
	assert_eq(Casebook.marks([c])[0].case_id, "rourke_lindqvist")
	r.job.stage = RourkeJob.Stage.ACCEPTED
	c = _case(r, "rourke_lindqvist")
	assert_eq(c.section, Casebook.ACTIVE, "taken on")
	assert_eq(Casebook.marks([c])[0].kind, Casebook.ACTIVE)
	r.job.stage = RourkeJob.Stage.DECLINED
	assert_eq(_case(r, "rourke_lindqvist").section, Casebook.COMPLETED, "turned down: done with")


func test_offers_and_hunches_are_available() -> void:
	var r := _rackets()
	r.cafe.stage = CafeJob.Stage.OFFERED
	r.freight.stage = FreightJob.Stage.OFFERED
	r.memory.remember("feeney", "deal", r.night)
	r.opportunities.reel = "lost"
	assert_eq(_case(r, "rourke_cafe").section, Casebook.AVAILABLE)
	assert_eq(_case(r, "freight").section, Casebook.AVAILABLE)
	var hunch := _case(r, "reel_%d" % r.opportunities.night)
	assert_eq(hunch.section, Casebook.AVAILABLE, "a hunch is work that may be there")
	assert_false(Casebook.marks([hunch])[0].sure)
	r.freight.stage = FreightJob.Stage.ACCEPTED
	assert_eq(_case(r, "freight").section, Casebook.ACTIVE)


func test_under_way_first_then_available_then_completed() -> void:
	var r := _rackets()
	r.job.stage = RourkeJob.Stage.DECLINED  # completed
	r.cafe.stage = CafeJob.Stage.OFFERED  # available
	r.loan.out = true  # under way
	var sections := Casebook.cases(r, 21 * 60.0).map(func(c: Dictionary) -> String: return String(c.section))
	assert_eq(sections, [Casebook.ACTIVE, Casebook.AVAILABLE, Casebook.COMPLETED])
	for c in Casebook.cases(r, 21 * 60.0):
		assert_has(Casebook.SECTIONS, c.section, "%s in a section" % c.id)


func test_hidden_work_is_in_no_section() -> void:
	var r := _rackets()
	r.opportunities.crate = "waiting"  # never met Dutch
	assert_eq(Casebook.cases(r, 21 * 60.0), [])
