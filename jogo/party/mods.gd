class_name Mods
extends RefCounted
## Os números da partida que uma ajuda, uma encrenca ou o modo tranquilo podem mexer.
##
## O resto do jogo lê daqui. Para criar uma ajuda nova, basta mais um caso em
## `perk` e o texto dela em `locale/textos.csv`.

const PERKS: Array[String] = [
	"isopor_maior", "gelo_seco", "chinelo_novo", "mao_cheia", "primo",
	"mais_cascos", "carvao_bom", "caramelo_adestrado", "fone", "disk_gelada",
	"pagode_90", "pe_firme", "caixa_termica", "fita_crepe", "antiderrapante",
]
## Quantas vezes a mesma ajuda pode sair por partida. Quem não está aqui sai até três.
const LIMIT := {"primo": 1, "caramelo_adestrado": 1, "fone": 1, "antiderrapante": 1, "mao_cheia": 2}

const TROUBLES: Array[String] = [
	"sem_gelo", "sofrencia", "tres_tias", "classico", "toro", "festa_crianca",
	"matilha", "chao_ensaboado", "sede", "casco_fraco", "vizinha_plantao", "dois_cunhados",
	"trenzinho",
]

var capacity := 3
var walk := 1.0
var dash_wait := 0.7
var cooler_slots := 6
## Velocidade de gelar no isopor e de esquentar na mão.
var cooling := 1.0
var warming := 1.0
var basket_trip := 5.0
var cascos := 0
## Quanto o convidado espera e quanto descansa entre um pedido e outro.
var patience := 1.0
var rest := 1.0
var cook := 1.0
var burn_window := 1.0
var no_slip := false
var soapy := false
## Quanto um esbarrão desequilibra a pilha.
var bump := 1.0
var aunt_grip := 1.0
var uncle_speed := 1.0
var dog_trained := false
var helper := false
## Quedas perdoadas por partida.
var tape := 0
## Tempo que uma garrafa derrubada fica no ar.
var fall_time := 0.78
var guests := 0
var aunts := 1
var dogs := 1
var brothers := 1
var kids := 0
var sad_music := false
var only_beer := false
## Eventos a mais na agenda da rodada.
var events: Array[String] = []


func perk(id: String) -> void:
	match id:
		"isopor_maior": cooler_slots += 3
		"gelo_seco": cooling *= 1.6
		"chinelo_novo": walk *= 1.12
		"mao_cheia": capacity = mini(capacity + 1, 5)
		"primo": helper = true
		"mais_cascos": cascos += 3
		"carvao_bom":
			cook *= 1.35
			burn_window *= 1.7
		"caramelo_adestrado": dog_trained = true
		"fone": aunt_grip = 0.0
		"disk_gelada": basket_trip *= 0.55
		"pagode_90": patience *= 1.2
		"pe_firme": bump *= 0.55
		"caixa_termica": warming *= 0.35
		"fita_crepe": tape += 2
		"antiderrapante": no_slip = true


func trouble(id: String) -> void:
	match id:
		"sem_gelo": cooling *= 0.55
		"sofrencia": sad_music = true
		"tres_tias": aunts = 3
		"classico": events.append_array(["18 gol", "50 gol"])
		"toro": events.append_array(["10 chuva", "46 chuva"])
		"festa_crianca": kids = 3
		"matilha": dogs = 3
		"chao_ensaboado": soapy = true
		"sede":
			rest *= 0.45
			only_beer = true
		"casco_fraco": fall_time = 0.36
		"vizinha_plantao": events.append_array(["12 vizinha", "48 vizinha"])
		"dois_cunhados": brothers = 2
		"trenzinho": events.append_array(["8 trenzinho", "32 trenzinho", "56 trenzinho"])


## Opção de acessibilidade: a mesma festa, com mais folga.
func calm() -> void:
	patience *= 1.6
	warming *= 0.6
	bump *= 0.5
	uncle_speed *= 0.8
	aunt_grip *= 0.6
	burn_window *= 1.6
	cascos += 3
	fall_time *= 1.25
