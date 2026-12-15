extends Node
const Events=preload("res://career_events.gd")
const C=preload("res://champions.gd")
const D=preload("res://draft.gd")
const M=preload("res://match_sim.gd")
const ROLES=["TOP","JNG","MID","ADC","SUP"]
const REGIONS=["LCK","LPL","LEC","LCS","LCP","CBLOL"]
const COMMON=["Mechanics","Decision Making","Teamfighting","Communication","Consistency","Adaptability","Champion Pool","Mental"]
const SPECIAL=[
	["Farming","Trading","Weakside Play","Split Pushing","Frontlining","Teleport Usage"],
	["Jungle Farming","Pathing","Ganking","Objective Control","Counter-Jungling","Smite Control"],
	["Farming","Trading","Wave Control","Roaming","Burst Execution","Skirmishing"],
	["Farming","Positioning","Kiting","DPS Output","Objective Damage","Late-Game Carrying"],
	["Warding","Vision Denial","ADC Protection","Engage","Roaming","Shotcalling"]]
const KEYS=["games","kills","deaths","assists","cs","wards","damage","gold"]
const TRAITS=["Exceptional trainer","Average trainer","Poor trainer"]
var data:Dictionary={}
var rng=RandomNumberGenerator.new()
var slot:int=1

func _ready():
	rng.randomize()

func path(n:int)->String:
	return "user://lol_career_%d.json"%n

func read_slot(n:int)->Dictionary:
	for p in [path(n),path(n)+".bak"]:
		if not FileAccess.file_exists(p): continue
		var v=JSON.parse_string(FileAccess.get_file_as_string(p))
		if v is Dictionary and v.get("version",0)==1 and v.has_all(["players","teams","week","rng","pending","year","role"]):
			return v
	return {}

func load_slot(n:int)->bool:
	var v=read_slot(n)
	if v.is_empty(): return false
	slot=n
	data=v
	rng.state=int(str(data.rng))
	migrate_development()
	migrate_champion_pool()
	return true

func save()->bool:
	if data.is_empty(): return false
	data.rng=str(rng.state)
	var p=path(slot)
	var f=FileAccess.open(p+".tmp",FileAccess.WRITE)
	if f==null: return false
	f.store_string(JSON.stringify(data))
	f.close()
	var absolute=ProjectSettings.globalize_path(p)
	if FileAccess.file_exists(p):
		if FileAccess.file_exists(p+".bak"): DirAccess.remove_absolute(absolute+".bak")
		if DirAccess.rename_absolute(absolute,absolute+".bak")!=OK: return false
	if DirAccess.rename_absolute(absolute+".tmp",absolute)!=OK:
		if FileAccess.file_exists(p+".bak"): DirAccess.rename_absolute(absolute+".bak",absolute)
		return false
	return true

func stats()->Dictionary:
	var s={}
	for k in KEYS: s[k]=0
	return s

func new_player(handle:String,role:int,base:int,age:int,team:int)->Dictionary:
	var ratings={}
	for k in COMMON+SPECIAL[role]:
		ratings[k]=clampi(base+rng.randi_range(-8,8),35,99)
	return {"id":data.players.size(),"name":handle,"role":role,"ratings":ratings,"age":age,"team":team,
		"potential":clampi(base+rng.randi_range(10,25),65,99),"champion":C.preferred(role,handle),
		"trainer":TRAITS[rng.randi_range(0,2)],"stats":stats()}

func create(n:int,handle:String,role:int,region:String,origins:bool)->String:
	if not read_slot(n).is_empty(): return "Choose an empty save slot."
	handle=handle.strip_edges()
	if handle.is_empty() or handle.length()>16: return "Enter a nickname of 1–16 characters."
	if role<0 or role>=5 or region not in REGIONS: return "Choose a role and region."
	var rows=JSON.parse_string(FileAccess.get_file_as_string("res://rosters.json"))
	if not rows is Array: return "Roster database unavailable."
	for row in rows:
		for name in row.roster:
			if str(name).to_lower()==handle.to_lower(): return "That nickname is already taken."
	slot=n
	data={"version":1,"year":2026,"week":0,"stage":"Regional","players":[],"teams":[],"role":role,"region":region,
		"club":-1,"salary":0,"years":0,"reputation":10 if origins else 30,"cash":2500,"earnings":0,"fans":0,
		"energy":100,"morale":75,"focus":"Auto","style":0,"agent":false,"origins":origins,"origin_weeks":0,
		"history":[],"news":[],"offers":[],"pending":{},"schedule":[],"playoff":[],"trophies":[],"season_stats":stats(),"archive":[],"mastery":{},"trust":50,"rank_points":0,"retired":false,"assets":[]}
	var own=new_player(handle,role,58 if origins else 72,17,-1)
	own.erase("potential")
	data.players.append(own)
	for row in rows:
		var team={"name":row.name,"tag":row.tag,"region":row.region,"roster":[],"wins":0,"losses":0}
		for r in range(5):
			var base=int(row.base)
			if str(row.roster[r]).begins_with("Vacant"): base=59
			if str(row.roster[r]) in ["Chovy","Faker","Keria","Ruler","Bin","Knight","Zeus","Caps","Viper","Canyon","Gumayusi"]: base+=4
			var p=new_player(str(row.roster[r]),r,base,rng.randi_range(20,27),data.teams.size())
			team.roster.append(p.id)
			data.players.append(p)
		data.teams.append(team)
	migrate_development(false)
	migrate_champion_pool(false)
	build_schedule()
	if not origins: make_offers()
	add_news("Your career begins.")
	return "" if save() else "Unable to write the save."

func me()->Dictionary:
	return data.players[0]

func overall(p:Dictionary)->int:
	var total=0.0
	var weights=0.0
	for k in COMMON+SPECIAL[int(p.role)]:
		var w=1.35 if k in SPECIAL[int(p.role)] else 1.0
		total+=float(p.ratings[k])*w
		weights+=w
	return roundi(total/weights)

func club_name(id:int)->String:
	return "Unsigned" if id<0 else str(data.teams[id].name)

func add_news(s:String):
	data.news.push_front("%d / W%d • %s"%[int(data.year),int(data.week)+1,s])
	if data.news.size()>80: data.news.pop_back()

func make_offers():
	data.offers=[]
	if int(data.club)>=0 or bool(data.retired): return
	if bool(data.origins) and int(data.origin_weeks)<4: return
	var role=int(data.role)
	var options=[]
	for i in range(data.teams.size()):
		var t=data.teams[i]
		var rival=data.players[int(t.roster[role])]
		var edge=overall(me())-overall(rival)
		var score=edge+float(data.reputation)*0.25+(9 if t.region==data.region else 0)+rng.randf_range(-6,6)
		options.append({"team":i,"score":score,"starter":edge>=-5,"salary":maxi(18000,roundi(pow(overall(me()),2)*12+float(data.reputation)*1100+(15000 if data.agent else 0))),"years":1 if overall(me())<80 else 2})
	options.sort_custom(func(a,b): return a.score>b.score)
	for offer in options.slice(0,5): data.offers.append(offer)

func sign_offer(index:int):
	if int(data.club)>=0 or not data.pending.is_empty() or index<0 or index>=data.offers.size(): return
	var o=data.offers[index]
	data.club=int(o.team)
	me().team=int(o.team)
	data.salary=int(o.salary)
	data.years=int(o.years)
	data.trust=64 if o.starter else 42
	data.cohesion=50
	data.offers=[]
	add_news("Signed for %s on $%d per year."%[club_name(int(data.club)),int(data.salary)])
	save()

func selected()->bool:
	if int(data.club)<0: return false
	var rival=data.players[int(data.teams[int(data.club)].roster[int(data.role)])]
	return overall(me())+float(data.trust-50)*0.26+float(data.morale-70)*0.08+float(data.cohesion-50)*.07>=overall(rival)-4

func set_focus(k:String):
	if k=="Auto" or me().ratings.has(k):
		data.focus=k
		save()

func migrate_development(legacy:bool=true):
	if data.has("development_v2"): return
	me().erase("potential")
	data.development_v2=true
	data.training_xp={}
	data.cohesion=50
	data.training_multiplier=1.0
	data.training_boost_weeks=0
	data.development_weeks=0
	data.career_event={}
	data.last_event=""
	data.last_training=""
	data.event_log=[]
	data.recovery_points=mini(16,maxi(0,(int(me().age)-17)*4)) if legacy and overall(me())<80 else 0
	if legacy: save()

func recover_development()->bool:
	var points=int(data.get("recovery_points",0))
	if points<=0 or not data.pending.is_empty(): return false
	var before=overall(me())
	for k in me().ratings:
		me().ratings[k]=mini(100,int(me().ratings[k])+points)
	data.recovery_points=0
	add_news("Legacy development recovery: OVR %d → %d."%[before,overall(me())])
	save()
	return true

func train():
	if data.retired: return
	var p=me()
	var before=overall(p)
	var total_gain=0
	var factor:float=1.2 if p.trainer==TRAITS[0] else (.82 if p.trainer==TRAITS[2] else 1.0)
	factor*=clampf(float(data.energy)/85.0,.62,1.08)
	factor*=float(data.training_multiplier)
	if int(p.age)>28: factor*=.85
	var focus=str(data.focus)
	for k in p.ratings:
		var level=int(p.ratings[k])
		if level>=100: continue
		# Fractional progress carries over; even a bad trainer develops every skill.
		var speed:float=.62 if level<70 else (.46 if level<85 else (.31 if level<95 else .19))
		if focus==k: speed*=2.0
		elif focus=="Auto" and k in SPECIAL[int(p.role)]: speed*=1.13
		var progress:float=float(data.training_xp.get(k,0.0))+speed*factor*rng.randf_range(.85,1.15)
		var gain:int=mini(100-level,int(floor(progress)))
		p.ratings[k]=level+gain
		data.training_xp[k]=progress-gain if level+gain<100 else 0.0
		total_gain+=gain
	if int(data.training_boost_weeks)>0:
		data.training_boost_weeks=int(data.training_boost_weeks)-1
		if int(data.training_boost_weeks)==0: data.training_multiplier=1.0
	if int(data.club)>=0: data.trust=mini(100,int(data.trust)+1)
	data.last_training="Training: +%d attribute points · OVR %d → %d"%[total_gain,before,overall(p)]
	if total_gain>0: add_news(data.last_training)

func event_pending()->bool:
	return not data.get("career_event",{}).is_empty()

func queue_career_event():
	if event_pending() or data.retired: return
	var pool:Array=Events.CLUB if int(data.club)>=0 else Events.FREE
	var options:Array=[]
	for event in pool:
		if event.title!=str(data.last_event): options.append(event)
	data.career_event=options[rng.randi_range(0,options.size()-1)].duplicate(true)

func resolve_career_event(index:int)->bool:
	if not event_pending() or not data.pending.is_empty(): return false
	var event:Dictionary=data.career_event
	if index<0 or index>=event.choices.size(): return false
	var choice:Array=event.choices[index]
	data.training_multiplier=float(choice[2])
	data.training_boost_weeks=2
	if int(data.club)>=0:
		data.trust=clampi(int(data.trust)+int(choice[3]),0,100)
		data.cohesion=clampi(int(data.cohesion)+int(choice[4]),0,100)
	data.energy=clampi(int(data.energy)+int(choice[5]),0,100)
	data.morale=clampi(int(data.morale)+int(choice[6]),0,100)
	# Event practice bonuses now contribute ranked points, never extra solo queue games.
	data.rank_points=int(data.rank_points)+int(choice[7])*5
	data.last_event=event.title
	data.event_log.push_front({"year":data.year,"week":data.week,"title":event.title,"choice":choice[0],"effects":choice[1]})
	if data.event_log.size()>100: data.event_log.pop_back()
	data.career_event={}
	add_news(event.title+": "+str(choice[0])+" — "+str(choice[1]))
	return save()

# The personal pool is a persistent subset, not the role's entire champion catalogue.
func pool_capacity()->int:
	return clampi(int(float(me().ratings["Champion Pool"])/10.0),2,10)

func personal_pool()->Array:
	return data.get("personal_pool",[])

func next_pool_champion()->String:
	var choices:Array=[]
	for pick in C.pools[int(data.role)]:
		if pick not in personal_pool(): choices.append(pick)
	if choices.is_empty(): return ""
	# Prefer a different archetype if there is one, for draft versatility.
	var represented:Array=[]
	for pick in personal_pool():
		var kind:int=C.style_id(int(data.role),str(pick))
		if kind not in represented: represented.append(kind)
	var varied:Array=[]
	for pick in choices:
		if C.style_id(int(data.role),str(pick)) not in represented: varied.append(pick)
	if not varied.is_empty(): choices=varied
	return str(choices[rng.randi_range(0,choices.size()-1)])

func migrate_champion_pool(legacy:bool=true):
	if data.has("personal_pool"): return
	var old:Dictionary=data.mastery.duplicate(true)
	var preferred:String=str(me().champion)
	if preferred not in C.pools[int(data.role)]: preferred=str(C.pools[int(data.role)][0])
	data.personal_pool=[preferred]
	data.mastery={}
	# Keep existing progress on the retained champions; seed the starting pair.
	data.mastery[preferred]=100 if not legacy else maxi(100,int(old.get(preferred,0)))
	var ranked:Array=[]
	if legacy:
		for pick in old:
			if pick!=preferred and pick in C.pools[int(data.role)] and int(old[pick])>0: ranked.append(pick)
		ranked.sort_custom(func(a,b): return int(old[a])>int(old[b]) if int(old[a])!=int(old[b]) else str(a)<str(b))
	for pick in ranked:
		if personal_pool().size()>=pool_capacity(): break
		data.personal_pool.append(pick)
		data.mastery[pick]=clampi(int(old[pick]),0,100)
	if personal_pool().size()==1:
		var second:String=next_pool_champion()
		if not second.is_empty():
			data.personal_pool.append(second)
			data.mastery[second]=50
	elif int(data.mastery[data.personal_pool[1]])<50:
		data.mastery[data.personal_pool[1]]=50
	me().champion=preferred
	data.soloq_last_week=-1
	data.soloq_total=0
	data.soloq_wins=0
	data.soloq_last={}
	if legacy:
		add_news("Personal champion pool introduced: %d / %d champions retained."%[personal_pool().size(),pool_capacity()])
		save()

func set_preferred_champion(pick:String)->bool:
	if pick not in personal_pool() or not data.pending.is_empty() or event_pending(): return false
	me().champion=pick
	return save()

# Exactly one batch per completed career week, regardless of reloads or rest.
func weekly_solo_queue()->bool:
	var week_id:int=int(data.development_weeks)
	if data.retired or int(data.soloq_last_week)>=week_id: return false
	data.soloq_last_week=week_id
	var target:String=""
	for pick in personal_pool():
		if int(data.mastery.get(pick,0))<100:
			target=str(pick)
			break
	if target.is_empty() and personal_pool().size()<pool_capacity():
		target=next_pool_champion()
		if not target.is_empty():
			data.personal_pool.append(target)
			data.mastery[target]=0
	if target.is_empty(): target=str(me().champion)
	var initial:int=int(data.mastery.get(target,0))
	var wins:int=0
	for game in range(20):
		var mastery:int=int(data.mastery[target])
		var probability:float=clampf(.50+(overall(me())-70)*.007+(mastery-50)*.0015,.22,.80)
		var won:bool=rng.randf()<probability
		if won: wins+=1
		data.rank_points=maxi(0,int(data.rank_points)+(25 if won else -18))
		data.mastery[target]=mini(100,mastery+5)
	data.soloq_total=int(data.soloq_total)+20
	data.soloq_wins=int(data.soloq_wins)+wins
	data.reputation=mini(100,int(data.reputation)+(1 if wins>=12 else 0))
	data.energy=maxi(0,int(data.energy)-8)
	data.soloq_last={"champion":target,"games":20,"wins":wins,"before":initial,"after":int(data.mastery[target]),"year":data.year,"week":data.week}
	add_news("Solo queue: %d–%d on %s • Mastery %d → %d."%[wins,20-wins,target,initial,int(data.mastery[target])])
	return true

func rest():
	if not data.pending.is_empty() or event_pending() or data.retired: return
	data.energy=mini(100,int(data.energy)+12)
	data.morale=mini(100,int(data.morale)+2)
	save()

func build_schedule():
	var weeks=[]
	for region in REGIONS:
		var ids=[]
		for i in range(data.teams.size()):
			if data.teams[i].region==region: ids.append(i)
		if ids.size()%2==1: ids.append(-1)
		var count=ids.size()
		for round_index in range(count-1):
			for leg in range(2):
				var w=round_index+leg*(count-1)
				while weeks.size()<=w: weeks.append([])
				for i in range(count/2):
					var a=int(ids[i])
					var b=int(ids[count-1-i])
					if a>=0 and b>=0: weeks[w].append([a,b] if leg==0 else [b,a])
			var tail=ids.pop_back()
			ids.insert(1,tail)
	data.schedule=weeks
	data.week=0
	data.stage="Regional"
	data.playoff=[]
	for t in data.teams:
		t.wins=0
		t.losses=0

func standings(region:String)->Array:
	var ids=[]
	for i in range(data.teams.size()):
		if data.teams[i].region==region: ids.append(i)
	ids.sort_custom(func(a,b):
		var x=data.teams[int(a)]
		var y=data.teams[int(b)]
		var xp=float(x.wins)/maxi(1,int(x.wins)+int(x.losses))
		var yp=float(y.wins)/maxi(1,int(y.wins)+int(y.losses))
		return int(a)<int(b) if is_equal_approx(xp,yp) else xp>yp)
	return ids

func fixtures()->Array:
	if data.stage=="Offseason": return []
	if data.stage=="World playoffs": return data.playoff
	return data.schedule[int(data.week)]

func opponent()->int:
	if int(data.club)<0: return -1
	for pair in fixtures():
		if int(pair[0])==int(data.club): return int(pair[1])
		if int(pair[1])==int(data.club): return int(pair[0])
	return -1

func lineup(team:int,include_player:bool)->Array:
	var result=[]
	for raw in data.teams[team].roster: result.append(data.players[int(raw)].duplicate(true))
	if include_player and team==int(data.club):
		var p=me().duplicate(true)
		var penalty=roundi(maxf(0.0,65.0-float(data.energy))*0.20)
		for k in p.ratings: p.ratings[k]=clampi(int(p.ratings[k])-penalty,1,100)
		var buffs=[[],["Mechanics","Trading","Ganking"],["Decision Making","Consistency"],["Communication","Teamfighting","Warding","ADC Protection"]]
		for k in buffs[int(data.style)]:
			if p.ratings.has(k): p.ratings[k]=mini(100,int(p.ratings[k])+3)
		result[int(data.role)]=p
	if team==int(data.club):
		var cohesion_bonus:int=roundi((float(data.cohesion)-50.0)*.10)
		for unit in result:
			for key in ["Teamfighting","Communication","Decision Making"]:
				unit.ratings[key]=clampi(int(unit.ratings[key])+cohesion_bonus,1,100)
	return result

func play(a:int,b:int,watch:bool,own:bool)->Dictionary:
	var left=lineup(a,own)
	var right=lineup(b,own)
	var plans=[rng.randi_range(0,6),rng.randi_range(0,6)]
	var board=D.new([left,right],plans,[[],[]],rng.randi(),rng.randi_range(0,1))
	while not board.complete():
		var action=board.suggest()
		if action.is_empty(): return {}
		var side=board.side()
		var t=a if side==0 else b
		if own and t==int(data.club) and not board.is_ban() and int(action.role)==int(data.role):
			var candidates:Array=personal_pool().duplicate()
			candidates.sort_custom(func(x,y): return int(data.mastery[x])>int(data.mastery[y]) if int(data.mastery[x])!=int(data.mastery[y]) else str(x)<str(y))
			if board.legal(int(data.role),str(me().champion)) and me().champion in candidates:
				action.champion=me().champion
			else:
				for pick in candidates:
					if board.legal(int(data.role),str(pick)):
						action.champion=pick
						break
		if not board.lock(int(action.role),str(action.champion)): return {}
	for side in range(2):
		for role in range(5):
			board.lineups[side][role].champion=board.picks[side][role]
	if own:
		var player_lineup:Array=left if a==int(data.club) else right
		var personal:Dictionary=player_lineup[int(data.role)]
		var familiarity:int=int(data.mastery.get(str(personal.champion),0))
		# Drafting an unfamiliar emergency champion has a meaningful performance cost.
		var mastery_penalty:int=roundi((100.0-familiarity)*.18)
		for key in personal.ratings:
			if key!="Champion Pool": personal.ratings[key]=maxi(1,int(personal.ratings[key])-mastery_penalty)
	var seed_value:int=rng.randi()
	var r=M.play(left,right,plans[0],plans[1],seed_value,watch)
	r.draft=board.moves
	if watch and own: r.replay_input={"left":left,"right":right,"plans":plans,"seed":str(seed_value)}
	return r

func prepare()->bool:
	if not data.pending.is_empty(): return true
	var opp=opponent()
	if event_pending() or opp<0 or not selected(): return false
	var r=play(int(data.club),opp,true,true)
	if r.is_empty(): return false
	data.pending={"opponent":opp,"result":r,"decisions":{},"cursor":0}
	data.pending.input=r.replay_input
	data.pending.result.erase("replay_input")
	return save()

func match_event(minute:int)->Dictionary:
	if data.pending.is_empty() or not data.pending.has("input"): return {}
	if not Events.MATCH.has(minute) or data.pending.decisions.has(str(minute)): return {}
	return Events.MATCH[minute]

func match_checkpoint(index:int):
	if not data.pending.is_empty() and data.pending.has("input") and index>int(data.pending.get("cursor",0)):
		data.pending.cursor=index
		save()

func resolve_match_event(minute:int,choice:int)->bool:
	if match_event(minute).is_empty() or choice<0 or choice>2: return false
	if int(data.pending.get("cursor",0))!=minute: return false
	var source:Dictionary=data.pending.input
	var decisions:Dictionary=data.pending.decisions.duplicate(true)
	decisions[str(minute)]=choice
	var old:Dictionary=data.pending.result
	var replay=M.play(source.left,source.right,int(source.plans[0]),int(source.plans[1]),int(str(source.seed)),true,decisions,int(data.role))
	# Existing minutes must remain exactly as shown; choices only affect future play.
	if replay.timeline.size()<=minute or old.timeline.size()<=minute: return false
	for i in range(minute+1):
		if JSON.stringify(replay.timeline[i], "", true)!=JSON.stringify(old.timeline[i], "", true): return false
	replay.draft=old.draft
	data.pending.result=replay
	data.pending.decisions=decisions
	return save()

func add_stats(s:Dictionary,p:Dictionary):
	s.games=int(s.games)+1
	for k in KEYS:
		if k!="games": s[k]=int(s[k])+int(p.get(k,0))

func record(a:int,b:int,r:Dictionary,own:bool)->int:
	var winner=a if int(r.winner)==0 else b
	var loser=b if winner==a else a
	if data.stage=="Regional":
		data.teams[winner].wins=int(data.teams[winner].wins)+1
		data.teams[loser].losses=int(data.teams[loser].losses)+1
	if own:
		var p=r.players[0][int(data.role)]
		add_stats(me().stats,p)
		add_stats(data.season_stats,p)
		var won=winner==a
		data.history.push_front({"year":data.year,"week":data.week,"stage":data.stage,"opponent":club_name(b),"win":won,"duration":r.duration,"player":p.duplicate(true),"score":r.kills,"club":club_name(a)})
		data.trust=clampi(int(data.trust)+(3 if won else -2),0,100)
		data.cohesion=clampi(int(data.cohesion)+(2 if won else -1),0,100)
		data.history.front().decisions=data.pending.get("decisions",{}).duplicate(true)
		data.reputation=clampi(int(data.reputation)+(2 if won else 0),0,100)
		data.fans=int(data.fans)+rng.randi_range(100,300)*(2 if won else 1)
		data.energy=maxi(0,int(data.energy)-15)
		# Professional fixtures do not expand the personal pool or bypass weekly mastery.
		add_news(("Victory" if won else "Defeat")+" vs "+club_name(b))
	return winner

func advance():
	if data.retired or data.stage=="Offseason" or (event_pending() and data.pending.is_empty()): return
	var opp=opponent()
	if opp>=0 and selected() and data.pending.is_empty():
		if not prepare(): return
	var winners=[]
	for pair in fixtures():
		var a=int(pair[0])
		var b=int(pair[1])
		var own=not data.pending.is_empty() and (a==int(data.club) or b==int(data.club))
		if own:
			winners.append(record(int(data.club),int(data.pending.opponent),data.pending.result,true))
		else:
			var r=play(a,b,false,false)
			if r.is_empty(): return
			winners.append(record(a,b,r,false))
	data.pending={}
	train()
	weekly_solo_queue()
	data.energy=mini(100,int(data.energy)+20)
	if int(data.club)>=0:
		var wage=roundi(float(data.salary)/52.0)
		data.cash=int(data.cash)+wage
		data.earnings=int(data.earnings)+wage
	else:
		data.origin_weeks=int(data.origin_weeks)+1
		if int(data.origin_weeks)%4==0: make_offers()
	data.week=int(data.week)+1
	data.development_weeks=int(data.development_weeks)+1
	if int(data.development_weeks)%2==0: queue_career_event()
	if data.stage=="Regional" and int(data.week)>=data.schedule.size():
		var qualified=[]
		var thirds=[]
		for region in REGIONS:
			var table=standings(region)
			qualified.append_array(table.slice(0,2))
			thirds.append(table[2])
		qualified.append_array(thirds.slice(0,4))
		data.stage="World playoffs"
		data.playoff=bracket(qualified)
	elif data.stage=="World playoffs":
		if winners.size()==1:
			if int(winners[0])==int(data.club):
				data.trophies.append({"year":data.year,"club":club_name(int(data.club))})
				data.cash=int(data.cash)+50000
				add_news("World champions!")
			data.stage="Offseason"
			data.playoff=[]
		else: data.playoff=bracket(winners)
	save()

func bracket(ids:Array)->Array:
	var p=[]
	for i in range(ids.size()/2): p.append([ids[i],ids[ids.size()-1-i]])
	return p

func new_season():
	if data.stage!="Offseason" or event_pending(): return
	data.archive.append({"year":data.year,"stats":data.season_stats.duplicate(true)})
	data.season_stats=stats()
	data.year=int(data.year)+1
	for p in data.players: p.age=int(p.age)+1
	if int(data.club)>=0:
		data.years=int(data.years)-1
		if int(data.years)<=0:
			data.club=-1
			me().team=-1
			data.salary=0
			make_offers()
	build_schedule()
	save()
