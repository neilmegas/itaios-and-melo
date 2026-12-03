class_name HUD
extends CanvasLayer
## Buttons that stay on screen while playing. Runs on CanvasLayer 10 (CLAUDE.md section 3).
##
## Now: the City Map button in the top-left corner (M does the same).
## Icon: art/ui/ui_hud_map.png, or a built-in pixel scroll-map while it is missing.
## Its hover label comes from data/ui/hud.json.

## Emitted when the player clicks the map button.
signal map_requested()

const MAP_ICON_PATH := "res://art/ui/ui_hud_map.png"
## A rolled-out map of Athens: parchment, a blue sea, a red route, a gold pin.
const MAP_GLYPH := [
	"nn..........nn",
	"nppppppppppppn",
	"nppppppyyppppn",
	"nppppppyypppbn",
	"npprrppprpppbn",
	"nppprprrppbbbn",
	"nppppprpppbbbn",
	"npggpprppbbbbn",
	"nggggrpppbbbbn",
	"npggpppppbbbbn",
	"nppppppppppppn",
	"nn..........nn",
]
## How far (whole pixels) the button hops up while hovered.
const HOVER_HOP := 1

@onready var _map_button: TextureButton = $MapButton

var _map_button_base: Vector2 = Vector2.ZERO


func _ready() -> void:
	_map_button.texture_normal = PixelGlyph.art_or_glyph(MAP_ICON_PATH, MAP_GLYPH)
	_map_button.size = _map_button.texture_normal.get_size()
	_map_button.set_meta(GameUI.META_CURSOR_LABEL, GameData.get_ui_text("hud", "map_button"))
	_map_button_base = _map_button.position
	_map_button.pressed.connect(func() -> void: map_requested.emit())
	_map_button.mouse_entered.connect(_set_hover.bind(true))
	_map_button.mouse_exited.connect(_set_hover.bind(false))


func _set_hover(hovered: bool) -> void:
	_map_button.position = _map_button_base - Vector2(0, HOVER_HOP if hovered else 0)
