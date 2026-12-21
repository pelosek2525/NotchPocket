import Foundation

public struct EmojiEntry: Identifiable, Hashable, Sendable {
    public let id: String
    public let char: String
    public let name: String
    public let category: EmojiCategory
    public let keywords: String

    public init(_ char: String, _ name: String, _ category: EmojiCategory, _ keywords: String = "") {
        self.id = char
        self.char = char
        self.name = name
        self.category = category
        self.keywords = keywords
    }
}

public enum EmojiCategory: String, CaseIterable, Identifiable, Sendable {
    case smileys = "Smileys"
    case hands = "Hands"
    case hearts = "Hearts"
    case work = "Work"
    case tech = "Tech"
    case nature = "Nature"
    case food = "Food"
    case symbols = "Symbols"

    public var id: String { rawValue }
}

public enum EmojiCatalog {
    public static let all: [EmojiEntry] = [
        // Smileys
        EmojiEntry("😀", "grinning smile", .smileys, "happy radost usmev"),
        EmojiEntry("😃", "big smile", .smileys, "happy joy"),
        EmojiEntry("😄", "laughing smile", .smileys, "happy"),
        EmojiEntry("😁", "beaming grin", .smileys, "excited"),
        EmojiEntry("😂", "tears of joy", .smileys, "lol haha smich"),
        EmojiEntry("🤣", "rofl laugh", .smileys, "funny"),
        EmojiEntry("😊", "warm smile", .smileys, "blush"),
        EmojiEntry("😉", "wink", .smileys, "mrk"),
        EmojiEntry("😍", "heart eyes", .smileys, "love laska"),
        EmojiEntry("🥰", "smiling hearts", .smileys, "love cute"),
        EmojiEntry("😘", "kiss", .smileys, "pusa"),
        EmojiEntry("😎", "cool sunglasses", .smileys, "chill"),
        EmojiEntry("🤩", "star struck", .smileys, "wow"),
        EmojiEntry("🥳", "party celebration", .smileys, "oslavy narozeniny"),
        EmojiEntry("🤔", "thinking", .smileys, "hmm premyslim"),
        EmojiEntry("🫡", "salute", .smileys, "yes sir ok"),
        EmojiEntry("😌", "relieved calm", .smileys, "peace klid"),
        EmojiEntry("😴", "sleeping", .smileys, "sleep spanek zzz"),
        EmojiEntry("🤯", "mind blown", .smileys, "shock wow"),
        EmojiEntry("😭", "crying", .smileys, "sad plac"),
        EmojiEntry("😅", "sweat smile", .smileys, "oops nerve"),
        EmojiEntry("🙃", "upside down", .smileys, "sarcasm"),
        EmojiEntry("😇", "angel halo", .smileys, "innocent"),
        EmojiEntry("🤓", "nerd glasses", .smileys, "geek code"),
        EmojiEntry("🧐", "monocle inspect", .smileys, "debug check"),
        EmojiEntry("😬", "grimace", .smileys, "awkward"),
        EmojiEntry("😴", "sleepy", .smileys, "tired"),
        EmojiEntry("🤗", "hug", .smileys, "obejmuti"),
        // Hands
        EmojiEntry("👍", "thumbs up", .hands, "ok yes palec"),
        EmojiEntry("👎", "thumbs down", .hands, "no bad"),
        EmojiEntry("👏", "clap applause", .hands, "bravo tleskani"),
        EmojiEntry("🙌", "raised hands", .hands, "yay celebrate"),
        EmojiEntry("🙏", "pray thanks", .hands, "dik prosim"),
        EmojiEntry("🤝", "handshake", .hands, "deal dohoda"),
        EmojiEntry("✌️", "peace victory", .hands, "mir"),
        EmojiEntry("🤞", "crossed fingers", .hands, "luck stesti"),
        EmojiEntry("👌", "ok hand", .hands, "perfect"),
        EmojiEntry("🫡", "salute hand", .hands, "respect"),
        EmojiEntry("💪", "muscle strong", .hands, "gym sila"),
        EmojiEntry("👋", "wave hello", .hands, "ahoj hi bye"),
        EmojiEntry("🫶", "heart hands", .hands, "love diky"),
        EmojiEntry("☝️", "point up", .hands, "note"),
        EmojiEntry("👀", "eyes looking", .hands, "watch oci"),
        EmojiEntry("✍️", "writing hand", .hands, "psani"),
        // Hearts
        EmojiEntry("❤️", "red heart", .hearts, "love srdce laska"),
        EmojiEntry("🧡", "orange heart", .hearts, "warm"),
        EmojiEntry("💛", "yellow heart", .hearts, "gold"),
        EmojiEntry("💚", "green heart", .hearts, "eco"),
        EmojiEntry("💙", "blue heart", .hearts, "calm"),
        EmojiEntry("💜", "purple heart", .hearts, "royal"),
        EmojiEntry("🖤", "black heart", .hearts, "dark"),
        EmojiEntry("🤍", "white heart", .hearts, "pure"),
        EmojiEntry("💖", "sparkling heart", .hearts, "shiny"),
        EmojiEntry("💯", "hundred", .hearts, "100 perfect"),
        // Work
        EmojiEntry("🎯", "target focus", .work, "goal cil"),
        EmojiEntry("🚀", "rocket launch", .work, "ship fast raketa"),
        EmojiEntry("🔥", "fire hot", .work, "lit ohen streak"),
        EmojiEntry("⚡️", "lightning fast", .work, "speed blesk"),
        EmojiEntry("💡", "idea bulb", .work, "napad tip"),
        EmojiEntry("📌", "pushpin", .work, "pin pripnout"),
        EmojiEntry("📝", "memo note", .work, "poznamka write"),
        EmojiEntry("📋", "clipboard", .work, "schranka list"),
        EmojiEntry("📅", "calendar", .work, "date kalendar"),
        EmojiEntry("⏰", "alarm clock", .work, "timer cas"),
        EmojiEntry("⏳", "hourglass", .work, "waiting time"),
        EmojiEntry("📈", "chart up", .work, "growth stats graf"),
        EmojiEntry("📉", "chart down", .work, "drop"),
        EmojiEntry("💼", "briefcase", .work, "work prace"),
        EmojiEntry("🗂️", "folders", .work, "files soubory"),
        EmojiEntry("🏆", "trophy win", .work, "award pohar"),
        EmojiEntry("🎉", "confetti party", .work, "done oslava"),
        EmojiEntry("🧠", "brain think", .work, "ai smart mozek"),
        EmojiEntry("📞", "phone call", .work, "call hovor"),
        EmojiEntry("🎙️", "microphone", .work, "recording pod"),
        // Tech
        EmojiEntry("💻", "laptop macbook", .tech, "code dev pocitac"),
        EmojiEntry("🖥️", "desktop monitor", .tech, "screen"),
        EmojiEntry("⌨️", "keyboard", .tech, "type"),
        EmojiEntry("🖱️", "mouse", .tech, "click"),
        EmojiEntry("📱", "phone mobile", .tech, "iphone"),
        EmojiEntry("🎧", "headphones", .tech, "music audio sluchatka"),
        EmojiEntry("🔋", "battery", .tech, "power baterie"),
        EmojiEntry("🔌", "plug power", .tech, "charge"),
        EmojiEntry("🤖", "robot ai", .tech, "bot gpt llm"),
        EmojiEntry("🛠️", "tools wrench", .tech, "build fix"),
        EmojiEntry("⚙️", "gear settings", .tech, "config nastaveni"),
        EmojiEntry("🔒", "lock secure", .tech, "privacy heslo"),
        EmojiEntry("🔑", "key api", .tech, "secret klic"),
        EmojiEntry("☁️", "cloud", .tech, "sync mrak"),
        EmojiEntry("🌐", "globe web", .tech, "internet url"),
        EmojiEntry("📡", "satellite", .tech, "signal"),
        EmojiEntry("✨", "sparkles ai", .tech, "magic nova"),
        EmojiEntry("🐛", "bug debug", .tech, "error chyba"),
        // Nature
        EmojiEntry("☀️", "sun sunny", .nature, "weather slunce"),
        EmojiEntry("🌤️", "partly cloudy", .nature, "weather pocasi"),
        EmojiEntry("🌧️", "rain cloud", .nature, "dest weather"),
        EmojiEntry("⛈️", "storm thunder", .nature, "bourka"),
        EmojiEntry("❄️", "snowflake snow", .nature, "cold snih"),
        EmojiEntry("🌙", "crescent moon", .nature, "night noc mesic"),
        EmojiEntry("⭐", "star", .nature, "fav hvezda"),
        EmojiEntry("🌈", "rainbow", .nature, "duha"),
        EmojiEntry("🌊", "ocean wave", .nature, "water vlny"),
        EmojiEntry("🌲", "pine tree", .nature, "forest les"),
        EmojiEntry("🌿", "leaf plant", .nature, "nature green"),
        EmojiEntry("🌸", "blossom flower", .nature, "spring"),
        EmojiEntry("🐱", "cat", .nature, "kocka"),
        EmojiEntry("🐶", "dog", .nature, "pes"),
        // Food
        EmojiEntry("☕️", "coffee cup", .food, "kava espresso break"),
        EmojiEntry("🍵", "tea cup", .food, "caj matcha"),
        EmojiEntry("💧", "water drop", .food, "voda hydrate"),
        EmojiEntry("🍕", "pizza", .food, "food jidlo"),
        EmojiEntry("🍔", "burger", .food, "food"),
        EmojiEntry("🍣", "sushi", .food, "food"),
        EmojiEntry("🍜", "ramen", .food, "soup"),
        EmojiEntry("🍎", "apple fruit", .food, "jablko"),
        EmojiEntry("🍌", "banana", .food, "banan"),
        EmojiEntry("🥐", "croissant", .food, "bakery"),
        EmojiEntry("🍺", "beer", .food, "pivo"),
        EmojiEntry("🍰", "cake", .food, "dort"),
        // Symbols
        EmojiEntry("✅", "check green", .symbols, "done hotovo ok"),
        EmojiEntry("❌", "cross red", .symbols, "no error chyba"),
        EmojiEntry("⚠️", "warning alert", .symbols, "caution pozor"),
        EmojiEntry("ℹ️", "info", .symbols, "help"),
        EmojiEntry("❓", "question", .symbols, "otazka"),
        EmojiEntry("❗️", "exclamation", .symbols, "important"),
        EmojiEntry("➕", "plus add", .symbols, "new"),
        EmojiEntry("➡️", "arrow right", .symbols, "next sipka"),
        EmojiEntry("⬅️", "arrow left", .symbols, "back"),
        EmojiEntry("🔁", "repeat loop", .symbols, "sync"),
        EmojiEntry("🎵", "music note", .symbols, "hudba song"),
        EmojiEntry("🔕", "mute bell", .symbols, "silent"),
        EmojiEntry("🔔", "bell notification", .symbols, "alert"),
        EmojiEntry("🏷️", "tag label", .symbols, "price"),
        EmojiEntry("💬", "speech bubble", .symbols, "chat zprava"),
        EmojiEntry("💎", "diamond gem", .symbols, "pro"),
        EmojiEntry("🟢", "green circle", .symbols, "online"),
        EmojiEntry("🔴", "red circle", .symbols, "live busy"),
        EmojiEntry("🟡", "yellow circle", .symbols, "away")
    ]

    public static func filter(query: String, category: EmojiCategory? = nil) -> [EmojiEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        // Deduplicate by char in case an entry appears twice
        var seen = Set<String>()
        var result: [EmojiEntry] = []
        for entry in all {
            guard seen.insert(entry.char).inserted else { continue }
            if let category, entry.category != category, q.isEmpty { continue }
            if q.isEmpty || entry.name.lowercased().contains(q) || entry.keywords.lowercased().contains(q) || entry.char == q {
                result.append(entry)
            }
        }
        return result
    }
}
