import SwiftUI

struct ScanView: View {
    @StateObject private var scanner = ARScanController()
    @StateObject private var calibration = CalibrationStore()
    @State private var showCalibration = false

    var body: some View {
        ZStack {
            ARViewContainer(controller: scanner)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                statusPanel
                diagnosticPanel
                Spacer()
                instructionPanel
                controls
            }
            .padding()
        }
        .background(.black)
        .onDisappear {
            if scanner.isRunning {
                scanner.stop()
            }
        }
        .sheet(isPresented: $showCalibration) {
            CalibrationView(
                store: calibration,
                liveMeasuredMM: scanner.liveWidthMM
            )
        }
    }

    private var statusPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("SPARINGSMETER")
                    .font(.headline)
                Spacer()
                Text("\(Int(scanner.coverage * 100))% dekking")
                    .monospacedDigit()
            }

            if scanner.openingDetected {
                HStack(spacing: 12) {
                    Label(
                        "\(scanner.openingObservationCount) Vision frames",
                        systemImage: "camera.viewfinder"
                    )
                    Spacer()
                    Text("\(Int(scanner.openingTrackingStability * 100))% vormvast")
                        .monospacedDigit()
                }
                .font(.caption)
            } else {
                Label("Deelscan actief - volledige sparing hoeft niet in beeld", systemImage: "viewfinder")
                    .font(.caption)
            }

            Divider()
            HStack {
                Label(
                    scanner.positionLocked ? "Positie vast" : scanner.positionState,
                    systemImage: scanner.positionLocked ? "scope" : "location.viewfinder"
                )
                Spacer()
                Text("\(Int(scanner.positionLockProgress * 100))%")
                    .monospacedDigit()
            }
            .font(scanner.positionLocked ? .headline : .callout)

            HStack(spacing: 14) {
                Text("L \(scanner.positionSideLocks.left ? "✓" : "·")")
                Text("R \(scanner.positionSideLocks.right ? "✓" : "·")")
                Text("B \(scanner.positionSideLocks.top ? "✓" : "·")")
                Text("O \(scanner.positionSideLocks.bottom ? "✓" : "·")")
                Spacer()
                Text("\(scanner.positionSideLocks.count)/4 zijden")
            }
            .font(.caption.monospaced())

            HStack {
                Text(scanner.openingValidationState)
                Spacer()
                Text("\(Int(scanner.openingValidationScore * 100))%")
                    .monospacedDigit()
            }
            .font(.caption)

            if scanner.positionSideLocks.count == 4 {
                let leftCorrection = scanner.boundaryRefinementFound.left
                    ? String(format: "%.0f", scanner.boundaryRefinementSidesMM.left) : "?"
                let rightCorrection = scanner.boundaryRefinementFound.right
                    ? String(format: "%.0f", scanner.boundaryRefinementSidesMM.right) : "?"
                let topCorrection = scanner.boundaryRefinementFound.top
                    ? String(format: "%.0f", scanner.boundaryRefinementSidesMM.top) : "?"
                let bottomCorrection = scanner.boundaryRefinementFound.bottom
                    ? String(format: "%.0f", scanner.boundaryRefinementSidesMM.bottom) : "?"
                let correctionText = "Randcorrectie L \(leftCorrection) | R \(rightCorrection) | B \(topCorrection) | O \(bottomCorrection) mm"

                Text(correctionText)
                    .font(.caption2.monospaced())

                Text(
                    String(
                        format: "Randbewijs L %.0f%% | R %.0f%% | B %.0f%% | O %.0f%%",
                        scanner.boundaryRefinementEvidence.left * 100,
                        scanner.boundaryRefinementEvidence.right * 100,
                        scanner.boundaryRefinementEvidence.top * 100,
                        scanner.boundaryRefinementEvidence.bottom * 100
                    )
                )
                .font(.caption2.monospaced())
            }

            if scanner.positionLocked {
                Text("De 3D-positie van de sparing is vergrendeld. Maatvoering is bewust nog uitgeschakeld.")
                    .font(.caption)
            } else {
                Text("Eerst de fysieke sparing stabiel in wereldruimte vastzetten; nog geen breedte/hoogte berekenen.")
                    .font(.caption)
            }

            switch scanner.quality {
            case .insufficientCoverage:
                Label("Beweeg rustig langs de zichtbare randen en negge", systemImage: "move.3d")
            case .uncertaintyTooHigh(let mm):
                Label(
                    String(format: "Nog onvoldoende nauwkeurig: +/- %.1f mm", mm),
                    systemImage: "exclamationmark.triangle"
                )
            case .ready(let mm):
                Label(
                    String(format: "Meting akkoord: +/- %.1f mm", mm),
                    systemImage: "checkmark.seal"
                )
            }

            if let size = scanner.geometry.productionSize {
                Divider()
                Text("Voorgestelde kozijnmaat")
                    .font(.caption)
                Text(String(format: "%.0f x %.0f mm", size.widthMM, size.heightMM))
                    .font(.title2.bold())
                Text("5 mm aftrek rondom")
                    .font(.caption)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var diagnosticPanel: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(scanner.pipelineState)
                .font(.caption.bold())

            Text(
                "LiDAR \(scanner.depthFrameCount)f | 3D \(scanner.accepted3DFrameCount)f | Vision L\(scanner.lastEdgePointCounts.left) R\(scanner.lastEdgePointCounts.right) B\(scanner.lastEdgePointCounts.top) O\(scanner.lastEdgePointCounts.bottom)"
            )
            .font(.caption2.monospaced())

            Text(
                "Deelscan verticaal \(scanner.partialVerticalPointCount) | horizontaal \(scanner.partialHorizontalPointCount)"
            )
            .font(.caption2.monospaced())

            Text(
                "\(scanner.sessionEvent) | onderbrekingen \(scanner.interruptionCount) | fouten \(scanner.failureCount)"
            )
            .font(.caption2.monospaced())
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var instructionPanel: some View {
        Text("Geen punten aanwijzen. De volledige sparing hoeft niet in beeld. Begin bij een zichtbare rand en beweeg rustig langs stijlen, dorpels, bovendorpel en negge. Ontbrekende delen kun je later in dezelfde scan meenemen.")
            .font(.callout)
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var controls: some View {
        HStack {
            Button(scanner.isRunning ? "Stop scan" : "Start scan") {
                scanner.isRunning ? scanner.stop() : scanner.start()
            }
            .buttonStyle(.borderedProminent)

            Button("Kalibreren") {
                showCalibration = true
            }
            .buttonStyle(.bordered)

            #if DEBUG
            Button("Testgeometrie") {
                scanner.injectFittedGeometryForDevelopment(
                    widthsMM: [1252, 1249, 1246],
                    heightsMM: [2212, 2210, 2208],
                    uncertaintyMM: 1.4
                )
            }
            .buttonStyle(.bordered)
            #endif
        }
    }
}
