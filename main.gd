extends Control
const S=preload("res://ui/skin.gd")
const C=preload("res://champions.gd")
var root:VBoxContainer
var body:VBoxContainer
var chosen_slot=1
var nickname:LineEdit
var role_pick:OptionButton
var region_pick:OptionButton
var mode_pick:OptionButton
var status:Label

func _ready():
	theme=S.game_theme()
	if Career.data.is_empty(): saves()
	else: show_page("Home")

func clear():
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var bg=ColorRect.new()
	bg.color=S.INK
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,20)
	root=VBoxContainer.new()
	root.add_theme_constant_override("separation",10)
	margin.add_child(root)
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",8)
	scroll.add_child(body)

func line(parent:Node,t:String,pt:int=20,shade:Color=S.TEXT)->Label:
	var l=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",shade)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func button(parent:Node,t:String,fn:Callable,primary:bool=false)->Button:
	var b=Button.new()
	b.text=t
	b.custom_minimum_size.y=46
	b.pressed.connect(fn)
	parent.add_child(b)
	S.action(b,"",primary)
	return b

func row(parent:Node)->HBoxContainer:
	var h=HBoxContainer.new()
	h.add_theme_constant_override("separation",8)
	parent.add_child(h)
	return h

func options(parent:Node,values:Array,current:int=0)->OptionButton:
	var p=OptionButton.new()
	for v in values: p.add_item(str(v))
	p.select(current)
	p.custom_minimum_size.y=48
	parent.add_child(p)
	return p

func heading(t:String):
	line(body,t,28,S.GOLD)

func saves():
	clear()
	line(body,"L O L   C A R E E R",44,S.GOLD)
	line(body,"The career is yours. The team is not.",22,S.MUTED)
	for n in range(1,6):
		var v=Career.read_slot(n)
		var title="Slot %d • New career"%n
		if not v.is_empty(): title="Slot %d • %s / %s / %d"%[n,v.players[0].name, Career.ROLES[int(v.role)],int(v.year)]
		button(body,title,open_slot.bind(n),not v.is_empty())

func open_slot(n:int):
	chosen_slot=n
	if Career.load_slot(n): show_page("Home")
	else: creator()

func creator():
	clear()
	heading("Create your player")
	line(body,"Nickname")
	nickname=LineEdit.new()
	nickname.placeholder_text="Your competitive handle"
	nickname.max_length=16
	nickname.custom_minimum_size.y=48
	body.add_child(nickname)
	line(body,"Position")
	role_pick=options(body,Career.ROLES)
	line(body,"Home region")
	region_pick=options(body,Career.REGIONS)
	line(body,"Starting mode")
	mode_pick=options(body,["Pro career — immediate offers","Origins — amateur solo queue"])
	status=line(body,"",18,S.RED)
	button(body,"Begin career",create,true)
	button(body,"Back",saves)

func create():
	var error=Career.create(chosen_slot,nickname.text,role_pick.selected,Career.REGIONS[region_pick.selected],mode_pick.selected==1)
	if error.is_empty(): show_page("Home")
	else: status.text=error

func show_page(p:String):
	clear()
	var d=Career.data
	var player=Career.me()
	var header=row(root)
	root.move_child(header,0)
	line(header,"%s  /  %s  /  OVR %d"%[player.name,Career.ROLES[int(d.role)],Career.overall(player)],27,S.GOLD).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(header,"Save slots",saves)
	var nav=row(root)
	root.move_child(nav,1)
	for title in ["Home","Training","Contracts","Champion pool","Standings","Stats","Life"]:
		var b=button(nav,title,show_page.bind(title),title==p)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if not d.pending.is_empty():
		heading("A match is in progress")
		button(body,"Resume 3D match",watch,true)
		button(body,"Instant result",advance)
		return
	if Career.event_pending():
		career_event()
		return
	match p:
		"Home": home()
		"Training": training()
		"Contracts": contracts()
		"Champion pool": champions()
		"Standings": standings()
		"Stats": statistics()
		"Life": life()

func home():
	var d=Career.data
	heading("%d  /  WEEK %d  /  %s"%[int(d.year),int(d.week)+1,d.stage])
	line(body,"%s   ·   Age %d   ·   %s"%[Career.club_name(int(d.club)),int(Career.me().age),"Starter" if Career.selected() else ("Reserve" if int(d.club)>=0 else "Free agent")],24)
	line(body,"Energy %d    Reputation %d    Coach trust %d    Cohesion %d    Fans %d"%[int(d.energy),int(d.reputation),int(d.trust),int(d.cohesion),int(d.fans)],20,S.MUTED)
	var opp=Career.opponent()
	if opp>=0:
		heading("Next match  /  "+Career.club_name(opp))
		if Career.selected():
			var h=row(body)
			button(h,"Watch full 3D match",watch,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
			button(h,"Instant result",advance).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		else:
			line(body,"The coach has selected the incumbent. Improve your skills and trust.")
			button(body,"Simulate week",advance,true)
	elif d.stage=="Offseason":
		button(body,"Begin next season",next_season,true)
	else:
		button(body,"Advance week",advance,true)
	var h=row(body)
	line(h,"Solo queue: automatic · 20 games/week",19,S.MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(h,"Rest (+ energy)",rest).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if int(d.club)<0:
		button(body,"Review contract offers (%d)"%d.offers.size(),show_page.bind("Contracts"))
	if d.stage=="Regional" and int(d.club)>=0:
		heading("Upcoming month")
		for week in range(int(d.week),mini(int(d.week)+4,d.schedule.size())):
			var opponent=-1
			for pair in d.schedule[week]:
				if int(pair[0])==int(d.club): opponent=int(pair[1])
				elif int(pair[1])==int(d.club): opponent=int(pair[0])
			line(body,"W%02d   %s"%[week+1,"Bye" if opponent<0 else Career.club_name(opponent)],19,S.MUTED)
	heading("News")
	for item in d.news.slice(0,8): line(body,item,18,S.MUTED)

func watch():
	if Career.prepare(): get_tree().change_scene_to_file("res://Match.tscn")

func advance():
	Career.advance()
	show_page("Home")

func next_season():
	Career.new_season()
	show_page("Home")

func rest():
	Career.rest()
	show_page("Home")

func training():
	var p=Career.me()
	heading("Development  /  All attributes can reach 100")
	line(body,str(Career.data.last_training),19,S.GOLD)
	line(body,"Training intensity: %d%%  ·  Team cohesion %d"%[roundi(float(Career.data.training_multiplier)*100),int(Career.data.cohesion)],19,S.MUTED)
	if int(Career.data.recovery_points)>0:
		line(body,"Your save used the old training system. Optional one-time recovery: +%d to each attribute, capped at 100."%int(Career.data.recovery_points),20,S.GOLD)
		button(body,"Apply legacy development recovery",recovery,true)
	line(body,p.trainer+"  ·  Weekly automatic training",19,S.MUTED)
	var names=["Auto"]+Career.COMMON+Career.SPECIAL[int(p.role)]
	var focus=options(body,names,maxi(0,names.find(Career.data.focus)))
	focus.item_selected.connect(func(i): Career.set_focus(names[i]))
	for k in Career.COMMON+Career.SPECIAL[int(p.role)]:
		var h=row(body)
		line(h,k,19).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var bar=ProgressBar.new()
		bar.max_value=100
		bar.value=p.ratings[k]
		bar.show_percentage=false
		bar.custom_minimum_size=Vector2(280,24)
		h.add_child(bar)
		line(h,"%d"%int(p.ratings[k]),19,S.GOLD)
	heading("Personal playstyle")
	var style=options(body,["Balanced","Aggressive","Controlled","Team-first"],int(Career.data.style))
	style.item_selected.connect(func(i): Career.data.style=i; Career.save())

func recovery():
	Career.recover_development()
	show_page("Training")

func career_event():
	var event:Dictionary=Career.data.career_event
	heading("CAREER EVENT  /  "+str(event.title))
	line(body,str(event.body),24)
	line(body,"Your decision affects the next two weeks. Choose one:",19,S.MUTED)
	for i in range(event.choices.size()):
		var choice:Array=event.choices[i]
		button(body,str(choice[0]),choose_event.bind(i),i==0)
		line(body,str(choice[1]),19,S.MUTED)

func choose_event(i:int):
	Career.resolve_career_event(i)
	show_page("Home")

func contracts():
	var d=Career.data
	heading("Contract market")
	if int(d.club)>=0:
		line(body,Career.club_name(int(d.club)),31,S.GOLD)
		line(body,"$%d / year  ·  %d season(s) left"%[int(d.salary),int(d.years)])
		var rival=d.players[int(d.teams[int(d.club)].roster[int(d.role)])]
		line(body,"Position rival: %s  ·  OVR %d"%[rival.name,Career.overall(rival)])
		line(body,"Selection: "+("Starting five" if Career.selected() else "Reserve"))
	else:
		if d.offers.is_empty(): line(body,"No offers yet. Advance weeks, train and play solo queue.")
		for i in range(d.offers.size()):
			var o=d.offers[i]
			var t=d.teams[int(o.team)]
			button(body,"%s  /  %s  /  $%d per year  /  %d yr  /  %s"%[t.name,t.region,int(o.salary),int(o.years),"Starter prospect" if o.starter else "Reserve prospect"],sign_offer.bind(i))
	button(body,"Hire agent" if not d.agent else "Dismiss agent",agent)

func sign_offer(i:int):
	Career.sign_offer(i)
	show_page("Contracts")

func agent():
	Career.data.agent=not Career.data.agent
	if int(Career.data.club)<0: Career.make_offers()
	Career.save()
	show_page("Contracts")

func champions():
	var d=Career.data
	var p=Career.me()
	heading("Personal champion pool  /  %d of %d slots"%[Career.personal_pool().size(),Career.pool_capacity()])
	line(body,"Champion Pool attribute: %d  ·  Maximum 10 champions"%int(p.ratings["Champion Pool"]),19,S.MUTED)
	line(body,"20 solo queue games automatically each completed week. One champion is mastered per week until your pool is full.",19,S.MUTED)
	line(body,"Ranked points %d  ·  Career solo queue %d games (%d wins)"%[int(d.rank_points),int(d.soloq_total),int(d.soloq_wins)],19)
	if not d.soloq_last.is_empty():
		var last:Dictionary=d.soloq_last
		line(body,"Last week: %s  ·  %d–%d  ·  Mastery %d → %d"%[last.champion,int(last.wins),20-int(last.wins),int(last.before),int(last.after)],19,S.GOLD)
	for pick in Career.personal_pool():
		var mastery:int=int(d.mastery[pick])
		button(body,"%s  ·  %s  ·  %s%s"%[pick,C.style(int(p.role),pick),"MASTERED" if mastery==100 else "Mastery %d%%"%mastery,"  /  Preferred" if pick==p.champion else ""],prefer.bind(pick),pick==p.champion)
		var bar=ProgressBar.new()
		bar.max_value=100
		bar.value=mastery
		bar.show_percentage=false
		bar.custom_minimum_size.y=12
		body.add_child(bar)
	if Career.personal_pool().size()<Career.pool_capacity():
		line(body,"New role-appropriate champions are added automatically once your existing pool is mastered.",18,S.MUTED)
	line(body,"Drafts prioritize your preferred champion, then your practiced alternatives. If all are unavailable, an emergency pick carries a performance penalty and is not added to your pool.",18,S.MUTED)

func prefer(pick:String):
	Career.set_preferred_champion(pick)
	show_page("Champion pool")

func standings():
	var d=Career.data
	heading("Regional standings")
	for region in Career.REGIONS:
		line(body,region,24,S.GOLD)
		var place=0
		for id in Career.standings(region):
			place+=1
			var t=d.teams[int(id)]
			line(body,"%02d   %s   ·   %d–%d%s"%[place,t.name,int(t.wins),int(t.losses),"  /  YOUR TEAM" if int(id)==int(d.club) else ""],19)

func statistics():
	var d=Career.data
	heading("Personal statistics")
	line(body,"S = season     L = lifetime",18,S.MUTED)
	for k in Career.KEYS:
		line(body,"%s     S: %d     L: %d"%[k.capitalize(),int(d.season_stats[k]),int(Career.me().stats[k])])
	heading("World titles: %d"%d.trophies.size())
	heading("Recent games")
	for r in d.history.slice(0,30):
		var p=r.player
		line(body,"%d W%d  ·  %s  ·  %s  ·  %s  ·  %d/%d/%d  ·  %d CS"%[int(r.year),int(r.week)+1,"W" if r.win else "L",r.opponent,p.champion,int(p.kills),int(p.deaths),int(p.assists),int(p.cs)],19,S.MUTED)

func life():
	var d=Career.data
	heading("Life outside the Rift")
	line(body,"Balance  $%d  ·  Career earnings  $%d"%[int(d.cash),int(d.earnings)],25,S.GOLD)
	for offer in [["Gaming setup",3000],["Sports car",95000],["Apartment",250000],["Luxury villa",1500000]]:
		var owned=offer[0] in d.assets
		var b=button(body,"%s  ·  %s"%[offer[0],"Owned" if owned else "$%d"%int(offer[1])],purchase.bind(offer[0],int(offer[1])))
		b.disabled=owned or int(d.cash)<int(offer[1])

func purchase(item:String,cost:int):
	var d=Career.data
	if item in d.assets or int(d.cash)<cost: return
	d.assets.append(item)
	d.cash=int(d.cash)-cost
	Career.save()
	show_page("Life")
