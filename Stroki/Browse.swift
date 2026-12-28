import SwiftUI

extension View {
    func page(_ title:String) -> some View {
        scrollContentBackground(.hidden).background(paper).navigationTitle(title)
    }
}
struct Work: View {
    let p:Poem
    var body: some View {
        NavigationLink { Reader(p:p) } label: {
            VStack(alignment:.leading,spacing:5) {
                Text(p.title).font(.system(.headline,design:.serif))
                Text(p.author).font(.subheadline).foregroundStyle(.secondary)
            }.padding(.vertical,4)
        }
    }
}
struct Discover: View {
    @EnvironmentObject var s:Store
    @State private var random:Poem?
    @State private var q=""
    @State private var results:[Poem]=[]
    @State private var busy=false
    func change() {
        let excluded = Set(s.picks(except:random?.id).map{$0.id})
        if let next = s.lib.poems.filter({!excluded.contains($0.id) && $0.id != random?.id}).randomElement() { random=next }
    }
    var body: some View {
        List {
            TextField("Автор, название или строка",text:$q).autocorrectionDisabled()
            if norm(q).isEmpty {
                League().listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                Section("Для вас") { ForEach(s.picks(except:random?.id)) { Work(p:$0) } }
                Section {
                    if let random { Work(p:random) }
                    Button("Другой стих ↻",action:change)
                } header: { Text("Случайный стих") }
            } else {
                ForEach(Array(s.lib.authors.filter{norm($0).contains(norm(q))}.prefix(5)),id: \.self) { name in
                    NavigationLink { AuthorPage(name:name) } label: { Label(name,systemImage:"person.circle") }
                }
                if busy { ProgressView() }
                else if results.isEmpty { Text("Стихотворений не найдено") }
                else { ForEach(results) { Work(p:$0) } }
            }
        }.page("Строки").scrollDismissesKeyboard(.immediately)
        .onAppear { change() }
        .task(id:q) {
            let term=norm(q)
            guard !term.isEmpty else {busy=false;return}
            busy=true
            do { try await Task.sleep(for:.milliseconds(220)) } catch { return }
            let rows = await Finder.shared.search(term,s.lib.poems)
            if !Task.isCancelled { results=rows;busy=false }
        }
    }
}
actor Finder {
    static let shared=Finder()
    var index:[String]=[]
    func search(_ phrase:String,_ poems:[Poem]) -> [Poem] {
        if index.isEmpty {
            index=poems.map { norm($0.title+" "+$0.author+" "+$0.body) }
        }
        return index.indices.compactMap { index[$0].contains(phrase) ? poems[$0] : nil }
    }
}
struct AuthorPage: View {
    @EnvironmentObject var s:Store
    let name:String
    @State private var q=""
    var body: some View {
        let phrase=norm(q)
        let rows=(s.lib.byAuthor[name] ?? []).filter { phrase.isEmpty || norm($0.title+" "+$0.body).contains(phrase) }
        List {
            TextField("Название или строка у автора",text:$q)
            Section("Найдено · "+String(rows.count)) { ForEach(rows) { Work(p:$0) } }
        }.page(name).navigationBarTitleDisplayMode(.inline)
    }
}
struct Authors: View {
    @EnvironmentObject var s:Store
    @State private var q=""
    var body: some View {
        List {
            Section("Топ-20") {
                LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:10) {
                    ForEach(s.lib.top,id:\.name) { poet in
                        NavigationLink { AuthorPage(name:poet.name) } label: {
                            VStack {
                                Image(poet.image).resizable().scaledToFit().frame(height:80).clipShape(Ellipse())
                                Text(String(poet.full.split(separator:" ").last ?? "")).font(.system(.headline,design:.serif)).lineLimit(1).minimumScaleFactor(0.6)
                                Text(poet.full.split(separator:" ").dropLast().joined(separator:"\n")).font(.caption)
                                Text(poet.years).font(.caption).foregroundStyle(.secondary)
                            }.multilineTextAlignment(.center).padding(8).frame(maxWidth:.infinity).background(.white,in:RoundedRectangle(cornerRadius:16))
                        }.buttonStyle(.plain)
                    }
                }.listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section("Все авторы · "+String(s.lib.authors.count)) {
                TextField("Поиск по авторам",text:$q)
                ForEach(s.lib.authors.filter{q.isEmpty || norm($0).contains(norm(q))},id:\.self) { name in
                    NavigationLink(name) { AuthorPage(name:name) }
                }
            }
        }.page("Авторы")
    }
}
struct Themes: View {
    @EnvironmentObject var s:Store
    let tags=["Золотой век","Серебряный век","О любви","О природе","О дружбе","Про море","Детские"]
    var body: some View {
        List {
            Section("По эпохам и темам") {
                ForEach(tags,id:\.self) { tag in
                    NavigationLink(tag) { ThemeList(tag:tag) }
                }
            }
            Collections()
        }.page("Подборки")
    }
}
struct ThemeList: View {
    @EnvironmentObject var s:Store
    let tag:String
    @State private var rows:[Poem]=[]
    var body: some View {
        List(rows) { Work(p:$0) }.page(tag).task {
            guard rows.isEmpty else {return}
            let ids = tag=="Золотой век" ? [0,2,17,14,10,19] : tag=="Серебряный век" ? [6,1,3,4,5,13,16,12,11] : []
            let authors=Set(ids.map{s.lib.top[$0].name})
            rows=s.lib.poems.filter{authors.contains($0.author) || $0.tags.contains(tag)}.shuffled()
        }
    }
}
