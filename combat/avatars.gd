extends Node3D

const Geo=preload("res://combat/sculpt.gd")
const Sequence=preload("res://combat/sequence.gd")
const Champions=preload("res://champions.gd")
const METAL=Color("#b1cce0")
const TRIM=Color("#ffce78")
const NIGHT=Color("#162138")
const DARK=Color("#0c1426")
const WHITE=Color("#fffcdd")
var torso:Node3D
var head:Node3D
var arms:Array=[]
var legs:Array=[]
var cloak:Node3D
var hand:Node3D
var role:int
var side:int
var style:int
var stagger:float=0.0
var height:float=1.0

func joint(parent:Node3D,at:Vector3)->Node3D:
	var pivot=Node3D.new()
	parent.add_child(pivot)
	pivot.position=at
	return pivot

func build(p:Dictionary,team:int):
	role=int(p.role)
	side=team
	style=Champions.style_id(role,p.champion)
	var seed_value:int=str(p.champion).hash()
	var sigil:Color=Sequence.PALETTE[Sequence.element(p)]
	var accent:Color=Color("#36c6ff") if not side else Color("#ff465d")
	var cloth:=accent.darkened(.42)
	var shell:=Color.from_hsv(float(seed_value%360)/360,.54,.5).lerp(sigil.darkened(.24),.32)
	var alloy:=METAL.lerp(sigil,.33)
	var width:float=[1.32,1.12,1.01,.92,.95,.94,1.0,.90][style]
	height=[1.12,1.02,1.0,1.0,1.07,1.02,.99,.96][style]
	stagger=(seed_value%234)*.07
	torso=joint(self,Vector3(0,.82,0))
	# Cloth tails, pauldrons, nested chest plates and the team sash.
	var vest=Geo.new()
	vest.join(Vector3(0,-.08,0),Vector3(0,.39,0),.186,.322*width,NIGHT,8,.75)
	vest.join(Vector3(0,.17,0),Vector3(0,.49,0),.226*width,.345*width,shell,8,.8)
	vest.join(Vector3(0,.48,0),Vector3(0,.56,0),.33*width,.18,alloy,8,.8)
	vest.join(Vector3(0,.015,0),Vector3(0,.1,0),.224,.217,TRIM,8,.86)
	vest.gem(Vector3(0,.34,.228),Vector3(.188,.225,.065),TRIM,4)
	vest.gem(Vector3(0,.345,.258),Vector3(.125,.155,.069),DARK,4)
	for k in [-1,1]:
		var shoulder:=Vector3(.32*width*k,.48,0)
		vest.body(shoulder,Vector3(.187*width,.154,.218),shell)
		vest.join(shoulder+Vector3.UP*.04,shoulder+Vector3.UP*.143,.216*width,.115*width,alloy,6,.86)
		vest.join(shoulder+Vector3.UP*.012,shoulder+Vector3.UP*.045,.2*width,.222*width,TRIM,6,.86)
		if style in [0,1,3]:
			vest.join(shoulder+Vector3.UP*.045,shoulder+Vector3(.21*k,.32,-.1),.124,0,TRIM,5)
		vest.tri(Vector3(0,.125,.23),Vector3(.213*k,.14,.15),Vector3(.253*k,-.255,.204),cloth)
		vest.join(Vector3(.22*k,.13,.15),Vector3(.25*k,-.251,.204),.019,.008,TRIM,5)
	vest.finish(torso)
	var lit=Geo.new()
	lit.gem(Vector3(0,.35,.313),Vector3(.074,.10,.045),sigil,4)
	lit.gem(Vector3(0,.055,.207),Vector3(.087,.054,.03),accent,4)
	lit.finish(torso,true)
	cloak=joint(torso,Vector3(0,.52,-.195))
	var mantle=Geo.new()
	for i in range(5):
		var x:float=float(i-2)*.141
		var y:float=-1.2 if style in [0,4,7] else -.83
		var hem:=Vector3(x*1.71,y+absf(x)*.73,-.348)
		var upper:=Vector3(x,0,0)
		var middle:=Vector3(x*1.24,-.47,-.116)
		mantle.quad(upper+Vector3.LEFT*.079,upper+Vector3.RIGHT*.079,middle+Vector3.RIGHT*.103,middle+Vector3.LEFT*.103,accent if i==2 else cloth)
		mantle.quad(middle+Vector3.LEFT*.103,middle+Vector3.RIGHT*.103,hem+Vector3(.135,.07,0),hem+Vector3(-.135,.07,0),accent if i%2==0 else cloth)
		mantle.tri(hem+Vector3(-.135,.07,0),hem+Vector3(.135,.07,0),hem+Vector3(0,-.09,-.03),TRIM)
	mantle.finish(cloak)
	head=joint(torso,Vector3(0,.744,0))
	var helm=Geo.new()
	helm.body(Vector3.ZERO,Vector3(.233,.26,.228),shell if style!=7 else alloy)
	helm.body(Vector3(0,-.029,.106),Vector3(.212,.146,.151),DARK)
	helm.join(Vector3(0,.065,.016),Vector3(0,.109,.016),.256,.246,TRIM,8,1.08)
	helm.gem(Vector3(0,.096,.254),Vector3(.062,.103,.057),sigil,4)
	var eyes:=Geo.new()
	for k in [-1,1]:
		eyes.join(Vector3(k*.016,-.025,.263),Vector3(k*.186,.015,.22),.028,.015,Color.WHITE.lerp(sigil,.34),6)
		helm.gem(Vector3(.21*k,-.01,0),Vector3(.061,.213,.13),alloy,5)
		match style:
			0,1:
				helm.join(Vector3(.187*k,.059,0),Vector3(.347*k,.195,-.042),.1,.07,TRIM,6)
				helm.join(Vector3(.347*k,.195,-.042),Vector3(.336*k,.439,-.122),.072,0,WHITE,6)
			2,3,6:
				helm.join(Vector3(0,.216,-.04),Vector3(.13*k,.32,-.41),.131,.064,accent,6)
				helm.join(Vector3(.13*k,.32,-.41),Vector3(.17*k,.05,-.76),.066,0,cloth,6)
				helm.join(Vector3(.184*k,.104,-.03),Vector3(.25*k,.19,-.37),.066,0,TRIM,5)
			4,7:
				helm.join(Vector3(.17*k,.019,-.05),Vector3(.385*k,.395,-.21),.106,0,TRIM,5)
				eyes.gem(Vector3(.294*k,.253,-.11),Vector3(.048,.128,.045),sigil,4)
			_:
				helm.join(Vector3(.18*k,.057,0),Vector3(.382*k,.157,-.4),.077,0,alloy)
	if style==4:
		helm.join(Vector3(0,.165,-.025),Vector3(0,.471,-.154),.214,0,cloth,6)
	if style==5: helm.join(Vector3(0,.08,0),Vector3(0,.15,0),.394,.25,shell,8)
	helm.finish(head)
	eyes.finish(head,true)
	for k in [-1,1]:
		var leg=joint(self,Vector3(.137*k,.821,.095*k))
		legs.append(leg)
		var boot=Geo.new()
		boot.join(Vector3.ZERO,Vector3(.053*k,-.379,.052),.128,.099,NIGHT,7)
		boot.join(Vector3(.053*k,-.36,.052),Vector3(.077*k,-.724,-.007),.124,.093,shell)
		boot.join(Vector3(.053*k,-.384,.056),Vector3(.055*k,-.445,.04),.13,.124,TRIM)
		boot.gem(Vector3(.054*k,-.4,.15),Vector3(.109,.13,.05),alloy,5)
		boot.body(Vector3(.078*k,-.723,.054),Vector3(.122,.091,.206),NIGHT)
		boot.finish(leg)
		var arm=joint(torso,Vector3(.388*k*width,.42,.004))
		arms.append(arm)
		var glove=Geo.new()
		glove.join(Vector3.ZERO,Vector3(.045*k,-.29,.078),.113,.086,DARK)
		glove.join(Vector3(.045*k,-.29,.078),Vector3(.018*k,-.412,.327),.123,.091,alloy)
		glove.join(Vector3(.024*k,-.39,.288),Vector3(.018*k,-.417,.329),.115,.104,TRIM)
		glove.body(Vector3(.014*k,-.455,.384),Vector3(.09,.108,.122),NIGHT)
		glove.finish(arm)
		if k==1:
			hand=joint(arm,Vector3(.014*k,-.43,.414))
			# The focus floats above the gauntlet and lights up as a cast starts.
			var focus=Geo.new()
			focus.gem(Vector3(0,.168,.036),Vector3(.107,.18,.1),sigil,5)
			focus.gem(Vector3(0,.178,.095),Vector3(.068,.107,.079),WHITE,5)
			focus.finish(hand,true)
		if k==-1 and style==0:
			var ward=Geo.new()
			ward.gem(Vector3(-.06,-.31,.452),Vector3(.309,.454,.113),TRIM,6)
			ward.gem(Vector3(-.06,-.31,.505),Vector3(.266,.395,.116),cloth,6)
			ward.gem(Vector3(-.06,-.31,.56),Vector3(.133,.216,.13),accent,4)
			ward.finish(arm)
	armament(seed_value,sigil,shell,alloy)
	scale=Vector3.ONE*height

func pose(t:float,action:float,stride:float,hit:float,down:float):
	var phase:=t*3.4+stagger
	torso.position.y=.82+.025*sin(phase)+.055*action-.096*hit
	torso.rotation=Vector3(.072+.17*action-.36*hit,-.45*action,.06*sin(phase*.64))
	head.rotation=Vector3(.052*sin(phase*1.4)-.15*action,.26*action,.04*sin(phase))
	cloak.rotation.x=.07*sin(phase*1.35)+.3*stride+.21*action
	legs[0].rotation.x=-stride*.67*sin(t*16.0)
	legs[1].rotation.x=-legs[0].rotation.x
	arms[0].rotation.x=-.14+.16*sin(phase)+.37*action
	arms[1].rotation.x=-.24-.12*sin(phase)-1.01*action
	arms[1].rotation.z=.15+.27*action
	hand.rotation.y=phase
	hand.scale=Vector3.ONE*(1.0+action*.79)
	rotation.x=-minf(1,down*1.76)*1.32
	scale=Vector3.ONE*height*maxf(.001,1.0-smoothstep(.35,1.13,down))
	visible=down<1.13

# Each archetype carries a real, articulated mesh weapon. Champion hash changes
# the silhouette, inlays, blade length and ornamental crest within the archetype.
func armament(seed_value:int,sigil:Color,shell:Color,alloy:Color):
	var grip=joint(arms[1],Vector3(.022,-.45,.42))
	var g=Geo.new()
	var flare=Geo.new()
	var length:float=1.0+float(absi(seed_value)%29)*.013
	var dark=Color("#182536")
	match style:
		0:
			g.join(Vector3(0,-.17,0),Vector3(0,.84*length,0),.074,.095,alloy,16)
			g.body(Vector3(0,.74*length,0),Vector3(.29,.26,.23),shell,12)
			for i in range(8):
				var t:float=TAU*i/8
				g.join(Vector3(.19*cos(t),.76*length,.19*sin(t)),Vector3(.4*cos(t),.76*length,.4*sin(t)),.1,0,TRIM,7)
			flare.gem(Vector3(0,.95*length,0),Vector3(.12,.19,.12),sigil,8)
		1:
			g.join(Vector3(0,-.22,0),Vector3(0,1.04*length,0),.054,.058,dark,16)
			for sign in [-1,1]:
				var s:float=float(sign)
				g.gem(Vector3(.24*s,.83*length,0),Vector3(.32,.33,.11),alloy,6)
				g.join(Vector3(.12*s,.81*length,0),Vector3(.56*s,.96*length,0),.1,0,TRIM,6)
			flare.gem(Vector3(0,.85*length,.13),Vector3(.075,.13,.04),sigil,6)
		2,3:
			var blade:float=(1.03 if style==2 else .65)*length
			g.join(Vector3(0,-.15,0),Vector3(0,.16,0),.065,.065,dark,16)
			g.join(Vector3(-.25,.14,0),Vector3(.25,.14,0),.042,.042,TRIM,10)
			g.gem(Vector3(0,.14+blade*.42,0),Vector3(.125,blade*.6,.035),alloy,4)
			flare.gem(Vector3(0,.14+blade*.40,.039),Vector3(.025,blade*.45,.011),sigil,4)
		4,7:
			g.join(Vector3(0,-.33,0),Vector3(0,1.27*length,0),.052,.044,dark,16)
			for i in range(6):
				var t:float=TAU*i/6
				var a=Vector3(.1*cos(t),1.08*length,.1*sin(t))
				var b=Vector3(.27*cos(t),1.4*length,.27*sin(t))
				g.join(a,b,.055,.024,TRIM,8)
				g.join(b,Vector3(.09*cos(t),1.63*length,.09*sin(t)),.025,0,alloy,8)
			flare.body(Vector3(0,1.39*length,0),Vector3(.17,.21,.17),sigil,12)
		5:
			var prev=Vector3(0,-.62*length,0)
			for i in range(1,17):
				var t:float=float(i)/16
				var p=Vector3(.44*sin(PI*t),(-.62+1.24*t)*length,0)
				g.join(prev,p,.045,.045,TRIM,10)
				prev=p
			g.join(Vector3(0,-.62*length,0),Vector3(0,.62*length,0),.008,.008,alloy,6)
			g.join(Vector3(.45,0,0),Vector3(.45,0,.8),.025,.012,dark,10)
			flare.gem(Vector3(.45,0,.82),Vector3(.045,.045,.17),sigil,5)
		6:
			g.body(Vector3(.0,.09,.19),Vector3(.135,.145,.32),shell,10)
			g.join(Vector3(0,.11,.25),Vector3(0,.11,.96*length),.105,.075,alloy,16)
			g.join(Vector3(0,.11,.83*length),Vector3(0,.11,1.02*length),.135,.135,dark,16)
			g.join(Vector3(0,.15,.13),Vector3(0,.37,.13),.04,.04,TRIM,10)
			flare.body(Vector3(0,.11,1.03*length),Vector3(.065,.065,.028),sigil,10)
	g.finish(grip)
	flare.finish(grip,true)
	var details=Geo.new()
	for side_sign in [-1,1]:
		var s:float=float(side_sign)
		for i in range(5):
			details.gem(Vector3(s*(.055+i*.037),.40-.044*i,.273),Vector3(.024,.024,.024),TRIM,6)
		for i in range(3):
			details.join(Vector3(s*.23,.21-i*.054,.14),Vector3(s*.12,.16-i*.054,.25),.014,.014,alloy,7)
	details.finish(torso)
