//
//  ContentView.swift
//  WeeKTask
//
//  Created by TAMA on 2024/10/23.
//

import SwiftUI
import UserNotifications

// MARK: - 6. アプリケーションエントリポイント
@main
struct WeekTaskRemaindApp: App {
    // アプリ起動時に通知デリゲートを設定するために必要
    // ContentView.swiftにあるTaskStoreが初期化される前に、通知権限をアプリに渡します。
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            // メインビューを呼び出し
            ContentView()
        }
    }
}

// MARK: - 7. アプリデリゲート (通知がフォアグラウンドで表示されるように設定)
class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    
    // アプリの起動が完了したときに呼ばれます
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        // UNUserNotificationCenterのデリゲートを自分自身に設定
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    
    // アプリがフォアグラウンドにあるときに通知を受信した場合
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // フォアグラウンドでもバナーとサウンドで通知を表示
        completionHandler([.banner, .sound, .list])
    }
}
