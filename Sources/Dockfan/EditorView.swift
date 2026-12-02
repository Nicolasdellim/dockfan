//
//  EditorView.swift
//  Dockfan
//
//  The editor, drawn like Droppy's own Settings: a floating sidebar of
//  groups, a page of grouped cards for the selected group, and a live
//  preview of its stack on the trailing edge. Edits save as they happen.
//

import AppKit
import DroppyKit
import SwiftUI
import UniformTypeIdentifiers

struct EditorView: View {
    @ObservedObject var store: GroupStore
    @StateObject private var catalog = AppCatalog()

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(store: store, catalog: catalog)
                .frame(width: 248)
                .padding(8)
            Group {
                if let group = store.selectedGroup {
                    GroupEditor(store: store, group: group).id(group.id)
                } else if store.loaded {
                    Welcome(store: store, catalog: catalog)
                } else {
                    Color.clear
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        // The titlebar is transparent: the sidebar and the preview run up
        // under it, and the traffic lights sit inside the sidebar.
        .ignoresSafeArea(.container, edges: .top)
        .background(Color(nsColor: .windowBackgroundColor).ignoresSafeArea())
        .overlay(alignment: .bottom) { NoticeBanner(notice: store.notice).padding(.bottom, 22) }
        .frame(minWidth: 1000, minHeight: 660)
        .onAppear { catalog.load() }
        .alert("Dockfan", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("OK") { store.error = nil }
        } message: { Text(store.error ?? "") }
    }
}

/// Spacing of the page, taken from Droppy's Settings.
private enum Page {
    static let sectionSpacing = DroppySettingsLayoutMetrics.sectionSpacing
    static let headerSpacing = DroppySettingsLayoutMetrics.sectionHeaderSpacing
    static let rowInset = DroppySettingsLayoutMetrics.rowPadding
    static let readableWidth: CGFloat = 580
    /// Room for the traffic lights above the sidebar and the page.
    static let titlebar: CGFloat = 52
}

@MainActor private func header(_ title: String) -> some View {
    settingsSectionHeader(LocalizedStringKey(title))
}

// MARK: - Sidebar

private struct Sidebar: View {
    @ObservedObject var store: GroupStore
    @ObservedObject var catalog: AppCatalog
    @State private var dropTarget: UUID?

    private var suggestions: [GroupSuggestion] {
        Suggestions.make(from: catalog.apps, excluding: Set(store.groups.map { $0.name.lowercased() }))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear.frame(height: Page.titlebar)

            HStack(spacing: 11) {
                DockfanLogo(size: 42)
                    .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Dockfan").font(.system(size: 14, weight: .semibold))
                    Text(groupCount).font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 18)

            Text(L("Groups", "Groupes"))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.bottom, 6)

            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(store.groups) { group in
                        SidebarRow(store: store, group: group, dropTarget: dropTarget == group.id)
                            .onDrag { NSItemProvider(object: group.id.uuidString as NSString) }
                            .onDrop(of: [.text], delegate: GroupDropDelegate(target: group.id, store: store, hovered: $dropTarget))
                    }
                }
                .padding(.horizontal, 8)
            }
            .scrollIndicators(.never)

            newGroupMenu.padding(8)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(SidebarMaterial())
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color(nsColor: .separatorColor).opacity(0.6), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.08), radius: 10, y: 2)
    }

    private var groupCount: String {
        switch store.groups.count {
        case 0: L("No group yet", "Aucun groupe")
        case 1: L("1 group", "1 groupe")
        default: L("\(store.groups.count) groups", "\(store.groups.count) groupes")
        }
    }

    private var newGroupMenu: some View {
        Menu {
            Button { store.addGroup() } label: { Label(L("Empty group", "Groupe vide"), systemImage: "square.dashed") }
            if !suggestions.isEmpty {
                Section("Suggestions") {
                    ForEach(suggestions) { suggestion in
                        Button { store.addGroup(named: suggestion.name, apps: suggestion.apps) } label: {
                            Label("\(suggestion.name) · \(suggestion.apps.count) apps", systemImage: suggestion.symbol)
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(AdaptiveColors.selectionBlueAuto)
                Text(L("New group", "Nouveau groupe"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .frame(height: 32)
            .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .disabled(!store.loaded)
    }
}

private struct SidebarRow: View {
    @ObservedObject var store: GroupStore
    let group: DockGroup
    let dropTarget: Bool
    @State private var hovered = false

    var body: some View {
        let selected = store.selection == group.id
        Button { store.selection = group.id } label: {
            HStack(spacing: 9) {
                DockTileIcon(group: group, image: store.image(for: group), size: 24)
                Text(group.name)
                    .font(.system(size: 13, weight: selected ? .semibold : .regular))
                    .lineLimit(1)
                Spacer(minLength: 0)
                StatusMark(state: store.state(of: group), onAccent: selected)
            }
            .foregroundStyle(selected ? Color.white : Color.primary)
            .padding(.horizontal, 8)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(selected ? AdaptiveColors.selectionBlueAuto
                                   : AdaptiveColors.overlayAuto(hovered ? 0.06 : 0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(dropTarget ? AdaptiveColors.selectionBlueAuto : .clear, lineWidth: 1.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .simultaneousGesture(TapGesture(count: 2).onEnded {
            store.selection = group.id
            DispatchQueue.main.async { store.renaming = group.id }
        })
        .contextMenu { GroupActions(store: store, group: group) }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The sidebar's glass, the one macOS gives a source list.
private struct SidebarMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .sidebar
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
        return view
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

private struct GroupDropDelegate: DropDelegate {
    let target: UUID
    let store: GroupStore
    @Binding var hovered: UUID?

    func dropEntered(info: DropInfo) { hovered = target }
    func dropExited(info: DropInfo) { if hovered == target { hovered = nil } }
    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }
    func performDrop(info: DropInfo) -> Bool {
        hovered = nil
        guard let provider = info.itemProviders(for: [.text]).first else { return false }
        let target = target, store = store
        _ = provider.loadObject(ofClass: NSString.self) { value, _ in
            guard let raw = value as? String, let id = UUID(uuidString: raw) else { return }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let from = store.groups.firstIndex(where: { $0.id == id }),
                          let to = store.groups.firstIndex(where: { $0.id == target }), from != to else { return }
                    withAnimation(.easeInOut(duration: 0.18)) {
                        store.moveGroups(from: IndexSet(integer: from), to: to > from ? to + 1 : to)
                    }
                }
            }
        }
        return true
    }
}

/// The actions every group offers, in its context menu and its “…” menu.
private struct GroupActions: View {
    @ObservedObject var store: GroupStore
    let group: DockGroup

    var body: some View {
        Button(L("Rename…", "Renommer…")) {
            store.selection = group.id
            DispatchQueue.main.async { store.renaming = group.id }
        }
        Divider()
        if store.inDock.contains(group.id) {
            if store.pendingDock.contains(group.id) {
                Button(L("Apply to Dock", "Appliquer au Dock")) { store.applyToDock(group) }
            }
            Button(L("Remove from Dock", "Retirer du Dock")) { store.removeFromDock(group) }
        } else {
            Button(L("Add to Dock", "Ajouter au Dock")) { store.applyToDock(group) }.disabled(group.apps.isEmpty)
        }
        Button(L("Show in Finder", "Afficher dans le Finder")) { store.revealInFinder(group) }
        Button(L("Duplicate", "Dupliquer")) { store.duplicate(group) }
        Divider()
        Button(L("Delete group", "Supprimer le groupe"), role: .destructive) { store.delete(group) }
    }
}

enum DockState { case notInDock, inDock, pending, working }

extension GroupStore {
    func state(of group: DockGroup) -> DockState {
        if working.contains(group.id) { return .working }
        if pendingDock.contains(group.id) { return .pending }
        return inDock.contains(group.id) ? .inDock : .notInDock
    }
}

private extension DockState {
    var title: String {
        switch self {
        case .working: L("Updating…", "Mise à jour…")
        case .pending: L("Changes to apply", "Modifications à appliquer")
        case .inDock: L("In the Dock", "Dans le Dock")
        case .notInDock: L("Not in the Dock", "Hors du Dock")
        }
    }
    var color: Color {
        switch self {
        case .working, .notInDock: Color(nsColor: .tertiaryLabelColor)
        case .pending: .orange
        case .inDock: .green
        }
    }
}

/// A small dot in the sidebar: green in the Dock, orange with changes.
private struct StatusMark: View {
    let state: DockState
    var onAccent = false

    var body: some View {
        switch state {
        case .working: ProgressView().controlSize(.mini)
        case .pending, .inDock:
            Circle()
                .fill(state.color)
                .overlay(Circle().strokeBorder(.white.opacity(onAccent ? 0.9 : 0), lineWidth: 1))
                .frame(width: 8, height: 8)
                .help(state.title)
        case .notInDock: EmptyView()
        }
    }
}

// MARK: - Welcome

/// Shown until the first group exists, laid out like Droppy's About page.
private struct Welcome: View {
    @ObservedObject var store: GroupStore
    @ObservedObject var catalog: AppCatalog

    private var suggestions: [GroupSuggestion] {
        Suggestions.make(from: catalog.apps, excluding: Set(store.groups.map { $0.name.lowercased() }))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                DockfanLogo(size: 112)
                    .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
                    .padding(.bottom, 18)
                Text(L("Welcome to Dockfan", "Bienvenue dans Dockfan"))
                    .font(.system(size: 28, weight: .bold))
                Text(L("Keep several apps in one stack of the Dock.\nOne click and they spread out in a fan.",
                       "Rangez plusieurs apps dans une seule pile du Dock.\nUn clic, et elles se déploient en éventail."))
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                    .padding(.top, 8)

                Button(L("Create a group", "Créer un groupe")) { store.addGroup() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                    .padding(.top, 24)

                VStack(alignment: .leading, spacing: Page.headerSpacing) {
                    header(L("How it works", "Comment ça marche"))
                    DropletSettingsCard {
                        step("square.stack.3d.up", L("Create a group", "Créez un groupe"),
                             L("Empty, or from a suggestion below.", "Vide, ou depuis une suggestion ci-dessous."))
                        step("app.badge.checkmark", L("Choose its apps", "Choisissez ses apps"),
                             L("Their order is the order of the fan.", "Leur ordre est celui de l’éventail."))
                        step("dock.rectangle", L("Add it to the Dock", "Ajoutez-le au Dock"),
                             L("One click on the stack and the apps rise.", "Un clic sur la pile et les apps se déploient."))
                    }
                }
                .padding(.top, 36)

                if !suggestions.isEmpty {
                    VStack(alignment: .leading, spacing: Page.headerSpacing) {
                        header(L("Suggestions", "Suggestions"))
                        DropletSettingsCard {
                            ForEach(suggestions) { suggestion in
                                HStack(spacing: 10) {
                                    PileIcon(apps: suggestion.apps, size: 26)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(suggestion.name).font(.body)
                                        Text(suggestion.apps.map(\.name).joined(separator: ", "))
                                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    Spacer(minLength: 12)
                                    Button(L("Create", "Créer")) {
                                        store.addGroup(named: suggestion.name, apps: suggestion.apps)
                                    }
                                    .buttonStyle(.bordered)
                                }
                                .padding(.horizontal, Page.rowInset)
                                .padding(.vertical, 7)
                            }
                        }
                    }
                    .padding(.top, Page.sectionSpacing)
                }
            }
            .frame(maxWidth: 460)
            .padding(.horizontal, 28)
            .padding(.top, 72)
            .padding(.bottom, 40)
            .frame(maxWidth: .infinity)
        }
    }

    private func step(_ symbol: String, _ title: String, _ subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15))
                .foregroundStyle(AdaptiveColors.selectionBlueAuto)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.body)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Page.rowInset)
        .padding(.vertical, 8)
    }
}

// MARK: - Group editor

private struct GroupEditor: View {
    @ObservedObject var store: GroupStore
    @State private var group: DockGroup
    @State private var expanded = true
    @State private var showingLibrary = false
    @State private var confirmingDelete = false
    @State private var choosingImage = false
    @State private var editingName = false
    @State private var draftName = ""
    @State private var listDropTargeted = false
    @State private var stageDropTargeted = false
    @State private var draggedApp: UUID?
    @FocusState private var nameFocused: Bool

    init(store: GroupStore, group: DockGroup) {
        self.store = store
        _group = State(initialValue: group)
    }

    private var state: DockState { store.state(of: group) }
    private var inDock: Bool { store.inDock.contains(group.id) }
    private var draftTaken: Bool { store.nameIsTaken(draftName, by: group.id) }

    var body: some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Page.sectionSpacing) {
                    hero
                    dockSection
                    appsSection
                    iconSection
                    optionsSection
                }
                .frame(maxWidth: Page.readableWidth)
                .padding(.horizontal, 28)
                .padding(.top, Page.titlebar + 6)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity)
            }
            stage
                .frame(width: 340)
                .padding([.vertical, .trailing], 8)
        }
        // A drag let go anywhere off the list still ends the reorder.
        .onDrop(of: [.text], isTargeted: nil) { _ in draggedApp = nil; return true }
        .onChange(of: group) { _, new in store.update(new) }
        // Changes made elsewhere (a shuffle, a picture, a menu) come back here.
        .onReceive(store.$document) { document in
            if let saved = document.groups.first(where: { $0.id == group.id }), saved != group { group = saved }
        }
        .onChange(of: store.renaming) { _, id in
            // “Rename…” from a menu while this group is open edits it here.
            if id == group.id { startRenaming(); store.renaming = nil }
        }
        .sheet(isPresented: $showingLibrary) {
            AppLibrary(existing: group.apps) { append($0) }
        }
        .fileImporter(isPresented: $choosingImage, allowedContentTypes: [.image]) { result in
            if case .success(let url) = result { store.importImage(from: url, for: group.id) }
        }
        .confirmationDialog(L("Delete “\(group.name)”?", "Supprimer « \(group.name) » ?"), isPresented: $confirmingDelete) {
            Button(L("Delete group", "Supprimer le groupe"), role: .destructive) { store.delete(group) }
        } message: {
            Text(inDock ? L("Its tile leaves the Dock. Your apps are not touched.", "Sa tuile est retirée du Dock. Vos apps ne sont pas touchées.")
                        : L("Your apps are not touched.", "Vos apps ne sont pas touchées."))
        }
    }

    // MARK: Hero

    /// The group as the About page shows Droppy: its icon, its name, a line.
    private var hero: some View {
        VStack(spacing: 8) {
            DockTileIcon(group: group, image: store.image(for: group), size: 92)
                .shadow(color: .black.opacity(0.2), radius: 10, y: 5)
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: group.iconFinish)
                .padding(.bottom, 8)

            if editingName {
                HStack(spacing: 8) {
                    TextField(L("Group name", "Nom du groupe"), text: $draftName)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 15))
                        .frame(width: 240)
                        .focused($nameFocused)
                        .onSubmit(commitName)
                        .onExitCommand { editingName = false }
                    Button(L("OK", "OK"), action: commitName)
                        .buttonStyle(.borderedProminent)
                        .disabled(draftTaken || draftName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                if draftTaken {
                    Label(L("Another group already has this name.", "Un autre groupe porte déjà ce nom."),
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.caption).foregroundStyle(.orange)
                }
            } else {
                Button(action: startRenaming) {
                    HStack(spacing: 7) {
                        Text(group.name).font(.system(size: 28, weight: .bold)).lineLimit(1)
                        Image(systemName: "pencil")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(L("Rename", "Renommer"))
            }

            Text(summary).font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .topTrailing) {
            Menu { GroupActions(store: store, group: group) } label: {
                Image(systemName: "ellipsis.circle").font(.system(size: 17))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(L("Group actions", "Actions du groupe"))
        }
    }

    private var summary: String {
        let count = group.apps.count == 1 ? "1 app" : "\(group.apps.count) apps"
        return "\(count) · \(state.title)"
    }

    private func startRenaming() {
        draftName = group.name
        editingName = true
        DispatchQueue.main.async { nameFocused = true }
    }

    private func commitName() {
        let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !draftTaken else { return }
        if trimmed != group.name {
            group.name = trimmed
            store.show("pencil", inDock ? L("Renamed. Apply to update the Dock.", "Renommé. Appliquez pour mettre le Dock à jour.")
                                        : L("Renamed “\(trimmed)”", "Renommé « \(trimmed) »"))
        }
        editingName = false
    }

    // MARK: Dock

    /// Where the group stands with the Dock, and the one action that moves it.
    private var dockSection: some View {
        VStack(alignment: .leading, spacing: Page.headerSpacing) {
            header("Dock")
            DropletSettingsCard {
                switch dockBarState {
                case .notInDock:
                    DropletControlRow(title: L("Not in the Dock yet", "Pas encore dans le Dock"),
                                      icon: "dock.rectangle", iconColor: .secondary,
                                      infoTip: group.apps.isEmpty
                                        ? L("Add at least one app.", "Ajoutez au moins une app.")
                                        : L("A stack beside the Trash. The Dock reloads for a second.",
                                            "Une pile près de la corbeille. Le Dock se recharge une seconde.")) {
                        primaryButton(L("Add to Dock", "Ajouter au Dock"), working: L("Adding…", "Ajout…"))
                    }
                case .pending:
                    DropletControlRow(title: L("Changes to apply", "Modifications à appliquer"),
                                      icon: "arrow.triangle.2.circlepath", iconColor: .orange,
                                      infoTip: L("The tile, its name and its icon change when the Dock reloads.",
                                                 "La tuile, son nom et son icône changent quand le Dock se recharge.")) {
                        primaryButton(L("Apply to Dock", "Appliquer au Dock"), working: L("Updating…", "Mise à jour…"))
                    }
                case .inDock, .working:
                    DropletControlRow(title: L("In the Dock", "Dans le Dock"),
                                      icon: "checkmark.circle.fill", iconColor: .green,
                                      infoTip: L("Apps you add or move show up there right away.",
                                                 "Les apps ajoutées ou déplacées y arrivent directement.")) {
                        Button(L("Remove", "Retirer")) { store.removeFromDock(group) }
                            .buttonStyle(.bordered)
                    }
                }
            }
        }
    }

    private func primaryButton(_ title: String, working: String) -> some View {
        Button { store.applyToDock(group) } label: {
            HStack(spacing: 6) {
                if state == .working { ProgressView().controlSize(.small) }
                Text(state == .working ? working : title)
            }
        }
        .buttonStyle(.borderedProminent)
        .disabled(group.apps.isEmpty || state == .working)
        .keyboardShortcut(.return, modifiers: .command)
    }

    private var dockBarState: DockState {
        switch state {
        case .working: inDock ? .pending : .notInDock
        default: state
        }
    }

    // MARK: Apps

    private var appsSection: some View {
        VStack(alignment: .leading, spacing: Page.headerSpacing) {
            HStack(alignment: .firstTextBaseline) {
                header("Apps")
                Spacer()
                if !group.apps.isEmpty {
                    Text(group.order == .name
                         ? L("Sorted by name", "Classées par nom")
                         : L("Drag to reorder · the first one opens closest to the Dock",
                             "Glissez pour réordonner · la première s’ouvre au plus près du Dock"))
                        .font(.caption).foregroundStyle(.secondary)
                        .padding(.trailing, Page.rowInset)
                }
            }
            DropletSettingsCard {
                if group.apps.isEmpty {
                    emptyApps
                } else {
                    ForEach(group.displayedApps) { app in
                        AppRow(app: app, label: group.label(for: app), movable: group.order == .custom,
                               lifted: draggedApp == app.id) {
                            withAnimation(.easeInOut(duration: 0.18)) { group.apps.removeAll { $0.id == app.id } }
                        }
                        .onDrag {
                            draggedApp = app.id
                            return NSItemProvider(object: app.id.uuidString as NSString)
                        }
                        .onDrop(of: [.text], delegate: AppDropDelegate(target: app.id, group: $group, dragged: $draggedApp))
                    }
                }
                HStack(spacing: 10) {
                    Button { showingLibrary = true } label: {
                        Label(L("Add apps…", "Ajouter des apps…"), systemImage: "plus")
                    }
                    .buttonStyle(.bordered)
                    Spacer(minLength: 12)
                    if group.apps.count > 1 {
                        Picker(L("Order", "Ordre"), selection: $group.order) {
                            ForEach(StackOrder.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .fixedSize()
                    }
                }
                .padding(.horizontal, Page.rowInset)
                .padding(.vertical, 7)
            }
            .overlay {
                if listDropTargeted {
                    RoundedRectangle(cornerRadius: DroppySettingsLayoutMetrics.cardCornerRadius)
                        .strokeBorder(AdaptiveColors.selectionBlueAuto, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            .onDrop(of: [.fileURL], isTargeted: $listDropTargeted, perform: receive)
        }
    }


    private var emptyApps: some View {
        VStack(spacing: 6) {
            Image(systemName: "square.dashed").font(.system(size: 24, weight: .light)).foregroundStyle(.tertiary)
            Text(L("No apps yet", "Aucune app pour l’instant")).font(.body.weight(.medium))
            Text(L("Add some, or drag them here from Finder.", "Ajoutez-en, ou glissez-les ici depuis le Finder."))
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
    }

    // MARK: Icon

    private var iconSection: some View {
        VStack(alignment: .leading, spacing: Page.headerSpacing) {
            header(L("Dock icon", "Icône du Dock"))
            DropletSettingsCard {
                DropletStackedRow(title: L("Style", "Style")) {
                    HStack(spacing: DroppySettingsLayoutMetrics.pickerTileSpacing) {
                        ForEach(TileStyle.all) { style in
                            StyleTile(style: style, group: group, image: store.image(for: group),
                                      selected: group.effectiveTileStyle == style) {
                                if style == .image, group.iconImage == nil { choosingImage = true } else { group.tileStyle = style }
                            }
                        }
                    }
                }
                switch group.effectiveTileStyle {
                case .appGrid:
                    DropletControlRow(title: L("Background", "Fond")) {
                        FinishSwatches(selection: $group.iconFinish)
                    }
                    DropletControlRow(title: L("Apps on the icon", "Apps sur l’icône"),
                                      infoTip: L("The first apps of the group, in its order.", "Les premières apps du groupe, dans son ordre.")) {
                        Picker("", selection: $group.iconGrid) {
                            Text("2 × 2").tag(2)
                            Text("3 × 3").tag(3)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                    }
                case .singleApp:
                    DropletStackedRow(title: L("App shown", "App affichée")) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 40, maximum: 40), spacing: 6)], alignment: .leading, spacing: 6) {
                            ForEach(group.displayedApps) { app in
                                let chosen = group.singleApp?.id == app.id
                                Button { group.iconApp = app.id } label: {
                                    Image(nsImage: app.icon).resizable().interpolation(.high)
                                        .frame(width: 30, height: 30)
                                        .frame(width: 40, height: 40)
                                        .background(SelectionFill(selected: chosen, radius: 9))
                                }
                                .buttonStyle(.plain)
                                .help(app.name)
                            }
                        }
                    }
                case .image:
                    DropletControlRow(title: L("Picture", "Image"),
                                      infoTip: L("A photo, a logo, anything. It is cropped to the Dock’s rounded square.",
                                                 "Une photo, un logo, ce que vous voulez. Elle est recadrée au carré arrondi du Dock.")) {
                        Button(group.iconImage == nil ? L("Choose…", "Choisir…") : L("Replace…", "Remplacer…")) { choosingImage = true }
                            .buttonStyle(.bordered)
                    }
                case .stack, .folder:
                    EmptyView()
                }
                DropletControlRow(title: L("Surprise me", "Au hasard"),
                                  infoTip: L("A new style and colour for the tile, drawn with the group’s apps.",
                                             "Un style et une couleur au hasard, avec les apps du groupe.")) {
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { store.shuffleLook(of: group) }
                    } label: {
                        Label(L("Shuffle", "Mélanger"), systemImage: "shuffle")
                    }
                    .buttonStyle(.bordered)
                    .disabled(group.apps.isEmpty)
                }
            }
        }
    }

    // MARK: Options

    private var optionsSection: some View {
        VStack(alignment: .leading, spacing: Page.headerSpacing) {
            header(L("Options", "Options"))
            DropletSettingsCard {
                DropletToggleRow(title: L("Show the .app extension", "Afficher l’extension .app"),
                                 subtitle: L("“Photoshop.app” instead of “Photoshop” in the fan.",
                                             "« Photoshop.app » au lieu de « Photoshop » dans l’éventail."),
                                 isOn: $group.showsExtension)
                DropletControlRow(title: L("Keyboard shortcut", "Raccourci clavier"),
                                  infoTip: L("Set “Open “\(group.name)”” in Droppy’s Settings › Shortcuts. It opens the stack exactly as a click does, and needs Droppy allowed under Privacy & Security › Accessibility.",
                                             "Réglez « Ouvrir « \(group.name) » » dans Réglages › Raccourcis de Droppy. Il ouvre la pile comme un clic, et demande que Droppy soit autorisé dans Confidentialité et sécurité › Accessibilité.")) {
                    Text(L("In Shortcuts", "Dans Raccourcis")).foregroundStyle(.secondary)
                }
                DropletControlRow(title: L("Stack folder", "Dossier de la pile"),
                                  infoTip: L("The stack is a folder of aliases kept by Dockfan.",
                                             "La pile est un dossier d’alias tenu par Dockfan.")) {
                    Button(L("Show in Finder", "Afficher dans le Finder")) { store.revealInFinder(group) }
                        .buttonStyle(.bordered)
                }
                DropletControlRow(title: L("Delete group", "Supprimer le groupe")) {
                    Button(L("Delete…", "Supprimer…"), role: .destructive) { confirmingDelete = true }
                        .buttonStyle(.bordered)
                }
            }
            Text(L("The Dock draws the fan: its animation, size and names are macOS’s, and it works even when Droppy is closed.",
                   "C’est le Dock qui dessine l’éventail : animation, taille et noms sont ceux de macOS, et il marche même quand Droppy est fermé."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Page.rowInset)
        }
    }

    // MARK: Stage

    private var stage: some View {
        ZStack(alignment: .top) {
            StackPreview(group: group, image: store.image(for: group), expanded: $expanded)
            HStack {
                Text(L("Preview", "Aperçu"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Button { replay() } label: {
                    Image(systemName: "arrow.counterclockwise").font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(.white.opacity(0.14)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(L("Replay the animation", "Rejouer l’animation"))
                .disabled(group.apps.isEmpty)
            }
            .padding(14)

            if group.apps.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "plus.app").font(.system(size: 28, weight: .ultraLight)).foregroundStyle(.white.opacity(0.8))
                    Text(L("Drop apps here", "Déposez des apps ici")).font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
                    Button(L("Choose apps…", "Choisir des apps…")) { showingLibrary = true }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.bottom, 80)
            }
        }
        .overlay {
            if stageDropTargeted {
                RoundedRectangle(cornerRadius: StackPreview.radius, style: .continuous)
                    .strokeBorder(AdaptiveColors.selectionBlueAuto, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    .allowsHitTesting(false)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $stageDropTargeted, perform: receive)
    }

    private func replay() {
        expanded = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { expanded = true }
    }

    // MARK: Helpers

    private func append(_ apps: [AppEntry]) {
        let fresh = apps.filter { app in !group.apps.contains { $0.path == app.path } }
        guard !fresh.isEmpty else { return }
        group.apps.append(contentsOf: fresh)
        if !expanded { expanded = true }
    }

    private func receive(_ providers: [NSItemProvider]) -> Bool {
        let files = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
        loadApps(from: files) { entries in
            MainActor.assumeIsolated { append(entries) }
        }
        return !files.isEmpty
    }
}

/// Reorders the list while an app is dragged over the others, the way
/// System Settings lists move: the rows make room as the pointer passes.
private struct AppDropDelegate: DropDelegate {
    let target: UUID
    @Binding var group: DockGroup
    @Binding var dragged: UUID?

    func validateDrop(info: DropInfo) -> Bool { group.order == .custom && dragged != nil }

    func dropEntered(info: DropInfo) {
        guard group.order == .custom, let id = dragged, id != target,
              let from = group.apps.firstIndex(where: { $0.id == id }),
              let to = group.apps.firstIndex(where: { $0.id == target }) else { return }
        withAnimation(.easeInOut(duration: 0.16)) {
            group.apps.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }

    func performDrop(info: DropInfo) -> Bool {
        dragged = nil
        return true
    }
}

// MARK: - Rows and pickers

private struct AppRow: View {
    let app: AppEntry
    let label: String
    let movable: Bool
    let lifted: Bool
    let remove: () -> Void
    @State private var hovered = false

    var body: some View {
        let available = app.resolvedURL != nil
        HStack(spacing: 10) {
            Image(nsImage: app.icon).resizable().interpolation(.high).frame(width: 24, height: 24)
            Text(label).font(.body).lineLimit(1).opacity(available ? 1 : 0.55)
            if !available {
                Text(L("Not found", "Introuvable")).font(.caption).foregroundStyle(.orange)
            }
            Spacer(minLength: 0)
            if hovered {
                Button(action: remove) {
                    Image(systemName: "minus.circle.fill").font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(L("Remove from group", "Retirer du groupe"))
            }
            if movable {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, Page.rowInset)
        .padding(.vertical, 6)
        .background(AdaptiveColors.overlayAuto(hovered ? 0.035 : 0))
        .opacity(lifted ? 0.35 : 1)
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
        .contextMenu {
            Button(L("Remove from group", "Retirer du groupe"), role: .destructive, action: remove)
        }
    }
}

/// Droppy's “this is the one you picked”: an accent wash, no outline.
private struct SelectionFill: View {
    let selected: Bool
    var radius: CGFloat = 10
    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(selected ? AdaptiveColors.selectionBlueAuto.opacity(SettingsSelectionChrome.restAccentTint)
                           : AdaptiveColors.overlayAuto(0.05))
    }
}

/// One icon style, drawn with the group's own apps.
private struct StyleTile: View {
    let style: TileStyle
    let group: DockGroup
    let image: NSImage?
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                preview.frame(width: 34, height: 34)
                Text(style.title)
                    .font(.system(size: 11, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? AdaptiveColors.selectionBlueAuto : Color.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 72)
            .background(SelectionFill(selected: selected))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var shown: DockGroup {
        var copy = group
        copy.tileStyle = style
        return copy
    }

    @ViewBuilder private var preview: some View {
        if style == .image && image == nil {
            Image(systemName: "photo.badge.plus").font(.system(size: 19, weight: .light)).foregroundStyle(.secondary)
        } else {
            DockTileIcon(group: shown, image: image, size: 34)
        }
    }
}

/// The finishes as round swatches.
private struct FinishSwatches: View {
    @Binding var selection: Finish

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Finish.allCases) { finish in
                let selected = selection == finish
                Button { withAnimation(.easeOut(duration: 0.15)) { selection = finish } } label: {
                    Circle()
                        .fill(LinearGradient(colors: [Color(nsColor: finish.colors.0), Color(nsColor: finish.colors.1)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
                        .frame(width: 16, height: 16)
                        .padding(2.5)
                        .overlay(Circle().strokeBorder(selected ? AdaptiveColors.selectionBlueAuto : .clear, lineWidth: 2))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(finish.title)
            }
        }
    }
}

private struct NoticeBanner: View {
    let notice: Notice?
    var body: some View {
        ZStack {
            if let notice {
                HStack(spacing: 8) {
                    Image(systemName: notice.symbol).foregroundStyle(AdaptiveColors.selectionBlueAuto)
                    Text(notice.text).font(.system(size: 13, weight: .medium))
                }
                .padding(.horizontal, 16).frame(height: 36)
                .background(Capsule().fill(.regularMaterial))
                .overlay(Capsule().strokeBorder(Color(nsColor: .separatorColor).opacity(0.6), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.15), radius: 14, y: 6)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .id(notice.id)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: notice)
        .allowsHitTesting(false)
    }
}

// MARK: - Dropped files

/// Item providers call back on a background queue. Their handlers are built
/// here, outside any actor, so they never inherit the main actor and trap;
/// the result reaches the main queue in one batch, in drop order.
private nonisolated func loadApps(from providers: [NSItemProvider], completion: @escaping @Sendable ([AppEntry]) -> Void) {
    final class Results: @unchecked Sendable {
        private let lock = NSLock()
        private var found: [Int: AppEntry] = [:]
        func set(_ entry: AppEntry, at index: Int) { lock.withLock { found[index] = entry } }
        var ordered: [AppEntry] { lock.withLock { found.keys.sorted().compactMap { found[$0] } } }
    }
    let group = DispatchGroup()
    let results = Results()
    for (index, provider) in providers.enumerated() {
        group.enter()
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            if let url, let entry = AppEntry(url: url) { results.set(entry, at: index) }
            group.leave()
        }
    }
    group.notify(queue: .main) { completion(results.ordered) }
}
