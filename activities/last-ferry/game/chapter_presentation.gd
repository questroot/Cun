extends RefCounted
## Presentational positions never write items, evidence, consent or ending guards.
const BEATS := {
 "close_ledger":["陶婶：两份，别又抄成一份。","阿禾：前天不是今天。我把今天的记清。"],
 "carry_wick":["周伯：再亮一点，河上看得见。","阿禾：白天没这么费。\n周伯：今夜不是白天。"],
 "count_tools":["老葛：缺这个，知道了。别找。我还有一把。","许宁：那一声到底是什么？\n老葛：别拿我这一次，说别人等的也全没有。"],
 "mother_call":["巷内母亲：饭放着呢！","老葛转身：我把这只缝完！"],
 "ge_return":["老葛转回摊边，收好锥子。","鞋还没缝完。他将袋口收好，坐回原处。"],
 "repair_space":["周伯：收这个，不是收她。","他起身让出灯架一侧：底下扶稳。钟我来敲。"],
 "steady_lamp":["周伯：你拆，我扶住。","灯不晃了。他没有替你摘罩，也没有替你作答。"],
 "stow_board":["沈渡：岸上等一下。","踏板收稳了：你仍站在岸上。"],
 "offer_tag":["许宁：这个……是不是该给我？","沈渡：交班的。挂回岸棚。"],
 "withdraw_hand":["沈渡收回公用牌，留出岸路。","没有人替你决定是否靠近。"]}
const EVENTS := {
 "paper":["house","xu",Vector2(505,390),"许宁把湿纸翻背。无字。半哨放在旁边，她没说是谁写的。"],
 "ledger":["street","tao",Vector2(260,330),"陶婶挡住落笔处：今天的自己记。两份，别又抄成一份。"],
 "lamp":["shelter","zhou",Vector2(250,360),"周伯将罩扶回：底架旧，别拧。新线与旧灯并不相配。"],
 "bell":["shelter","zhou",Vector2(550,240),"钟绳的结碰到壁，挂孔是空的。\n周伯：先别拉断。"],
 "verify":["shelter","zhou",Vector2(620,390),"周伯擦去底座积灰：我放的。怕桥通了，她再找不到。"],
 "waiting_plan":["shelter","zhou",Vector2(490,390),"周伯摸着罩扣：收这个，不是收她。\n他将手改扶底座，让出灯架一侧。"],
 "remove_shade":["shelter","player",Vector2(250,360),"白罩放到架旁。周伯扶住底座：稳了。"],
 "retrieve_tongue":["shelter","player",Vector2(250,360),"解开棉线，铜舌离开灯罩。\n周伯：先别拉线，解开。"],
 "install_tongue":["shelter","player",Vector2(550,240),"薄端挂进孔，轻推。周伯听见才缩回手：还响。"],
 "light_yellow":["shelter","zhou",Vector2(740,540),"周伯握起钟柄：棚里听见，河上不一定。到阶上。钟我来。"],
 "closing_ring":["steps","closing_zhou",Vector2(590,410),"周伯：船靠旧阶，活人不登船。\n沈渡：听见了。"],
 "closing_silent":["steps","closing_zhou",Vector2(590,410),"周伯松开钟柄。沈渡收回踏板：今夜没有新客。"],
 "closing_speak":["steps","closing_zhou",Vector2(590,410),"灯还在。不是让谁上船的灯。\n周伯：嗯。"],
 "return":["steps","xu",Vector2(505,390),"半哨交到本人手边，红绳从父亲指间滑过去。\n许宁收回空手：不是让你替我忘。"],
 "release_rope":["steps","release_scene",Vector2(590,410),"沈渡换手松一圈，再抽绳尾。\n那边也应了。你们留岸上。"],
 "danger":["street","tao",Vector2(300,310),"陶婶退向干台：这边先托住。\n箱底湿了。别把没继续泡水写成没损耗。"],
 "closing_dawn":["shelter","zhou",Vector2(455,430),"周伯递出新告示：贴低点，小孩够得着看。\n腿得找时间看。今天先贴。"],
 "release_dawn":["street","tao",Vector2(260,330),"陶婶：他睡晚了，别去敲门催。他醒了自己吃。\n日渡照开，夜船的灯影已不在。"],
 "roof_inspect":["house","roof_ge",Vector2(635,490),"老葛指着两片错瓦：瓦和梁两件事，午后再谈。\n纸上两栏都没有完工勾。"],
 "leave_contact":["street","tao",Vector2(260,330),"有消息给我。我还不能说会住多久。\n陶婶收好联络，没有替她决定。"]}
var line := ""
var positions: Dictionary = {}
var event: Dictionary = {}
var event_time := 0.0
var delegate_id := ""
var delegate_place := ""
var delegate_time := 0.0
var last_place := ""

func reset() -> void:
 line = ""
 positions.clear()
 event.clear()
 delegate_id = ""
 delegate_time = 0.0
 last_place = ""

func begin(host: Node2D, id: String) -> bool:
 if not host.story.chapter_begin(id): return false
 host.close_modal()
 line = str(BEATS[id][0])
 return true

func after_action(host: Node2D, id: String, success: bool) -> void:
 if not success: return
 if EVENTS.has(id):
  var data: Array = EVENTS[id]
  event = {"place":host.story.s.place,"actor":data[1],"target":data[2],"origin":position(data[1],data[2]-Vector2(30,0)),"id":id}
  event_time = 0.0
  line = data[3]
 if host.story.s.ending == "flood":
  line = "陶婶：凳子放下，人先到这边！\n周伯松开凳沿。白灯熄下，钟封存，居民沿高侧撤离。"
  event = {"place":host.story.s.place,"actor":"tao","origin":Vector2(260,330),"target":Vector2(300,310),"id":"evacuate"}
  event_time = 0.0

func delegate_question(host: Node2D, id: String) -> bool:
 if host.story.s.identity != "he" or id not in ["xu_voice","shen"]: return false
 if not host.story.flag("xu_help") or not host.story.has("covenant"): return false
 if id == "shen" and not host.story.has("xu_wish"): return false
 if host.story.has("xu_wish" if id == "xu_voice" else "shen_wish"): return false
 if not delegate_id.is_empty(): return true
 delegate_id = id
 delegate_place = host.story.s.place
 delegate_time = 0.0
 line = "阿禾：你能当面问他愿不愿结束这一程？不愿就别替他答。\n许宁：你留这里。问完我回来。"
 host.close_modal()
 return true

func apply(host: Node2D) -> void:
 for obj in host.scene_objects:
  if positions.has(obj.id): obj.pos = positions[obj.id].position

func step(host: Node2D, delta: float) -> void:
 if not host.started: return
 if last_place != host.story.s.place:
  event.clear()
  line = ""
  delegate_id = ""
  last_place = host.story.s.place
 var before: Dictionary = host.story.chapter_view()
 var frozen: bool = host.paused or host.modal_open
 host.story.chapter_tick(delta,frozen)
 positions.clear()
 for endpoint in host.story.chapter_endpoints(): positions[endpoint.actor] = endpoint
 var active: Dictionary = host.story.chapter_view()
 if not active.is_empty():
  positions[active.actor] = active
  line = str(BEATS[active.id][0 if float(active.progress)<0.5 else 1])
 elif not before.is_empty(): line = str(BEATS[before.id][1])
 if not event.is_empty() and event.place == host.story.s.place:
  if not frozen: event_time += minf(delta,0.1)
  var fraction := clampf(event_time/1.2,0,1)
  if not positions.has(event.actor): positions[event.actor] = {"position":event.origin.lerp(event.target,smoothstep(0,1,fraction)),"pose":event.id,"progress":fraction}
  if event_time>7: event.clear(); line=""
 if not delegate_id.is_empty():
  if host.story.s.place != delegate_place: delegate_id=""
  else:
   if not frozen: delegate_time += minf(delta,0.1)
   var fraction := clampf(delegate_time/1.2,0,2)
   var amount := fraction if fraction<1 else 2-fraction
   positions.xu = {"position":Vector2(505,430).lerp(Vector2(570,355),amount),"pose":"ask_then_return","progress":amount}
   if fraction>=2:
    var id := delegate_id
    delegate_id=""
    if host.story.act(id): line="许宁走回干阶："+host.story.notice
 apply(host)
 if not active.is_empty() or not before.is_empty() or not event.is_empty() or not delegate_id.is_empty(): host.queue_redraw()

func position(actor: String, fallback: Vector2) -> Vector2:
 return positions[actor].position if positions.has(actor) else fallback

func next_for(host: Node2D, actor: String) -> String:
 var ids: Array = []
 if actor == "tao" and host.story.s.identity == "he": ids = ["close_ledger"]
 if actor == "ge": ids = ["count_tools","mother_call","ge_return"]
 if actor == "zhou": ids = ["carry_wick","repair_space","steady_lamp"] if host.story.s.identity == "he" else ["repair_space","steady_lamp"]
 if actor in ["shen","mooring"] and host.story.s.identity == "xu": ids = ["stow_board","offer_tag","withdraw_hand"]
 for id in ids:
  if host.story.flag("chapter_"+id): continue
  var beat: Array = host.story.CHAPTER_ACTIONS[id]
  if host.story.s.place != beat[0] or not host.story.s.ending.is_empty(): continue
  var requirement: String = beat[5]
  if requirement in ["dusk","night"] and host.story.s.phase != requirement: continue
  if requirement == "tools" and not host.story.flag("tool_returned"): continue
  if requirement == "consent" and not host.story.flag("consent"): continue
  if id == "carry_wick" and not host.story.flag("delivered"): continue
  if id in ["stow_board","offer_tag","withdraw_hand"] and host.story.flag("boat_arrival_pending"): continue
  if id in ["offer_tag","withdraw_hand"] and (host.story.item("旧渡牌") or host.story.flag("ferry_tag_returned") or host.story.flag("meet_done")): continue
  if requirement not in ["dusk","night","tools","consent"] and not host.story.flag("chapter_"+requirement): continue
  return id
 return ""

func draw_actor_gesture(host: Node2D, actor: String, origin: Vector2) -> void:
 if not positions.has(actor): return
 var state: Dictionary = positions[actor]
 var progress := float(state.get("progress",1.0))
 var extent := sin(progress*PI)*16.0
 host.record_draw("draw_line",[origin+Vector2(8,-8),origin+Vector2(14+extent,-16),Color("c6b49a"),3.0])
 if state.pose == "carry_wick": host.record_draw("draw_rect",[Rect2(origin+Vector2(7+extent,-22),Vector2(19,9)),Color("d7c7a3")])

func draw_caption(host: Node2D) -> void:
 if line.is_empty() or host.modal_open: return
 host.record_draw("draw_rect",[Rect2(55,555,745,65),Color("25363c")],true)
 var lines := line.split("\n")
 for i in range(mini(lines.size(),2)):
  host.record_draw("draw_string",[host.font,Vector2(65,580+25*i),lines[i],HORIZONTAL_ALIGNMENT_LEFT,725,17,Color("dccfaf")],true)

func draw_extra(host: Node2D) -> void:
 if not delegate_id.is_empty() and positions.has("xu"):
  var pos: Vector2 = positions.xu.position
  host.cohesive_kit.actor(host,"protagonist_E",pos+Vector2(0,24))
 if not event.is_empty() and event.actor == "player": draw_actor_gesture(host,"player",host.player)
 if host.story.item("拆下的铜舌"):
  host.record_draw("draw_rect",[Rect2(host.player+Vector2(12,-12),Vector2(4,17)),Color("b9a075")])
 if host.story.s.place == "shelter" and host.story.flag("shade_off"):
  host.record_draw("draw_arc",[Vector2(280,380),12,PI,TAU,12,Color("b8c0c0"),3])
 if host.story.s.place == "steps" and host.story.s.phase == "night" and not host.story.flag("boat_arrival_pending"):
  var shen := position("shen",Vector2(685,420))
  host.record_draw("draw_circle",[shen-Vector2(0,14),9,Color("bba58c")])
  host.record_draw("draw_rect",[Rect2(shen+Vector2(-9,-4),Vector2(18,25)),Color("50666a")])
  draw_actor_gesture(host,"shen",shen)
