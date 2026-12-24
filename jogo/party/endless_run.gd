class_name EndlessRun
extends RefCounted
## Uma partida do "Só mais uma": rodadas seguidas, com os cascos valendo de uma para a outra.

const SECONDS := 80.0
const START_CASCOS := 9
## Cascos que chegam a cada rodada vencida.
const REFILL := 2
const MAX_CASCOS := 14
## Pontos por pessoa que a meta sobe a cada rodada. A primeira começa em dois degraus.
const GOAL_STEP := 100

var round_number := 1
var score := 0
var cascos := START_CASCOS
var perks: Array[String] = []
var trouble := ""
## Já sorteada, para a tela de escolha avisar o que vem.
var next_trouble := ""
var choices: Array[String] = []
var rng := RandomNumberGenerator.new()
## Alguma rodada foi jogada no modo tranquilo: vale recorde em casa, não no placar mundial.
var relaxed := false

var _recent: Array[String] = []
var _to_beat := 0


## `fixed` repete o mesmo sorteio, para os testes.
func begin(fixed: int = 0) -> void:
	_to_beat = int(Save.data.endless[str(Game.players)].score)
	if fixed != 0:
		rng.seed = fixed
	else:
		rng.randomize()
	next_trouble = _draw_trouble()


func mods() -> Mods:
	var result := Mods.new()
	for id in perks:
		result.perk(id)
	# "Mais cascos" já entrou na conta quando foi escolhida.
	result.cascos = 0
	if not trouble.is_empty():
		result.trouble(trouble)
	if Save.setting("calm"):
		relaxed = true
		result.calm()
		result.cascos = 0
	return result


## Pontos que a rodada precisa render para a festa seguir. `ahead` espia as próximas.
func goal(players: int, ahead: int = 0) -> int:
	var value := GOAL_STEP * players * (round_number + ahead + 1)
	return value * 6 / 10 if Save.setting("calm") else value


## A cada rodada chega mais gente e todo mundo espera menos.
func guests(players: int) -> int:
	return mini(4 + players + (round_number - 1) * 2 / 3, 10 + players)


func patience() -> float:
	return maxf(0.5, 1.0 - 0.04 * float(round_number - 1))


## Grava o recorde com o que foi feito até aqui: vale na derrota, na rodada vencida e na
## desistência. Devolve se passou do recorde que havia quando a partida começou.
func bank(points: int) -> bool:
	Platform.submit_endless(Game.players, round_number, score + points, relaxed)
	return score + points > _to_beat


func finish_round(points: int, cascos_left: int) -> void:
	score += points
	cascos = maxi(cascos_left, mini(cascos_left + REFILL, MAX_CASCOS))
	choices = _draw_choices()


func choose(perk: String) -> void:
	perks.append(perk)
	if perk == "mais_cascos":
		cascos = mini(cascos + 3, MAX_CASCOS + 3)
	round_number += 1
	trouble = next_trouble
	next_trouble = _draw_trouble()


func _draw_choices() -> Array[String]:
	var pool: Array[String] = []
	for id in Mods.PERKS:
		if perks.count(id) >= Mods.LIMIT.get(id, 3):
			continue
		pool.append(id)
	var picked: Array[String] = []
	while picked.size() < 3 and not pool.is_empty():
		picked.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return picked


func _draw_trouble() -> String:
	var pool := Mods.TROUBLES.filter(func(id: String) -> bool: return not id in _recent)
	var id: String = pool[rng.randi_range(0, pool.size() - 1)]
	_recent.append(id)
	if _recent.size() > 5:
		_recent.pop_front()
	return id
