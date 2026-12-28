import SwiftUI
import UniformTypeIdentifiers

let forest = Color(red:0.14,green:0.30,blue:0.26)
let paper = Color(red:0.97,green:0.97,blue:0.94)
let mint = Color(red:0.87,green:0.93,blue:0.89)

struct ProgressFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data
    init(_ data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:data) }
}

final class Store: ObservableObject {
    let lib: Library
    @Published private(set) var values: [String:String]
    @Published var message: String?
    static var url: URL { URL.applicationSupportDirectory.appendingPathComponent("reader.json") }
    init(_ library: Library) throws {
        lib = library
        if FileManager.default.fileExists(atPath:Self.url.path) {
            values = try JSONDecoder().decode(Backup.self,from:Data(contentsOf:Self.url)).checked(library)
        } else { values = [:] }
    }
    func replace(_ rows:[String:String]) {
        do {
            try FileManager.default.createDirectory(at:URL.applicationSupportDirectory,withIntermediateDirectories:true)
            try JSONEncoder().encode(Backup(rows)).write(to:Self.url,options:.atomic)
            values = rows
        } catch { message = "Не удалось записать прогресс" }
    }
    func set(_ key:String,_ value:String?) {
        var rows = values
        rows[key] = value
        replace(rows)
    }
    var groups: [String] { values.keys.filter{$0.hasPrefix("group:")}.map{String($0.dropFirst(6))}.sorted() }
    func rows(_ prefix:String,_ value:String? = nil) -> [Poem] {
        values.compactMap { key,v in
            guard key.hasPrefix(prefix), value == nil || value == v else { return nil }
            return lib.byID[String(key.dropFirst(prefix.count))]
        }.sorted { $0.title < $1.title }
    }
    var rated:[Poem] { rows("rate:").sorted { rating($0) > rating($1) } }
    func rating(_ p:Poem) -> Double { score(values["rate:"+p.id] ?? "") ?? 0 }
    func picks(except:String?) -> [Poem] {
        var weights = [String:Double]()
        for p in rows("fav:") { weights[p.author,default:0] += 5 }
        for p in rows("rate:") { weights[p.author,default:0] += rating(p)-5 }
        for p in rows("status:") { weights[p.author,default:0] += 2 }
        let names = lib.top.map{$0.name}
        let sorted = (names + lib.authors.filter{!names.contains($0)}).sorted { weights[$0,default:0] > weights[$1,default:0] }
        let day = Int(Date().timeIntervalSince1970/86400)
        var result = [Poem]()
        for author in sorted {
            guard let list = lib.byAuthor[author] else { continue }
            for i in list.indices {
                let p = list[(i+day)%list.count]
                if p.id != except && values["rate:"+p.id] == nil { result.append(p); break }
            }
            if result.count == 5 { break }
        }
        return result
    }
}

@main
struct StrokiApp: App {
    var body: some Scene { WindowGroup { Root().preferredColorScheme(.light).tint(forest) } }
}
struct Root: View {
    @State private var store:Store?
    @State private var failed = false
    @State private var turn = false
    var body: some View {
        if let store {
            Tabs().environmentObject(store)
        } else {
            VStack(spacing:18) {
                ZStack {
                    Image(systemName:"book.fill").font(.system(size:88)).foregroundStyle(forest)
                    RoundedRectangle(cornerRadius:4).fill(.yellow.opacity(0.9)).frame(width:42,height:64)
                        .rotation3DEffect(.degrees(turn ? -180 : 0),axis:(x:0,y:1,z:0),anchor:.leading)
                        .offset(x:21,y:-4)
                        .onAppear { withAnimation(.easeInOut(duration:1).repeatForever(autoreverses:false)) { turn=true } }
                }
                Text("Добро пожаловать в «Строки»").font(.system(.title2,design:.serif))
                Text(failed ? "Не удалось открыть каталог или профиль" : "Открываем библиотеку…").foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,maxHeight:.infinity).background(paper)
            .task {
                do {
                    let library = try await Task.detached { try Library(Bundle.main.resourceURL!) }.value
                    store = try Store(library)
                } catch { failed=true }
            }
        }
    }
}
struct Tabs: View {
    @EnvironmentObject var s:Store
    var body: some View {
        TabView {
            NavigationStack { Discover() }.tabItem { Label("Читать",systemImage:"book") }
            NavigationStack { Authors() }.tabItem { Label("Авторы",systemImage:"person.2") }
            NavigationStack { Ratings() }.tabItem { Label("Оценено",systemImage:"star") }
            NavigationStack { Themes() }.tabItem { Label("Подборки",systemImage:"square.stack") }
            NavigationStack { Profile() }.tabItem { Label("Профиль",systemImage:"person.crop.circle") }
        }.alert("Строки",isPresented:Binding(get:{s.message != nil},set:{if !$0 {s.message=nil}})) {
            Button("Хорошо") {}
        } message: { Text(s.message ?? "") }
    }
}
