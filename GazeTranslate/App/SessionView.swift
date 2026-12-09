import SwiftUI

@MainActor
struct SessionView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var session = SessionModel(source: AttentionFixtureSource())

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    statusSection
                    sampleSection
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Translation result")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Text("Placeholder. OCR and translation are planned for later milestones.")
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        if session.state.isActive {
                            session.stop()
                        } else {
                            session.start()
                        }
                    } label: {
                        Text(session.state.isActive ? "Stop" : "Start")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
                .padding()
            }
            .navigationTitle("GazeTranslate")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                session.stop()
            }
        }
        .onDisappear {
            session.stop()
        }
    }

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Session status")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            switch session.state.status {
            case .idle:
                Text("Ready to start")
            case .starting:
                Text("Loading sample input…")
            case .running:
                Text("Sample session active")
            case .stopped:
                Text("Session stopped")
            case let .failed(message):
                Text("Session failed. \(message)")
                    .foregroundStyle(.red)
                Text("Tap Start to retry.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var sampleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sample input")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text("Simulated preview. Camera access is planned for a later milestone.")
                .foregroundStyle(.secondary)

            Group {
                if case let .running(frame) = session.state.status {
                    Text(frame.previewText)
                        .font(.title2)
                        .fontWeight(.medium)
                } else {
                    Text("No sample displayed")
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center)
            .padding()
            .frame(maxWidth: .infinity, minHeight: 132)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                #if DEBUG
                if let bounds = session.state.attentionCandidate?.bounds {
                    GeometryReader { preview in
                        let width = preview.size.width
                        let height = preview.size.height
                        Rectangle()
                            .stroke(.orange, lineWidth: 2)
                            .frame(width: CGFloat(bounds.width) * width, height: CGFloat(bounds.height) * height)
                            .position(
                                x: CGFloat(bounds.x + bounds.width / 2) * width,
                                y: CGFloat(bounds.y + bounds.height / 2) * height
                            )
                    }
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                }
                #endif
            }

            #if DEBUG
            if case .running = session.state.status {
                Text(session.state.attentionCandidate == nil
                     ? "Head dwell debug · No candidate"
                     : "Head dwell debug · Candidate highlighted")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let trigger = session.state.lastAttentionTrigger {
                    Text("Last trigger at \(trigger.timestampMs) ms")
                        .font(.caption)
                }
            }
            #endif
        }
    }
}
