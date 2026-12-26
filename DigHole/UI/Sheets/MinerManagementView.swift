import SwiftUI

struct MinerManagementView: View {
    @Bindable var engine: GameEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    HStack {
                        Label("총 채굴 속도", systemImage: "pickaxe")
                            .font(.subheadline.bold())
                        Spacer()
                        Text(String(format: "%.1f 개/초", engine.totalOresPerSecond))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.mint)
                    }
                    .padding(14)
                    .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))

                    ForEach(engine.state.minerSlots) { slot in
                        minerRow(slot)
                    }
                }
                .padding()
            }
            .navigationTitle("광부 고용 & 배치")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func minerRow(_ slot: MinerSlot) -> some View {
        let unlocked = engine.state.depthKm >= slot.unlockDepthKm
        let canBuy = engine.canUpgradeMiner(index: slot.index)

        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(unlocked ? Color.orange.opacity(0.22) : Color.white.opacity(0.06))
                    .frame(width: 44, height: 44)
                Image(systemName: unlocked ? "figure.walk" : "lock.fill")
                    .foregroundStyle(unlocked ? .orange : .secondary)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(slot.name)
                        .font(.subheadline.bold())
                    if slot.level > 0 {
                        Text("Lv.\(slot.level)")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.orange.opacity(0.25), in: Capsule())
                            .foregroundStyle(.orange)
                    }
                }
                if unlocked {
                    Text("배치 깊이 \(Int(slot.unlockDepthKm)) km · 초당 \(String(format: "%.1f", slot.oresPerSecond))개")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("지하 \(Int(slot.unlockDepthKm)) km 도달 시 해금")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if unlocked {
                Button {
                    _ = engine.upgradeMiner(index: slot.index)
                } label: {
                    VStack(spacing: 1) {
                        Text(slot.level == 0 ? "고용" : "강화")
                            .font(.caption.bold())
                        Text("\(GameFormat.number(slot.nextUpgradeCost)) G")
                            .font(.caption2.monospacedDigit())
                    }
                    .foregroundStyle(canBuy ? .black : .white.opacity(0.45))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(canBuy ? Color.yellow : Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                }
                .disabled(!canBuy)
            }
        }
        .padding(12)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
        .opacity(unlocked ? 1.0 : 0.65)
    }
}
