extends RefCounted

const PROFILES := {
 "gezgin": {"name":"Kısa Yay", "kind":"arrow", "windup":0.15, "duration":0.40, "cooldown":0.55, "release_times":[0.15], "speed":780.0, "range":600.0, "damage":14, "color":Color(0.78,0.95,0.41)},
 "buyucu": {"name":"Büyülü Asa", "kind":"ice", "windup":0.17, "duration":0.46, "cooldown":0.65, "release_times":[0.17], "speed":610.0, "range":590.0, "damage":20, "color":Color(0.24,0.80,1.0)},
 "suikastci": {"name":"Fırlatma Hançerleri", "kind":"dagger", "windup":0.13, "duration":0.45, "cooldown":0.61, "release_times":[0.13,0.25], "speed":690.0, "range":560.0, "damage":9, "color":Color(0.80,0.38,1.0)},
 "avci": {"name":"Arbalet", "kind":"bolt", "windup":0.12, "duration":0.40, "cooldown":0.60, "release_times":[0.12,0.23], "speed":940.0, "range":650.0, "damage":12, "color":Color(1.0,0.78,0.34)},
 "atesci": {"name":"Ateş Küresi", "kind":"fire", "windup":0.19, "duration":0.48, "cooldown":0.72, "release_times":[0.19], "speed":475.0, "range":570.0, "damage":25, "color":Color(1.0,0.37,0.08)},
 "ruh_ustasi": {"name":"Ruh Küresi", "kind":"soul", "windup":0.20, "duration":0.50, "cooldown":0.73, "release_times":[0.20], "speed":410.0, "range":560.0, "damage":19, "color":Color(0.15,0.96,0.80)},
 "golge": {"name":"Fırlatma Yıldızı", "kind":"star", "windup":0.11, "duration":0.35, "cooldown":0.46, "release_times":[0.11], "speed":735.0, "range":590.0, "damage":16, "color":Color(1.0,0.37,0.40)},
 "firtina_ustasi": {"name":"Yıldırım Asası", "kind":"lightning", "windup":0.17, "duration":0.46, "cooldown":0.68, "release_times":[0.17], "speed":1080.0, "range":610.0, "damage":28, "color":Color(1.0,0.86,0.20)}
}
static func for_id(id: String) -> Dictionary:
 return PROFILES.get(id, PROFILES["buyucu"])
