import SwiftUI

/// 오프라인 방치 정산 리포트 모달 ("철수착굴 일일 보고서")
struct OfflineReportModal: View {
    let report: OfflineReport
    let onCollect: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Text("📋 철수착굴 오프라인 보고서")
                .font(.title3.bold())
                .padding(.top, 12)

            Text("자리를 비운 \(GameFormat.duration(report.elapsedSeconds)) 동안 드릴과 광부들이 열심히 작업했습니다!")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 10) {
                summaryRow(icon: "arrow.down.to.line", color: .yellow, title: "추가 굴착 깊이", value: "+\(GameFormat.depth(report.depthGainedKm))")

                if report.goldAutoSold > 0 {
                    summaryRow(icon: "wonsign.circle.fill", color: .mint, title: "드론 자동 판매 수익", value: "+\(GameFormat.number(report.goldAutoSold)) G")
                }

                forEachOreRows

                if report.bonusChests > 0 {
                    summaryRow(icon: "diamond.fill", color: .cyan, title: "발견 보물상자 보너스", value: "비브라늄 +\(report.bonusChests * 2)")
                }
            }
            .padding(14)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))

            Spacer()

            Button(action: onCollect) {
                Text("보고서 확인 & 수령")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.yellow, in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding(20)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var forEachOreRows: some View {
        ForEach(report.oresGained.sorted(by: { $0.key.tierIndex < $1.key.tierIndex }), id: \.key) { ore, qty in
            summaryRow(icon: "shippingbox.fill", color: ore.color, title: "획득 \(ore.koreanName)", value: "+\(qty)개")
        }
    }

    private func summaryRow(icon: String, color: Color, title: String, value: String) -> some View {
        HStack {
            Label(title, systemImage: icon)
                .font(.subheadline)
                .foregroundStyle(color)
            Spacer()
            Text(value)
                .font(.subheadline.monospacedDigit().bold())
                .foregroundStyle(.white)
        }
    }
}

/// 지구(행성) 반대편 12,742 km 관통 축하 & 행성 원정 프레스티지 화면
struct EarthBreakthroughView: View {
    @Bindable var engine: GameEngine

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.08, blue: 0.18), Color(red: 0.16, green: 0.10, blue: 0.28)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer()

                Image(systemName: "globe.asia.australia.fill")
                    .font(.system(size: 76))
                    .foregroundStyle(.cyan)
                    .shadow(color: .cyan.opacity(0.6), radius: 18)

                Text("🎉 \(engine.state.planet.koreanName) 관통 성공!")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)

                Text("12,742 km를 모두 뚫고 반대편 하늘을 보았습니다!\n이제 코어 유물을 획득하고 다음 행성(\(engine.state.planet.next.koreanName))으로 원정을 떠나세요.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                let relics = 5 + engine.state.planet.rawValue * 4
                VStack(spacing: 8) {
                    Text("획득 코어 유물: +\(relics) 개")
                        .font(.headline)
                        .foregroundStyle(.yellow)
                    Text("영구 채굴력 & 광부 효율 +\(relics * 35)% 누적 증가!\n(비브라늄, 외계인 기술, 자동 판매 드론, 도감 유지)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(16)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 24)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        engine.startNextPlanetExpedition()
                    } label: {
                        Text("🚀 \(engine.state.planet.next.koreanName) 원정 출발하기")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Color.yellow, in: RoundedRectangle(cornerRadius: 14))
                    }

                    Button {
                        engine.showEarthBreakthroughModal = false
                    } label: {
                        Text("현재 행성에 조금 더 머무르기")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
    }
}

/// 설정 및 게임 통계 시트
struct SettingsView: View {
    @Bindable var engine: GameEngine
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirm = false

    var body: some View {
        NavigationStack {
            List {
                Section("피드백") {
                    Toggle("사운드 효과 (프로시저럴 오디오)", isOn: Binding(
                        get: { engine.state.soundEnabled },
                        set: { engine.setSoundEnabled($0) }
                    ))
                    Toggle("진동 / 햅틱 (CoreHaptics)", isOn: Binding(
                        get: { engine.state.hapticsEnabled },
                        set: { engine.setHapticsEnabled($0) }
                    ))
                }

                Section("철수착굴 통계") {
                    LabeledContent("현재 행성", value: engine.state.planet.koreanName)
                    LabeledContent("최고 도달 깊이", value: GameFormat.depth(engine.state.maxDepthReachedKm))
                    LabeledContent("누적 획득 골드", value: "\(GameFormat.number(engine.state.totalGoldEarned)) G")
                    LabeledContent("개봉한 보물상자", value: "\(engine.state.totalChestsOpened)개")
                    LabeledContent("총 터치 횟수", value: "\(engine.state.totalTaps)회")
                    LabeledContent("행성 관통 횟수", value: "\(engine.state.totalBreakthroughs)회")
                }

                Section {
                    Button("지금 저장하기") {
                        engine.saveNow()
                    }
                    Button("전체 데이터 초기화", role: .destructive) {
                        showResetConfirm = true
                    }
                }
            }
            .navigationTitle("설정 & 통계")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
            .confirmationDialog("정말 모든 진행 데이터를 초기화할까요?", isPresented: $showResetConfirm, titleVisibility: .visible) {
                Button("초기화", role: .destructive) {
                    engine.resetAllProgress()
                    dismiss()
                }
                Button("취소", role: .cancel) {}
            }
        }
        .preferredColorScheme(.dark)
    }
}
