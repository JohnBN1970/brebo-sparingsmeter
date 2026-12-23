import SwiftUI

struct MeasureCompanyControlView: View {
    @State private var loading = true
    @State private var failed = false
    @State private var reloadID = UUID()

    var body: some View {
        NavigationStack {
            ZStack {
                MeasureKozijnWebView(
                loading: $loading,
                failed: $failed
            )
                    .id(reloadID)

                if loading {
                    ProgressView("CompanyControl laden")
                }

                if failed {
                    VStack(spacing: 16) {
                        Text("Office-test niet bereikbaar")
                        Button("Opnieuw proberen") {
                            failed = false
                            loading = true
                            reloadID = UUID()
                        }
                    }
                    .padding()
                    .background(.regularMaterial)
                    .cornerRadius(12)
                }
            }
            .navigationTitle("Kozijnopname")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
