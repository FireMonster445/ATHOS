import SwiftUI

struct Manager: View {
  @ObservedObject var router = TabRouter.shared
  @State var settings = false
  var body: some View {
    TabView(selection: $router.selected) {
      Tab("Featured", systemImage: "sparkles", value: Destination.featured) {
        NavigationStack {
          Browse(mode: "Featured").toolbar {
            Button("Settings", systemImage: "gearshape") { settings = true }
          }
        }
      }
      Tab("Sources", systemImage: "square.stack.3d.up", value: Destination.sources) {
        NavigationStack { Sources() }
      }
      Tab("Changes", systemImage: "clock", value: Destination.changes) {
        NavigationStack { Browse(mode: "Changes") }
      }
      Tab("Installed", systemImage: "shippingbox", value: Destination.installed) {
        NavigationStack { Installed() }
      }
      Tab("Search", systemImage: "magnifyingglass", value: Destination.search, role: .search) {
        NavigationStack { Browse(mode: "Search") }
      }
    }.sheet(isPresented: $settings) { Settings() }.tabBarMinimizeBehavior(.onScrollDown)
  }
}
struct Tile: View {
  @EnvironmentObject var s: Store
  let e: Entry
  var body: some View {
    HStack(spacing: 14) {
      Image(systemName: e.item.icon).font(.title2).frame(width: 52, height: 52).foregroundStyle(
        Color(uiColor: .systemBackground)
      ).background(.primary, in: RoundedRectangle(cornerRadius: s.value("corners") * 2 + 2))
      VStack(alignment: .leading, spacing: 4) {
        Text(e.item.name).font(.headline).scaleEffect(0.9 + s.value("type") / 50, anchor: .leading)
          .padding(.trailing, 16)
        Text(e.item.developer + (e.item.isReference ? " · 7da18b5" : " · " + e.item.version)).font(
          .caption
        ).foregroundStyle(.secondary)
        Text(e.item.summary).font(.subheadline).lineLimit(2)
        Text(
          e.item.scope + " · " + e.item.status.rawValue
            + (s.db.installed[e.id].map {
              $0.entry.source == e.source
                ? (e.item.isIcon
                  ? " · " + (s.icons.current ?? "Default") : ($0.enabled ? " · Active" : " · Off"))
                : ""
            } ?? "")
        ).font(.caption2.bold())
      }.frame(maxWidth: .infinity, alignment: .leading)
      if let shot = e.item.screenshots.first {
        AsyncImage(url: URL(string: shot)) { image in
          image.resizable().scaledToFit()
        } placeholder: {
          ProgressView()
        }.frame(width: 52, height: 70)
      }
    }.padding(.vertical, s.value("spacing") + 2)
  }
}
struct Rows: View {
  let entries: [Entry]
  var body: some View {
    ForEach(entries, id: \.key) { e in
      NavigationLink {
        Detail(e: e)
      } label: {
        Tile(e: e)
      }
    }
  }
}
extension Entry { var key: String { source + "#" + id } }
struct Browse: View {
  @EnvironmentObject var s: Store
  let mode: String
  var source: String = ""
  @State var query = ""
  @State var category = ""
  @State var repo = ""
  @State var onlyInstalled = false
  @State var supported = false
  @AppStorage("showAll") var showAll = false
  @AppStorage("history") var history = ""
  var results: [Entry] {
    s.db.catalog.filter { e in
      let p = e.item
      let title = s.db.sources.first { $0.id == e.source }?.index.name ?? ""
      return (source.isEmpty || source == e.source) && (repo.isEmpty || repo == e.source)
        && (category.isEmpty || category == p.category)
        && (!onlyInstalled || s.db.installed[p.id]?.entry.source == e.source)
        && ((showAll && !supported) || p.status != .incompatible)
        && (query.isEmpty
          || [p.name, p.summary, p.developer, p.category, title, e.source].joined(separator: " ")
            .localizedCaseInsensitiveContains(query))
    }.sorted { $0.item.date > $1.item.date }
  }
  var body: some View {
    let found = results
    List {
      if mode == "Featured",
        let first = found.first(where: { $0.item.isIcon && $0.source == "System" })
          ?? found.first(where: { $0.item.status != .incompatible })
      {
        Section {
          NavigationLink {
            Detail(e: first)
          } label: {
            VStack(alignment: .leading, spacing: 16) {
              Mark().frame(width: 100)
              Text(first.item.isIcon ? "On your Home Screen" : "Inside ATHOS").font(
                .largeTitle.bold())
              Text("Explore " + first.item.name + " in ATHOS").font(.subheadline)
            }.padding(16).foregroundStyle(Color(uiColor: .systemBackground))
          }.listRowBackground(Color.primary)
        } header: {
          Text("Featured package")
        }
        Section("Recommended") {
          Rows(entries: Array(found.filter { $0.item.status != .incompatible }.prefix(3)))
        }
      }
      if mode == "Changes" {
        let updates = s.db.installed.values.compactMap { s.update($0.entry) }.filter {
          found.contains($0)
        }
        if !updates.isEmpty { Section("Updates available") { Rows(entries: updates) } }
        ForEach(Set(found.map { $0.item.date }).sorted(by: >), id: \.self) { day in
          Section(day.isEmpty ? "Undated" : day) {
            ForEach(found.filter { $0.item.date == day }, id: \.key) { e in
              NavigationLink {
                Detail(e: e)
              } label: {
                VStack(alignment: .leading) {
                  Tile(e: e)
                  Text(e.item.changes + " · " + e.source).font(.caption).foregroundStyle(.secondary)
                }
              }
            }
          }
        }
      } else {
        if mode == "Search" && query.isEmpty && !history.isEmpty {
          Section("Recent") {
            ForEach(history.components(separatedBy: "\n"), id: \.self) { word in
              Button(word) { query = word }
            }
          }
        }
        if mode == "Featured" {
          Section("New releases") { Rows(entries: found.filter { $0.item.version == "1.0.0" }) }
          let updated = found.filter { $0.item.version != "1.0.0" }
          if !updated.isEmpty { Section("Recently updated") { Rows(entries: updated) } }
        } else {
          Rows(entries: found)
        }
      }
      if found.isEmpty {
        ContentUnavailableView(
          "No matching packages", systemImage: "shippingbox",
          description: Text("Review filters or enable incompatible listings in Settings."))
      }
    }.navigationTitle(mode).refreshable { await s.refreshAll() }
      .searchable(text: $query, prompt: "Name, author, source or category")
      .searchSuggestions {
        if !query.isEmpty {
          ForEach(Array(found.prefix(4)), id: \.key) { e in
            Text(e.item.name).searchCompletion(e.item.name)
          }
        }
      }
      .onSubmit(of: .search) {
        if !query.isEmpty {
          history =
            ([query] + history.components(separatedBy: "\n").filter { !$0.isEmpty && $0 != query })
            .prefix(6).joined(separator: "\n")
        }
      }
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Menu("Filter", systemImage: "line.3.horizontal.decrease") {
            Picker("Category", selection: $category) {
              Text("All categories").tag("")
              ForEach(Set(s.db.catalog.map { $0.item.category }).sorted(), id: \.self) {
                Text($0).tag($0)
              }
            }
            if source.isEmpty {
              Picker("Source", selection: $repo) {
                Text("All sources").tag("")
                ForEach(s.db.sources) { Text($0.index.name).tag($0.id) }
              }
            }
            Toggle("Installed only", isOn: $onlyInstalled)
            Toggle("Hide incompatible", isOn: $supported)
          }
        }
      }
  }
}
struct Sources: View {
  @EnvironmentObject var s: Store
  @State var url = ""
  @State var pin = ""
  @State var loading = false
  var body: some View {
    List {
      Section("Add an index") {
        TextField("https://…/index.json or Packages", text: $url).autocorrectionDisabled()
          .textInputAutocapitalization(.never).keyboardType(.URL)
        TextField("Publisher SHA-256 · optional", text: $pin).autocorrectionDisabled()
          .textInputAutocapitalization(.never)
        Button(loading ? "Fetching…" : "Add or replace source") {
          loading = true
          Task {
            await s.refresh(url, pin: pin, adding: true)
            loading = false
          }
        }.disabled(loading || url.isEmpty)
        Text(
          "Unpinned sources are browse-only. Verify the digest independently before trusting a preset."
        ).font(.caption)
        if !s.failure.isEmpty { Text(s.failure).foregroundStyle(.red) }
      }
      Section("Repositories") {
        ForEach(s.db.sources) { source in
          NavigationLink {
            Browse(mode: source.index.name, source: source.id)
          } label: {
            VStack(alignment: .leading, spacing: 6) {
              Label(source.index.name, systemImage: source.bundled ? "seal" : "globe")
              Text(source.index.summary)
              Text(source.id).textSelection(.enabled)
              Text(
                "\(source.index.packages.count) packages · "
                  + (source.error != nil
                    ? "Invalid" : source.digest.isEmpty ? "Unverified" : "Trusted · pinned"))
              if let error = source.error { Text(error).foregroundStyle(.red) }
            }.font(.subheadline)
          }.swipeActions {
            if !source.bundled {
              Button("Remove", role: .destructive) {
                s.change { $0.sources.removeAll { $0.id == source.id } }
              }
              Button("Refresh") { Task { await s.refresh(source.id, pin: source.digest) } }
            }
          }
        }
      }
    }.navigationTitle("Sources").refreshable { await s.refreshAll() }
  }
}
