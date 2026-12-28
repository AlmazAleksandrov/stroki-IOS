import Foundation

struct Poem: Decodable, Identifiable {
    let id, title, author, body: String
    let tags: [String]
}

struct Poet: Decodable {
    let name, full, years, image: String
}

let statuses = ["Учу", "Хочу выучить", "Выучил"]
let leagues = ["Бронзовая","Серебряная","Золотая","Изумрудная","Аметистовая","Алмазная"]
let goals = [(1,0),(50,5),(100,10),(300,30),(500,50),(1000,100)]
func level(_ n: Int, _ m: Int) -> Int { goals.filter { n >= $0.0 && m >= $0.1 }.count }
func norm(_ s: String) -> String {
    s.lowercased().replacingOccurrences(of: "ё", with: "е")
        .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
}
func score(_ s: String) -> Double? {
    guard s.range(of: #"^([0-9]([.,][0-9]{1,2})?|10([.,]0{1,2})?)$"#,options:.regularExpression) != nil else { return nil }
    return Double(s.replacingOccurrences(of:",",with:"."))
}
struct Library {
    let poems: [Poem]
    let top: [Poet]
    let byID: [String:Poem]
    let byAuthor: [String:[Poem]]
    let authors: [String]
    init(_ folder: URL) throws {
        let decoder = JSONDecoder()
        let rows = try decoder.decode([Poem].self, from: Data(contentsOf: folder.appendingPathComponent("catalog.json")))
        poems = rows
        top = try decoder.decode([Poet].self, from: Data(contentsOf: folder.appendingPathComponent("top.json")))
        byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id,$0) })
        byAuthor = Dictionary(grouping: rows, by: { $0.author })
        authors = byAuthor.keys.sorted { ($0.split(separator:" ").last ?? "") < ($1.split(separator:" ").last ?? "") }
    }
}
struct Backup: Codable {
    let format: String
    let version, count: Int
    let records: [String:String]
    init(_ rows: [String:String]) {
        format = "stroki"; version = 1; count = rows.count; records = rows
    }
    func checked(_ library: Library) throws -> [String:String] {
        let invalid = CocoaError(.fileReadCorruptFile)
        guard format == "stroki", version == 1, count == records.count else { throw invalid }
        for (key,value) in records {
            let parts = key.components(separatedBy:":")
            guard parts.count >= 2 else { throw invalid }
            if parts[0] == "group" {
                guard parts.count == 2, (1...40).contains(parts[1].utf16.count),
                      !parts[1].trimmingCharacters(in:.whitespacesAndNewlines).isEmpty, value == "yes" else { throw invalid }
                continue
            }
            guard let id = parts.last, library.byID[id] != nil else { throw invalid }
            if parts[0] == "link" {
                guard parts.count == 3, records["group:"+parts[1]] == "yes", value == "yes" else { throw invalid }
                continue
            }
            guard parts.count == 2 else { throw invalid }
            switch parts[0] {
            case "rate" where score(value) != nil: break
            case "fav" where value == "yes": break
            case "status" where statuses.contains(value): break
            default: throw invalid
            }
        }
        return records
    }
}
