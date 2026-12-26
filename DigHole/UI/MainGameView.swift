import SpriteKit
import SwiftUI

enum GameSheetTab: String, Identifiable {
    case upgrades
    case miners
    case market
    case alienLab
    case codex
    case settings

    var id: String { rawValue }
}

struct MainGameView: View {
    @Bindable var engine: GameEngine
    @State private var scene: MineShaftScene
    @State private var activeSheet: GameSheetTab?
    @State private var showOreDrawer: Bool = true

    init(engine: GameEngine) {
        self.engine = engine
        let s = MineShaftScene(size: CGSize(width: 400, height: 850))
        s.scaleMode = .resizeFill
        s.engine = engine
        _scene = State(initialValue: s)
    }

    var body: some View {
        ZStack {
            // 1. 풀스크린 SpriteKit 수직 갱도
            SpriteView(scene: scene)
                .ignoresSafeArea()

            // 2. 상단 & 하단 HUD 오버레이
            VStack(spacing: 0) {
                topHUD
                    .padding(.horizontal, 12)
                    .padding(.top, 6)

                if let banner = engine.recentBannerMessage {
                    Text(banner)
                        .font(.footnote.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(.black.opacity(0.75), in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.25), lineWidth: 1))
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                if let boss = engine.activeBoss {
                    bossAlertCard(boss)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                }

                if let ev = engine.activeEvent {
                    eventAlertCard(ev)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                }

                // 우상단 실시간 광석 보유 현황 서랍 (원작 시그니처 + 2026 글래스 스타일)
                HStack {
                    Spacer()
                    liveOreDrawer
                }
                .padding(.horizontal, 12)
                .padding(.top, 6)

                Spacer()

                // 우측 퀵 액션 (피버 / 드릴 추적 / 지상 기지)
                HStack(alignment: .bottom) {
                    // 좌하단: 발견된 보물상자 퀵 알림
                    if !engine.activeChests.isEmpty {
                        Button {
                            if let first = engine.activeChests.first {
                                engine.openChest(id: first.id)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "shippingbox.fill")
                                Text("상자 \(engine.activeChests.count)")
                                    .font(.caption.bold())
                            }
                            .foregroundStyle(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.yellow, in: Capsule())
                            .shadow(color: .yellow.opacity(0.45), radius: 8)
                        }
                    }

                    Spacer()

                    VStack(spacing: 10) {
                        feverButton
                        quickNavButton(icon: "arrow.down.to.line", label: "드릴") {
                            scene.snapToDrill()
                        }
                        quickNavButton(icon: "house.fill", label: "지상") {
                            scene.snapToSurface()
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)

                // 하단 글래스 탭바
                bottomTabBar
                    .padding(.horizontal, 12)
                    .padding(.bottom, 6)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $activeSheet) { tab in
            switch tab {
            case .upgrades:
                UpgradeSheetView(engine: engine)
                    .presentationDetents([.medium, .large])
            case .miners:
                MinerManagementView(engine: engine)
                    .presentationDetents([.medium, .large])
            case .market:
                MarketSheetView(engine: engine)
                    .presentationDetents([.medium, .large])
            case .alienLab:
                AlienLabView(engine: engine)
                    .presentationDetents([.medium, .large])
            case .codex:
                CodexView(engine: engine)
                    .presentationDetents([.large])
            case .settings:
                SettingsView(engine: engine)
                    .presentationDetents([.medium])
            }
        }
        .sheet(item: $engine.pendingOfflineReport) { report in
            OfflineReportModal(report: report) {
                engine.pendingOfflineReport = nil
            }
            .presentationDetents([.medium])
        }
        .fullScreenCover(isPresented: $engine.showEarthBreakthroughModal) {
            EarthBreakthroughView(engine: engine)
        }
        .animation(.easeInOut(duration: 0.25), value: engine.recentBannerMessage)
    }

    // MARK: - Top HUD

    private var topHUD: some View {
        VStack(spacing: 8) {
            // 1행: 재화 + 설정
            HStack(spacing: 8) {
                currencyPill(
                    icon: "wonsign.circle.fill",
                    color: .yellow,
                    value: "\(GameFormat.number(engine.state.gold)) G"
                )
                currencyPill(
                    icon: "diamond.fill",
                    color: .cyan,
                    value: "\(engine.state.vibranium)"
                )

                Spacer()

                if engine.state.coreRelics > 0 {
                    currencyPill(
                        icon: "sparkles",
                        color: .purple,
                        value: "유물 \(engine.state.coreRelics)"
                    )
                }

                Button {
                    activeSheet = .settings
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }

            // 2행: 프리미엄 옵시디언 글래스 텔레메트리 카드
            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(engine.currentBiome.accentColor)
                        .frame(width: 8, height: 8)
                        .shadow(color: engine.currentBiome.accentColor, radius: 4)
                    Text("\(engine.state.planet.koreanName) · \(engine.currentBiome.name)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    Text("\(engine.currentFloorNumber - 1) km (\(String(format: "%.1f", engine.currentFloorProgress * 100))%)")
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing)
                        )
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.12))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.orange, .yellow, .cyan],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(6, geo.size.width * engine.progressRatio))
                            .shadow(color: .yellow.opacity(0.55), radius: 4)
                    }
                }
                .frame(height: 6)

                HStack(spacing: 10) {
                    metricChip(icon: "speedometer", text: GameFormat.speed(engine.currentDrillSpeedKmPerSec), tint: .white)
                    Spacer()
                    metricChip(
                        icon: "shippingbox.fill",
                        text: String(format: "%.1f%%", engine.cargoFillRatio * 100),
                        tint: engine.isCargoFull ? .red : .mint
                    )
                    metricChip(
                        icon: engine.isOverheated ? "flame.fill" : "thermometer.medium",
                        text: engine.isOverheated ? "과열!" : "\(Int(engine.currentTemperatureC))°C",
                        tint: engine.isOverheated ? .red : (engine.isFeverActive ? .cyan : .orange)
                    )
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(red: 0.06, green: 0.08, blue: 0.13).opacity(0.76))
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.ultraThinMaterial)
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.32), .white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
        }
    }

    private func metricChip(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
            Text(text)
                .font(.caption2.monospacedDigit().bold())
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(.white.opacity(0.07), in: Capsule())
    }

    private func currencyPill(icon: String, color: Color, value: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.caption.bold())
            Text(value)
                .font(.caption.monospacedDigit().bold())
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.15), lineWidth: 1))
    }

    // MARK: - Alert Cards

    private func bossAlertCard(_ boss: BiomeBoss) -> some View {
        let maxHP = boss.maxHP * engine.state.planet.hardnessMultiplier
        let ratio = max(0, min(1, engine.activeBossHP / max(1, maxHP)))
        return VStack(spacing: 5) {
            HStack {
                Text("⚔️ BOSS: \(boss.name)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                Spacer()
                Text("화면을 탭해 공격!")
                    .font(.caption2.bold())
                    .foregroundStyle(.yellow)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.black.opacity(0.5))
                    Capsule().fill(Color.red)
                        .frame(width: geo.size.width * ratio)
                }
            }
            .frame(height: 8)
        }
        .padding(10)
        .background(Color.red.opacity(0.32), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red.opacity(0.75), lineWidth: 1.5))
    }

    private func eventAlertCard(_ ev: ActiveEvent) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "bolt.trianglebadge.exclamationmark.fill")
                .foregroundStyle(.yellow)
            VStack(alignment: .leading, spacing: 2) {
                Text(ev.kind.title)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                Text(ev.kind == .geyserOverheat
                     ? "탭하여 냉각 (\(ev.currentTaps)/\(ev.tapsRequired))"
                     : ev.kind.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.85))
            }
            Spacer()
            Text("\(Int(ev.remainingSeconds))s")
                .font(.caption.monospacedDigit().bold())
                .foregroundStyle(.yellow)
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.yellow.opacity(0.6), lineWidth: 1))
    }

    // MARK: - Live Ore Inventory Drawer (원작 우상단 광석 카운터)

    private var liveOreDrawer: some View {
        let discovered = OreType.allCases.filter { engine.state.discoveredOres.contains($0) || (engine.state.ores[$0] ?? 0) > 0 }
        return VStack(alignment: .trailing, spacing: 4) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showOreDrawer.toggle()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "cube.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                    Text("광석 \(engine.state.totalStoredOres)/\(engine.cargoCapacity)")
                        .font(.caption2.monospacedDigit().bold())
                        .foregroundStyle(engine.isCargoFull ? .red : .white)
                    Image(systemName: showOreDrawer ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.16), lineWidth: 1))
            }

            if showOreDrawer {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(discovered.prefix(5)) { ore in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(ore.color)
                                .frame(width: 10, height: 10)
                            Text(ore.koreanName)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                            Spacer(minLength: 8)
                            Text("\(engine.state.ores[ore] ?? 0)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .frame(width: 116)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(.white.opacity(0.16), lineWidth: 1))
            }
        }
    }

    // MARK: - Right Quick Actions

    private var feverButton: some View {
        let ready = engine.overdriveCharge >= 1.0 && !engine.isFeverActive
        return Button {
            _ = engine.activateFever()
        } label: {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 56, height: 56)

                Circle()
                    .trim(from: 0, to: engine.isFeverActive ? (engine.feverRemainingSeconds / 12.0) : engine.overdriveCharge)
                    .stroke(
                        engine.isFeverActive ? Color.cyan : (ready ? Color.yellow : Color.orange),
                        style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 50, height: 50)

                VStack(spacing: 1) {
                    Image(systemName: engine.isFeverActive ? "flame.fill" : "bolt.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(engine.isFeverActive ? .cyan : (ready ? .yellow : .white))
                    Text(engine.isFeverActive ? "\(Int(engine.feverRemainingSeconds))s" : (ready ? "FEVER" : "\(Int(engine.overdriveCharge * 100))%"))
                        .font(.system(size: 9, weight: .black))
                        .foregroundStyle(.white)
                }
            }
            .shadow(color: ready ? .yellow.opacity(0.65) : .clear, radius: 10)
        }
        .accessibilityIdentifier("feverButton")
    }

    private func quickNavButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                Text(label)
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(width: 46, height: 46)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.18), lineWidth: 1))
        }
        .accessibilityIdentifier("quickNav_\(label)")
    }

    // MARK: - Bottom Tab Bar

    private var bottomTabBar: some View {
        HStack(spacing: 6) {
            tabButton(tab: .upgrades, icon: "wrench.and.screwdriver.fill", title: "장비", badge: anyUpgradeAvailable)
            tabButton(tab: .miners, icon: "person.3.fill", title: "광부", badge: anyMinerAvailable)
            tabButton(tab: .market, icon: "chart.line.uptrend.xyaxis", title: "판매소", badge: engine.isCargoFull)
            tabButton(tab: .alienLab, icon: "sparkles", title: "외계인", badge: false)
            tabButton(tab: .codex, icon: "book.closed.fill", title: "도감", badge: anyMilestoneClaimable)
        }
        .padding(8)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(red: 0.06, green: 0.08, blue: 0.13).opacity(0.80))
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.ultraThinMaterial)
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.32), .white.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
    }

    private func tabButton(tab: GameSheetTab, icon: String, title: String, badge: Bool) -> some View {
        Button {
            activeSheet = tab
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 4) {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                    Text(title)
                        .font(.caption2.bold())
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))

                if badge {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 9, height: 9)
                        .offset(x: -5, y: 4)
                }
            }
        }
        .accessibilityIdentifier("tab_\(tab.rawValue)")
    }

    private var anyUpgradeAvailable: Bool {
        EquipmentKind.allCases.contains { engine.canUpgradeEquipment($0) }
    }

    private var anyMinerAvailable: Bool {
        engine.state.minerSlots.indices.contains { engine.canUpgradeMiner(index: $0) }
    }

    private var anyMilestoneClaimable: Bool {
        Milestone.all.contains { !engine.state.claimedMilestoneIDs.contains($0.id) && $0.isAchieved(engine.state) }
    }
}
