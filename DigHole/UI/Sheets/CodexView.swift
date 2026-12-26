import SwiftUI

struct CodexView: View {
    @Bindable var engine: GameEngine
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSection = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("도감 분류", selection: $selectedSection) {
                    Text("광물 (\(engine.state.discoveredOres.count)/\(OreType.allCases.count))").tag(0)
                    Text("지층·마을 (\(engine.state.discoveredBiomeIDs.count)/\(BiomeCatalog.all.count))").tag(1)
                    Text("업적 보상").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                ScrollView {
                    VStack(spacing: 10) {
                        if selectedSection == 0 {
                            oresSection
                        } else if selectedSection == 1 {
                            biomesSection
                        } else {
                            milestonesSection
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("철수착굴 도감")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var oresSection: some View {
        ForEach(OreType.allCases) { ore in
            let found = engine.state.discoveredOres.contains(ore)
            HStack(spacing: 12) {
                Circle()
                    .fill(found ? ore.color : Color.gray.opacity(0.25))
                    .frame(width: 34, height: 34)
                    .overlay(
                        Text(found ? ore.shortSymbol : "?")
                            .font(.caption.bold())
                            .foregroundStyle(found ? .black : .secondary)
                    )
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(found ? ore.koreanName : "미발견 광물")
                            .font(.subheadline.bold())
                        Spacer()
                        Text("\(Int(ore.minDepthKm)) km~")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Text(found ? ore.lore : "더 깊은 지층으로 내려가면 발견할 수 있습니다.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private var biomesSection: some View {
        ForEach(BiomeCatalog.all) { biome in
            let found = engine.state.discoveredBiomeIDs.contains(biome.id)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Circle().fill(found ? biome.accentColor : .gray).frame(width: 10, height: 10)
                    Text(found ? biome.name : "미개척 지층")
                        .font(.subheadline.bold())
                    if biome.hasVillage && found {
                        Text("지하 마을")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.mint.opacity(0.25), in: Capsule())
                            .foregroundStyle(.mint)
                    }
                    Spacer()
                    Text("\(Int(biome.startDepthKm))~\(Int(biome.endDepthKm)) km")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(found ? (biome.villageDescription ?? biome.subtitle) : "드릴을 강화하여 이 지층에 도달하세요.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                if let boss = biome.boss, found {
                    let defeated = engine.state.defeatedBossIDs.contains(boss.id)
                    Text("수호 보스: \(boss.name) (\(defeated ? "격파 완료 ✓" : "미격파"))")
                        .font(.caption2.bold())
                        .foregroundStyle(defeated ? .green : .orange)
                }
            }
            .padding(12)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private var milestonesSection: some View {
        ForEach(Milestone.all) { m in
            let achieved = m.isAchieved(engine.state)
            let claimed = engine.state.claimedMilestoneIDs.contains(m.id)
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.title)
                        .font(.subheadline.bold())
                    Text(m.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if claimed {
                    Text("수령 완료")
                        .font(.caption.bold())
                        .foregroundStyle(.green)
                } else {
                    Button {
                        _ = engine.claimMilestone(m)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "diamond.fill").font(.caption2)
                            Text("+\(m.vibraniumReward)")
                                .font(.caption.bold())
                        }
                        .foregroundStyle(achieved ? .black : .white.opacity(0.4))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(achieved ? Color.cyan : Color.white.opacity(0.1), in: Capsule())
                    }
                    .disabled(!achieved)
                }
            }
            .padding(12)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
        }
    }
}
