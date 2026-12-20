import SwiftUI

struct MemoryDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: MemoriesStore
    let memory: Memory

    @State private var caption: String
    @State private var place: String
    @State private var isFavorite: Bool
    @State private var isEditing = false
    @State private var showDeleteConfirmation = false
    @State private var selectedFolderID: UUID

    init(memory: Memory, store: MemoriesStore) {
        self.memory = memory
        self.store = store
        _caption = State(initialValue: memory.caption)
        _place = State(initialValue: memory.place)
        _isFavorite = State(initialValue: memory.isFavorite)
        _selectedFolderID = State(initialValue: memory.folderID)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                if let image = store.image(for: memory) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: .black.opacity(0.10), radius: 16, y: 7)
                }

                VStack(alignment: .leading, spacing: 13) {
                    HStack {
                        Text(memory.date.formatted(date: .long, time: .omitted).capitalized)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(InstantesPalette.muted)
                        Spacer()
                        if isFavorite {
                            Label("Favorito", systemImage: "heart.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Color(red: 0.75, green: 0.29, blue: 0.30))
                        }
                    }

                    if isEditing {
                        VStack(alignment: .leading, spacing: 8) {
                            FieldLabel(title: "PIE DE FOTO", symbol: "text.alignleft")
                            TextField("Escribe algo para recordar...", text: $caption, axis: .vertical)
                                .lineLimit(2...5)
                                .padding(13)
                                .background(.white, in: RoundedRectangle(cornerRadius: 13))
                            FieldLabel(title: "LUGAR", symbol: "mappin.and.ellipse")
                            TextField("Lugar (opcional)", text: $place)
                                .padding(13)
                                .background(.white, in: RoundedRectangle(cornerRadius: 13))
                            FieldLabel(title: "CARPETA", symbol: "folder")
                            Picker("Carpeta", selection: $selectedFolderID) {
                                ForEach(store.folders) { folder in
                                    Text(folder.name).tag(folder.id)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    } else {
                        Text(caption.isEmpty ? "Un instante para recordar" : caption)
                            .font(.system(size: 25, weight: .bold, design: .serif))
                            .foregroundStyle(InstantesPalette.ink)
                        if !place.isEmpty {
                            Label(place, systemImage: "mappin.and.ellipse")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(InstantesPalette.muted)
                        }
                        if let folder = store.folder(with: memory.folderID) {
                            Label(folder.name, systemImage: folder.symbol)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(folder.tint.color)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(folder.tint.color.opacity(0.12), in: Capsule())
                        }
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .padding(18)
        }
        .background(InstantesPalette.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    isFavorite.toggle()
                    var changed = currentMemory
                    changed.isFavorite = isFavorite
                    store.updateMemory(changed)
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(isFavorite ? Color.red : InstantesPalette.ink)
                }

                Button {
                    if isEditing {
                        var changed = currentMemory
                        changed.caption = caption
                        changed.place = place
                        changed.folderID = selectedFolderID
                        changed.isFavorite = isFavorite
                        store.updateMemory(changed)
                    }
                    isEditing.toggle()
                } label: {
                    Text(isEditing ? "Guardar" : "Editar")
                        .fontWeight(.semibold)
                }

                Menu {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Eliminar recuerdo", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(InstantesPalette.ink)
                }
            }
        }
        .confirmationDialog("¿Eliminar este recuerdo?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Eliminar recuerdo", role: .destructive) {
                store.deleteMemory(currentMemory)
                dismiss()
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("La foto y sus datos se eliminarán de Instantes.")
        }
    }

    private var currentMemory: Memory {
        var changed = memory
        changed.caption = caption
        changed.place = place
        changed.folderID = selectedFolderID
        changed.isFavorite = isFavorite
        return changed
    }
}
