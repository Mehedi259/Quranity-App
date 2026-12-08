import Flutter
import UIKit
import GoogleSignIn

class SceneDelegate: FlutterSceneDelegate {

    // MARK: - URL Handling for Google Sign-In (iOS 13+ Scene support)
    //
    // When Google Sign-In returns to the app via the registered URL scheme,
    // the system delivers the URL to the SceneDelegate (not AppDelegate) on
    // iOS 13+. The `google_sign_in_ios` plugin registers itself only on the
    // legacy AppDelegate path, so without this forwarder the SDK never sees
    // the callback and the next sign-in attempt crashes / hangs.
    override func scene(
        _ scene: UIScene,
        openURLContexts URLContexts: Set<UIOpenURLContext>
    ) {
        // Hand the URL to Google first; if it isn't a Google URL, fall back
        // to Flutter's default plugin URL routing.
        var handled = false
        for context in URLContexts {
            if GIDSignIn.sharedInstance.handle(context.url) {
                handled = true
            }
        }
        if !handled {
            super.scene(scene, openURLContexts: URLContexts)
        }
    }
}
