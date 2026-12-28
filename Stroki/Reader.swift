import SwiftUI

struct Reader: View {
    @EnvironmentObject var s:Store
    let p:Poem
    @State private var show=false
    @State private var picker=false
    @State private var edit=false
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment:.leading,spacing:16) {
                    Text(p.title).font(.system(.largeTitle,design:.serif))
                    Text(p.author).foregroundStyle(.secondary)
                    Text(p.body).font(.system(.title3,design:.serif)).lineSpacing(7).textSelection(.enabled)
                    Button {
                        show.toggle()
                        if show { DispatchQueue.main.async { withAnimation {proxy.scrollTo("end",anchor:.bottom)} } }
                    } label: {
                        Text(show ? "Свернуть ↑":"Оценить").frame(maxWidth:.infinity).padding(12).background(Color.gray.opacity(0.16),in:Capsule())
                    }.foregroundStyle(.secondary)
                    if show {
                        HStack {
                            Slider(value:Binding(get:{s.rating(p)},set:{s.set("rate:"+p.id,String(Int($0.rounded())))}),in:0...10,step:1)
                            Button(s.values["rate:"+p.id] ?? "—") {edit=true}.buttonStyle(.bordered)
                        }
                        let fav = "fav:"+p.id
                        Button(s.values[fav] == nil ? "♡ В любимое":"♥ В любимом") {s.set(fav,s.values[fav] == nil ? "yes":nil)}
                        Button("＋ В подборку") {picker=true}
                        ForEach(statuses,id:\.self) { status in
                            let key="status:"+p.id
                            let active=s.values[key]==status
                            Button((active ? "✓ ":"")+status) {s.set(key,active ? nil:status)}
                        }
                        Color.clear.frame(height:12).id("end")
                    }
                }.frame(maxWidth:.infinity,alignment:.leading).padding(22)
            }.background(paper).navigationBarTitleDisplayMode(.inline)
        }.sheet(isPresented:$picker) { GroupPicker(p:p) }
        .sheet(isPresented:$edit) { ScoreEditor(p:p) }
    }
}
struct ScoreEditor:View {
    @EnvironmentObject var s:Store
    @Environment(\.dismiss) var dismiss
    let p:Poem
    @State private var raw=""
    var body:some View {
        NavigationStack {
            Form {
                Text(p.title)
                TextField("От 0 до 10",text:$raw).keyboardType(.decimalPad)
                Button("Сохранить") {
                    s.set("rate:"+p.id,raw.replacingOccurrences(of:".",with:","))
                    dismiss()
                }.disabled(score(raw)==nil)
            }.navigationTitle("Оценка").toolbar { Button("Отмена") {dismiss()} }
        }.onAppear {raw=s.values["rate:"+p.id] ?? ""}.presentationDetents([.medium,.large])
    }
}
struct Ratings:View {
    @EnvironmentObject var s:Store
    @State private var edit:Poem?
    @State private var pick:Poem?
    var body:some View {
        let rows=s.rated
        List {
            Text(String(rows.count)).font(.system(size:46,weight:.bold,design:.rounded)).foregroundStyle(forest)
            HStack {
                Text("№").frame(width:28)
                Text("Название / Автор")
                Spacer()
                Text("Оценка ↓").frame(width:60)
                Text("Подборка").frame(width:70)
            }.font(.caption2)
            ForEach(Array(rows.enumerated()),id:\.element.id) { idx,p in
                HStack(spacing:5) {
                    Text(String(idx+1)).frame(width:28)
                    NavigationLink { Reader(p:p) } label: {
                        VStack(alignment:.leading) {
                            Text(p.title).lineLimit(3)
                            Text(p.author).foregroundStyle(.secondary).font(.caption2)
                        }
                    }.buttonStyle(.plain)
                    Spacer()
                    Button(s.values["rate:"+p.id] ?? "") {edit=p}.frame(width:52)
                    let names=s.groups.filter{s.values["link:"+$0+":"+p.id] != nil}
                    Button(names.isEmpty ? "Нет ▾":names.joined(separator:", ")) {pick=p}.frame(width:70)
                }.font(.caption).buttonStyle(.borderless).listRowInsets(EdgeInsets(top:10,leading:4,bottom:10,trailing:4))
            }
        }.page("Оценено").sheet(item:$edit) {ScoreEditor(p:$0)}.sheet(item:$pick) {GroupPicker(p:$0)}
    }
}
struct NewGroup:View {
    @EnvironmentObject var s:Store
    var poem:Poem? = nil
    @State private var name=""
    var body:some View {
        let clean=name.trimmingCharacters(in:.whitespacesAndNewlines)
        HStack {
            TextField("Новая подборка",text:$name)
            Button("Создать") {
                var rows=s.values
                rows["group:"+clean]="yes"
                if let poem { rows["link:"+clean+":"+poem.id]="yes" }
                s.replace(rows)
                name=""
            }.disabled(clean.isEmpty || clean.utf16.count>40 || clean.contains(":") || s.groups.contains(clean))
        }
    }
}
struct GroupPicker:View {
    @EnvironmentObject var s:Store
    @Environment(\.dismiss) var dismiss
    let p:Poem
    var body:some View {
        NavigationStack {
            List {
                NewGroup(poem:p)
                ForEach(s.groups,id:\.self) { name in
                    let key="link:"+name+":"+p.id
                    Toggle(name,isOn:Binding(get:{s.values[key] != nil},set:{s.set(key,$0 ? "yes":nil)}))
                }
            }.navigationTitle("В подборку").toolbar {Button("Готово"){dismiss()}}
        }
    }
}
struct Collections:View {
    @EnvironmentObject var s:Store
    var body:some View {
        Section("Библиотека") {
            Folder(title:"♥ Любимое",rows:s.rows("fav:"))
            ForEach(statuses,id:\.self) { name in Folder(title:name,rows:s.rows("status:",name)) }
        }
        Section("Мои подборки") {
            NewGroup()
            ForEach(s.groups,id:\.self) {name in Folder(title:name,rows:s.rows("link:"+name+":"))}
        }
    }
}
struct Folder:View {
    let title:String
    let rows:[Poem]
    var body:some View {
        DisclosureGroup(title+" · "+String(rows.count)) {
            if rows.isEmpty { Text("Пока пусто").foregroundStyle(.secondary) }
            ForEach(rows) { Work(p:$0) }
        }
    }
}
