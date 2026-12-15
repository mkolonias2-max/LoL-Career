extends SceneTree

func _initialize():
	call_deferred("run")

func require(ok:bool,message:String)->bool:
	if not ok:
		push_error("FAIL: "+message)
		quit(1)
	return ok

func run():
	var career=root.get_node("Career")
	var error=career.create(1,"TestNewPlayer",2,"LEC",false)
	if not require(error.is_empty(),error): return
	if not require(career.data.teams.size()==60,"Expected 60 clubs"): return
	if not require(career.personal_pool().size()==2,"Exactly two starting champions"): return
	if not require(int(career.data.mastery[career.personal_pool()[0]])==100 and int(career.data.mastery[career.personal_pool()[1]])==50,"Starting mastery"): return
	if not require(career.data.offers.size()>0,"Contract offers"): return
	career.sign_offer(0)
	career.data.trust=100
	for key in career.me().ratings: career.me().ratings[key]=85
	if not require(career.selected(),"Player selection"): return
	for i in range(5):
		if career.opponent()>=0: break
		career.advance()
	if not require(career.prepare(),"Prepare match"): return
	var pending=career.data.pending.result.duplicate(true)
	if not require(pending.timeline.size()>10,"Replay timeline"): return
	if not require(pending.draft.size()==20,"Complete draft"): return
	career.match_checkpoint(8)
	if not require(career.resolve_match_event(8,1),"Live choice"): return
	if not require(career.data.pending.result.timeline[8].players==pending.timeline[8].players,"Preserve past frames"): return
	if not require(int(career.data.pending.result.timeline[9].players[0][2].cs)>int(pending.timeline[9].players[0][2].cs),"Live choice changes future farm"): return
	pending=career.data.pending.result.duplicate(true)
	if not require(career.load_slot(1),"Reload save"): return
	if not require(career.data.pending.result.winner==pending.winner,"Saved result parity"): return
	var match_scene=load("res://Match.tscn").instantiate()
	root.add_child(match_scene)
	await process_frame
	if not require(match_scene.champs[0].size()==5 and match_scene.champs[1].size()==5,"Ten 3D champions"): return
	if not require(match_scene.champs[0][2].has_node("Avatar"),"Player 3D model"): return
	match_scene.queue_free()
	await process_frame
	career.advance()
	if not require(int(career.me().stats.games)==1 and career.data.pending.is_empty(),"Record match once"): return
	if not require(int(career.data.soloq_total)==20,"Twenty games after advancing one week"): return
	# A separate career tests growth without spending time simulating AI leagues.
	var error2=career.create(2,"DevelopmentTest",2,"LEC",true)
	if not require(error2.is_empty(),error2): return
	for key in career.me().ratings: career.me().ratings[key]=60
	career.me().trainer="Average trainer"
	for week in range(52): career.train()
	if not require(career.overall(career.me())>=80,"Meaningful first-year growth"): return
	for week in range(250): career.train()
	if not require(career.overall(career.me())==100,"No artificial potential ceiling"): return
	if not require(career.pool_capacity()==10,"Maximum ten champion slots"): return
	if not require(career.weekly_solo_queue(),"Automatic solo queue batch"): return
	if not require(not career.weekly_solo_queue(),"No repeated weekly batch"): return
	if not require(int(career.data.mastery[career.personal_pool()[1]])==100,"Second champion mastered"): return
	for week in range(1,13):
		career.data.development_weeks=week
		career.weekly_solo_queue()
	if not require(career.personal_pool().size()==10 and career.data.mastery.size()==10,"Hard ten-champion cap"): return
	if not require(int(career.data.soloq_total)==260,"Exact weekly limit"): return
	career.queue_career_event()
	if not require(career.event_pending(),"Career event generated"): return
	if not require(career.resolve_career_event(0),"Career choice resolves"): return
	if not require(float(career.data.training_multiplier)>1.0 and not career.event_pending(),"Career choice has consequences"): return
	print("Career, development, choice events and full-3D scene smoke checks passed")
	quit()
