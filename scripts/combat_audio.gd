extends Node

const RATE: int = 22050
var clips: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var cursor: int = 0
var last_impact_usec:int=-100000
var last_warning_usec:int=-100000

func _ready() -> void:
 for i in 8:
  var player := AudioStreamPlayer.new()
  player.volume_db = -20
  add_child(player)
  players.append(player)
 for kind in ["arrow","ice","dagger","bolt","fire","soul","star","lightning","hit","enemy_warn","boss_warn","enemy_strike","boss_strike"]:
  clips[kind] = synthesize(kind)

func play_kind(kind: String, impact: bool = false) -> void:
 if players.is_empty(): return
 if kind in ["enemy_warn","boss_warn"]:
  var now:int=Time.get_ticks_usec()
  if kind=="enemy_warn" and now-last_warning_usec<180000:return
  last_warning_usec=now
 if impact:
  var now:int=Time.get_ticks_usec()
  if now-last_impact_usec<35000:return
  last_impact_usec=now
 var player: AudioStreamPlayer = players[cursor]
 cursor = (cursor + 1) % players.size()
 player.stream = clips.get("hit" if impact else kind,clips["hit"])
 player.pitch_scale = 1.0
 player.play()

func stop_all() -> void:
 for player in players:
  player.stop()
  player.stream = null

func drain() -> void:
 stop_all()
 # AudioServer releases stopped voices asynchronously, also in fast tests.
 var deadline: int = Time.get_ticks_msec() + 200
 while Time.get_ticks_msec() < deadline:
  await get_tree().process_frame

func _exit_tree() -> void:
 stop_all()
 clips.clear()
 players.clear()

func synthesize(kind: String) -> AudioStreamWAV:
 var length: float = 0.16 if kind in ["fire","soul","lightning"] else 0.095
 if kind in ["boss_warn","boss_strike"]:length=.30
 elif kind=="enemy_warn":length=.15
 var count := int(RATE * length)
 var data := PackedByteArray()
 data.resize(count * 2)
 var rng := RandomNumberGenerator.new()
 rng.seed = hash(kind)
 for i in count:
  var t := float(i)/RATE
  var u := float(i)/count
  var envelope := sin(minf(u*12.0,1.0)*PI*0.5)*pow(1.0-u,2.5)
  var noise := rng.randf_range(-1,1)
  var wave: float = 0.0
  match kind:
   "arrow","bolt": wave = noise*0.48 + sin(t*TAU*(800.0-500*u))*0.13
   "ice": wave = sin(t*TAU*(1050-400*u))*0.22+sin(t*TAU*1800)*0.14+noise*0.13
   "dagger","star": wave = noise*0.55+sin(t*TAU*(1100-700*u))*0.12
   "fire": wave = noise*0.42+sin(t*TAU*(110-50*u))*0.35
   "soul": wave = sin(t*TAU*(420-150*u))*0.34+sin(t*TAU*720)*0.12
   "lightning": wave = noise*0.50+sin(t*TAU*1450)*0.12
   "enemy_warn": wave = sin(t*TAU*(260+180*u))*.32+noise*.08
   "boss_warn": wave = sin(t*TAU*(125+95*u))*.52+sin(t*TAU*370)*.13
   "enemy_strike": wave = noise*.38+sin(t*TAU*(140-80*u))*.28
   "boss_strike": wave = noise*.36+sin(t*TAU*(72-35*u))*.55
   _: wave = noise*0.28+sin(t*TAU*(190-80*u))*0.48
  var sample := int(clampf(wave*envelope,-1,1)*18000)
  data.encode_s16(i*2,sample)
 var stream := AudioStreamWAV.new()
 stream.format = AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate = RATE
 stream.data = data
 return stream
