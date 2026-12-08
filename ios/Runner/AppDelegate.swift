import UIKit
import Flutter
import FirebaseCore
import FirebaseMessaging
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate {

    // MARK: - Properties
    private var securityBlurView: UIVisualEffectView?
    private var securityOverlayView: UIView?
    private var methodChannel: FlutterMethodChannel?

    // MARK: - Lifecycle
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        print("🔒 [iOS] Setting up screen security observers...")

        // Screen Recording Detection (iOS 11+)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenCaptureDidChange),
            name: UIScreen.capturedDidChangeNotification,
            object: nil
        )
        print("✅ [iOS] Screen recording observer registered")

        //Screenshot Detection
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDidTakeScreenshot),
            name: UIApplication.userDidTakeScreenshotNotification,
            object: nil
        )
        print("✅ [iOS] Screenshot observer registered")

        // App backgrounding — hide content from app switcher
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        print("✅ [iOS] App lifecycle observers registered")

        // UIScene backgrounding (iOS 13+)
        if #available(iOS 13.0, *) {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(appWillResignActive),
                name: UIScene.willDeactivateNotification,
                object: nil
            )
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(appDidBecomeActive),
                name: UIScene.didActivateNotification,
                object: nil
            )
            print("✅ [iOS] UIScene observers registered")
        }

        // Auto-enable protection on launch
        enableScreenProtection()
        print("✅ [iOS] Screen protection enabled")

        FirebaseApp.configure()
        GeneratedPluginRegistrant.register(with: self)        
        // This is required for flutter_local_notifications background tap handling
        FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { (registry) in
            GeneratedPluginRegistrant.register(with: registry)
        }
        
        if #available(iOS 10.0, *) {
          UNUserNotificationCenter.current().delegate = self
        }

        // Force APNs registration to ensure token is requested early
        if #available(iOS 10.0, *) {
            application.registerForRemoteNotifications()
        }

        // Method channel setup will happen in applicationDidBecomeActive
        // when window is guaranteed to be ready
        print("🔒 [iOS] Screen security setup complete (method channel will be set up when app becomes active)")
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
    
    // MARK: - Method Channel Setup
    private func setupMethodChannel() {
        // Don't setup if already exists
        if methodChannel != nil {
            print("✅ [iOS] Method channel already exists - skipping setup")
            return
        }
        
        // Try to get FlutterViewController from multiple sources
        var flutterViewController: FlutterViewController?
        
        // Method 1: Try from window (works for non-SceneDelegate apps)
        if let window = self.window,
           let controller = window.rootViewController as? FlutterViewController {
            flutterViewController = controller
            print("✅ [iOS] Found FlutterViewController from AppDelegate.window")
        }
        
        // Method 2: Try from UIApplication windows (works for SceneDelegate apps)
        if flutterViewController == nil {
            for scene in UIApplication.shared.connectedScenes {
                if let windowScene = scene as? UIWindowScene {
                    for window in windowScene.windows {
                        if let controller = window.rootViewController as? FlutterViewController {
                            flutterViewController = controller
                            print("✅ [iOS] Found FlutterViewController from UIWindowScene")
                            break
                        }
                    }
                }
                if flutterViewController != nil { break }
            }
        }
        
        // Method 3: Try from keyWindow (deprecated but works as fallback)
        if flutterViewController == nil {
            if let keyWindow = UIApplication.shared.windows.first(where: { $0.isKeyWindow }),
               let controller = keyWindow.rootViewController as? FlutterViewController {
                flutterViewController = controller
                print("✅ [iOS] Found FlutterViewController from keyWindow")
            }
        }
        
        guard let controller = flutterViewController else {
            print("⚠️ [iOS] FlutterViewController not found yet")
            return
        }
        
        methodChannel = FlutterMethodChannel(
            name: "app/security",
            binaryMessenger: controller.binaryMessenger
        )
        print("✅✅✅ [iOS] Method channel 'app/security' created successfully! ✅✅✅")
        print("✅ [iOS] FlutterViewController: \(controller)")
        
        methodChannel?.setMethodCallHandler { [weak self] (call, result) in
            print("📞 [iOS] Method channel call received: \(call.method)")
            switch call.method {
            case "enableSecure":
                self?.enableScreenProtection()
                result(true)
                print("✅ [iOS] enableSecure completed")
            case "disableSecure":
                self?.disableScreenProtection()
                result(true)
                print("✅ [iOS] disableSecure completed")
            default:
                result(FlutterMethodNotImplemented)
                print("⚠️ [iOS] Method not implemented: \(call.method)")
            }
        }
    }



    // MARK: - Screen Recording Protection
    @objc private func screenCaptureDidChange() {
        print("🔔 [iOS] ========================================")
        print("🔔 [iOS] screenCaptureDidChange() CALLED!")
        print("🔔 [iOS] UIScreen.main.isCaptured = \(UIScreen.main.isCaptured)")
        print("🔔 [iOS] ========================================")
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else {
                print("❌ [iOS] self is nil")
                return
            }
            
            if UIScreen.main.isCaptured {
                // Screen recording started - show blur overlay
                print("⚠️ [iOS] Recording STARTED - showing blur")
                self.showSecurityBlur()
                
                // Notify Flutter side
                if let channel = self.methodChannel {
                    channel.invokeMethod("onScreenCaptureDetected", arguments: true)
                    print("✅ [iOS] Flutter notified: recording started")
                } else {
                    print("❌ [iOS] methodChannel is nil!")
                }
            } else {
                // Screen recording stopped - remove blur
                print("✅ [iOS] Recording STOPPED - removing blur")
                self.removeSecurityBlur()
                
                // Notify Flutter side
                if let channel = self.methodChannel {
                    channel.invokeMethod("onScreenCaptureDetected", arguments: false)
                    print("✅ [iOS] Flutter notified: recording stopped")
                } else {
                    print("❌ [iOS] methodChannel is nil!")
                }
            }
        }
    }

    // MARK: - Screenshot Detection
    @objc private func userDidTakeScreenshot() {
        print("🔔 [iOS] ========================================")
        print("🔔 [iOS] userDidTakeScreenshot() CALLED!")
        print("🔔 [iOS] ========================================")
        
        // Ensure we're on main thread
        DispatchQueue.main.async { [weak self] in
            guard let self = self else {
                print("❌ [iOS] self is nil")
                return
            }
            
            guard let channel = self.methodChannel else {
                print("❌ [iOS] methodChannel is nil!")
                return
            }
            
            print("✅ [iOS] Invoking Flutter method: onScreenshotDetected")
            channel.invokeMethod("onScreenshotDetected", arguments: nil)
            print("✅ [iOS] Method invoked successfully")
        }
    }

    // MARK: - App Switcher Protection
    @objc private func appWillResignActive() {
        // App-switcher white overlay disabled (removed per request).
        // Screen recording blur & screenshot detection remain active.
    }

    @objc private func appDidBecomeActive() {
        removeSecurityOverlay()
        // Re-check screen capture status
        screenCaptureDidChange()
        
        // Setup method channel when app becomes active (window is ready)
        setupMethodChannel()
    }

    // MARK: - Security UI Helpers
    private func enableScreenProtection() {
        // Check if screen is already being captured
        if UIScreen.main.isCaptured {
            showSecurityBlur()
        }
    }

    private func disableScreenProtection() {
        removeSecurityBlur()
        removeSecurityOverlay()
    }

    private func showSecurityBlur() {
        guard securityBlurView == nil else { 
            print("⚠️ [iOS] Blur view already exists")
            return 
        }
        
        // Find the active window (works for both AppDelegate and SceneDelegate)
        var targetWindow: UIWindow?
        
        // Method 1: Try AppDelegate window
        if let window = self.window {
            targetWindow = window
        }
        
        // Method 2: Try from UIWindowScene (for SceneDelegate apps)
        if targetWindow == nil {
            for scene in UIApplication.shared.connectedScenes {
                if let windowScene = scene as? UIWindowScene {
                    targetWindow = windowScene.windows.first(where: { $0.isKeyWindow }) ?? windowScene.windows.first
                    if targetWindow != nil { break }
                }
            }
        }
        
        // Method 3: Try keyWindow fallback
        if targetWindow == nil {
            targetWindow = UIApplication.shared.windows.first(where: { $0.isKeyWindow })
        }
        
        guard let window = targetWindow else {
            print("❌ [iOS] No window found for blur overlay")
            return
        }
        
        print("✅ [iOS] Found window for blur overlay: \(window)")
        
        // Create blur effect
        let blurEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.frame = window.bounds
        blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        blurView.tag = 999
        
        // Create container for content
        let containerView = UIView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        blurView.contentView.addSubview(containerView)
        
        // Add warning icon (🚫)
        let iconLabel = UILabel()
        iconLabel.text = "🚫"
        iconLabel.font = UIFont.systemFont(ofSize: 60)
        iconLabel.textAlignment = .center
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(iconLabel)
        
        // Add warning title
        let titleLabel = UILabel()
        titleLabel.text = "Screen Recording Blocked"
        titleLabel.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(titleLabel)
        
        // Add warning message
        let messageLabel = UILabel()
        messageLabel.text = "For security reasons, screen recording\nis not allowed in this app."
        messageLabel.font = UIFont.systemFont(ofSize: 16, weight: .regular)
        messageLabel.textColor = UIColor.white.withAlphaComponent(0.8)
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(messageLabel)
        
        // Layout constraints
        NSLayoutConstraint.activate([
            // Container centered
            containerView.centerXAnchor.constraint(equalTo: blurView.contentView.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: blurView.contentView.centerYAnchor),
            containerView.leadingAnchor.constraint(greaterThanOrEqualTo: blurView.contentView.leadingAnchor, constant: 40),
            containerView.trailingAnchor.constraint(lessThanOrEqualTo: blurView.contentView.trailingAnchor, constant: -40),
            
            // Icon at top
            iconLabel.topAnchor.constraint(equalTo: containerView.topAnchor),
            iconLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            
            // Title below icon
            titleLabel.topAnchor.constraint(equalTo: iconLabel.bottomAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            
            // Message below title
            messageLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            messageLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            messageLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            messageLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
        ])
        
        window.addSubview(blurView)
        securityBlurView = blurView
        
        print("✅ [iOS] Security blur overlay shown on window")
    }

    private func removeSecurityBlur() {
        securityBlurView?.removeFromSuperview()
        securityBlurView = nil
    }

    private func showSecurityOverlay() {
        guard securityOverlayView == nil else { return }
        
        // Find the active window (works for both AppDelegate and SceneDelegate)
        var targetWindow: UIWindow?
        
        // Method 1: Try AppDelegate window
        if let window = self.window {
            targetWindow = window
        }
        
        // Method 2: Try from UIWindowScene (for SceneDelegate apps)
        if targetWindow == nil {
            for scene in UIApplication.shared.connectedScenes {
                if let windowScene = scene as? UIWindowScene {
                    targetWindow = windowScene.windows.first(where: { $0.isKeyWindow }) ?? windowScene.windows.first
                    if targetWindow != nil { break }
                }
            }
        }
        
        // Method 3: Try keyWindow fallback
        if targetWindow == nil {
            targetWindow = UIApplication.shared.windows.first(where: { $0.isKeyWindow })
        }
        
        guard let window = targetWindow else { return }
        
        // Create white overlay with app logo/name
        let overlay = UIView(frame: window.bounds)
        overlay.backgroundColor = .white
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.tag = 998
        
        // Add app name label
        let appNameLabel = UILabel()
        appNameLabel.text = "Quranity"
        appNameLabel.font = UIFont.systemFont(ofSize: 32, weight: .bold)
        appNameLabel.textColor = UIColor(red: 0.831, green: 0.686, blue: 0.216, alpha: 1.0) // Golden color
        appNameLabel.textAlignment = .center
        appNameLabel.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(appNameLabel)
        
        // Add tagline
        let taglineLabel = UILabel()
        taglineLabel.text = "Your spiritual companion"
        taglineLabel.font = UIFont.systemFont(ofSize: 16, weight: .regular)
        taglineLabel.textColor = .darkGray
        taglineLabel.textAlignment = .center
        taglineLabel.translatesAutoresizingMaskIntoConstraints = false
        overlay.addSubview(taglineLabel)
        
        // Layout
        NSLayoutConstraint.activate([
            appNameLabel.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            appNameLabel.centerYAnchor.constraint(equalTo: overlay.centerYAnchor, constant: -10),
            
            taglineLabel.topAnchor.constraint(equalTo: appNameLabel.bottomAnchor, constant: 8),
            taglineLabel.centerXAnchor.constraint(equalTo: overlay.centerXAnchor)
        ])
        
        window.addSubview(overlay)
        securityOverlayView = overlay
        
        print("✅ App switcher overlay shown")
    }

    private func removeSecurityOverlay() {
        securityOverlayView?.removeFromSuperview()
        securityOverlayView = nil
    }

    // MARK: - UNUserNotificationCenter Delegate
    // FlutterAppDelegate returns UNNotificationPresentationOptionNone by default,
    // which means local notifications (prayer times, daily verse) would be silently
    // swallowed when the app is in foreground. Override to show banner + sound.

    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if #available(iOS 14.0, *) {
            completionHandler([.banner, .badge, .sound])
        } else {
            completionHandler([.alert, .badge, .sound])
        }
    }

    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        // Forward to Flutter plugins (flutter_local_notifications tap handling)
        super.userNotificationCenter(center, didReceive: response, withCompletionHandler: completionHandler)
    }

    // MARK: - APNs Token Forwarding (required when FirebaseAppDelegateProxyEnabled = false)
    // Without these, Firebase never receives the APNs token and cannot deliver
    // background/terminated push notifications on iOS.

    override func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken
        super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
    }

    override func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("⚠️ [iOS] APNs registration failed: \(error.localizedDescription)")
        super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
    }

    override func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        Messaging.messaging().appDidReceiveMessage(userInfo)
        super.application(application, didReceiveRemoteNotification: userInfo, fetchCompletionHandler: completionHandler)
    }
}