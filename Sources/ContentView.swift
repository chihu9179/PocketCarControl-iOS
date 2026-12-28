import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            GarageHomeView()
                .tabItem { Label("车控", systemImage: "car.fill") }
            LedgerView()
                .tabItem { Label("账本", systemImage: "book.closed.fill") }
            BrandListView()
                .tabItem { Label("品牌", systemImage: "list.bullet") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
        }
    }
}