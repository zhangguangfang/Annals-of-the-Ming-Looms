extends RefCounted

# 每份客帖依次提供满意时的回话、改样建议的前句与后句。
const VOICES := {
	"市井合单": ["蓝地里藏着云纹，铺里见客有体面，书院里穿也清雅。难为你替几家人一同打算。","咱们几家合着裁，","读书的和做买卖的都好穿。"],
	"秦淮诗社": ["这衣上的云，恰似昨晚泊舟时，秦淮河上最后一抹紫烟。诗倒叫掌柜的续完了。","若依诗中那句暮烟，","便有几分秋江的意趣。"],
	"漕运码头": ["一色青衣，站在船头便认得自家伙计。明早开船，这批秋衣赶得正好。","河埠头人来人往，","咱们这班人穿着更齐整。"],
	"金陵雅宴": ["紫地上托着一枝莲，待席间点了灯，走动时花影也跟着动。正合今晚的景。","席间灯火照着，","更衬得出满堂的喜气。"],
	"坊间百姓": ["这一身素白，看着干干净净。家里人见了，也要来你这儿裁一件。","下回给家里人做衣裳，","穿着就更顺心了。"],
	"国子监生员": ["衣冠既正，明日行冠礼，便能从容拜见先生了。","若要穿去行冠礼，","才更显端方。"],
	"江南书生": ["远看一痕新绿，近看才见莲花。明日赴诗会，倒像把半幅春湖穿在了身上。","若再赴湖上诗会，","便更衬那一湖春色。"],
	"京营家眷": ["这身胖袄看着就暖。赶在风雪前捎到营里，我也就安心了。","下回往营里捎衣裳，","他穿着更合用。"],
	"书香门第": ["这绯色一上身，娘便笑了。等到迎亲那天，还请她亲手替我理好衣襟。","到了迎亲那天，","才合我心里的模样。"],
	"农户张伯": ["这袖口收得好！俺弯腰插秧，袖子也拖不进泥水里。","俺下地干活，","沾了泥也不打眼。"],
	"采桑女": ["这松花绿，跟桑树梢上的新叶一个颜色。明早就穿它去采桑。","桑园里枝叶密，","我穿着更自在。"],
	"绸庄东家": ["这身青色直身，见客有体面，又不抢柜上绸缎的风头。","开铺迎客讲究分寸，","才合我们铺子的气派。"],
	"木匠陈师傅": ["袖口利落，推刨子再不挂衣了。掌柜的，你也懂咱们手艺人的难处。","我天天跟刨花打交道，","才好放开手脚做活。"],
	"里巷老丈": ["这棉袄往身上一拢，北风就钻不进喽。多谢你惦记老人家。","我这把年纪，","穿着更舒坦。"],
	"乡试举子": ["青衫上的云纹若隐若现，借掌柜的吉意，盼榜上也有我的名字。","若穿去看榜，","更合读书人的心意。"],
	"翰林家眷": ["这绯色比甲上的莲枝连绵不断，正好讨个福寿绵长的口彩。","向老太君拜寿，","更能讨她老人家欢心。"],
	"功臣府邸": ["绯地托得起江崖海水，赴宴时远远望去，便知这一针一线的功夫。","府上赴宴，","方合这场宴席的礼数。"],
	"市井合单": ["书生嫌素、农家怕贵，掌柜竟真把这一炉火候拿捏住了，大伙都服气！","这么多人凑一炉合裁，","才能叫各家都掏得起钱。"],
	"秦淮诗社": ["暮紫深沉、松色清雅，诗社诸友赞叹掌柜读懂了这句秋烟诗意！","若依这句秋烟诗意，","便更合诗会雅兴。"],
	"漕运码头": ["商贾体面、匠农耐穿，这批行装赶在开船前齐备，多谢掌柜！","码头上各色人等齐聚，","大伙才肯痛快结账。"],
	"金陵雅宴": ["绛紫映莲、金缕生辉，女眷与徽商见了都称绝妙！","既是雅宴盛装，","更衬得出名门气度。"],
	"【急单】飞雪救急": ["风雪天里赶出这批厚实冬衣，里巷老幼与军属都念着掌柜的好！","大雪封道救急，","穿在身上才真挡风。"],
	"【急单】漕运合单": ["半日急单竟也妥帖交货，书商农三路客商都赞织造局手段高明！","急单合裁众口难调，","才最稳妥。"],
}

static func matches(order: Dictionary, sel: Dictionary) -> Dictionary:
	return {
		"form": sel["form"] == order.get("pref_form",""),
		"dye": sel["dye"] == order.get("pref_dye",""),
		"fabric": sel["fabric"] == order.get("pref_fabric",""),
		"pattern": sel["pattern"] == order.get("pref_pattern","plain"),
	}

static func compose(order: Dictionary, match_flags: Dictionary, preferences: Dictionary, breakdown: Array = []) -> String:
	var client := String(order.get("title","")).get_slice("·",0).strip_edges()
	var voice: Array = VOICES.get(client,["这身衣裳正合我意，多谢掌柜费心。","下回再来，","就更如意了。"])
	# 合单中各家出价不一时，让回笺点明有分歧的那一处。
	if breakdown.size() > 1:
		var eager := ""
		var frugal := ""
		for group in breakdown:
			if group.verdict in ["抢手高价","合意畅销"] and eager.is_empty():
				eager = group.label
			elif group.verdict == "丝贵压价" and frugal.is_empty():
				frugal = group.label
		if not eager.is_empty() and not frugal.is_empty():
			return "%s摸过衣料便说好，%s却嫌这丝锦太贵，说是宁可穿结实的棉麻布，省下几两银子过日子。" % [eager,frugal]
	var actions := {"form":"换作%s","dye":"衣身染成%s","fabric":"用上%s","pattern":"配一道%s"}
	if order.get("pref_dye") == "plain":
		actions["dye"] = "衣身留着本色"
	if order.get("pref_pattern","plain") == "plain":
		actions["pattern"] = "留个素面"
	for key in ["form","dye","fabric","pattern"]:
		if match_flags[key] or preferences[key] == "":
			continue
		var action: String = actions[key]
		if "%s" in action:
			action = action % preferences[key]
		return voice[1] + action + "，" + voice[2]
	return voice[0]
