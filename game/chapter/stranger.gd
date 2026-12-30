extends RefCounted
## C1S2 第八至十幕。对白取 Word 物理段号。496–536 为内部人物卡。

const STRANGER := "陌生的男人"
const TRAVELLER := "莱因哈特"
const Talents := preload("res://talents.gd")


func rescue(c) -> void:
	c.say("古代石桥", "四周骤然一静。草丛向两侧倒伏，石栏碎裂。长戟偏离了方向，斜插进远处的山体。", "rescue")
	c.say("", "碎石陆续落地。尘埃散去，灰斗篷男人的双脚在石桥上犁出两道深痕。他右手握剑，左手还提着一袋野果。", "rescue")
	c.lines(STRANGER, [486], "rescue")
	c.say("", "他低头看了看靴子，又看了看脚边裂开的石板。", "rescue")
	c.lines(STRANGER, [490], "rescue")
	c.say("", "守卫胸前的纹章重新亮起。它伸出右手，山体里的长戟开始震动。", "guardian")
	c.say("", "男人回头扫了一眼你的武器、莉娅的药草包和身后封路的金属尖刺。", "rescue")
	c.lines(STRANGER, [552], "rescue")
	c.say("", "他把布袋递给你。", "rescue")
	c.lines(STRANGER, [556], "rescue")
	c.lines("主角", [560], "rescue")
	c.lines(STRANGER, [564], "rescue")
	c.say("", "岩石崩裂，长戟飞回守卫手中。男人转过身，笑意从脸上消失了。", "guardian")
	c.lines(STRANGER, [578], "rescue")
	_duel(c)


func _duel(c) -> void:
	c.say("古代石桥", "长戟横扫桥面。男人只向前踏了一步，避开戟刃，长剑贴住戟柄，顺势轻轻一带。", "clash")
	c.say("", "守卫失去平衡，单膝跪地。剑锋顺着膝关节切下，一声脆响，青铜装甲应声裂开。", "clash")
	c.say("", "胸前的纹章再次亮起。碎石浮空，十余柄以太长矛在守卫身后凝聚，齐齐对准男人。", "guardian")
	c.lines("莉娅", [622], "guardian")
	c.say("", "长矛齐射。男人双手握住剑柄，向前挥出一剑。", "sever")
	c.say("战技·断流", "一道近乎透明的弧形剑气贯穿矛阵。长矛拦腰断开，散成漫天蓝色光点。", "sever")
	c.say("", "草地上留下一道数十米长的剑痕。守卫刚抬起武器，男人已来到它胸前。", "sever")
	c.say("", "剑尖刺入胸口纹章边缘的缝隙。男人手腕轻轻一转，守卫骤然停顿，盔中的红光几次闪烁，转回蓝色。", "kneel")
	c.say("", "男人低声说了几句，听起来很像你们方才听过的古代语言。守卫放下长戟，单膝跪下。", "kneel")
	c.say("", "头盔中的光熄灭了。青铜纹章从它胸口脱落，稳稳落进男人手中。", "kneel")
	c.say("", "风声重新响起。男人收剑入鞘，取回布袋，拿出一枚山梨仔细看了看。", "pears")
	c.lines(STRANGER, [698], "pears")
	c.say("", "他满意地点点头，递给你们两枚梨。", "pears")
	c.lines(STRANGER, [702], "pears")
	_appraisal(c)
	if c.v.unhurt:
		c.say("撤离记录", "你和莉娅都安然无伤。", "pears")
	var labels := ["请教斩断魔法的剑术", "感谢他救了你们", "询问他的身份", "问他是否早就知道灯塔下的秘密"]
	if c.v.observant:
		labels.append("【观察】指出他一直在流血")
	c.ask("接过山梨，你想对他说什么？", labels, _reply.bind(c))


# 回稿 DLG01 与 DLG02 独立，先看机关伤痕，再回应石桥上的最后选择。
func _appraisal(c) -> void:
	if c.v.GUARDIAN_DAMAGE > 0:
		c.extra("", [45], "pears")
		c.extra(STRANGER, [49], "pears")
		c.extra("", [51], "pears")
		c.extra(STRANGER, [53, 55], "pears")
	match c.v.bridge:
		0:
			c.extra(STRANGER, [99], "pears")
			c.extra("", [101], "pears")
			c.extra(STRANGER, [103], "pears")
			c.extra("莉娅", [107], "pears")
			c.extra(STRANGER, [111], "pears")
			c.extra("", [113], "pears")
			c.extra(STRANGER, [115], "pears")
		1:
			c.extra(STRANGER, [137], "pears")
			c.extra("莉娅", [141], "pears")
			c.extra("", [145], "pears")
			c.extra(STRANGER, [147, 149], "pears")
			c.extra("莉娅", [153], "pears")
		2:
			c.extra(STRANGER, [175], "pears")
			c.extra("", [177], "pears")
			c.extra(STRANGER, [179, 181], "pears")
			c.extra("", [183], "pears")
			c.extra(STRANGER, [185], "pears")
		3:
			c.extra(STRANGER, [207], "pears")
			c.extra("", [209], "pears")
			c.extra(STRANGER, [211], "pears")
			c.extra("莉娅", [215], "pears")
			c.extra(STRANGER, [219], "pears")
			c.extra("", [221], "pears")
			c.extra(STRANGER, [223], "pears")


func _reply(i: int, c) -> void:
	c.lines("主角", [708+i], "pears")
	match i:
		0:
			c.lines(STRANGER, [720], "pears")
			c.say("", "他捡起一根断枝，在泥土里画了几道线。", "pears")
			c.lines(STRANGER, [724, 726], "pears")
			c.lines("莉娅", [730], "pears")
			c.lines(STRANGER, [734], "pears")
			c.say("", "他笑着把树枝扔到一旁。", "pears")
			c.lines(STRANGER, [738], "pears")
		1:
			c.lines(STRANGER, [746, 748], "pears")
		2:
			c.lines(STRANGER, [756], "pears")
			c.lines(TRAVELLER, [758], "pears")
			c.say("", "他若无其事地耸了耸肩。若非亲眼见过刚才那一战，你或许真会相信他只是个流浪佣兵。", "pears")
		3:
			c.say("", "男人嚼山梨的动作停了一下。", "pears")
			c.lines(STRANGER, [772, 774], "pears")
		4:
			c.say("", "他低头看向腰间。暗红的血迹正渗透斗篷，沿衣摆滴落。", "pears")
			c.lines(STRANGER, [786, 788], "pears")
	# DLG03-A。第③项已用原稿 756 报名，其余路线到 257 后才切换署名。
	if i != 2:
		c.extra("莉娅", [249], "pears")
		c.extra(STRANGER, [253], "pears")
		c.extra("", [255], "pears")
		c.extra(STRANGER, [257], "pears")
	c.say("", "莱因哈特低头检查那枚纹章，莉娅凑上前去。", "pears")
	c.lines("莉娅", [802], "pears")
	c.lines(TRAVELLER, [806], "pears")
	c.say("", "莱因哈特抬头望向山丘上的灯塔。", "tower")
	c.lines(TRAVELLER, [810], "tower")
	c.say("获得任务物品　·　古代港口纹章", "沉甸甸的青铜上刻着灯塔与海浪。把它握在掌心，依然能感到一阵阵像心跳的震动。", "altar")
	c.ask("将古代纹章放回灯塔", ["回到石台，将纹章嵌入中央凹槽。"], _light.bind(c))


func _light(_i: int, c) -> void:
	c.say("灯塔石台", "咔哒。锁扣闭合，暗红色的纹路重新变蓝。塔内响起齿轮转动的声音，石壁上落下大片尘土。", "altar")
	c.say("", "沉寂了一千两百多年的灯塔重新运转。魔法纹路沿塔身次第亮起，一直通往塔顶。", "tower")
	c.say("", "巨大的古代透镜缓缓旋转。一道蓝白色的光束穿过天空，照亮远方的云层。", "beacon")
	c.say("", "远处的鲸群改变了方向。一头幼鲸从鲸群中游出，向光束照亮的海域靠近。", "whales")
	c.say("", "一声悠长的鲸鸣传来。", "whales")
	c.lines("莉娅", [866], "whales")
	c.say("", "莉娅仰头望着天空，仿佛已经忘了刚刚那场战斗。", "whales")
	c.lines("莉娅", [870, 872], "beacon")
	c.say("", "她沉默了一会儿，忽然笑了。", "beacon")
	c.lines("莉娅", [876], "beacon")
	c.say("灯塔", "长。短。短。长。\n停顿。\n长。短。短。长。", "beacon")
	c.say("", "莱因哈特收起笑容，目不转睛地注视着塔顶。", "beacon")
	c.lines("主角", [902], "beacon")
	c.lines(TRAVELLER, [906], "beacon")
	c.lines("莉娅", [910], "beacon")
	c.lines(TRAVELLER, [914], "beacon")
	c.say("", "他的目光越过灯塔，望向遥远的东方。", "beacon")
	c.lines(TRAVELLER, [918], "beacon")
	c.say("东方群山", "地平线尽头，群山之间亮起一束微弱的蓝光。\n短。短。长。\n随后消失。", "beacon")
	c.lines("莉娅", [938], "beacon")
	c.say("", "过了几秒，莱因哈特才缓缓开口。", "beacon")
	c.lines(TRAVELLER, [946], "beacon")
	_wound(c)


func _wound(c) -> void:
	c.say("灯塔下方　·　黄昏", "他向前迈了一步，突然单膝跪地，靠长剑撑住身体。血迹透出灰色斗篷。", "wound")
	c.lines("莉娅", [973], "wound")
	c.say("", "莉娅扑到他身边，掀开斗篷。轻甲下的绷带已被血浸透，有些地方干结在皮肤上。", "wound")
	c.lines("莉娅", [981], "wound")
	c.lines(TRAVELLER, [985], "wound")
	c.lines("莉娅", [989], "wound")
	c.lines(TRAVELLER, [993], "wound")
	c.say("", "莉娅取出干净的布和一瓶药剂，手掌悬在伤口上方。淡绿色的魔力逐渐汇聚。", "wound")
	c.say("", "绿光刚触及伤口，皮下忽然浮出一道细小的金纹。绿光消散，莉娅猛地缩回手。", "wound")
	c.lines("莉娅", [1011], "wound")
	c.lines(TRAVELLER, [1015, 1017], "wound")
	c.lines("莉娅", [1021], "wound")
	c.lines(TRAVELLER, [1025], "wound")
	c.say("", "你第一次听见他用这样严肃的语气说话。他看着莉娅，片刻后，神情又缓和下来。", "wound")
	c.lines(TRAVELLER, [1035, 1037, 1039], "wound")
	c.say("", "他低头看了看自己。", "wound")
	c.lines(TRAVELLER, [1043], "wound")
	_questions(c, 0)


# 保持前五项次序，随时可选第⑤项止谈。第⑥项检定一次，成功后换成追问。
func _questions(c, asked: int) -> void:
	var labels := ["询问帝国追捕他的罪名", "问他是不是逃兵", "询问是谁伤了他", "确认村子会有何危险", "停止追问，先替他止血"]
	for i in 4:
		if asked & (1 << i):
			labels[i] = "【已问】" + labels[i]
	if not (asked & 32):
		labels.append("【洞察】观察他的神情")
	elif c.v.insight and not (asked & 64):
		labels.append("追问他带走了什么帝国财产" if asked & 1 else "追问他随身带着的物件")
	c.ask("帝国骑兵在找他。还要继续询问吗？", labels, _question.bind(c, asked))


func _question(i: int, c, asked: int) -> void:
	if i == 5 and not (asked & 32) and not Talents.hero(c).is_empty():
		c.v.insight = Talents.check(c,"insight", c.v.get("aether",false) or c.v.HISTORY_DISCOVERY>0)
	if i <= 4:
		c.lines("主角", [1051+i], "wound")
	match i:
		0:
			c.lines(TRAVELLER, [1066, 1070], "wound")
			c.lines("主角", [1074], "wound")
			c.lines(TRAVELLER, [1078], "wound")
		1:
			c.lines(TRAVELLER, [1086, 1088], "wound")
			c.say("", "他的目光落在远处的村庄上。", "wound")
			c.lines(TRAVELLER, [1092, 1094], "wound")
		2:
			c.lines(TRAVELLER, [1102, 1104], "wound")
			c.say("", "莱因哈特低头看了看伤口。", "wound")
			c.lines(TRAVELLER, [1108], "wound")
		3:
			c.lines(TRAVELLER, [1116, 1118, 1120], "wound")
			c.say("", "他认真地看着你。", "wound")
			c.lines(TRAVELLER, [1124], "wound")
		4:
			_decision(c, (asked & 1) != 0)
			return
		5:
			if asked & 32:
				if asked & 1:
					c.lines("主角", [1144], "wound")
				else:
					c.extra("主角", [287], "wound")
				c.say("", "这一次，他沉默了相当长的时间。", "wound")
				c.lines(TRAVELLER, [1150, 1152], "wound")
				c.say("", "他没有继续解释的意思。", "wound")
				asked |= 64
			elif c.v.insight:
				c.say("洞察成功", "每当谈起军旅生涯，他都会避开所属部队、军衔和服役地点。但谈到你们可能面临的危险时，他并没有淡化风险。", "wound")
				c.say("", "比起自己犯下的罪行，他似乎更不愿提起某个具体的人，或者某件尚未完成的事。", "wound")
			else:
				c.extra("", [625, 627, 629], "wound")
	_questions(c, asked | (1 << i))


func _decision(c, heard_charges: bool) -> void:
	c.v.heard_charges = heard_charges
	c.say("", "莉娅重新扎紧绷带，把你拉到一旁，压低了声音。", "wound")
	c.lines("莉娅", [1164, 1166], "wound")
	c.say("", "她回头看了一眼坐在石台旁的莱因哈特。", "wound")
	c.lines("莉娅", [1170], "wound")
	c.ask("怎样安置莱因哈特？", ["【善意】先救人，等他好转再问", "【谨慎】避开村子，去废弃磨坊", "【交易】请他教你剑术作为交换", "【守序】先请格雷大叔帮忙"], _shelter.bind(c, heard_charges))


func _shelter(i: int, c, heard_charges: bool) -> void:
	c.lines("主角", [[1178, 1182, 1186, 1190][i]], "wound")
	match i:
		0:
			c.extra("莉娅", [310], "wound")
			c.extra("", [312], "wound")
			c.extra("莉娅", [314, 316], "wound")
		1:
			c.v.cautious = true
			c.extra("莉娅", [326], "wound")
			c.extra("", [328], "wound")
			c.extra("莉娅", [330, 332], "wound")
		2:
			c.v.teaching = true
			c.lines(TRAVELLER, [1212], "wound")
			c.say("", "他先是一愣，随后大笑起来。笑到一半，又不得不用手按住伤口。", "wound")
			c.lines(TRAVELLER, [1216, 1218], "wound")
			c.say("", "他伸出手来。", "wound")
			c.lines(TRAVELLER, [1222], "wound")
		3:
			_grey(c, heard_charges)
	_mill(c, i == 3)


func _grey(c, heard_charges: bool) -> void:
	c.extra("莉娅", [372], "wound")
	c.extra("", [374], "wound")
	c.extra("莉娅", [376], "wound")
	c.extra("", [384, 386], "forge")
	c.extra("格雷", [390], "forge")
	c.extra("主角", [394, 396], "forge")
	c.extra("", [400], "forge")
	c.extra("格雷", [402], "forge")
	c.extra("主角", [406 if heard_charges else 410], "forge")
	c.extra("格雷", [414], "forge")
	c.extra("", [416], "forge")
	c.extra("格雷", [418], "forge")
	c.extra("", [426, 428], "wound")
	c.extra("格雷", [432], "wound")
	c.extra(TRAVELLER, [436], "wound")
	c.extra("格雷", [440], "wound")
	c.extra("", [442], "wound")
	c.extra("格雷", [444, 446], "wound")
	c.extra(TRAVELLER, [450], "wound")
	c.extra("格雷", [454], "wound")
	# S03 对应 DLG07-②。格雷知道住处和追捕，尚未听过守卫与断流。
	c.v.GREY_KNOWS = 1
	c.v.grey_location = true
	c.v.grey_pursuit = true
	c.v.report = false
	c.v.grey_sever = false


func _mill(c, with_grey: bool) -> void:
	c.say("白帆村西侧　·　废弃磨坊", "离最近的农舍还有几百米，破石桥旁的水轮早已停转。自从河道改流，这座磨坊已经荒废了十多年。", "mill_out")
	if with_grey:
		c.extra("格雷", [467], "mill_out")
	c.say("", "你推开木门，灰尘在夕阳下扬起。几只老鼠从角落跑过。莱因哈特扶着门框，朝屋里看了一圈。", "mill")
	c.lines(TRAVELLER, [1281, 1283], "mill")
	c.lines("莉娅", [1287], "mill")
	c.lines(TRAVELLER, [1291], "mill")
	c.say("", "他把长剑靠在墙边，艰难地坐下来。离开灯塔后，他似乎再也无力掩饰自己的疲惫。", "mill")
	c.lines("莉娅", [1301, 1303], "mill")
	c.say("", "莉娅扳着手指，眉头越皱越紧。", "mill")
	c.lines("莉娅", [1307], "mill")
	c.lines(TRAVELLER, [1311], "mill")
	c.lines("主角", [1317], "mill")
	c.lines(TRAVELLER, [1321], "mill")
	c.say("", "他从腰间解下钱袋，抛给了你。", "mill")
	c.lines(TRAVELLER, [1325], "mill")
	c.say("任务资金　·　莱因哈特的钱袋", "银币 ×15　用于购买药物、食物和日常用品。", "mill")
	c.lines(TRAVELLER, [1339], "mill")
	c.say("", "他抬头看向你们。", "mill")
	c.lines(TRAVELLER, [1343, 1345, 1347], "mill")
	c.say("主线任务", "完成《老灯塔的麻烦》\n开启《磨坊里的客人》", "mill")
	c.act(c.free_village)
