import SwiftUI

struct MeasureHomeView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ScanView()
                .tabItem {
                    Label("LiDAR", systemImage: "viewfinder")
                }
                .tag(0)

            MeasureCompanyControlView()
                .tabItem {
                    Label("Kozijnopname", systemImage: "doc.text")
                }
                .tag(1)
        }
    }
}
