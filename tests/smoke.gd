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
	if not require(career.data.offers.size()>0,"Contract offers"): return
	career.sign_offer(0)
	career.data.trust=100
	if not require(career.selected(),"Player selection"): return
	for i in range(5):
		if career.opponent()>=0: break
		career.advance()
	if not require(career.prepare(),"Prepare match"): return
	var pending=career.data.pending.result.duplicate(true)
	if not require(pending.timeline.size()>10,"Replay timeline"): return
	if not require(pending.draft.size()==20,"Complete draft"): return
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
	print("Career and full-3D scene smoke checks passed")
	quit()
