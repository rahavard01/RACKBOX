import SwiftUI
import WidgetKit
import AppIntents

struct ServerCard: Decodable {
    let id: String
    let name: String
    let image: String
    static func read() -> [ServerCard] {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "RackGroup") as? String,
              let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
              let data = try? Data(contentsOf: url.appendingPathComponent("cards.json"))
        else { return [] }
        return (try? JSONDecoder().decode([ServerCard].self, from: data)) ?? []
    }
}
struct Snapshot: TimelineEntry {
    let date = Date()
    let cards: [ServerCard]
    init(first: String? = nil, second: String? = nil) {
        let all = ServerCard.read()
        let a = first == nil ? all.first : all.first { $0.id == first }
        let b = second == nil ? all.first { $0.id != a?.id } : all.first { $0.id == second && $0.id != a?.id }
        cards = a == nil ? [] : [a,b].compactMap { $0 }
    }
    init(empty: Bool) { cards = [] }
}
struct LegacyProvider: TimelineProvider {
    func placeholder(in context: Context) -> Snapshot { Snapshot(empty:true) }
    func getSnapshot(in context: Context, completion: @escaping (Snapshot) -> Void) { completion(Snapshot()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Snapshot>) -> Void) {
        completion(Timeline(entries:[Snapshot()],policy:.never))
    }
}
@available(iOS 17.0, macOS 14.0, *)
struct Profile: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Server"
    static var defaultQuery = ProfileQuery()
    let id: String
    let name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title:"\(name)") }
}
@available(iOS 17.0, macOS 14.0, *)
struct ProfileQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [Profile] {
        try await suggestedEntities().filter { identifiers.contains($0.id) }
    }
    func suggestedEntities() async throws -> [Profile] {
        ServerCard.read().map { Profile(id:$0.id,name:$0.name) }
    }
}
@available(iOS 17.0, macOS 14.0, *)
struct ChooseServer: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Server cards"
    @Parameter(title:"Server") var first: Profile?
    @Parameter(title:"Second server (large widget)") var second: Profile?
}
@available(iOS 17.0, macOS 14.0, *)
struct Provider: AppIntentTimelineProvider {
    func placeholder(in context:Context) -> Snapshot { Snapshot(empty:true) }
    func snapshot(for configuration:ChooseServer,in context:Context) async -> Snapshot {
        Snapshot(first:configuration.first?.id,second:configuration.second?.id)
    }
    func timeline(for configuration:ChooseServer,in context:Context) async -> Timeline<Snapshot> {
        Timeline(entries:[await snapshot(for:configuration,in:context)],policy:.never)
    }
}
struct OverviewView: View {
    let entry: Snapshot
    @Environment(\.widgetFamily) var family
    let bg = Color(red:0.066,green:0.10,blue:0.155)
    @ViewBuilder func image(_ card: ServerCard) -> some View {
        if let data = Data(base64Encoded:card.image) {
            #if os(iOS)
            if let img = UIImage(data:data) { Image(uiImage:img).resizable().scaledToFit().accessibilityLabel(card.name) }
            #else
            if let img = NSImage(data:data) { Image(nsImage:img).resizable().scaledToFit().accessibilityLabel(card.name) }
            #endif
        }
    }
    var content: some View {
        VStack(spacing:6) {
            if entry.cards.isEmpty {
                Image(systemName:"server.rack").font(.title).foregroundColor(.cyan)
                Text("RACKBOX").font(.headline)
                Text("Choose cards in Settings → Server widgets.").multilineTextAlignment(.center).font(.caption).padding(.horizontal)
            } else {
                ForEach(entry.cards.prefix(family == .systemLarge ? 2 : 1),id:\.id) { card in image(card) }
            }
        }.frame(maxWidth:.infinity,maxHeight:.infinity).foregroundColor(.white)
    }
    var body: some View {
        if #available(iOS 17.0,macOS 14.0,*) {
            content.containerBackground(for:.widget) { bg }
        } else { content.background(bg) }
    }
}
struct OverviewWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind:"RackOverview",provider:LegacyProvider()) { entry in OverviewView(entry:entry) }
            .configurationDisplayName("Server cards")
            .description("The first one or two cards selected in RACKBOX.")
            .supportedFamilies([.systemMedium,.systemLarge])
    }
}
@available(iOS 17.0,macOS 14.0,*)
struct SelectedWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind:"RackSelected",intent:ChooseServer.self,provider:Provider()) { entry in OverviewView(entry:entry) }
            .configurationDisplayName("Choose servers")
            .description("Choose which server cards appear in this widget.")
            .supportedFamilies([.systemMedium,.systemLarge]).contentMarginsDisabled()
    }
}
@main struct RackWidgets: WidgetBundle {
    var body: some Widget {
        OverviewWidget()
        if #available(iOS 17.0,macOS 14.0,*) { SelectedWidget() }
    }
}
