import SwiftUI

struct AlienLabView: View {
    @Bindable var engine: GameEngine
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTransmuteSource: OreType = .coal

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // 보유 비브라늄 헤더
                    HStack {
                        Label("보유 비브라늄", systemImage: "diamond.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.cyan)
                        Spacer()
                        Text("\(engine.state.vibranium) 개")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.cyan)
                    }
                    .padding(14)
                    .background(.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(.cyan.opacity(0.35), lineWidth: 1))

                    // 외계인 특수 장비 5종
                    ForEach(AlienTechKind.allCases) { tech in
                        alienTechRow(tech)
                    }

                    // 광석 변환기 인터랙티브 패널
                    if engine.state.alienLevel(of: .oreTransmuter) > 0 {
                        transmuterPanel
                    }

                    // 외계 타임머신 가동 패널
                    if engine.state.alienLevel(of: .timeMachine) > 0 {
                        timeMachinePanel
                    }
                }
                .padding()
            }
            .navigationTitle("외계인 연구소")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func alienTechRow(_ tech: AlienTechKind) -> some View {
        let level = engine.state.alienLevel(of: tech)
        let isMax = level >= tech.maxLevel
        let cost = tech.upgradeCostVibranium(nextLevel: level + 1)
        let canBuy = engine.canUpgradeAlienTech(tech)

        return HStack(spacing: 12) {
            Image(systemName: tech.systemIcon)
                .font(.title2)
                .foregroundStyle(.cyan)
                .frame(width: 44, height: 44)
                .background(.cyan.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(tech.koreanName)
                        .font(.subheadline.bold())
                    Text("Lv.\(level)/\(tech.maxLevel)")
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.purple.opacity(0.3), in: Capsule())
                        .foregroundStyle(.purple)
                }
                Text(tech.description)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            if isMax {
                Text("MAX")
                    .font(.caption.bold())
                    .foregroundStyle(.green)
            } else {
                Button {
                    _ = engine.upgradeAlienTech(tech)
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "diamond.fill")
                            .font(.caption2)
                        Text("\(cost)")
                            .font(.caption.bold())
                    }
                    .foregroundStyle(canBuy ? .black : .white.opacity(0.45))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(canBuy ? Color.cyan : Color.white.opacity(0.1), in: Capsule())
                }
                .disabled(!canBuy)
            }
        }
        .padding(12)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
    }

    private var transmuterPanel: some View {
        let level = engine.state.alienLevel(of: .oreTransmuter)
        let costQty = max(10, 20 - level * 2)
        let yieldQty = 8 + level * 2
        let owned = engine.state.ores[selectedTransmuteSource] ?? 0
        let target = selectedTransmuteSource.nextTier

        return VStack(alignment: .leading, spacing: 10) {
            Text("⚗️ 광석 변환기 가동")
                .font(.subheadline.bold())
                .foregroundStyle(.purple)

            Picker("변환할 광석", selection: $selectedTransmuteSource) {
                ForEach(OreType.allCases.dropLast()) { ore in
                    Text("\(ore.koreanName) (보유 \(engine.state.ores[ore] ?? 0))").tag(ore)
                }
            }
            .pickerStyle(.menu)

            if let target {
                Button {
                    _ = engine.transmuteOre(from: selectedTransmuteSource)
                } label: {
                    Text("\(selectedTransmuteSource.koreanName) \(costQty)개 → \(target.koreanName) \(yieldQty)개 변환")
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(owned >= costQty ? Color.purple : Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                }
                .disabled(owned < costQty)
            }
        }
        .padding(14)
        .background(.purple.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.purple.opacity(0.35), lineWidth: 1))
    }

    private var timeMachinePanel: some View {
        let level = engine.state.alienLevel(of: .timeMachine)
        let seconds = TimeInterval(1800 + (level - 1) * 900)
        return VStack(alignment: .leading, spacing: 8) {
            Text("⏱️ 외계 타임머신 워프")
                .font(.subheadline.bold())
                .foregroundStyle(.cyan)
            Text("비브라늄 5개를 소모해 즉시 \(GameFormat.duration(seconds)) 분량의 굴착과 채광을 진행합니다.")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Button {
                _ = engine.activateTimeMachine()
            } label: {
                Text("시간 가속 발동 (비브라늄 5)")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(engine.state.vibranium >= 5 ? Color.cyan : Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(engine.state.vibranium >= 5 ? .black : .white.opacity(0.4))
            }
            .disabled(engine.state.vibranium < 5)
        }
        .padding(14)
        .background(.cyan.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.cyan.opacity(0.35), lineWidth: 1))
    }
}
