import UIKit
import Flutter
import AVKit
import app_links
import SwiftUI
import Translation
import NaturalLanguage
import Security

@available(iOS 26.0, *)
private struct PrepareKorean: View {
    let code: String
    let finish: (Bool) -> Void
    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
            Text("기기 내 번역 언어 준비 중")
            Button("닫기") { finish(false) }
        }.translationTask(source: Locale.Language(identifier: code),
                          target: Locale.Language(identifier: "ko")) { session in
            do {
                try await session.prepareTranslation()
                await MainActor.run { finish(true) }
            } catch {
                await MainActor.run { finish(false) }
            }
        }
    }
}

private func koreanBridge(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    if call.method == "decodeSubtitle", let buf = call.arguments as? FlutterStandardTypedData {
        let cp949 = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(0x0422))
        result(String(data: buf.data, encoding: cp949))
        return
    }
    let args = call.arguments as? [String: String] ?? [:]
    if call.method == "shareCaption", let text = args["text"] {
        guard var top = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows }).first(where: { $0.isKeyWindow })?.rootViewController
        else { result(false); return }
        while let next = top.presentedViewController { top = next }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let name = (args["name"] ?? "").filter { $0.isNumber || $0 == "S" || $0 == "E" }
        let url = dir.appendingPathComponent("Kazumi_\(name).txt")
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try text.write(to: url, atomically: true, encoding: .utf8)
        } catch { result(false); return }
        let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = top.view
            pop.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
        }
        sheet.completionWithItemsHandler = { _, completed, _, _ in
            try? FileManager.default.removeItem(at: dir)
            result(completed)
        }
        top.present(sheet, animated: true)
        return
    }
    if call.method == "readKey" || call.method == "saveKey" {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "KazumiKR." + (args["service"] ?? "tmdb"),
            kSecAttrAccount as String: "read"
        ]
        if call.method == "readKey" {
            var read = query
            read[kSecReturnData as String] = true
            var data: CFTypeRef?
            SecItemCopyMatching(read as CFDictionary, &data)
            result((data as? Data).flatMap { String(data: $0, encoding: .utf8) } ?? "")
        } else if let key = args["key"], !key.isEmpty {
            let attrs: [String: Any] = [
                kSecValueData as String: Data(key.utf8),
                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            ]
            var status = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
            if status == errSecItemNotFound {
                status = SecItemAdd(query.merging(attrs) { _, b in b } as CFDictionary, nil)
            }
            result(status == errSecSuccess)
        } else {
            let status = SecItemDelete(query as CFDictionary)
            result(status == errSecSuccess || status == errSecItemNotFound)
        }
        return
    }
    guard #available(iOS 26.0, *) else { result(nil); return }
    Task { @MainActor in
        if call.method == "prepare", let code = args["code"] {
            guard var top = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
                .flatMap({ $0.windows }).first(where: { $0.isKeyWindow })?.rootViewController
            else { result(false); return }
            while let next = top.presentedViewController { top = next }
            var done = false
            let screen = UIHostingController(rootView: PrepareKorean(code: code) { [weak top] ok in
                guard !done else { return }
                done = true
                top?.dismiss(animated: true)
                result(ok)
            })
            screen.isModalInPresentation = true
            top.present(screen, animated: true)
            return
        }
        guard let text = args["text"], !text.isEmpty else { result(nil); return }
        var language = args["code"] ?? ""
        if language.isEmpty {
            if text.range(of: "[ぁ-ヿ]", options: .regularExpression) != nil { language = "ja" }
            else if text.range(of: "[가-힣]", options: .regularExpression) != nil { language = "ko" }
            else if text.range(of: "[一-龥]", options: .regularExpression) != nil {
                language = NLLanguageRecognizer.dominantLanguage(for: text) == .traditionalChinese ? "zh-Hant" : "zh-Hans"
            } else { language = NLLanguageRecognizer.dominantLanguage(for: text)?.rawValue ?? "en" }
        }
        let destination = args["target"] ?? "ko"
        if language == destination { result(text); return }
        let source = Locale.Language(identifier: language)
        let target = Locale.Language(identifier: destination)
        guard await LanguageAvailability().status(from: source, to: target) == .installed else {
            result(nil); return
        }
        do {
            let session = TranslationSession(installedSource: source, target: target)
            let translated = try await session.translate(text)
            result(translated.targetText)
        } catch { result(nil) }
    }
}


@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // Unclaimed URLs make Flutter replay launch callbacks to legacy plugins,
        // registering flutter_foreground_task's background task twice.
        AppLinks.shared.urlHandledCallBack = { url in
            url.scheme?.lowercased() == "kazumi"
        }
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

        let channel = FlutterMethodChannel(
            name: "com.predidit.kazumi/intent",
            binaryMessenger: engineBridge.applicationRegistrar.messenger()
        )
        channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            if call.method == "openWithReferer" {
                guard let args = call.arguments else { return }
                if let myArgs = args as? [String: Any],
                   let url = myArgs["url"] as? String,
                   let referer = myArgs["referer"] as? String {
                    self?.openVideoWithReferer(url: url, referer: referer)
                }
                result(nil)
            } else {
                result(FlutterMethodNotImplemented)
            }
        }

        let koreanChannel = FlutterMethodChannel(name: "kazumi/ko", binaryMessenger: engineBridge.applicationRegistrar.messenger())
        koreanChannel.setMethodCallHandler { call, result in koreanBridge(call, result) }

        let storageChannel = FlutterMethodChannel(
            name: "com.predidit.kazumi/storage",
            binaryMessenger: engineBridge.applicationRegistrar.messenger()
        )
        storageChannel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
            if call.method == "getAvailableStorage" {
                do {
                    let attrs = try FileManager.default.attributesOfFileSystem(
                        forPath: NSHomeDirectory()
                    )
                    if let freeSize = attrs[.systemFreeSize] as? Int64 {
                        result(freeSize)
                    } else {
                        result(-1)
                    }
                } catch {
                    result(-1)
                }
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
    }
    
    // TODO: ADD VLC SUPPORT
    // VLC can be downloaded from iOS App Store, but don't know how to build selectable app lists, while checking if it is installled.
    // VLC supports more video formats than AVPlayer but does not support referer while AVPlayer does
    private func openVideoWithReferer(url: String, referer: String) {
        guard let videoUrl = URL(string: url) else { return }

        let headers: [String: String] = [
            "Referer": referer,
        ]
        let asset = AVURLAsset(url: videoUrl, options: ["AVURLAssetHTTPHeaderFieldsKey": headers])
        let playerItem = AVPlayerItem(asset: asset)
        let player = AVPlayer(playerItem: playerItem)
        let playerViewController = AVPlayerViewController()
        playerViewController.player = player
        playerViewController.videoGravity = AVLayerVideoGravity.resizeAspect

        // Use UIScene API instead of deprecated keyWindow
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            return
        }

        rootViewController.present(playerViewController, animated: true) {
            playerViewController.player?.play()
        }

//        guard let appURL = URL(string: "vlc-x-callback://x-callback-url/stream?url=" + url) else {
//            return
//        }
//        if UIApplication.shared.canOpenURL(appURL) && referer.isEmpty {
//            UIApplication.shared.open(appURL, options: [:], completionHandler: nil)
//        }
    }
}
