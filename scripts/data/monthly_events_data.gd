class_name MonthlyEventsData
extends RefCounted

## Static data for seasonal events shown at month end.
## Each season has 2-3 events; one is picked randomly each month.

# Effect types:
#   troops_all    — +value troops to all deployed allies
#   attack_all    — +value ATK to all deployed allies
#   defense_all   — +value DEF to all deployed allies
#   heal_all      — +value HP to all deployed allies
#   troops_loss_all — -value troops from all deployed allies
#   code_refresh_all — restore all generals' code types to original
#   nothing       — flavor only, no mechanical effect
#
# A choice may use "effects" (Array) for compound effects,
# or a single "effect" + "value" for simple ones.

const EVENTS := {
	"春": [
		{
			"id": "spring_code_refresh",
			"title": "コード・リフレッシュ",
			"description": "ノット『コードのキャッシュをクリアしました』\n全将軍のコードを初期状態に復元できます。",
			"choices": [
				{
					"label": "リフレッシュする",
					"description": "全コード初期化",
					"effect": "code_refresh_all",
					"value": 0,
					"result_text": "全将軍のコードが初期状態に戻った！\n召喚システムが新鮮になった！",
				},
				{
					"label": "見送る",
					"description": "影響なし",
					"effect": "nothing",
					"value": 0,
					"result_text": "コードはそのまま維持された。",
				},
			],
		},
		{
			"id": "spring_harvest",
			"title": "豊作の恵み",
			"description": "今月は作物が豊かに実った。\nこの恵みをどう活かすか？",
			"choices": [
				{
					"label": "兵を募る",
					"description": "兵士+5",
					"effect": "troops_all",
					"value": 5,
					"result_text": "新たな兵が加わった！\n全味方の兵士+5",
				},
				{
					"label": "訓練する",
					"description": "攻撃+3",
					"effect": "attack_all",
					"value": 3,
					"result_text": "厳しい訓練の成果が出た！\n全味方の攻撃+3",
				},
			],
		},
		{
			"id": "spring_hanami",
			"title": "花見の宴",
			"description": "桜が満開だ。\n将軍たちの士気を高める好機。",
			"choices": [
				{
					"label": "宴を楽しむ",
					"description": "HP+10",
					"effect": "heal_all",
					"value": 10,
					"result_text": "花見で心身が癒された！\n全味方のHP+10",
				},
				{
					"label": "偵察に出す",
					"description": "防御+2",
					"effect": "defense_all",
					"value": 2,
					"result_text": "偵察で敵陣の弱点を把握した！\n全味方の防御+2",
				},
			],
		},
		{
			"id": "spring_merchant",
			"title": "旅の商人",
			"description": "旅の商人が珍しい品を持ってやってきた。\n何を買い求めるか？",
			"choices": [
				{
					"label": "武器を買う",
					"description": "攻撃+5 / 兵士-3",
					"effects": [
						{"effect": "attack_all", "value": 5},
						{"effect": "troops_loss_all", "value": 3},
					],
					"result_text": "良い武器が手に入った！\n全味方の攻撃+5、兵士-3",
				},
				{
					"label": "兵糧を買う",
					"description": "兵士+3",
					"effect": "troops_all",
					"value": 3,
					"result_text": "兵糧が行き届いた！\n全味方の兵士+3",
				},
			],
		},
	],
	"夏": [
		{
			"id": "summer_heat",
			"title": "猛暑到来",
			"description": "厳しい暑さが続いている。\nこの暑さにどう対処するか？",
			"choices": [
				{
					"label": "鍛錬する",
					"description": "攻撃+4",
					"effect": "attack_all",
					"value": 4,
					"result_text": "炎天下の鍛錬で強くなった！\n全味方の攻撃+4",
				},
				{
					"label": "休息する",
					"description": "HP+15",
					"effect": "heal_all",
					"value": 15,
					"result_text": "しっかり休んで体力回復！\n全味方のHP+15",
				},
			],
		},
		{
			"id": "summer_festival",
			"title": "夏祭り",
			"description": "領内で夏祭りが開催される。\n将軍として何をすべきか？",
			"choices": [
				{
					"label": "祭りに参加",
					"description": "兵士+4",
					"effect": "troops_all",
					"value": 4,
					"result_text": "祭りの活気に引かれ志願兵が！\n全味方の兵士+4",
				},
				{
					"label": "守りを固める",
					"description": "防御+3",
					"effect": "defense_all",
					"value": 3,
					"result_text": "防備を強化した！\n全味方の防御+3",
				},
			],
		},
	],
	"秋": [
		{
			"id": "autumn_harvest_fest",
			"title": "収穫祭",
			"description": "秋の収穫を祝う季節。\n実りの恩恵をどう使うか？",
			"choices": [
				{
					"label": "宴を開く",
					"description": "HP+20",
					"effect": "heal_all",
					"value": 20,
					"result_text": "盛大な宴で士気が上がった！\n全味方のHP+20",
				},
				{
					"label": "兵を集める",
					"description": "兵士+6",
					"effect": "troops_all",
					"value": 6,
					"result_text": "収穫の余裕で兵を増強！\n全味方の兵士+6",
				},
			],
		},
		{
			"id": "autumn_ronin",
			"title": "落武者の訪問",
			"description": "戦に敗れた武者たちが訪ねてきた。\n彼らをどうするか？",
			"choices": [
				{
					"label": "雇い入れる",
					"description": "兵士+8 / 防御-2",
					"effects": [
						{"effect": "troops_all", "value": 8},
						{"effect": "defense_all", "value": -2},
					],
					"result_text": "落武者を受け入れた！\n全味方の兵士+8、防御-2",
				},
				{
					"label": "追い返す",
					"description": "防御+3",
					"effect": "defense_all",
					"value": 3,
					"result_text": "規律を守り防備を強化！\n全味方の防御+3",
				},
			],
		},
	],
	"冬": [
		{
			"id": "winter_snow",
			"title": "大雪",
			"description": "大雪が降り積もり行軍が困難に。\nこの苦境をどう乗り越えるか？",
			"choices": [
				{
					"label": "耐え抜く",
					"description": "攻撃+5 / 兵士-3",
					"effects": [
						{"effect": "attack_all", "value": 5},
						{"effect": "troops_loss_all", "value": 3},
					],
					"result_text": "厳寒を耐え抜き精鋭が残った！\n全味方の攻撃+5、兵士-3",
				},
				{
					"label": "退避する",
					"description": "影響なし",
					"effect": "nothing",
					"value": 0,
					"result_text": "安全に退避した。\n被害はなかった。",
				},
			],
		},
		{
			"id": "winter_training",
			"title": "寒中修行",
			"description": "寒さの中で心身を鍛える好機。\n将軍たちにどう指示する？",
			"choices": [
				{
					"label": "厳しく鍛える",
					"description": "攻撃+6 / 兵士-2",
					"effects": [
						{"effect": "attack_all", "value": 6},
						{"effect": "troops_loss_all", "value": 2},
					],
					"result_text": "過酷な修行で戦力が上がった！\n全味方の攻撃+6、兵士-2",
				},
				{
					"label": "休ませる",
					"description": "HP+10",
					"effect": "heal_all",
					"value": 10,
					"result_text": "しっかり休養を取った！\n全味方のHP+10",
				},
			],
		},
		{
			"id": "winter_yearend",
			"title": "年末の宴",
			"description": "一年の終わりを祝う時。\n来年に向けてどう備えるか？",
			"choices": [
				{
					"label": "盛大に祝う",
					"description": "HP+15 / 兵士+3",
					"effects": [
						{"effect": "heal_all", "value": 15},
						{"effect": "troops_all", "value": 3},
					],
					"result_text": "盛大な宴で皆の士気が上がった！\n全味方のHP+15、兵士+3",
				},
				{
					"label": "作戦会議",
					"description": "攻撃+3 / 防御+3",
					"effects": [
						{"effect": "attack_all", "value": 3},
						{"effect": "defense_all", "value": 3},
					],
					"result_text": "綿密な作戦を練った！\n全味方の攻撃+3、防御+3",
				},
			],
		},
	],
}
