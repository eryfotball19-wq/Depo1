extends RefCounted
const ORDER=["attack","attack_speed","health","crit","crit_power","armor_pen","pierce","lifesteal","regen","dodge","move","range","projectile_speed","projectile_count","area_radius","knockback"]
const DEFINITIONS={
 "attack":{"name":"Saldırı gücü","group":0,"step":0.04,"mode":"scale","max":5,"cost":1,"description":"Silahın temel hasarını güçlendirir."},
 "attack_speed":{"name":"Saldırı hızı","group":0,"step":0.03,"mode":"scale","max":5,"cost":1,"description":"Saniyedeki saldırı serisi artar."},
 "health":{"name":"Azami can","group":1,"step":0.05,"mode":"scale","max":5,"cost":1,"description":"Alabileceğin toplam hasarı artırır."},
 "crit":{"name":"Kritik şansı","group":0,"step":0.015,"mode":"flat","max":5,"cost":1,"description":"Kritik isabet ihtimaline eklenir."},
 "crit_power":{"name":"Kritik hasarı","group":0,"step":0.08,"mode":"flat","max":5,"cost":1,"description":"Kritik vuruş çarpanını artırır."},
 "armor_pen":{"name":"Zırh delme","group":0,"step":0.03,"mode":"flat","max":5,"cost":1,"description":"Düşman savunmasının bir kısmını aşar."},
 "pierce":{"name":"Delici saldırı","group":0,"step":1.,"mode":"flat","max":2,"cost":2,"description":"Mermi ek hedeflerden geçer."},
 "lifesteal":{"name":"Can çalma","group":1,"step":0.10,"mode":"power","max":5,"cost":1,"description":"Edinilmiş can çalmayı güçlendirir. Tek başına can çalma açmaz."},
 "regen":{"name":"Can yenileme","group":1,"step":0.12,"mode":"power","max":5,"cost":1,"description":"Edinilmiş yenilenmeyi güçlendirir. Yetenek veya pasif gerekir."},
 "dodge":{"name":"Kaçınma","group":1,"step":0.01,"mode":"flat","max":5,"cost":1,"description":"Bir saldırıdan sıyrılma ihtimalidir."},
 "move":{"name":"Hareket hızı","group":2,"step":0.025,"mode":"scale","max":5,"cost":1,"description":"Yürüyüşü hızlandırır; adım ritmi mesafeye uyar."},
 "range":{"name":"Saldırı menzili","group":2,"step":0.04,"mode":"scale","max":5,"cost":1,"description":"Hedefe erişebileceğin mesafe artar."},
 "projectile_speed":{"name":"Mermi hızı","group":2,"step":0.05,"mode":"scale","max":5,"cost":1,"description":"Ok, hançer veya büyü daha çabuk ulaşır."},
 "projectile_count":{"name":"Mermi sayısı","group":2,"step":1.,"mode":"flat","max":1,"cost":4,"description":"Seriye ek atış ekler; toplam hasar dengeli paylaşılır."},
 "area_radius":{"name":"Alan etkisi","group":2,"step":0.08,"mode":"power","max":5,"cost":1,"description":"Var olan patlama veya alan yeteneğinin çapını büyütür."},
 "knockback":{"name":"Geri itme","group":2,"step":0.08,"mode":"scale","max":5,"cost":1,"description":"İsabet hedefi daha güçlü sarsar ve uzaklaştırır."}
}
static func number(value:float)->String:return ("%.1f"%value).trim_suffix(".0").replace(".",",")
static func value_text(key:String,stats:Dictionary)->String:
 var value:float=float(stats.get(key,0))
 if key=="lifesteal":
  var extra:float=float(stats.get("crit_lifesteal",0))
  if extra>0:return "%"+number(value*100)+" + kritik %"+number(extra*100) if value>0 else "Kritikte %"+number(extra*100)
  return "%"+number(value*100)
 if key in ["crit","armor_pen","dodge"]:return "%"+number(value*100)
 if key=="crit_power":return ("× %.2f"%value).replace(".",",")
 if key in ["attack_speed","regen"]:return ("%.2f / sn"%value).replace(".",",")
 if key=="pierce":return "+%d hedef"%roundi(value)
 if key=="area_radius":return "%d çap"%roundi(value*2) if value>0 else "—"
 return str(roundi(value))
