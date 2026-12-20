import SwiftUI
import UIKit
import ActivityKit

struct Cell: Hashable { let row: Int; let col: Int }

struct BlockPiece: Identifiable {
    let id = UUID()
    let cells: [Cell]
    let color: Int
}

enum GameTool { case hammer, bomb }

@MainActor
final class Game: ObservableObject {
    static let side = 8
    static let palette: [Color] = [
        Color(red: 0.18, green: 0.86, blue: 1.00),
        Color(red: 0.65, green: 0.42, blue: 1.00),
        Color(red: 1.00, green: 0.34, blue: 0.65),
        Color(red: 0.56, green: 0.95, blue: 0.42),
        Color(red: 1.00, green: 0.68, blue: 0.25),
        Color(red: 0.28, green: 0.58, blue: 1.00)
    ]
    @Published var board = Array(repeating: Array(repeating: 0, count: 8), count: 8)
    @Published var pieces: [BlockPiece?] = []
    @Published var selected = 0
    @Published var score = 0
    @Published var best = UserDefaults.standard.integer(forKey: "ab.best")
    @Published var coins = UserDefaults.standard.integer(forKey: "ab.coins")
    @Published var combo = 0
    @Published var lines = 0
    @Published var tool: GameTool?
    @Published var notice: String?
    @Published var dailyClaimed = false
    private let defaults = UserDefaults.standard

    init() {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        dailyClaimed = defaults.string(forKey: "ab.daily") == f.string(from: Date())
        deal()
    }

    var affordable: Int { [35, 85, 55, 45].filter { coins >= $0 }.count }

    func deal() {
        let shapes: [[Cell]] = [
            [Cell(row:0,col:0)],
            [Cell(row:0,col:0),Cell(row:0,col:1)],
            [Cell(row:0,col:0),Cell(row:0,col:1),Cell(row:0,col:2)],
            [Cell(row:0,col:0),Cell(row:1,col:0),Cell(row:1,col:1)],
            [Cell(row:0,col:0),Cell(row:0,col:1),Cell(row:1,col:0),Cell(row:1,col:1)],
            [Cell(row:0,col:0),Cell(row:1,col:0),Cell(row:2,col:0),Cell(row:2,col:1)],
            [Cell(row:0,col:0),Cell(row:0,col:1),Cell(row:0,col:2),Cell(row:1,col:1)],
            [Cell(row:0,col:0),Cell(row:1,col:0),Cell(row:2,col:0)]
        ]
        pieces = (0..<3).map { _ in BlockPiece(cells: shapes.randomElement()!, color: Int.random(in: 0..<Self.palette.count)) }
        selected = 0
    }

    func tapPiece(_ index: Int) {
        guard tool == nil, pieces.indices.contains(index), pieces[index] != nil else { return }
        selected = index
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    func tap(_ row: Int, _ col: Int) {
        guard (0..<8).contains(row), (0..<8).contains(col) else { return }
        if let active = tool {
            switch active {
            case .hammer:
                guard board[row][col] != 0 else { show("El martillo necesita un bloque"); return }
                coins -= 35
                board[row][col] = 0
                score += 5
            case .bomb:
                let rr = max(0,row-1)...min(7,row+1)
                let cc = max(0,col-1)...min(7,col+1)
                var removed = 0
                for r in rr { for c in cc where board[r][c] != 0 { board[r][c] = 0; removed += 1 } }
                guard removed > 0 else { show("No hay bloques cerca"); return }
                coins -= 85
                score += removed * 5
            }
            tool = nil
            save()
            show("¡POTENCIADOR ACTIVADO!")
            return
        }
        guard pieces.indices.contains(selected), let piece = pieces[selected] else { show("Elige una pieza"); return }
        let fits = piece.cells.allSatisfy {
            let r = row + $0.row, c = col + $0.col
            return (0..<8).contains(r) && (0..<8).contains(c) && board[r][c] == 0
        }
        guard fits else { show("Ahí no cabe"); UINotificationFeedbackGenerator().notificationOccurred(.error); return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
            for cell in piece.cells { board[row + cell.row][col + cell.col] = piece.color + 1 }
        }
        score += piece.cells.count * 10
        coins += max(1, piece.cells.count / 3)
        pieces[selected] = nil
        if pieces[selected] == nil { selected = pieces.firstIndex(where: { $0 != nil }) ?? 0 }
        clearLines()
        if pieces.allSatisfy({ $0 == nil }) { deal() }
        save()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func clearLines() {
        let fullRows = (0..<8).filter { board[$0].allSatisfy { $0 != 0 } }
        let fullCols = (0..<8).filter { c in (0..<8).allSatisfy { board[$0][c] != 0 } }
        let cleared = fullRows.count + fullCols.count
        guard cleared > 0 else { combo = 0; return }
        for r in 0..<8 { for c in 0..<8 where fullRows.contains(r) || fullCols.contains(c) { board[r][c] = 0 } }
        combo += 1
        lines += cleared
        score += cleared * 100 * min(combo, 5)
        coins += cleared * 15 + combo * 5
        show(cleared > 1 ? "¡DOBLE LÍNEA! +\(cleared * 100 * min(combo, 5))" : "¡LÍNEA LIMPIA!")
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func useHammer() { guard coins >= 35 else { show("Necesitas 35 monedas"); return }; tool = .hammer; show("Toca un bloque para romperlo") }
    func useBomb() { guard coins >= 85 else { show("Necesitas 85 monedas"); return }; coins -= 0; tool = .bomb; show("Toca el centro de la bomba 3×3") }
    func shuffle() {
        guard coins >= 55 else { show("Necesitas 55 monedas"); return }
        coins -= 55; deal(); save(); show("¡Piezas nuevas!")
    }
    func prism() {
        guard coins >= 45, pieces.indices.contains(selected), pieces[selected] != nil else { show("Necesitas 45 monedas y una pieza"); return }
        coins -= 45
        pieces[selected] = BlockPiece(cells: [Cell(row:0,col:0)], color: 0)
        save(); show("Prisma: pieza de un bloque")
    }
    func daily() {
        guard !dailyClaimed else { show("Vuelve mañana"); return }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        dailyClaimed = true; defaults.set(f.string(from: Date()), forKey: "ab.daily")
        coins += 100; save(); show("¡REGALO DIARIO! +100")
    }
    func restart() {
        board = Array(repeating: Array(repeating: 0, count: 8), count: 8)
        score = 0; combo = 0; lines = 0; tool = nil; deal(); show("Nueva partida")
    }
    private func save() {
        best = max(best, score)
        defaults.set(best, forKey: "ab.best")
        defaults.set(coins, forKey: "ab.coins")
    }
    private func show(_ text: String) {
        notice = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            if self?.notice == text { self?.notice = nil }
        }
    }
}

@MainActor
final class LiveBridge: ObservableObject {
    private var activity: Activity<GameActivityAttributes>?
    func update(score: Int, coins: Int, combo: Int, lines: Int, helpers: Int) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = GameActivityAttributes.ContentState(score: score, coins: coins, combo: combo, lines: lines, helpers: helpers)
        Task {
            if let current = activity ?? Activity<GameActivityAttributes>.activities.first {
                activity = current
                await current.update(using: state)
            } else {
                do {
                    activity = try Activity.request(
                        attributes: GameActivityAttributes(gameName: "ABURRIDO??"),
                        contentState: state,
                        pushType: nil
                    )
                } catch { }
            }
        }
    }
}

@main
struct AburridoApp: App {
    var body: some Scene {
        WindowGroup { GameView().preferredColorScheme(.dark) }
    }
}

struct GameView: View {
    @StateObject private var game = Game()
    @StateObject private var live = LiveBridge()
    @State private var glow = false
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 8)

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red:0.018,green:0.025,blue:0.06), Color(red:0.055,green:0.025,blue:0.12), Color(red:0.015,green:0.035,blue:0.075)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            Circle().fill(.cyan.opacity(glow ? 0.18 : 0.08)).frame(width:260).blur(radius:90).offset(x:-150,y:-280)
            Circle().fill(.purple.opacity(glow ? 0.16 : 0.07)).frame(width:260).blur(radius:100).offset(x:160,y:260)
            VStack(spacing: 13) {
                header
                stats
                board
                pieces
                tools
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 17)
            .padding(.top, 8)
            if let notice = game.notice {
                VStack { Spacer(); Text(notice).font(.system(size:14,weight:.black,design:.rounded)).foregroundStyle(.white).padding(.horizontal,20).padding(.vertical,13).background(.ultraThinMaterial,in:Capsule()).overlay(Capsule().stroke(.white.opacity(0.25))).shadow(color:.cyan.opacity(0.35),radius:20); Spacer().frame(height:105) }
                    .transition(.move(edge:.bottom).combined(with:.opacity))
            }
        }
        .onAppear { glow = true; syncLive() }
        .onChange(of: game.score) { _ in syncLive() }
        .onChange(of: game.coins) { _ in syncLive() }
        .onChange(of: game.combo) { _ in syncLive() }
        .animation(.easeInOut(duration:4).repeatForever(autoreverses:true), value:glow)
    }

    private var header: some View {
        HStack(alignment:.center) {
            VStack(alignment:.leading,spacing:2) {
                Text("ABURRIDO??").font(.system(size:27,weight:.black,design:.rounded)).tracking(-1.3)
                Text("UNA MÁS. SOLO UNA MÁS.").font(.system(size:9,weight:.bold,design:.rounded)).tracking(2).foregroundStyle(.cyan.opacity(0.8))
            }
            Spacer()
            Button { game.daily() } label: {
                HStack(spacing:6) { Image(systemName:"gift.fill"); Text(game.dailyClaimed ? "MAÑANA" : "+100") }
                    .font(.system(size:12,weight:.black,design:.rounded)).foregroundStyle(.white)
                    .padding(.horizontal,13).padding(.vertical,11).background(.ultraThinMaterial,in:Capsule())
                    .overlay(Capsule().stroke(.yellow.opacity(0.5)))
            }
        }.padding(.top, 8)
    }

    private var stats: some View {
        HStack(spacing:9) {
            stat("PUNTOS", game.score.formatted(), "bolt.fill", .cyan)
            stat("RÉCORD", game.best.formatted(), "crown.fill", .purple)
            stat("MONEDAS", game.coins.formatted(), "circle.grid.3x3.fill", Color(red:1,green:0.75,blue:0.25))
        }
    }

    private func stat(_ label:String,_ value:String,_ icon:String,_ tint:Color) -> some View {
        VStack(alignment:.leading,spacing:5) {
            Label(label,systemImage:icon).font(.system(size:8,weight:.black,design:.rounded)).foregroundStyle(tint)
            Text(value).font(.system(size:20,weight:.black,design:.rounded).monospacedDigit()).foregroundStyle(.white).minimumScaleFactor(0.7).lineLimit(1)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(11).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:16,style:.continuous)).overlay(RoundedRectangle(cornerRadius:16).stroke(.white.opacity(0.13)))
    }

    private var board: some View {
        LazyVGrid(columns:columns,spacing:5) {
            ForEach(0..<64,id:\.self) { index in
                let r=index/8, c=index%8, value=game.board[r][c]
                Button { withAnimation(.spring(response:0.24,dampingFraction:0.62)) { game.tap(r,c) } } label: {
                    RoundedRectangle(cornerRadius:7,style:.continuous)
                        .fill(value == 0 ? Color.white.opacity(0.055) : Game.palette[(value-1)%Game.palette.count])
                        .overlay(RoundedRectangle(cornerRadius:7).stroke(.white.opacity(value == 0 ? 0.045 : 0.45),lineWidth:1))
                        .overlay(alignment:.topLeading) { if value != 0 { RoundedRectangle(cornerRadius:5).fill(.white.opacity(0.22)).frame(height:3).padding(3) } }
                        .shadow(color:value == 0 ? .clear : Game.palette[(value-1)%Game.palette.count].opacity(0.45),radius:value == 0 ? 0 : 7)
                        .aspectRatio(1,contentMode:.fit)
                }.buttonStyle(.plain)
            }
        }
        .padding(11)
        .background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:22,style:.continuous))
        .overlay(RoundedRectangle(cornerRadius:22).stroke(LinearGradient(colors:[.white.opacity(0.35),.cyan.opacity(0.12),.white.opacity(0.06)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1))
        .shadow(color:.cyan.opacity(0.10),radius:24)
    }

    private var pieces: some View {
        VStack(alignment:.leading,spacing:8) {
            HStack { Text("TUS PIEZAS").font(.system(size:10,weight:.black,design:.rounded)).tracking(2).foregroundStyle(.white.opacity(0.55)); Spacer(); Text("TOCA UNA Y COLOCA").font(.system(size:8,weight:.bold,design:.rounded)).foregroundStyle(.white.opacity(0.35)) }
            HStack(spacing:9) {
                ForEach(0..<3,id:\.self) { index in
                    Button { game.tapPiece(index) } label: {
                        VStack(spacing:4) {
                            if let piece = game.pieces[index] {
                                ForEach(0..<3,id:\.self) { r in
                                    HStack(spacing:4) {
                                        ForEach(0..<3,id:\.self) { c in
                                            RoundedRectangle(cornerRadius:3).fill(piece.cells.contains(Cell(row:r,col:c)) ? Game.palette[piece.color] : .clear).frame(width:16,height:16)
                                        }
                                    }
                                }
                            } else { Text("✓").font(.title2).foregroundStyle(.green).frame(height:56) }
                        }
                        .frame(maxWidth:.infinity,minHeight:65)
                        .background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:15))
                        .overlay(RoundedRectangle(cornerRadius:15).stroke(index == game.selected ? .cyan.opacity(0.8) : .white.opacity(0.12),lineWidth:index == game.selected ? 2 : 1))
                        .shadow(color:index == game.selected ? .cyan.opacity(0.24) : .clear,radius:12)
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private var tools: some View {
        HStack(spacing:7) {
            toolButton("MARTILLO","35","hammer.fill",.cyan) { game.useHammer() }
            toolButton("BOMBA","85","flame.fill",.pink) { game.useBomb() }
            toolButton("CAMBIO","55","shuffle",.purple) { game.shuffle() }
            toolButton("PRISMA","45","sparkles",.yellow) { game.prism() }
        }
        .padding(9)
        .background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:18))
        .overlay(RoundedRectangle(cornerRadius:18).stroke(.white.opacity(0.14)))
    }

    private func toolButton(_ title:String,_ price:String,_ icon:String,_ tint:Color, action:@escaping()->Void) -> some View {
        Button(action:action) {
            VStack(spacing:5) {
                Image(systemName:icon).font(.system(size:17,weight:.black)).foregroundStyle(tint)
                Text(title).font(.system(size:8,weight:.black,design:.rounded)).foregroundStyle(.white)
                Text(price+" ◈").font(.system(size:9,weight:.bold,design:.rounded)).foregroundStyle(.yellow)
            }.frame(maxWidth:.infinity).padding(.vertical,7)
        }.buttonStyle(.plain)
    }

    private func syncLive() {
        live.update(score:game.score,coins:game.coins,combo:game.combo,lines:game.lines,helpers:game.affordable)
    }
}
