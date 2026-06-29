# Hanjuku Hero Online - 開発状況

最終更新: 2026-02-12

---

## 2026-02-12: 画像読み込みシステム＋バグ修正＋バランス調整

### A. 画像読み込みシステム（全てPNG未配置時はプロシージャルにフォールバック）

#### 1. MAPタイルセット (region_controller.gd + sprite_loader.gd)
- **ファイル**: `assets/maps/tileset.png`（1ファイル共有）
- **フォーマット**: 7列(タイル種別) × N行(ステージ) — 各タイル16×16px
- 列順: road(0), plain(1), mountain(2), water(3), neon(4), shrine(5), bridge(6)
- 行順: row0=r1_pacifica, row1=r2_eurozone, row2=r3_northrim, ...
- `SpriteLoader.load_tileset_image()` で全体読み込み → `get_tileset_row()` で行選択
- 横の列数は将来拡張可能

#### 2. バトル背景 (battle_scene.gd + sprite_loader.gd)
- **ファイル**: `assets/maps/battle_bg/battle_bg_{terrain}.png`（地形別1枚）
- **サイズ**: 1280×720px
- terrain名: grass, mountain, river, bridge, road, neon, shrine, plain
- grassがデフォルトフォールバック
- `_bg_sprite: Sprite2D` でz_index=-10に配置、`_draw()`をスキップ

#### 3. 城スプライト (castle.gd)
- **ファイル**: `assets/maps/castles/castle_player.png`, `castle_enemy.png`, `castle_neutral.png`
- **サイズ**: 64×64px（ランタイムスケールなし）
- PNG存在時はプロシージャル城本体をスキップ（駐屯バッジ・名前は常時表示）
- `_update_castle_sprite()`で占領時にチーム別画像を切り替え

#### 4. バトル将軍スプライト (general.gd)
- **サイズ**: 128×128px（ランタイムスケールなし）
- `SpriteLoader.load_character_sprite()` で読み込み、方向別フォールバック(_down等)あり

### B. バグ修正

#### 1. 召喚中E多重押し防止 (battle_scene.gd)
- `summoning_in_progress`フラグを`_input`レベルでもチェック
- `event.is_echo()`でキーリピート防止
- 召喚カットシーン中・失敗・暴走・バトル終了時にフラグ管理

#### 2. 敵の二重攻撃修正 (battle_scene.gd)
- `_spawn_monster()`で`_start_egg_turn()`が2回呼ばれていた問題を修正（1回に）

#### 3. モンスター出現中のE連続召喚防止 (battle_scene.gd)
- `summoning_in_progress`フラグで召喚プロセス全体をガード

#### 4. Array[Vector2]型エラー修正 (region_controller.gd)
- `set_move_path()`への引数を`[pos] as Array[Vector2]`でキャスト

### C. MAP操作改善

#### 1. ユニット選択の簡素化 (region_controller.gd + map_general.gd)
- 黄色い選択リング(`is_selected`)を完全削除
- クリックで選択→移動先クリックで移動命令→即選択解除
- 複数ユニットを連続クリックで追加選択可、移動先クリックで全員移動＋全解除
- 右クリックで全選択解除

### D. 戦闘バランス調整 (general.gd)

#### 将軍ATK/DEFの反映割合を大幅増加
| 項目 | 旧式 | 新式 |
|-----|------|------|
| 押し込み力 | `troops×2.0 + mash×10` | `ATK×1.0 + troops×0.8 + mash×10` |
| 衝突ダメージ | `push_force×0.5` | `ATK×1.5 + troops×0.5 − 相手DEF×0.8` |

### E. その他

- 日にち経過速度5倍化: `seconds_per_day` 10.0→2.0 (game_calendar.gd)

---

## 2026-02-11: 動的画像アセット読み込みシステムの実装

### 概要
PNGスプライトの動的読み込みシステムを実装。ファイルが存在すれば読み込み、なければプレースホルダーで動作する非破壊的なアセット管理システムを構築。

### 実装内容

#### 1. SpriteLoaderユーティリティクラス (scripts/utils/sprite_loader.gd)
動的スプライト読み込みのための静的ユーティリティクラスを新規作成。

**主要機能:**
- `load_character_sprite(sprite_id, role)` - キャラクタースプライト読み込み
- `load_character_sprite_directional(sprite_id, role, direction)` - 4方向スプライト読み込み
- `load_monster_sprite(monster_id, region_folder)` - モンスタースプライト読み込み
- `load_monster_sprite_defeated(monster_id, region_folder)` - やられスプライト読み込み
- `load_castle_sprite(owner_team)` - 城スプライト読み込み
- `get_role_folder(role)` - ロール名からフォルダ名への変換
- `get_region_folder(region_id)` - リージョンIDからフォルダ名への変換

**特徴:**
- `ResourceLoader.exists()`による事前チェック
- ファイルが存在しない場合は`null`を返し、呼び出し側でプレースホルダーを使用
- 詳細なデバッグログ出力

#### 2. 4方向スプライトシステム (scripts/world/map_general.gd)
ワールドマップでの将軍ユニットに4方向スプライト対応を追加。

**実装詳細:**
- 移動方向（up, down, left, right）を自動検出
- `_update_direction_sprite(direction)` - 移動ベクトルから方向を判定してスプライト切り替え
- `directional_sprites: Dictionary` - 各方向のスプライトをキャッシュ
- 4方向スプライトがない場合は単一スプライトで動作（後方互換性）

**ファイル命名規則:**
```
assets/characters/generals/rio_up.png
assets/characters/generals/rio_down.png
assets/characters/generals/rio_left.png
assets/characters/generals/rio_right.png
```

#### 3. モンスターやられスプライトシステム (scenes/units/egg_monster.gd)
モンスターの撃破時にやられスプライトに切り替えるシステムを実装。

**実装詳細:**
- `_switch_to_defeated_sprite()` - やられスプライトへの切り替え
- `cached_monster_id`, `cached_region_folder` - スプライト情報をキャッシュ
- Tweenアニメーション - 1.2秒かけて透明度30%までフェードアウト
- やられスプライトがない場合は視覚効果（暗く半透明）で代替

**ファイル命名規則:**
```
assets/monsters/region1_pacifica/r1_neon_fox_defeated.png
```

**戦闘終了タイミング調整 (scenes/battle/battle_scene.gd):**
- `_on_monster_defeated()` - やられスプライト表示のため1.5秒待機を追加
- フェードアウトアニメーションとの組み合わせで自然な演出

#### 4. スプライト表示の技術的修正

**問題:** `@onready var sprite: Sprite2D = $Sprite2D`が`initialize()`実行時に未初期化

**解決策:**
1. `battle_scene.gd` - `_spawn_monster()`で`add_child()`を`initialize()`の前に配置
2. `egg_monster.gd` - `_setup_sprite()`内で`get_node_or_null("Sprite2D")`による直接取得
3. `battle_scene.gd` - `await _spawn_monster()`で非同期処理を正しく待機

**修正箇所:**
```gdscript
# battle_scene.gd (_spawn_monster)
active_monster = EggMonsterScene.instantiate()
monsters_container.add_child(active_monster)  # initialize()の前に配置
active_monster.initialize(data)

# egg_monster.gd (_setup_sprite)
var sprite_node: Sprite2D = get_node_or_null("Sprite2D")  # @onreadyに依存しない
```

#### 5. モンスター戦闘システムの修正

**問題:** モンスター召喚後にターンシステムが開始されない

**解決策:**
- `_spawn_monster()`の最後に`_start_egg_turn()`を追加
- `_ally_summon_egg()`, `_enemy_summon_egg()`で`await _spawn_monster()`を追加

---

## ファイル構造

### 新規作成
```
scripts/utils/sprite_loader.gd          # スプライト読み込みユーティリティ
```

### 主要変更
```
scripts/world/map_general.gd            # 4方向スプライト対応
scenes/units/egg_monster.gd             # やられスプライト対応
scenes/battle/battle_scene.gd           # 非同期処理修正、ターン開始追加
scripts/world/castle.gd                 # 城スプライト読み込み追加
scenes/units/general.gd                 # キャラクタースプライト読み込み追加
```

---

## アセット配置ガイド

### MAPタイルセット（全ステージ共有）
```
assets/maps/tileset.png         # 7列×N行 (各16×16px)
                                # 列: road,plain,mountain,water,neon,shrine,bridge
                                # 行: row0=r1_pacifica, row1=r2_eurozone, ...
```

### バトル背景（地形別1枚画像）
```
assets/maps/battle_bg/
├── battle_bg_grass.png         # 1280×720px (デフォルト)
├── battle_bg_mountain.png
├── battle_bg_river.png
├── battle_bg_bridge.png
├── battle_bg_road.png
├── battle_bg_neon.png
├── battle_bg_shrine.png
└── battle_bg_plain.png
```

### 城スプライト
```
assets/maps/castles/
├── castle_player.png    # 64×64px 味方の城
├── castle_enemy.png     # 64×64px 敵の城
└── castle_neutral.png   # 64×64px 中立の城
```

### キャラクター（将軍）
```
assets/characters/generals/
├── rio.png              # 128×128px バトル用（単一スプライト）
├── rio_up.png           # 32×32px ワールドマップ用
├── rio_down.png
├── rio_left.png
└── rio_right.png
```

### モンスター
```
assets/monsters/region1_pacifica/
├── r1_neon_fox.png           # 通常
├── r1_neon_fox_defeated.png  # やられ
├── r1_taiko_golem.png
└── r1_taiko_golem_defeated.png
```

---

## 動作確認済み

- ✅ キャラクタースプライト読み込み（rio.png）
- ✅ モンスタースプライト読み込み（r1_neon_fox.png）
- ✅ 4方向スプライト切り替え（ワールドマップ）
- ✅ やられスプライト表示＋フェードアウトアニメーション
- ✅ ファイル未配置時のプレースホルダー動作
- ✅ モンスター召喚→戦闘参加→撃破の一連の流れ

---

## 既知の制限事項

- 戦闘シーンのGeneralは4方向スプライト未対応（左右のみで十分なため）
- アニメーションスプライト（複数フレーム）は未対応（現状は静止画のみ）
- スプライトサイズは自動調整なし（アセット側で適切なサイズを用意する必要あり）

---

## 次のステップ候補

1. **アニメーションスプライト対応**
   - AnimatedSprite2Dへの移行
   - 待機、移動、攻撃、召喚アニメーション

2. **エフェクトシステム**
   - 攻撃エフェクト
   - ダメージ表示
   - 召喚演出

3. **UI画像対応**
   - ポートレート（会話用立ち絵）
   - アイコン（スキル、アイテム）

4. **残りのCode of Planetキャラクター実装**
   - 地域2-10のボス＋幹部
   - 対応するモンスター
