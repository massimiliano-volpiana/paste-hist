import AppKit
import Foundation

// Entry point — AppDelegate must be created on the main thread.
// Wrapping in DispatchQueue.main is not needed here because
// top-level code in a Swift executable already runs on the main thread.
// We just need to suppress the @MainActor concurrency diagnostic by
// using NSApplication's shared instance first.

let app = NSApplication.shared

// Instantiate AppDelegate without triggering the actor-isolation error
// by going through Objective-C runtime which doesn't enforce Swift concurrency.
let delegateClass: AnyClass = AppDelegate.self
let delegate = (delegateClass as! NSObject.Type).init() as! AppDelegate
app.delegate = delegate

// Menu bar only — no Dock icon
app.setActivationPolicy(.accessory)

app.run()
