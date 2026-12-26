import SwiftUI

struct MarketSheetView: View {
    @Bindable var engine: GameEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // 상단 적재함 & 일괄 판매 컨트롤
                    cargoControlCard

                    // 자동 판매 드론 카드 (2026 현대화 QoL)
                    autoDroneCard

                    // 보유 광석 + 실시간 시세 리스트
                    VStack(spacing: 8) {
                        HStack {
                            Text("실시간 광석 시세")
                                .font(.subheadline.bold())
                            Spacer()
                            Text("갱신까지 \(Int(engine.marketNextRefreshSeconds))초")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        ForEach(OreType.allCases.filter { engine.state.discoveredOres.contains($0) || (engine.state.ores[$0] ?? 0) > 0 }) { ore in
                            oreRow(ore)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("광석 판매소")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var cargoControlCard: some View {
        VStack(spacing: 10) {
            HStack {
                Label("적재함 \(engine.state.totalStoredOres) / \(engine.cargoCapacity)", systemImage: "shippingbox.fill")
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    engine.applySmartOreLock()
                } label: {
                    Label("스마트 잠금", systemImage: "lock.shield.fill")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.cyan.opacity(0.22), in: Capsule())
                        .foregroundStyle(.cyan)
                }
            }

            ProgressView(value: engine.cargoFillRatio)
                .tint(engine.isCargoFull ? .red : .mint)

            Button {
                _ = engine.sellAllUnlockedOres()
            } label: {
                Text("잠금 제외 광석 일괄 판매")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Color.yellow, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.black)
            }
        }
        .padding(14)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }

    private var autoDroneCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("🤖 자동 판매 드론")
                    .font(.subheadline.bold())
                Text("적재함이 95% 차면 잠기지 않은 광석을 자동 판매합니다.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if engine.state.autoSellDroneUnlocked {
                Toggle("", isOn: Binding(
                    get: { engine.state.autoSellDroneEnabled },
                    set: { _ in engine.toggleAutoSellDrone() }
                ))
                .labelsHidden()
            } else {
                Button {
                    _ = engine.unlockAutoSellDrone()
                } label: {
                    Text("2,500 G 해금")
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(engine.state.gold >= 2_500 ? Color.mint : Color.white.opacity(0.14), in: Capsule())
                        .foregroundStyle(engine.state.gold >= 2_500 ? .black : .white.opacity(0.5))
                }
                .disabled(engine.state.gold < 2_500)
            }
        }
        .padding(14)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }

    private func oreRow(_ ore: OreType) -> some View {
        let count = engine.state.ores[ore] ?? 0
        let price = engine.currentPrice(for: ore)
        let mult = engine.marketMultipliers[ore] ?? 1.0
        let deltaPct = Int(((mult - 1.0) * 100).rounded())
        let isLocked = engine.state.lockedOres.contains(ore)

        return HStack(spacing: 10) {
            Circle()
                .fill(ore.color)
                .frame(width: 28, height: 28)
                .overlay(
                    Text(ore.shortSymbol)
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(.black.opacity(0.8))
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(ore.koreanName)
                        .font(.subheadline.bold())
                    Text("\(count)개")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    Text("개당 \(GameFormat.number(price)) G")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.yellow)
                    Text(deltaPct >= 0 ? "▲ +\(deltaPct)%" : "▼ \(deltaPct)%")
                        .font(.caption2.bold())
                        .foregroundStyle(deltaPct >= 0 ? .green : .red)
                }
            }

            Spacer()

            Button {
                engine.toggleOreLock(ore)
            } label: {
                Image(systemName: isLocked ? "lock.fill" : "lock.open")
                    .font(.caption)
                    .foregroundStyle(isLocked ? .cyan : .secondary)
                    .frame(width: 32, height: 32)
                    .background(.white.opacity(0.08), in: Circle())
            }

            Button {
                _ = engine.sellOre(ore)
            } label: {
                Text("판매")
                    .font(.caption.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(count > 0 && !isLocked ? Color.yellow : Color.white.opacity(0.1), in: Capsule())
                    .foregroundStyle(count > 0 && !isLocked ? .black : .white.opacity(0.4))
            }
            .disabled(count == 0 || isLocked)
        }
        .padding(12)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
    }
}
