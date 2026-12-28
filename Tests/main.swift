import Foundation
let library = try Library(URL(fileURLWithPath:"Stroki"))
precondition(library.poems.count == 16694 && library.authors.count == 195 && library.top.count == 20)
precondition(library.byAuthor["Александр Пушкин"]?.count == 401)
precondition(library.byAuthor["Михаил Лермонтов"]!.contains { norm($0.body).contains("белеет парус") })
let id = library.poems[0].id
let data = ["rate:"+id:"8,75","group:Море":"yes","link:Море:"+id:"yes","fav:"+id:"yes","status:"+id:"Выучил"]
let restored = try JSONDecoder().decode(Backup.self,from:JSONEncoder().encode(Backup(data))).checked(library)
precondition(restored == data && score("0") == 0 && score("10.01") == nil)
precondition((try? Backup(["rate:"+id:"11"]).checked(library)) == nil)
precondition(level(0,0)==0 && level(50,4)==1 && level(50,5)==2 && level(1000,100)==6)
print("Catalog and progress OK")
