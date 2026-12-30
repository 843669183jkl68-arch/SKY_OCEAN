extends "res://field/interior_furniture.gd"
## The three public buildings share the cottage's shell, camera bounds and
## collision baking. Keep structural decorations behind the walking lane.
const AXLE := Basis(Vector3.RIGHT, PI*.5)
const LINEN := "e5c58c"
const GOLD := "edb951"
const BLUE := "24747d"
const RED := "ad3837"


func _build_item(id: String) -> void:
	match id:
		"mill1": _millstone()
		"mill2": _cookfire()
		"mill3": _dog_bed()
		"inn1": _casks()
		"inn2": _bar()
		"inn3": _supper()
		"shop1": _cloth_rack()
		"shop2": _scales()
		"shop3": _supplies()
		_: super._build_item(id)


func _window(m: M) -> void:
	super._window(m)
	if zone == 11:
		pane = -pane
		super._window(m)
		pane = -pane


func _corners(m: M) -> void:
	if zone<10:
		super._corners(m)
		return
	for s: float in [-1.,1.]:
		_barrel(m,Vector3(13.37*s,0.,-4.14),1.37)
		_barrel(m,Vector3(14.46*s,0.,-2.48),1.06)
		if zone==12:
			_plant(m,Vector3(13.37*s,2.62,-4.14),1.64)
		elif zone==10:
			_sack(m,Vector3(s*11.54,0.,-4.81),1.24)
			_sack(m,Vector3(s*12.08,0.,-3.54),.91)
		else:
			_bottle(m,Vector3(13.38*s,2.61,-4.21),1.51,"478264")
	match zone:
		10:
			_gear(m,Vector3(-8.1,5.88,-4.68),2.61,28)
			_gear(m,Vector3(-11.72,6.99,-4.65),1.13,12)
			for s: float in [-1.,1.]:
				m.beam(Vector3(10.26+s*.59,0.,-3.51),Vector3(11.9+s*.59,9.,-5.23),.17,.22,EDGE)
			for i in 13:
				m.box(Vector3(10.26+.12*i,.34+.65*i,-3.47-.125*i),Vector3(1.39,.16,.18),"b5804a",M.OAK,.03)
			for i in 4:
				_herbs(m,Vector3(3.04+i*.61+(1.45 if i>=2 else 0.),8.47,-4.66),2)
			_bucket(m,Vector3(3.36,0.,-4.33))
			_barrel(m,Vector3(-3.52,0.,-4.71),1.13)
		11:
			_tavern_back(m)
		12:
			for side: float in [-1.,1.]:
				for i in 3:
					_herbs(m,Vector3(side*(11.9-i*.8),8.2,-4.81),i)
				m.box(Vector3(8.45*side,4.47,-5.19),Vector3(6.12,.22,.99),TIMBER,M.OAK,.05)
				for i in 4:
					var q := Vector3(side*(6.3+1.41*i),4.58,-5.16)
					if i%2:
						_plant(m,q,.94)
					else:
						_books(m,q-X*.64,5,1.17)
			_canopy(m)


func _gear(m: M, p: Vector3, radius: float, teeth: int) -> void:
	for i in teeth:
		var a := i*TAU/teeth
		var b := (i+1)*TAU/teeth
		var q := Vector3(cos(a),sin(a),0.)
		var r := Vector3(cos(b),sin(b),0.)
		m.beam(p+q*(radius-.22),p+r*(radius-.22),.38,.4,EDGE,M.OAK)
		m.beam(p+q*(radius-.32),p+q*(radius+.14),.21,.29,"b17d49",M.POST,.02)
		m.beam(p+q*(radius-.23)+FRONT*.21,p+r*(radius-.23)+FRONT*.21,.125,.058,STEEL,M.IRON)
		m.peg(p+q*(radius-.23)+FRONT*.26,.048)
		if i%2==0 and (teeth<16 or i%4==0):
			m.beam(p,p+q*(radius-.25),.29,.33,TIMBER,M.POST,.034)
	m.turn(p,[-1.,.33,.14,.33,.19,.44,.34,.42,.36,.31,.65,.26],TIMBER,M.POST,10,AXLE)
	m.turn(p,[.32,.39,.43,.39,.46,.32],STEEL,M.IRON,12,AXLE)
	m.peg(p+FRONT*.66,.174)


func _sack(m: M, p: Vector3, s: float) -> void:
	var spin := Basis.IDENTITY.scaled(Vector3.ONE*s)
	m.turn(p,[0.,.47,.22,.64,.95,.59,1.39,.36,1.55,.17,1.78,.34],"c39e71",M.CLOTH,9,spin)
	m.turn(p,[1.46,.24,1.54,.21],EDGE,M.CLOTH,9,spin)
	m.turn(p,[.29,.656,.38,.644],"9c483a",M.CLOTH,9,spin)
	for i in 5:
		var q := p+Vector3(.12*(i-2),.82,.588)*s
		m.box(q,Vector3(.081,.41-.13*absf(i-2),.04)*s,EDGE,M.CLOTH)


func _millstone() -> void:
	var m := _part("Quern")
	var p := Vector3(-7.,0.,-2.84)
	m.turn(p,[0.,1.47,.24,1.59,.4,1.53,1.02,1.51,1.09,1.43],"806852",M.ROCK,16)
	m.turn(p,[1.09,1.29,1.18,1.5,1.7,1.5,1.79,1.43],"ada692",M.ROCK,16)
	m.turn(p,[.34,1.57,.46,1.56],"575164",M.IRON,16)
	for i in 16:
		var v := Vector3(cos(i*PI/8.),0.,sin(i*PI/8.))
		m.beam(p+U*1.8+v*.41,p+U*1.8+v*1.38,.05,.041,"6c5b53",M.ROCK)
	m.turn(p,[1.77,.27,2.14,.27,2.21,.21,4.04,.21],TIMBER,M.POST,8)
	m.turn(p,[2.24,.24,2.5,.26,3.46,1.21,3.61,1.21],"a96837",M.POST,4,Basis(U,PI*.25))
	m.turn(p,[3.54,1.25,3.65,1.25],DARK,M.IRON,4,Basis(U,PI*.25))
	m.turn(p,[3.64,1.13,3.75,.72],"c28d42",M.CLOTH,4,Basis(U,PI*.25))
	for i in 43:
		var grain := Vector3(.74*sin(i*52.),3.68+.068*absf(cos(i*7.)),.72*cos(i*4.))
		m.turn(p+grain,[-.1,.05,.0,.112,.12,.03],"e4b861",M.CLOTH,6)
	for s: float in [-1.,1.]:
		m.box(p+Vector3(s*1.43,2.,-.24),Vector3(.21,4.01,.31),TIMBER,M.POST,.041)
		m.peg(p+Vector3(s*1.43,3.87,-.08),.117)
	m.box(p+Vector3(0.,3.87,-.23),Vector3(3.25,.26,.33),EDGE,M.OAK,.053)
	_sack(_part("Wheat"),p-X*2.1,1.31)
	_sack(_part("Flour"),p+Vector3(2.02,0.,.58),1.14)
	_sack(_part("Bran"),p+Vector3(2.38,0.,-.87),1.42)

func _cookfire() -> void:
	var m := _part("Fireplace")
	var p := Vector3(0.,0.,-3.21)
	for i in 5:
		m.box(p+Vector3((i-2)*1.1,.18,.21),Vector3(1.09,.36,3.17),"907568",M.ROCK,.052)
	m.box(p+Vector3(.0,1.83,-1.11),Vector3(4.43,3.23,.52),"301f27",M.ROCK)
	for s: float in [-1.,1.]:
		for i in 5:
			m.box(p+Vector3(2.1*s,.61+.517*i,0.),Vector3(.91,.51,2.72),["987967","73575a","916855"][i%3],M.ROCK,.073)
	for i in 11:
		var a := (i-5)*.235
		m.box(p+Vector3(2.22*sin(a),2.33+1.07*cos(a),.05),Vector3(.545,.94,2.78),"ac8b70" if i%2 else "917467",M.ROCK,.075,Basis(FRONT,-a*.63))
	m.box(p+U*3.98,Vector3(5.65,.37,3.),TIMBER,M.OAK,.058)
	m.box(p+U*4.18,Vector3(5.81,.11,3.11),EDGE,M.OAK,.037)
	for j in 10:
		var w := maxf(2.45,4.75-.61*j)
		for s: float in [-1.,1.]:
			m.box(p+Vector3(w*s*.25,4.58+j*.68,-.61),Vector3(w*.5-.02,.66,1.67),["8d705e","80605a","75575a"][(j+int(s)+1)%3],M.ROCK,.044)
	for i in 2:
		_bottle(m,p+Vector3(1.58+.58*i,4.24,.97),.93-.24*i,"699463")
	_lantern(m,p+Vector3(-1.94,4.24,.87),.77)
	var fire := _part("HangingPot")
	for i in 15:
		var q := p+Vector3((i-7)*.176,.42,.52+.29*cos(i*2.51))
		fire.turn(q,[0.,.29,.15,.23,.24,.14],"e1411b",M.EMBER,7)
		var h := .59+1.22*absf(sin(i*1.7))
		fire.turn(q+U*.09,[0.,.17,h*.41,.21,h,.018],"ff7828",M.FLAME,7,Basis(FRONT,.19*cos(i)))
		fire.turn(q+FRONT*.19,[.08,.08,.26,.12,.25+h*.28,.01],"ffcb48",M.FLAME,5)
	for s: float in [-1.,1.]:
		fire.beam(p+Vector3(1.44*s,.52,1.18),p+Vector3(-.84*s,.59,.85),.21,.28,DARK,M.POST,.055)
		fire.beam(p+Vector3(.62*s,2.03,1.04),p+Vector3(0.,2.81,1.04),.05,.05,INK,M.IRON)
	fire.beam(p+Vector3(0.,2.77,1.04),p+Vector3(0.,3.29,1.04),.085,.076,INK,M.IRON)
	fire.turn(p+FRONT*1.04,[1.29,.37,1.43,.58,1.8,.71,2.,.58,2.08,.65,2.16,.64],"3b3644",M.IRON,12)
	fire.turn(p+FRONT*1.04,[2.16,.58,2.18,.55],INK,M.IRON,12)


func _dog_bed() -> void:
	var m := _part("WickerBed")
	var p := Vector3(7.,0.,-2.86)
	var oval := Basis.IDENTITY.scaled(Vector3(1.71,1.,1.))
	m.turn(p,[0.,1.19,.61,1.46,.74,1.48],"915125",M.POST,22,oval)
	for j in 4:
		var y := .09+.19*j
		var r := 1.27+.088*j
		m.turn(p,[y-.052,r-.04,y,r,y+.055,r-.04],"c78342",M.OAK,22,oval)
	for i in 34:
		var v := Vector3(cos(i*TAU/34)*1.71,0.,sin(i*TAU/34))
		m.beam(p+v*1.18,p+v*1.51+U*.75,.093,.086,"d69853",M.POST)
	m.turn(p,[.72,1.4,.87,1.35,.955,1.17],"b8875d",M.CLOTH,20,oval)
	m.box(p+Vector3(-1.26,1.06,-.09),Vector3(1.56,.44,1.55),"d8b073",M.CLOTH,.214,Basis(U,-.23))
	var blanket := _part("PatchedBlanket")
	for i in 12:
		var q := p+Vector3(-.68+.215*i,.987+.061*sin(i*2.09),0.)
		var dye := "c79b59" if i in [1,9,10] else "325978"
		var edge := q+FRONT*(1.37-.19*absf(i*.15-.5))
		blanket.beam(q-FRONT*1.03,edge,.24,.16,dye,M.CLOTH,.03)
		blanket.beam(edge,edge+Vector3(.11,-.69,.32),.24,.155,dye,M.QUILT,.036)
		blanket.box(edge+Vector3(.11,-.69,.35),Vector3(.245,.093,.146),LINEN,M.CLOTH)
	var bowl := _part("WaterBowl")
	bowl.turn(p+Vector3(2.81,0.,.88),[0.,.32,.34,.52,.41,.48],"a44b30",M.ROCK)
	bowl.turn(p+Vector3(2.81,0.,.88),[.404,.39,.42,.39],"67879a",M.GLASS)


func _tavern_back(m: M) -> void:
	m.box(Vector3(0.,3.8,-5.63),Vector3(7.9,6.7,.43),DARK,M.OAK,.04)
	for x: float in [-3.87,-1.39,1.39,3.87]:
		m.box(Vector3(x,3.81,-5.14),Vector3(.21,6.89,.83),EDGE,M.POST,.056)
	for j in 4:
		var p := Vector3(0.,2.22+1.46*j,-5.07)
		m.box(p,Vector3(8.21,.22,1.08),EDGE,M.OAK,.05)
		m.box(p+Vector3(0.,.05,.55),Vector3(8.2,.045,.03),BRONZE,M.BRASS)
		for i in 12:
			var q := p+Vector3(-3.49+.63*i,.11,.05)
			if (i+j)%5==0:
				_mug(m,q,.8)
			else:
				_bottle(m,q,_random.randf_range(.72,1.27),["759747","af5227","467a71","833d4a"][i%4])
	for i in range(-12,13):
		var p := Vector3(1.02*i,7.46+absf(i)*.129,-3.92)
		var q := Vector3(1.02*(i+1),7.46+absf(i+1)*.129,-3.92)
		m.beam(p,q,.067,.062,TIMBER)
		var tip := p+Vector3(.51,-1.21,.12)
		var dye: String = [RED,GOLD,BLUE][absi(i)%3]
		m.face(p+X*.08,tip,tip,q-X*.08,Color(dye),M.CLOTH)
		m.peg(p+Vector3(.51,-.29,.058),.132,"ffdc8f")
	for s: float in [-1.,1.]:
		var p := Vector3(s*1.37,4.69,-3.66)
		_lantern(m,p,1.04)
		m.beam(p+U*1.4,p+U*4.17,.05,.05,INK,M.IRON)


func _mug(m: M, p: Vector3, s: float) -> void:
	var axes := Basis.IDENTITY.scaled(Vector3.ONE*s)
	m.turn(p,[.0,.23,.08,.28,.58,.235,.65,.25],"bc7834",M.POST,9,axes)
	for y: float in [.1,.53]:
		m.turn(p,[y,.282,y+.067,.282],"ffcb7c",M.BRASS,9,axes)
	m.turn(p,[.65,.214,.68,.24,.74,.17],"fff4c7",M.CLOTH,9,axes)
	for y: float in [.16,.48]:
		m.box(p+Vector3(.35,y,.0)*s,Vector3(.28,.068,.085)*s,GOLD,M.BRASS)
	m.box(p+Vector3(.48,.32,.0)*s,Vector3(.068,.35,.085)*s,GOLD,M.BRASS)


func _casks() -> void:
	var m := _part("CaskStand")
	var p := Vector3(-7.,0.,-3.07)
	for s: float in [-1.,1.]:
		m.box(p+Vector3(2.32*s,1.2,0.),Vector3(.32,2.41,2.54),TIMBER,M.POST,.047)
		m.box(p+Vector3(0.,.47,.98*s),Vector3(5.31,.56,.33),EDGE,M.OAK,.042)
		m.peg(p+Vector3(2.31*s,.47,1.16),.127)
	for j in 3:
		var cask := _part("Tap"+str(j))
		var q := p+Vector3(-1.064+j*2.128 if j<2 else 0.,1.76 if j<2 else 3.53,0.)
		cask.turn(q,[-1.32,.91,0.,1.12,1.32,.91],"905230",M.POST,14,AXLE)
		for z: float in [-1.16,-.32,.32,1.16]:
			var r := 1.01 if absf(z)>1. else 1.12
			cask.turn(q,[z-.079,r,z+.079,r],STEEL,M.IRON,14,AXLE)
		cask.turn(q,[1.308,.93,1.397,.93],DARK,M.IRON,14,AXLE)
		cask.turn(q,[1.391,.836,1.426,.836],"b87337",M.OAK,14,AXLE)
		for k in range(-2,3):
			cask.box(q+Vector3(.3*k,0.,1.429),Vector3(.017,1.65-.119*k*k,.022),TIMBER)
		for k in 12:
			cask.peg(q+Vector3(.88*sin(k*PI/6),.88*cos(k*PI/6),1.402),.043)
		cask.turn(q-U*.28,[1.43,.144,1.79,.106],BRONZE,M.BRASS,8,AXLE)
		cask.turn(q+FRONT*1.75,[-.56,.087,-.23,.094,.0,.061],GOLD,M.BRASS,7)
		cask.box(q+FRONT*1.75,Vector3(.38,.08,.09),RED,M.OAK,.025)


func _counter(m: M, x: float, dye: String) -> void:
	var p := Vector3(x,0.,-2.59)
	m.box(p+U*1.08,Vector3(5.69,2.16,2.18),TIMBER,M.OAK,.121)
	for j in 3:
		var q := p+Vector3(1.83*(j-1),1.12,1.09)
		m.box(q,Vector3(1.69,1.63,.09),EDGE,M.OAK,.012)
		m.box(q+FRONT*.06,Vector3(1.48,1.4,.062),dye,M.POST,.021)
		m.box(q+FRONT*.096,Vector3(.89,.89,.057),BRONZE,M.BRASS,.017,Basis(FRONT,.785))
		m.box(q+FRONT*.14,Vector3(.72,.72,.061),TIMBER,M.OAK,.017,Basis(FRONT,.785))
		m.peg(q+FRONT*.19,.145)
	for y: float in [.14,2.1]:
		m.box(p+U*y,Vector3(5.95,.26,2.52),DARK,M.OAK,.061)
		m.box(p+U*(y+.095),Vector3(5.98,.061,2.55),GOLD,M.BRASS,.02)
	m.box(p+U*2.29,Vector3(6.14,.21,2.75),"ac6032",M.OAK,.062)


func _bar() -> void:
	_counter(_part("TaproomCounter"),0.,RED)
	var m := _part("Tankards")
	for i in 4:
		_mug(m,Vector3(.08+.68*i,2.395,-2.21+.25*cos(i*5.)),.84+.15*(i%2))
	for i in 3:
		_bottle(m,Vector3(-2.47+.67*i,2.395,-2.52+.41*sin(i*5.)),1.38-.25*i,["58905e","975027","397381"][i])
	m.box(Vector3(0.,2.402,-2.66),Vector3(1.28,.024,2.41),LINEN,M.QUILT)
	m.box(Vector3(0.,1.865,-1.21),Vector3(1.28,1.09,.04),LINEN,M.QUILT)


func _supper() -> void:
	var p := Vector3(7.,0.,-2.99)
	var m := _part("OakDiningTable")
	m.turn(p,[.0,1.15,.21,1.2,.34,.57,.62,.35,1.25,.29,1.6,.84],TIMBER,M.POST,12)
	var oval := Basis.IDENTITY.scaled(Vector3(1.47,1.,1.))
	m.turn(p,[1.6,1.66,1.83,1.66,1.89,1.59],"af6739",M.OAK,18,oval)
	m.turn(p,[1.68,1.67,1.73,1.67],BRONZE,M.BRASS,18,oval)
	for s: float in [-1.,1.]:
		var q := p+Vector3(2.61*s,0.,.83)
		m.turn(q,[.0,.47,.12,.57,.21,.21,.83,.17,.99,.59,1.14,.59],EDGE,M.POST,10)
	m = _part("BreadAndStew")
	p += U*1.89
	m.turn(p,[0.,.38,.46,.73,.54,.7],"a6472e",M.ROCK,12)
	m.turn(p,[.535,.63,.547,.62],"ca6722",M.ROCK,12)
	for i in 13:
		m.box(p+Vector3(.44*cos(i*6.73),.553,.36*sin(i*4.41)),Vector3(.14,.09,.115),[LINEN,"7e9d40","a13a20"][i%3],M.CLOTH,.025)
	m.beam(p+U*.52,p+Vector3(.75,1.07,.0),.065,.068,EDGE)
	var q := p+Vector3(-1.21,0.,.28)
	m.turn(q,[0.,.55,.08,.676,.153,.65],LINEN,M.ROCK,12)
	for j in 2:
		var loaf := q+Vector3(.05,.14,.26-.51*j)
		m.turn(loaf,[0.,.48,.16,.567,.32,.39,.36,.16],"e99236",M.CLOTH,10,Basis.IDENTITY.scaled(Vector3(1.,1.,.52)))
		for i in 3:
			m.box(loaf+Vector3(.241*(i-1),.314,.0),Vector3(.089,.041,.26),"ffcb77",M.CLOTH,.011,Basis(U,.29))
	m.turn(p+Vector3(1.28,0.,.44),[0.,.51,.11,.51,.14,.5],"e4ae39",M.CLOTH,10)
	m.turn(p+Vector3(1.28,0.,.44),[.14,.49,.35,.49],"ffdb68",M.CLOTH,10)
	_mug(m,p+Vector3(.47,0.,-.88),1.1)
	_bottle(m,p+Vector3(1.69,0.,-.76),1.37,"478861")
	_lantern(m,p+Vector3(-1.21,0.,-.89),.88)


func _canopy(m: M) -> void:
	for i in 15:
		var p := Vector3((i-7)*.53,7.17,-2.89)
		var dye := BLUE if i%2==0 else LINEN
		m.beam(p+Vector3(0.,1.34,-2.36),p,.534,.13,dye,M.CLOTH)
		m.box(p-U*.22,Vector3(.534,.46,.157),dye,M.CLOTH)
		m.turn(p-U*.44,[-.086,.266,.087,.266],dye,M.CLOTH,12,AXLE)
		m.peg(p-U*.46+FRONT*.102,.082)
	for s: float in [-1.,1.]:
		m.beam(Vector3(3.91*s,7.02,-2.93),Vector3(3.91*s,7.01,-5.87),.151,.16,TIMBER)
		m.beam(Vector3(3.91*s,7.02,-3.38),Vector3(3.91*s,5.27,-5.68),.151,.16,EDGE)


func _cloth_rack() -> void:
	var p := Vector3(-7.4,0.,-3.1)
	var m := _part("FabricRack")
	var dyes := [RED,"643d78","327797","40886c",GOLD,LINEN,"e47738"]
	for s: float in [-1.,1.]:
		m.box(p+Vector3(s*2.32,2.15,0.),Vector3(.23,4.3,1.82),TIMBER,M.POST,.051)
		m.turn(p+Vector3(s*2.32,4.29,.69),[0.,.18,.12,.209,.29,.047],GOLD,M.BRASS,8)
	for j in 4:
		var q := p+U*(.21+j*1.33)
		m.box(q,Vector3(5.1,.18,1.93),EDGE,M.OAK,.051)
		m.box(q+Vector3(0.,.027,.973),Vector3(5.06,.063,.049),GOLD,M.BRASS)
		if j==3:
			break
		for i in 4:
			var t := q+Vector3((i-1.5)*1.06,.58,0.)
			var dye: String = dyes[(i+j*3)%7]
			m.turn(t,[-.926,.438,.96,.439],dye,M.CLOTH,12,AXLE)
			m.turn(t,[.952,.32,.979,.32],LINEN,M.CLOTH,12,AXLE)
			m.turn(t,[.971,.23,.992,.23],dye,M.CLOTH,12,AXLE)
			m.turn(t,[.991,.098,1.,.098],DARK,M.OAK,8,AXLE)
	m = _part("Damasks")
	for i in 4:
		var q := p+Vector3(-1.59+i*1.06,4.31,0.)
		var dye: String = dyes[(i+3)%7]
		m.box(q,Vector3(.98,.08,2.37),dye,M.QUILT,.034)
		var h := 1.63-.75*cos(i*2.71)
		m.box(q+Vector3(.0,-h*.5,1.14),Vector3(.98,h,.086),dye,M.QUILT,.026)
		for j in 7:
			m.box(q+Vector3((j-3)*.143,-h,1.15),Vector3(.08,.28,.07),LINEN,M.CLOTH)


func _scales() -> void:
	_counter(_part("TradeCounter"),0.,BLUE)
	var m := _part("BrassBalance")
	var p := Vector3(-1.05,2.395,-2.42)
	m.turn(p,[0.,.57,.12,.62,.21,.45,.26,.21,.49,.093,1.99,.079,2.12,.19,2.32,.046],GOLD,M.BRASS,10)
	m.beam(p+Vector3(-1.18,2.01,0.),p+Vector3(1.18,1.84,0.),.094,.124,GOLD,M.BRASS)
	m.peg(p+Vector3(.0,1.93,.18),.132)
	for s: float in [-1.,1.]:
		var q := p+Vector3(1.17*s,.71-.08*s,0.)
		m.turn(q,[.0,.064,.14,.43,.25,.537,.31,.541],BRONZE,M.BRASS,12)
		for i in 3:
			var v := Vector3(sin(i*TAU/3),0.,cos(i*TAU/3))
			m.beam(q+v*.511+U*.27,q+U*1.23,.033,.031,GOLD,M.BRASS)
		if s>0:
			m.turn(q,[.31,.21,.52,.19,.59,.12],STEEL,M.IRON,8)
	m = _part("TradeLedger")
	p = Vector3(1.41,2.399,-2.18)
	m.box(p+U*.056,Vector3(1.53,.11,1.16),"873429",M.OAK,.037)
	for s: float in [-1.,1.]:
		var q := p+Vector3(s*.352,.173,0.)
		m.box(q,Vector3(.694,.129,1.075),"ffdc9f",M.CLOTH,.033,Basis(FRONT,s*.08))
		for i in 6:
			m.box(q+Vector3(.0,.071,i*.143-.35),Vector3(.52,.012,.036),TIMBER,M.OAK,.0,Basis(FRONT,s*.08))
	for i in 5:
		var q := p+Vector3(.31*i-.67,.0,-.81)
		for j in (i*3)%5+1:
			m.turn(q+U*.067*j,[0.,.143,.052,.143],GOLD,M.BRASS,9)
	var ink := p+Vector3(1.12,0.,.03)
	m.turn(ink,[0.,.166,.26,.198,.32,.117,.39,.126],INK,M.GLASS,8)
	m.beam(ink+U*.39,ink+Vector3(.45,1.63,.0),.031,.047,BRONZE,M.BRASS)
	m.turn(ink,[.68,.032,1.21,.19,1.69,.018],LINEN,M.CLOTH,6,Basis(FRONT,-.36))


func _supplies() -> void:
	var m := _part("PackingCrates")
	var p := Vector3(7.,0.,-2.75)
	for s: float in [-1.,1.]:
		var q := p+X*(1.23*s)
		m.box(q+U*.68,Vector3(2.37,1.34,2.32),EDGE,M.OAK,.06)
		for x: float in [-1.,1.]:
			m.box(q+Vector3(x,.68,1.14),Vector3(.176,1.27,.21),TIMBER,M.POST,.029)
			for y: float in [.15,1.24]:
				m.peg(q+Vector3(x,y,1.253),.071)
		for y: float in [.16,1.25]:
			m.box(q+U*y,Vector3(2.4,.17,2.406),DARK,M.OAK,.036)
		m.beam(q+Vector3(-.98,.19,1.2),q+Vector3(.98,1.19,1.2),.17,.084,TIMBER)
	m = _part("HikingPack")
	p += Vector3(-.66,1.35,0.)
	m.box(p+U*1.13,Vector3(2.39,2.24,1.42),"4d7654",M.CLOTH,.29)
	m.box(p+Vector3(0.,1.78,.61),Vector3(2.43,.94,.45),"90512f",M.OAK,.159)
	m.box(p+Vector3(0.,.63,.72),Vector3(1.39,.88,.49),"6c8a55",M.CLOTH,.135)
	for s: float in [-1.,1.]:
		m.box(p+Vector3(1.22*s,.69,.0),Vector3(.47,1.16,1.22),"92603a",M.CLOTH,.127)
		m.box(p+Vector3(.82*s,1.12,.85),Vector3(.204,2.228,.081),TIMBER,M.POST,.024)
		m.box(p+Vector3(.82*s,1.34,.91),Vector3(.32,.29,.08),GOLD,M.BRASS,.023)
		m.box(p+Vector3(.82*s,1.34,.962),Vector3(.185,.14,.046),TIMBER,M.OAK)
		for j in 3:
			m.peg(p+Vector3(.82*s,.93-.18*j,.905),.036)
	var roll := p+U*2.648
	var axes := Basis(FRONT,-PI*.5)
	m.turn(roll,[-1.54,.441,1.54,.44],"2d5b7d",M.QUILT,14,axes)
	for s: float in [-1.,1.]:
		m.turn(roll,[.82*s-.098,.465,.82*s+.098,.465],TIMBER,M.POST,14,axes)
		m.box(roll+Vector3(s*.82,-.19,.57),Vector3(.204,.14,.661),TIMBER,M.OAK,.026,Basis(X,.55))
	m = _part("CoiledRope")
	p += Vector3(2.36,.0,.31)
	for j in 5:
		for i in 14:
			var a := i*TAU/14.
			var b := (i+1)*TAU/14.
			var q := p+Vector3(cos(a)*.59,.067+.117*j,sin(a)*.59)
			var r := p+Vector3(cos(b)*.59,.067+.117*j,sin(b)*.59)
			m.beam(q,r,.131,.139,"d7a763" if (i+j)%2 else LINEN,M.CLOTH,.032)
	_lantern(m,p+Vector3(.02,.0,-1.08),1.09)
