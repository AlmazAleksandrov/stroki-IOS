import SwiftUI
import UniformTypeIdentifiers

struct League:View {
    @EnvironmentObject var s:Store
    @State private var expanded=false
    var body:some View {
        let n=s.rows("rate:").count
        let m=s.rows("status:","Выучил").count
        let grade=level(n,m)
        let j=max(0,grade-1)
        VStack(alignment:.leading,spacing:10) {
            HStack {
                Image("league"+String(j)).resizable().scaledToFit().frame(width:72,height:72).opacity(grade==0 ? 0.6:1)
                VStack(alignment:.leading) {
                    Text(grade==0 ? "ПЕРВАЯ ЦЕЛЬ":"ВАША ЛИГА").font(.caption).tracking(1.5)
                    Text(leagues[j]).font(.system(.title2,design:.serif))
                    Text(grade==0 ? "Оцените первый стих":"Оценено \(n) · Выучено \(m)").font(.caption)
                }
            }
            if grade<6 {
                if grade>0 { Text("Следующая лига · "+leagues[grade]).font(.subheadline) }
                meter("Оценки",n,goals[grade].0)
                if grade>0 { meter("Выучено",m,goals[grade].1) }
            }
            Button { expanded.toggle() } label: {
                HStack(spacing:2) {
                    Text(expanded ? "Свернуть ↑":"Все лиги ↓").font(.subheadline)
                    Spacer()
                    ForEach(0..<6) { i in
                        Image("league"+String(i)).resizable().scaledToFit().frame(width:23,height:25)
                    }
                }.padding(.vertical,6)
            }.buttonStyle(.plain)
            if expanded {
                Text("Лига · оценки / выучено").font(.caption)
                ForEach(0..<6) { i in
                    HStack {
                        Image("league"+String(i)).resizable().scaledToFit().frame(width:35,height:35)
                        Text(leagues[i]+(i<grade ? " ✓":""))
                        Spacer()
                        Text("\(goals[i].0) / \(goals[i].1)")
                    }.font(.subheadline)
                }
            }
        }.padding(16).foregroundStyle(.white).background(forest.gradient,in:RoundedRectangle(cornerRadius:22))
    }
    func meter(_ label:String,_ value:Int,_ maxValue:Int) -> some View {
        VStack {
            HStack {Text(label);Spacer();Text("\(value) / \(maxValue)")}.font(.caption)
            ProgressView(value:Double(min(value,maxValue)),total:Double(maxValue)).tint(.orange)
        }
    }
}
struct Profile: View {
    @EnvironmentObject var s:Store
    @State private var importing=false
    @State private var exporting=false
    @State private var confirm=false
    @State private var pending=[String:String]()
    @State private var document:ProgressFile?
    var body:some View {
        List {
            League().listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            Collections()
            Section("Перенос прогресса") {
                Button("Сохранить в файл") {
                    do {
                        document=ProgressFile(try JSONEncoder().encode(Backup(s.values)))
                        exporting=true
                    } catch {s.message="Ошибка создания копии"}
                }
                Button("Загрузить из файла") {importing=true}
                Text("Поддерживаются копии JSON из «Строк» для Android и iOS.").font(.caption)
            }
            Text("PoetryCorpus · Илья Гусев, 2017").font(.caption)
        }.page("Профиль")
        .fileExporter(isPresented:$exporting,document:document,contentType:.json,defaultFilename:"stroki-progress") { result in
            if case .failure = result {s.message="Файл не сохранён"}
        }
        .fileImporter(isPresented:$importing,allowedContentTypes:[.json,.plainText]) { result in
            do {
                let url=try result.get()
                let access=url.startAccessingSecurityScopedResource()
                defer { if access {url.stopAccessingSecurityScopedResource()} }
                guard (try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0) <= 16_000_000 else {throw CocoaError(.fileReadTooLarge)}
                pending=try JSONDecoder().decode(Backup.self,from:Data(contentsOf:url)).checked(s.lib)
                confirm=true
            } catch {s.message="Не удалось прочитать копию. Прогресс не изменён."}
        }
        .alert("Заменить текущий прогресс?",isPresented:$confirm) {
            Button("Заменить",role:.destructive) {s.replace(pending)}
            Button("Отмена",role:.cancel) {}
        } message: {
            Text("Оценено \(pending.keys.filter{$0.hasPrefix("rate:")}.count) · Выучено \(pending.values.filter{$0=="Выучил"}.count). Текущие данные будут заменены.")
        }
    }
}
