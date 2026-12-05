extends RefCounted

# A shared size/outline rhythm keeps the battle readable; each hero has a distinct font and palette.
const STYLES := {
 "arrow":{"normal":Color("e4f5c5"),"critical":Color("beef72"),"outline":Color("172719")},
 "ice":{"normal":Color("d8f6ff"),"critical":Color("7fe4ff"),"outline":Color("15273a")},
 "dagger":{"normal":Color("f0ddff"),"critical":Color("d79aff"),"outline":Color("29173a")},
 "bolt":{"normal":Color("f8ebcf"),"critical":Color("e8c078"),"outline":Color("322419")},
 "fire":{"normal":Color("ffdbb5"),"critical":Color("ffb55b"),"outline":Color("421c18")},
 "soul":{"normal":Color("d1fff1"),"critical":Color("6df4cf"),"outline":Color("12352f")},
 "star":{"normal":Color("f4e6e4"),"critical":Color("ff9d9b"),"outline":Color("391c28")},
 "lightning":{"normal":Color("fff7c6"),"critical":Color("ffdc67"),"outline":Color("342719")}
}
static func for_kind(kind:String)->Dictionary:
 return STYLES.get(kind,STYLES["arrow"])
