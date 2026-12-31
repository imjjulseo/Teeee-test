class_name ShopCard
extends PanelContainer
## 상점 선택 탭의 캐릭터 카드 (기획서 8.5장, E38): 캐릭터 타일, 이름, 아래 알약에 가격(◆ 80) · 선택 · 보유 · Lv 8. 선택권으로 고를 수 있으면 노란 테두리.
## 누르면 chosen으로 알린다 (설명창에서 구매한다). 아직 살 수 없으면 카드와 그림을 어둡게.

signal chosen(character: CharacterData)

var character: CharacterData
var _action_kind: CharacterCollection.Purchase = CharacterCollection.Purchase.CLOSED


func setup(data: CharacterData) -> void:
	character = data
	(%CardBlock as CharacterBlockView).show_character(data)
	(%CardName as FitLabel).show_text(data.display_name)


func show_action(action: CharacterCollection.PurchaseAction) -> void:
	_action_kind = action.kind
	var price: Label = %CardPrice as Label
	price.text = action.card_text
	var can_pick: bool = action.kind == CharacterCollection.Purchase.TICKET
	price.theme_type_variation = &"PillAccentLabel" if can_pick or action.kind == CharacterCollection.Purchase.DIAMOND else &"PillMutedLabel"
	theme_type_variation = &"ShopCardSelectedPanel" if can_pick else &"ShopCardPanel"
	_show_closed(action.kind == CharacterCollection.Purchase.CLOSED)


## 아직 안 열렸으면 언제 열리는지 적힌 알약만 밝게 남긴다.
func _show_closed(closed: bool) -> void:
	var tint: Color = get_theme_color(&"locked_tint", DesignTokens.THEME_TYPE) if closed else Color.WHITE
	self_modulate = tint
	(%CardBlock as Control).modulate = tint
	(%CardName as Control).modulate = tint


func shows_owned() -> bool:
	return _action_kind == CharacterCollection.Purchase.OWNED


func price_text() -> String:
	return (%CardPrice as Label).text


func _on_press_pressed() -> void:
	chosen.emit(character)
