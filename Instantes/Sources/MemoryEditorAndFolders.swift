import SwiftUI

struct MemoryEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: MemoriesStore
    let image: UIImage

    @State private var caption = ""
    @State private var place = ""
    @State private var selectedFolderID: UUID

    init(image: UIImage, store: MemoriesStore) {
        self.image = image
        self.store = store
        _selectedFolderID = State(initialValue: store.folders.first?.id ?? UUID())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 19) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 230)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(alignment: .bottomTrailing) {
                            Label("NUEVO RECUERDO", systemImage: "sparkles")
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .tracking(1)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(.black.opacity(0.36), in: Capsule())
                                .padding(12)
                        }

                    VStack(alignment: .leading, spacing: 8) {
                        FieldLabel(title: "PIE DE FOTO", symbol: "text.alignleft")
                        TextField("¿Qué quieres recordar de este instante?", text: $caption, axis: .vertical)
                            .lineLimit(2...4)
                            .font(.system(size: 15))
                            .padding(14)
                            .background(.white, in: RoundedRectangle(cornerRadius: 15))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        FieldLabel(title: "LUGAR", symbol: "mappin.and.ellipse")
                        TextField("¿Dónde fue? (opcional)", text: $place)
                            .font(.system(size: 14))
                            .padding(14)
                            .background(.white, in: RoundedRectangle(cornerRadius: 15))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        FieldLabel(title: "GUARDAR EN", symbol: "folder")
                        Picker("Carpeta", selection: $selectedFolderID) {
                            ForEach(store.folders) { folder in
                                Label(folder.name, systemImage: folder.symbol).tag(folder.id)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(InstantesPalette.accent)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(.white, in: RoundedRectangle(cornerRadius: 15))
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill")
                        Text("Tus recuerdos se guardan en este iPhone.")
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(InstantesPalette.muted)
                    .padding(.top, 2)
                }
                .padding(20)
            }
            .background(InstantesPalette.background.ignoresSafeArea())
            .navigationTitle("Guardar recuerdo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancelar") { dismiss() }
                        .foregroundStyle(InstantesPalette.muted)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        store.addMemory(image: image, caption: caption, place: place, folderID: selectedFolderID)
                        dismiss()
                    } label: {
                        Text("Guardar").fontWeight(.bold)
                    }
                    .disabled(store.folders.isEmpty)
                    .tint(InstantesPalette.accent)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

struct FieldLabel: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.system(size: 10, weight: .black, design: .rounded))
            .tracking(1.4)
            .foregroundStyle(InstantesPalette.muted)
    }
}

struct FolderFormView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: MemoriesStore

    @State private var name = ""
    @State private var symbol = "person.2.fill"
    @State private var tintName = "coral"

    private let symbols = [
        "person.2.fill", "person.fill", "heart.fill", "pawprint.fill",
        "mountain.2.fill", "sun.max.fill", "airplane", "sparkles",
        "house.fill", "camera.fill", "leaf.fill", "birthday.cake.fill"
    ]

    private let tints = ["coral", "violet", "green", "blue", "gold", "sand"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Nombre de la carpeta") {
                    TextField("Ej. Mamá, Amigos, Mi perro...", text: $name)
                        .textInputAutocapitalization(.words)
                }

                Section("Icono") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
                        ForEach(symbols, id: \.self) { item in
                            Button {
                                symbol = item
                            } label: {
                                Image(systemName: item)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(symbol == item ? .white : InstantesPalette.accent)
                                    .frame(width: 42, height: 42)
                                    .background(symbol == item ? InstantesPalette.accent : InstantesPalette.accentLight.opacity(0.6), in: RoundedRectangle(cornerRadius: 13))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 5)
                }

                Section("Color") {
                    HStack(spacing: 13) {
                        ForEach(tints, id: \.self) { item in
                            Button {
                                tintName = item
                            } label: {
                                Circle()
                                    .fill(ColorToken(name: item).color)
                                    .frame(width: 31, height: 31)
                                    .overlay(Circle().stroke(.white, lineWidth: 3))
                                    .overlay(Circle().stroke(tintName == item ? InstantesPalette.ink : .clear, lineWidth: 2).padding(-3))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 5)
                }

                Section {
                    Text("Puedes crear carpetas para personas, mascotas, viajes, paisajes o cualquier etapa que quieras conservar.")
                        .font(.system(size: 12))
                        .foregroundStyle(InstantesPalette.muted)
                }
            }
            .scrollContentBackground(.hidden)
            .background(InstantesPalette.background)
            .navigationTitle("Nueva carpeta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Crear") {
                        store.createFolder(name: name, symbol: symbol, tintName: tintName)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.large])
    }
}
