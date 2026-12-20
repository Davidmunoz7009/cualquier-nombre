import SwiftUI
import PhotosUI

enum InstantesPalette {
    static let background = Color(red: 0.965, green: 0.949, blue: 0.922)
    static let surface = Color.white.opacity(0.82)
    static let ink = Color(red: 0.16, green: 0.19, blue: 0.17)
    static let muted = Color(red: 0.48, green: 0.49, blue: 0.44)
    static let accent = Color(red: 0.25, green: 0.36, blue: 0.30)
    static let accentLight = Color(red: 0.86, green: 0.90, blue: 0.84)
}

extension ColorToken {
    var color: Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

struct InstantesRootView: View {
    @StateObject private var store = MemoriesStore()

    var body: some View {
        TabView {
            NavigationStack {
                HomeView(store: store)
            }
            .tabItem {
                Image(systemName: "house.fill")
                Text("Inicio")
            }

            NavigationStack {
                FolderLibraryView(store: store)
            }
            .tabItem {
                Image(systemName: "square.grid.2x2.fill")
                Text("Carpetas")
            }

            NavigationStack {
                FavoritesView(store: store)
            }
            .tabItem {
                Image(systemName: "heart.fill")
                Text("Favoritos")
            }
        }
        .tint(InstantesPalette.accent)
        .preferredColorScheme(.light)
    }
}

struct HomeView: View {
    @ObservedObject var store: MemoriesStore
    @State private var showCamera = false
    @State private var showFolderForm = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var draftPhoto: DraftPhoto?
    @State private var searchText = ""

    private let folderColumns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    private var matchingMemories: [Memory] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let source = query.isEmpty ? store.recent : store.memories
        guard !query.isEmpty else { return source }
        return source.filter {
            $0.caption.localizedCaseInsensitiveContains(query) ||
            $0.place.localizedCaseInsensitiveContains(query) ||
            (store.folder(with: $0.folderID)?.name.localizedCaseInsensitiveContains(query) ?? false)
        }.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 25) {
                header
                capturePanel
                searchField
                foldersSection
                recentSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 30)
        }
        .background(InstantesPalette.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .sheet(item: $draftPhoto) { draft in
            MemoryEditorView(image: draft.image, store: store)
        }
        .sheet(isPresented: $showFolderForm) {
            FolderFormView(store: store)
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                showCamera = false
                guard let image else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    draftPhoto = DraftPhoto(image: image)
                }
            }
            .ignoresSafeArea()
        }
        .onChange(of: selectedPhoto) { item in
            guard let item else { return }
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else { return }
                await MainActor.run {
                    draftPhoto = DraftPhoto(image: image)
                    selectedPhoto = nil
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("INSTANTES")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .tracking(3.2)
                    .foregroundStyle(InstantesPalette.accent)
                Text("Lo que importa, queda.")
                    .font(.system(size: 27, weight: .bold, design: .serif))
                    .tracking(-0.7)
                    .foregroundStyle(InstantesPalette.ink)
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)).capitalized)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(InstantesPalette.muted)
            }
            Spacer()
            ZStack {
                Circle().fill(.white.opacity(0.75))
                Image(systemName: "camera.macro")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundStyle(InstantesPalette.accent)
            }
            .frame(width: 52, height: 52)
            .overlay(Circle().stroke(.white, lineWidth: 1))
            .shadow(color: .black.opacity(0.05), radius: 12, y: 5)
        }
    }

    private var capturePanel: some View {
        HStack(spacing: 10) {
            Button {
                showCamera = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "camera.fill").font(.system(size: 17, weight: .semibold))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hacer una foto").font(.system(size: 14, weight: .bold))
                        Text("Guardar un instante").font(.system(size: 10, weight: .medium)).opacity(0.75)
                    }
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 15)
                .frame(maxWidth: .infinity, minHeight: 65)
                .background(InstantesPalette.accent, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            }
            .buttonStyle(.plain)

            PhotosPicker(selection: $selectedPhoto, matching: .images, photoLibrary: .shared()) {
                VStack(spacing: 5) {
                    Image(systemName: "photo.on.rectangle.angled").font(.system(size: 20, weight: .semibold))
                    Text("Importar").font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(InstantesPalette.accent)
                .frame(width: 82, height: 65)
                .background(.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 19).stroke(.white, lineWidth: 1))
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(InstantesPalette.muted)
            TextField("Buscar personas, lugares o recuerdos", text: $searchText)
                .font(.system(size: 13))
                .foregroundStyle(InstantesPalette.ink)
        }
        .padding(.horizontal, 15)
        .frame(height: 48)
        .background(.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(.white, lineWidth: 1))
    }

    private var foldersSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeading(title: "Tus carpetas", subtitle: "Cada recuerdo en su sitio")
                Spacer()
                Button {
                    showFolderForm = true
                } label: {
                    Label("Crear", systemImage: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(InstantesPalette.accent)
                }
            }

            LazyVGrid(columns: folderColumns, spacing: 12) {
                ForEach(store.folders) { folder in
                    NavigationLink {
                        FolderDetailView(store: store, folder: folder)
                    } label: {
                        FolderCard(folder: folder, count: store.memories(in: folder.id).count, cover: store.memories(in: folder.id).first.flatMap { store.image(for: $0) })
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            SectionHeading(title: searchText.isEmpty ? "Últimos recuerdos" : "Resultados", subtitle: searchText.isEmpty ? "Vuelve a tus momentos favoritos" : "\(matchingMemories.count) recuerdos encontrados")
            if matchingMemories.isEmpty {
                EmptyStateView(
                    symbol: searchText.isEmpty ? "camera.aperture" : "magnifyingglass",
                    title: searchText.isEmpty ? "Todavía no hay recuerdos" : "No encontramos nada",
                    message: searchText.isEmpty ? "Haz tu primera foto o importa una de tu galería." : "Prueba con otro nombre, lugar o pie de foto."
                )
            } else {
                LazyVGrid(columns: folderColumns, spacing: 12) {
                    ForEach(matchingMemories) { memory in
                        NavigationLink {
                            MemoryDetailView(memory: memory, store: store)
                        } label: {
                            MemoryCard(memory: memory, image: store.image(for: memory), folderName: store.folder(with: memory.folderID)?.name ?? "Recuerdo")
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct FolderLibraryView: View {
    @ObservedObject var store: MemoriesStore
    @State private var showFolderForm = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionHeading(title: "Carpetas", subtitle: "Personas, lugares y etapas de tu vida")
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(store.folders) { folder in
                        NavigationLink {
                            FolderDetailView(store: store, folder: folder)
                        } label: {
                            FolderCard(folder: folder, count: store.memories(in: folder.id).count, cover: store.memories(in: folder.id).first.flatMap { store.image(for: $0) })
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        showFolderForm = true
                    } label: {
                        VStack(spacing: 10) {
                            Image(systemName: "plus").font(.system(size: 22, weight: .medium))
                            Text("Nueva carpeta").font(.system(size: 12, weight: .bold))
                        }
                        .foregroundStyle(InstantesPalette.accent)
                        .frame(maxWidth: .infinity, minHeight: 150)
                        .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(InstantesPalette.accent.opacity(0.16), style: StrokeStyle(lineWidth: 1, dash: [5, 5])))
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $showFolderForm) {
                        FolderFormView(store: store)
                    }
                }
            }
            .padding(20)
        }
        .background(InstantesPalette.background.ignoresSafeArea())
        .navigationTitle("Tus carpetas")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct FavoritesView: View {
    @ObservedObject var store: MemoriesStore
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeading(title: "Favoritos", subtitle: "Los recuerdos que quieres tener cerca")
                if store.favorites.isEmpty {
                    EmptyStateView(symbol: "heart", title: "Todavía no hay favoritos", message: "Abre un recuerdo y toca el corazón para guardarlo aquí.")
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.favorites) { memory in
                            NavigationLink {
                                MemoryDetailView(memory: memory, store: store)
                            } label: {
                                MemoryCard(memory: memory, image: store.image(for: memory), folderName: store.folder(with: memory.folderID)?.name ?? "Recuerdo")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(InstantesPalette.background.ignoresSafeArea())
        .navigationTitle("Favoritos")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct FolderDetailView: View {
    @ObservedObject var store: MemoriesStore
    let folder: MemoryFolder
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Image(systemName: folder.symbol)
                        .font(.system(size: 24))
                        .foregroundStyle(folder.tint.color)
                        .frame(width: 52, height: 52)
                        .background(folder.tint.color.opacity(0.13), in: RoundedRectangle(cornerRadius: 16))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(folder.name).font(.system(size: 22, weight: .bold, design: .serif))
                        Text("\(store.memories(in: folder.id).count) recuerdos").font(.system(size: 11, weight: .medium)).foregroundStyle(InstantesPalette.muted)
                    }
                    Spacer()
                }
                if store.memories(in: folder.id).isEmpty {
                    EmptyStateView(symbol: folder.symbol, title: "Esta carpeta está esperando", message: "Añade una foto y este espacio empezará a guardar vuestra historia.")
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.memories(in: folder.id)) { memory in
                            NavigationLink {
                                MemoryDetailView(memory: memory, store: store)
                            } label: {
                                MemoryCard(memory: memory, image: store.image(for: memory), folderName: folder.name)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(InstantesPalette.background.ignoresSafeArea())
        .navigationTitle(folder.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct FolderCard: View {
    let folder: MemoryFolder
    let count: Int
    let cover: UIImage?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let cover {
                Image(uiImage: cover).resizable().scaledToFill()
            } else {
                LinearGradient(colors: [folder.tint.color.opacity(0.94), folder.tint.color.opacity(0.64)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            LinearGradient(colors: [.black.opacity(0.02), .black.opacity(0.58)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 5) {
                Image(systemName: folder.symbol)
                    .font(.system(size: 19, weight: .semibold))
                    .padding(9)
                    .background(.ultraThinMaterial.opacity(0.8), in: RoundedRectangle(cornerRadius: 12))
                Spacer()
                Text(folder.name)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .lineLimit(1)
                Text("\(count) recuerdos")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.82))
            }
            .foregroundStyle(.white)
            .padding(13)
        }
        .frame(height: 150)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 19).stroke(.white.opacity(0.55), lineWidth: 1))
        .shadow(color: folder.tint.color.opacity(0.13), radius: 10, y: 5)
    }
}

struct MemoryCard: View {
    let memory: Memory
    let image: UIImage?
    let folderName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Rectangle().fill(InstantesPalette.accentLight)
                            .overlay(Image(systemName: "photo").font(.largeTitle).foregroundStyle(InstantesPalette.accent))
                    }
                }
                .frame(height: 132)
                .frame(maxWidth: .infinity)
                .clipped()
                if memory.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(.black.opacity(0.28), in: Circle())
                        .padding(8)
                }
            }
            Text(memory.caption.isEmpty ? folderName : memory.caption)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(InstantesPalette.ink)
                .lineLimit(1)
            Text(memory.date.formatted(date: .abbreviated, time: .omitted))
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(InstantesPalette.muted)
        }
        .padding(7)
        .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white, lineWidth: 1))
        .shadow(color: .black.opacity(0.035), radius: 8, y: 4)
    }
}

struct SectionHeading: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 20, weight: .bold, design: .serif)).foregroundStyle(InstantesPalette.ink)
            Text(subtitle).font(.system(size: 11, weight: .medium)).foregroundStyle(InstantesPalette.muted)
        }
    }
}

struct EmptyStateView: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(InstantesPalette.accent)
                .frame(width: 58, height: 58)
                .background(InstantesPalette.accentLight.opacity(0.7), in: Circle())
            Text(title).font(.system(size: 15, weight: .bold, design: .serif)).foregroundStyle(InstantesPalette.ink)
            Text(message).font(.system(size: 11)).foregroundStyle(InstantesPalette.muted).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .padding(.horizontal, 20)
        .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 20))
    }
}
