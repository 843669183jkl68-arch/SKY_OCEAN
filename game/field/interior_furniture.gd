extends "res://field/interior.gd"
## One group per investigation point. Smaller details (e.g. hinges and
## book spines) share a mesh and collision bound with the part they rest on.
var _parts := {}


func furnish(root: Node3D, id: String, mat: ShaderMaterial) -> Array[MeshInstance3D]:
	_parts.clear()
	_build_item(id)
	var results: Array[MeshInstance3D] = []
	for label: String in _parts:
		var part: M = _parts[label]
		results.append(part.finish(root,label,mat))
	_parts.clear()
	return results


func _build_item(id: String) -> void:
	match id:
		"home1": _bed()
		"home2": _desk(0., false)
		"home3": _chest()
		"workshop1": _hearth()
		"workshop2": _anvil()
		"workshop3": _weapons()
		"apothecary1": _shelves(-8.9,true)
		"apothecary2": _desk(-1.95,true)
		"apothecary3": _shelves(8.9,false)


func _part(label: String) -> M:
	var m := M.new()
	_parts[label] = m
	return m


func _bed() -> void:
	var frame := _part("CarvedBed")
	var p := Vector3(-7.45,0.,-2.91)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var q := p+Vector3(s*3.31,0.,t*1.53)
			var h := 2.39 if s<0 else 1.86
			frame.turn(q,[0.,.16,.14,.24,.33,.17,h-.43,.17,h-.35,.24,h-.23,.13,h-.11,.19,h,.04],EDGE,M.POST,8)
		frame.box(p+Vector3(s*3.31,1.,0.),Vector3(.2,1.7 if s<0 else 1.18,3.03),TIMBER,M.POST,.062)
		frame.box(p+Vector3(0.,.6,s*1.5),Vector3(6.61,.54,.23),EDGE,M.OAK,.057)
		frame.box(p+Vector3(0.,.82,s*1.52),Vector3(6.61,.074,.27),BRONZE,M.BRASS)
	for i in 12:
		frame.peg(p+Vector3(i*.535-2.92,.59,1.63))
	var bedding := _part("Linen")
	bedding.box(p+U*.965,Vector3(6.41,.61,3.24),"ddba83",M.CLOTH,.19)
	for i in 2:
		bedding.box(p+Vector3(-2.41,1.39,.77-i*1.56),Vector3(1.32,.44,1.52),"ffdea0",M.CLOTH,.20,Basis(FRONT,-.23))
	var quilt := _part("WovenCover")
	quilt.box(p+Vector3(.69,1.32,.02),Vector3(4.96,.31,3.36),"2d5987",M.QUILT,.14)
	for i in 17:
		var x := -1.68+i*.295
		var dip := .11*sin(i*.67)+.03*cos(i*3.42)
		var h := .72+dip
		var front := p+Vector3(x,1.36-h*.5,1.69+.03*cos(i*2.04))
		quilt.box(front,Vector3(.30,h,.17),"295782" if i%2==0 else "356898",M.QUILT,.044)
		quilt.box(front+Vector3(0.,-.5*h+.11,.089),Vector3(.302,.076,.031),"e1b970",M.CLOTH)
	for x: float in [-1.59,-1.42,2.76,2.93]:
		quilt.box(p+Vector3(x,1.48,0.),Vector3(.09,.038,3.26),"eed897",M.CLOTH)


func _desk(x: float, herbalist: bool) -> void:
	var p := Vector3(x,0.,-2.35)
	var w := 2.21 if herbalist else 2.71
	var desk := _part("OakWorktop")
	desk.box(p+U*2.04,Vector3(w*2.,.31,2.27),EDGE,M.OAK,.062)
	desk.box(p+U*1.78,Vector3(w*2.-.36,.31,1.94),TIMBER,M.OAK,.042)
	desk.box(p+Vector3(0.,1.97,1.133),Vector3(2.*w-.16,.054,.062),BRONZE,M.BRASS)
	for s: float in [-1.,1.]:
		var leg := _part("LeftTrestle" if s<0 else "RightTrestle")
		for z: float in [-.84,.84]:
			var q := p+Vector3((w-.36)*s,0.,z)
			leg.turn(q,[0.,.235,.14,.25,.22,.197,.36,.155,1.03,.13,1.37,.226,1.54,.16,1.71,.21],TIMBER,M.POST,8)
			leg.turn(q,[1.35,.23,1.46,.216],BRONZE,M.BRASS,8)
		leg.box(p+Vector3(s*(w-.36),.46,0.),Vector3(.24,.23,1.77),EDGE,M.OAK)
		leg.beam(p+Vector3(s*(w-.36),.72,.84),p+Vector3(s*(w-1.11),1.74,.84),.17,.18,TIMBER)
	if herbalist:
		var tools := _part("HerbsAndMortar")
		for i in 4:
			_bottle(tools,p+Vector3(-1.7+i*.69,2.19,-.61),.7+.14*(i%3),["657ea1","317363","b47632","8e3758"][i])
		tools.turn(p+Vector3(-.32,2.18,.34),[0.,.32,.09,.38,.26,.34,.57,.52,.64,.54,.69,.45],"bba17b",M.ROCK)
		tools.beam(p+Vector3(-.38,2.75,.34),p+Vector3(.14,3.33,.34),.18,.18,"97795d",M.ROCK,.059)
		_plant(tools,p+Vector3(1.27,2.2,-.25),.85)
		for i in 5:
			tools.beam(p+Vector3(-1.84,2.24,.35),p+Vector3(-.88,2.26,.1+i*.17),.06,.062,LEAF[i%4],M.LEAF)
		return
	var pages := _part("TravelDiary")
	for s: float in [-1.,1.]:
		var q := p+Vector3(s*.52,2.34,.48)
		var slope := Basis(FRONT,s*.093)
		pages.box(q-U*.10,Vector3(1.12,.095,1.21),"6a2720",M.CLOTH,.032,slope)
		pages.box(q,Vector3(1.02,.16,1.13),"fae5ad",M.CLOTH,.04,slope)
		for j in 8:
			pages.box(q+slope*Vector3(0.,.085,j*.111-.37),Vector3(.65+.13*sin(j*7.),.014,.03),"664537",M.CLOTH,0.,slope)
	var ink := _part("InkAndQuill")
	ink.turn(p+Vector3(-1.67,2.19,.08),[0.,.23,.28,.24,.39,.138,.44,.165],INK,M.GLASS)
	var nib := p+Vector3(-1.67,2.58,.08)
	ink.beam(nib,nib+Vector3(-.45,1.23,0.),.04,.047,"d6b887")
	for i in 7:
		var a := nib+Vector3(-.17-i*.046,.42+i*.11,0.)
		ink.beam(a,a+Vector3(-.23,.23,.03),.095,.06,"eecb88",M.CLOTH)
	var lamp := _part("DeskLamp")
	_lantern(lamp,p+Vector3(1.85,2.2,-.41),.92)
	_light(p+Vector3(1.85,2.86,.14),4.38,1.42,"ffbd64",true)
	_books(lamp,p+Vector3(-.6,2.19,-.74),6,.74)


func _chest() -> void:
	var p := Vector3(7.95,0.,-2.41)
	var body := _part("CedarTrunk")
	body.box(p+U*1.02,Vector3(4.25,1.67,2.15),"763126",M.OAK,.09)
	for i in 5:
		body.box(p+Vector3(0.,.47+i*.29,1.08),Vector3(4.17,.273,.05),"90372d" if i%2 else "843025",M.OAK)
	for i in [-1,1]:
		for j in [-1,1]:
			body.box(p+Vector3(i*1.77,.18,j*.88),Vector3(.32,.36,.38),TIMBER,M.POST,.035)
	for y: float in [.33,1.76]:
		body.box(p+U*y,Vector3(4.37,.139,2.27),BRONZE,M.BRASS,.04)
	var lid := _part("BarrelLid")
	var axis := Basis(FRONT,PI*.5).scaled(Vector3(1.,.76,1.))
	lid.turn(p+U*1.78,[-2.11,1.07,2.11,1.07],"94312b",M.OAK,16,axis)
	for x: float in [-2.,-1.45,1.45,2.]:
		lid.turn(p+Vector3(x,1.78,0.),[-.09,1.12,.09,1.12],BRONZE,M.BRASS,16,axis)
		lid.box(p+Vector3(x,.98,1.13),Vector3(.19,1.38,.075),BRONZE,M.BRASS,.018)
		for y: float in [.53,1.38,1.91]:
			lid.peg(p+Vector3(x,y,1.176),.054,"f9d383")
	var latch := _part("Padlock")
	latch.box(p+Vector3(0,1.62,1.16),Vector3(.83,.8,.137),DARK,M.IRON,.041)
	latch.box(p+Vector3(0,1.61,1.26),Vector3(.54,.62,.16),BRONZE,M.BRASS,.064)
	latch.peg(p+Vector3(0,1.67,1.35),.109,INK)
	latch.box(p+Vector3(0,1.54,1.356),Vector3(.077,.19,.034),INK,M.IRON)


func _hearth() -> void:
	var p := Vector3(-7.,0.,-3.22)
	var forge := _part("Hearthstone")
	for i in 5:
		for j in 2:
			forge.box(p+Vector3((i-2)*1.08,.31+.61*j,0.),Vector3(1.068,.60,3.02),["584643","786154","80665d"][(i+j)%3],M.ROCK,.066)
	forge.box(p+U*1.29,Vector3(5.45,.19,3.13),"403136",M.ROCK,.06)
	forge.box(p+Vector3(0.,2.71,-1.13),Vector3(4.,3.,.37),"271c26",M.ROCK)
	for i in 22:
		var q := p+Vector3(_random.randf_range(-1.43,1.43),1.39,_random.randf_range(-.77,.97))
		forge.turn(q,[0.,.18,.14,.26,.23,.105],"d64d22" if i%3 else "6d3021",M.EMBER if i%3 else M.ROCK,6)
	for i in 12:
		var q := p+Vector3((i-5.5)*.23,1.49,-.69+.31*(i%3))
		var h := .62 + .75*sin(i*.29)+.32*cos(i*2.4)
		var lean := Basis(FRONT,.19*sin(i))
		forge.turn(q,[0.,.19,h*.4,.27,h*.83,.12,h,.012],"ff8022",M.FLAME,7,lean)
		forge.turn(q+FRONT*.21,[0.,.16,h*.24,.196,h*.53,.016],"ffcf4b",M.FLAME,6,lean)
	for i in 11:
		forge.box(p+Vector3((i-5)*.282,1.77,1.13),Vector3(.072,.77 if i%2 else .59,.084),INK,M.IRON)
	forge.box(p+Vector3(0.,1.79,1.13),Vector3(3.53,.104,.131),INK,M.IRON)
	forge.beam(p+Vector3(-1.,1.81,.41),p+Vector3(1.88,1.41,1.38),.118,.15,"fa7f35",M.EMBER)
	var chimney := _part("Chimney")
	for j in 9:
		var w := maxf(2.62,5.62-.73*j)
		chimney.box(p+Vector3(0.,4.78+.68*j,-.64),Vector3(w,.674,2.32),"74625e" if j%2==0 else "625453",M.ROCK,.059)
	chimney.box(p+Vector3(0.,4.46,-.24),Vector3(5.89,.32,3.06),INK,M.IRON,.055)
	var arch := _part("Arch")
	for s: float in [-1.,1.]:
		for i in 5:
			arch.box(p+Vector3(2.19*s,1.68+.581*i,-.13),Vector3(1.,.563,2.69),"776056" if i%2==0 else "8a6d58",M.ROCK,.05)
	for i in 11:
		var a := (i-5)*.277
		var q := p+Vector3(1.92*sin(a),2.74+1.45*cos(a),1.08)
		arch.box(q,Vector3(.497,.75 if i!=5 else .96,.69),"965e43" if i!=5 else "b99167",M.ROCK,.045,Basis(FRONT,-a))
	for s: float in [-1.,1.]:
		arch.box(p+Vector3(2.2*s,3.08,1.28),Vector3(1.13,.22,.36),DARK,M.IRON,.034)


func _anvil() -> void:
	var p := Vector3(.3,0.,-2.34)
	var stump := _part("OakStump")
	stump.turn(p,[0.,1.17,.2,1.19,.35,1.07,1.27,1.,1.34,1.02],EDGE,M.POST,14)
	for y: float in [.28,1.14]:
		stump.turn(p,[y-.11,1.14 if y<1. else 1.07,y+.11,1.13 if y<1. else 1.06],"443e44",M.IRON,14)
	var iron := _part("Waist")
	iron.box(p+U*1.46,Vector3(2.19,.29,1.46),"484454",M.IRON,.092)
	iron.turn(p,[1.53,1.,1.81,.61,2.2,.59,2.39,1.06],"5c5f70",M.IRON,8,Basis.IDENTITY.scaled(Vector3(1.,1.,.64)))
	var face := _part("FaceAndHorn")
	face.box(p+U*2.59,Vector3(2.56,.52,1.31),STEEL,M.IRON,.074)
	face.box(p+U*2.88,Vector3(2.59,.095,1.36),"bbc0bf",M.IRON,.036)
	face.turn(p+Vector3(-1.24,2.6,0.),[0.,.48,.32,.42,1.25,.044],STEEL,M.IRON,9,Basis(FRONT,PI*.5).scaled(Vector3(1.,.64,1.)))
	for i in 6:
		face.box(p+Vector3(-.52+.17*i,2.62,.66),Vector3(.041,.13+.034*(i%3),.022),INK,M.IRON,0.,Basis(FRONT,.18))
	face.box(p+Vector3(.54,3.11,0.),Vector3(.45,.37,.81),"4b4a54",M.IRON,.065)
	face.beam(p+Vector3(.55,3.14,.1),p+Vector3(-.89,3.,.48),.135,.14,EDGE)


func _weapons() -> void:
	var p := Vector3(7.18,0.,-3.51)
	var rack := _part("SwordStand")
	for s: float in [-1.,1.]:
		rack.box(p+Vector3(2.56*s,2.98,0.),Vector3(.34,5.97,.38),TIMBER,M.POST,.055)
		rack.box(p+Vector3(2.56*s,.25,.41),Vector3(.63,.46,2.51),DARK,M.OAK,.078)
		rack.beam(p+Vector3(2.55*s,1.66,0.),p+Vector3(2.55*s,.27,1.33),.19,.18,EDGE)
	for y: float in [.62,2.07,4.74,5.89]:
		rack.box(p+U*y,Vector3(5.72,.34,.55),EDGE,M.OAK,.06)
		for s: float in [-1.,1.]:
			rack.peg(p+Vector3(2.54*s,y,.284),.09)
	for i in 3:
		var sword := _part("Blade%d" % i)
		var q := p + Vector3((i-1)*1.54,4.83,.46)
		sword.box(q+U*.45,Vector3(.147,.92,.15),"742f27",M.CLOTH,.043)
		sword.box(q,Vector3(1.23,.166,.32),BRONZE,M.BRASS,.051)
		sword.peg(q+U*.97,.17)
		sword.box(q-U*1.36,Vector3(.39,2.68,.17),"adbed0" if i==1 else STEEL,M.IRON,.062)
		sword.box(q-U*1.22+FRONT*.09,Vector3(.053,2.22,.019),INK,M.IRON)
		sword.turn(q-U*2.67,[-.49,.013,0.,.215],STEEL,M.IRON,4,Basis.IDENTITY.scaled(Vector3(1.,1.,.52)))
	var toy := _part("PracticeSword")
	toy.beam(p+Vector3(-1.85,.71,.69),p+Vector3(1.53,1.18,.69),.23,.173,"d89a55",M.OAK,.047)
	toy.box(p+Vector3(-1.17,.82,.69),Vector3(.19,.88,.32),"804228",M.POST,.059,Basis(FRONT,.14))


func _books(m: M, p: Vector3, count: int, h: float) -> void:
	var colours := ["743935","695238","295550","974029","345069","6c4152","385336"]
	for i in count:
		var height := h*_random.randf_range(.73,1.)
		var q := p+Vector3(i*.255,0.,_random.randf_range(-.045,.04))
		m.box(q+U*height*.5,Vector3(.241,height,.64),colours[_random.randi()%7],M.CLOTH)
		for y: float in [.12,height-.12]:
			m.box(q+Vector3(0.,y,.326),Vector3(.231,.047,.028),BRONZE,M.BRASS)
		if i%4==0:
			m.box(q+Vector3(0.,height*.54,.326),Vector3(.127,.15,.025),"ccb27a",M.CLOTH)


func _shelves(x: float, library: bool) -> void:
	var p := Vector3(x,0.,-2.56)
	var back := _part("Cabinet")
	back.box(p+Vector3(0.,3.38,-.89),Vector3(4.97,6.74,.30),DARK,M.POST,.056)
	back.box(p+U*.21,Vector3(5.24,.4,2.19),TIMBER,M.OAK,.057)
	var cornice := _part("Cornice") if library else back
	cornice.box(p+U*6.74,Vector3(5.45,.34,2.28),EDGE,M.OAK,.076)
	cornice.box(p+U*6.98,Vector3(5.12,.17,2.15),TIMBER,M.OAK,.051)
	cornice.box(p+U*6.58,Vector3(5.24,.059,2.18),BRONZE,M.BRASS)
	_plant(cornice,p+Vector3(1.61,7.06,.05),.79)
	for s: float in [-1.,1.]:
		var post := _part("LeftStile" if s<0 else "RightStile") if library else back
		post.box(p+Vector3(2.39*s,3.36,.06),Vector3(.29,6.53,1.99),TIMBER,M.POST,.053)
		post.box(p+Vector3(2.39*s,3.4,1.07),Vector3(.084,6.35,.06),EDGE,M.POST)
		for y: float in [.43,6.36]:
			post.box(p+Vector3(2.4*s,y,.06),Vector3(.43,.25,2.15),EDGE,M.OAK,.034)
	# Six drawers with bevelled inset panels and brass pulls.
	for i in 3:
		for j in 2:
			var q := p+Vector3((i-1)*1.48,.81+.78*j,.88)
			back.box(q,Vector3(1.43,.74,.32),EDGE,M.OAK,.047)
			back.box(q+FRONT*.18,Vector3(1.21,.54,.06),TIMBER,M.OAK,.019)
			back.peg(q+FRONT*.22,.115)
	var rows := 4 if library else 3
	for i in rows:
		var shelf := _part("Shelf%d" % i)
		var spacing := 4.62/rows
		var q := p+U*(2.035+spacing*i)
		shelf.box(q,Vector3(4.62,.134,1.90),EDGE,M.OAK,.026)
		shelf.box(q+FRONT*.96,Vector3(4.54,.049,.028),BRONZE,M.BRASS)
		if library:
			_books(shelf,q+Vector3(-2.09,.07,.56),17 if i!=2 else 10,.976)
			if i==2:
				for j in 3:
					shelf.box(q+Vector3(1.38,.17+.22*j,.42),Vector3(1.27,.196,.79),"873c2b" if j%2 else "386051",M.CLOTH,.025)
		else:
			var colours := ["1f849d","65548e","b1403e","327251","995e2d","ac4269"]
			for j in 6:
				_bottle(shelf,q+Vector3(-1.85+.74*j,.07,.475),_random.randf_range(.80,1.27),colours[(i*2+j)%6])
			shelf.box(q+Vector3(0.,.26,.94),Vector3(4.58,.052,.05),BRONZE,M.BRASS)
