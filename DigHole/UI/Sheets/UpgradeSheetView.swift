import SwiftUI

struct UpgradeSheetView: View {
    @Bindable var engine: GameEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(EquipmentKind.allCases) { kind in
                        equipmentCard(kind)
                    }
                }
                .padding()
            }
            .navigationTitle("장비 제작소")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func equipmentCard(_ kind: EquipmentKind) -> some View {
        let level = engine.state.level(of: kind)
        let isMax = level >= EquipmentCatalog.maxLevel
        let currentTier = EquipmentCatalog.tier(for: kind, level: level)
        let nextTier = isMax ? nil : EquipmentCatalog.tier(for: kind, level: level + 1)
        let canBuy = engine.canUpgradeEquipment(kind)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: kind.systemIcon)
                    .font(.title)
                    .foregroundStyle(.yellow)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(currentTier.name)
                            .font(.headline)
                        Text("Lv.\(level)")
                            .font(.caption.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.yellow.opacity(0.22), in: Capsule())
                            .foregroundStyle(.yellow)
                    }
                    Text("\(kind.statLabel): \(formatStat(kind, currentTier.value))" + (nextTier.map { " → \(formatStat(kind, $0.value))" } ?? " (MAX)"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if isMax {
                    Text("MAX")
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.green.opacity(0.25), in: Capsule())
                        .foregroundStyle(.green)
                } else {
                    Button {
                        _ = engine.upgradeEquipment(kind)
                    } label: {
                        Text("강화")
                            .font(.subheadline.bold())
                            .foregroundStyle(canBuy ? .black : .white.opacity(0.5))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(canBuy ? Color.yellow : Color.white.opacity(0.12), in: Capsule())
                    }
                    .disabled(!canBuy)
                }
            }

            if let next = nextTier {
                let req = next.cost
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        requirementChip(
                            title: "\(GameFormat.number(req.gold)) G",
                            met: engine.state.gold >= req.gold
                        )
                        ForEach(req.ores.sorted(by: { $0.key.tierIndex < $1.key.tierIndex }), id: \.key) { ore, need in
                            let have = engine.state.ores[ore] ?? 0
                            requirementChip(
                                title: "\(ore.koreanName) \(have)/\(need)",
                                met: have >= need,
                                dotColor: ore.color
                            )
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.12), lineWidth: 1))
    }

    private func requirementChip(title: String, met: Bool, dotColor: Color? = nil) -> some View {
        HStack(spacing: 4) {
            if let dotColor {
                Circle().fill(dotColor).frame(width: 7, height: 7)
            }
            Text(title)
                .font(.caption2.monospacedDigit().bold())
        }
        .foregroundStyle(met ? .green : .red)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background((met ? Color.green : Color.red).opacity(0.14), in: Capsule())
    }

    private func formatStat(_ kind: EquipmentKind, _ value: Double) -> String {
        switch kind {
        case .engine: return String(format: "x%.2f", value)
        case .cooler: return "\(Int(value))°C"
        case .cargo: return "\(Int(value))칸"
        default: return GameFormat.number(value)
        }
    }
}
