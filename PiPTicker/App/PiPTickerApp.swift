import SwiftUI
import AVFoundation

@main
struct PiPTickerApp: App {
    
    init() {
        // 在 App 启动时设置音频后台通道
        AudioSessionManager.shared.setupAudioSession()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                #if os(macOS)
                .frame(minWidth: 780, minHeight: 520)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 880, height: 620)
        #endif
    }
}
