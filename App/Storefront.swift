import SwiftUI

func categories(in schema: Schema) -> [String] {
    features.reduce(into: [String]()) { result, feature in
        if schema[feature.name] != nil && !result.contains(feature.category) {
            result.append(feature.category)
        }
    }
}

enum LocalLibrary {
    private static let key = "athos.settings."
    static func load(_ catalog: Schema) -> Schema {
        let defaults = UserDefaults.standard
        var result: Schema = [:]
        for (name, fields) in catalog {
            if let data = defaults.data(forKey: key + name),
               let saved = try? JSONDecoder().decode([Field].self, from: data) {
                result[name] = saved
            } else if defaults.object(forKey: key + name) == nil,
                      fields.contains(where: { defaults.object(forKey: "pref.\(name).\($0.key)") != nil }) {
                // Keep groups edited before the Store was introduced.
                result[name] = try? install(name, fields)
            }
        }
        return result
    }

    static func install(_ name: String, _ fields: [Field]) throws -> [Field] {
        let data = try JSONEncoder().encode(fields)
        UserDefaults.standard.set(data, forKey: key + name)
        return fields
    }

    static func remove(_ name: String) {
        // Keep the user's values and prevent legacy migration on next launch.
        UserDefaults.standard.set(false, forKey: key + name)
    }
}

struct Storefront: View {
    let catalog: Schema
    @Binding var installed: Schema
    let showSources: () -> Void
    @State private var query = ""
    @State private var selection: Feature?
    @State private var failed = false

    private var results: Schema {
        catalog.filter { name, _ in
            guard let item = features.first(where: { $0.name == name }) else { return false }
            return query.isEmpty || [name, item.category, item.summary].contains {
                $0.localizedCaseInsensitiveContains(query)
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if catalog.isEmpty {
                    ContentUnavailableView {
                        Label("No sources enabled", systemImage: "square.stack.3d.up")
                    } actions: {
                        Button("Manage Sources", action: showSources).buttonStyle(.glass)
                    }
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("JINSB", systemImage: "square.stack.3d.up")
                                .font(.caption.bold()).tracking(2)
                            Text("Get adds a tweak's settings to Tweaks. Tap Inject to install the tweaks in SpringBoard.")
                                .font(.subheadline)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20).glassEffect(.regular, in: .rect(cornerRadius: 24))
                        ForEach(categories(in: results), id: \.self) { category in
                            Text(category).font(.title2.bold()).padding(.top, 8)
                            ForEach(features.filter { $0.category == category && results[$0.name] != nil }) { item in
                                row(item)
                                Divider().padding(.leading, 70)
                            }
                        }
                    }.padding(20).frame(maxWidth: 700)
                }
            }
            .navigationTitle("Store")
            .searchable(text: $query, prompt: "Search tweaks")
            .sheet(item: $selection) { item in
                NavigationStack {
                    Preferences(feature: item, fields: installed[item.name] ?? [])
                        .toolbar { Button("Done") { selection = nil } }
                }
            }
            .alert("Couldn’t save settings", isPresented: $failed) { Button("OK") {} }
            .sensoryFeedback(.selection, trigger: installed.count)
        }
    }

    private func row(_ item: Feature) -> some View {
        let saved = installed[item.name] != nil
        let fields = catalog[item.name] ?? []
        return HStack(spacing: 12) {
            Image(systemName: item.symbol).font(.title2)
                .foregroundStyle(Color(uiColor: .systemBackground))
                .frame(width: 58, height: 58)
                .background(Color.primary.gradient, in: .rect(cornerRadius: 15))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name).font(.headline)
                Text(item.summary).font(.subheadline).foregroundStyle(.secondary)
                if fields.isEmpty { Text("No local settings").font(.caption) }
            }
            Spacer(minLength: 0)
            if !fields.isEmpty {
                Button {
                    if saved {
                        selection = item
                    } else {
                        do {
                            let group = try LocalLibrary.install(item.name, fields)
                            withAnimation(.spring(duration: 0.3)) { installed[item.name] = group }
                        } catch { failed = true }
                    }
                } label: {
                    Text(saved ? "Open" : "Get").font(.subheadline.bold()).frame(minWidth: 48)
                }
                .buttonStyle(.glass).fixedSize()
                .accessibilityLabel((saved ? "Open " : "Get ") + item.name + " settings")
            }
        }
    }
}
