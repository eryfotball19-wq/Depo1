extends RefCounted

# Distance controls the rhythm; these values give the same heroes distinct body weight.
const STYLES := {
 "gezgin":{"stride":100.0,"bob":1.70,"lean":0.018,"sway":0.007,"squash":0.011,"attack_recoil":0.02,"recoil_px":1.0,"anticipation":0.8},
 "buyucu":{"stride":92.0,"bob":1.05,"lean":0.012,"sway":0.005,"squash":0.007,"attack_recoil":0.012,"recoil_px":0.4,"anticipation":0.4},
 "suikastci":{"stride":106.0,"bob":1.25,"lean":0.025,"sway":0.006,"squash":0.012,"attack_recoil":0.034,"recoil_px":2.2,"anticipation":1.2},
 "avci":{"stride":96.0,"bob":1.45,"lean":0.016,"sway":0.006,"squash":0.012,"attack_recoil":0.025,"recoil_px":1.6,"anticipation":0.6},
 "atesci":{"stride":94.0,"bob":1.55,"lean":0.016,"sway":0.007,"squash":0.010,"attack_recoil":0.03,"recoil_px":1.9,"anticipation":1.8},
 "ruh_ustasi":{"stride":90.0,"bob":1.00,"lean":0.011,"sway":0.006,"squash":0.007,"attack_recoil":0.014,"recoil_px":0.6,"anticipation":0.5},
 "golge":{"stride":108.0,"bob":1.15,"lean":0.026,"sway":0.006,"squash":0.011,"attack_recoil":0.029,"recoil_px":1.6,"anticipation":1.0},
 "firtina_ustasi":{"stride":102.0,"bob":1.65,"lean":0.020,"sway":0.007,"squash":0.012,"attack_recoil":0.023,"recoil_px":1.3,"anticipation":0.9}
}
static func for_id(id:String)->Dictionary:
 return STYLES.get(id,STYLES["gezgin"])
