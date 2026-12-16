import Foundation
import OpenSkydiveCore

// Minimal test harness (no XCTest — this machine has CLT only, no Xcode).
var failures = 0

func check(_ name: String, _ cond: @autoclosure () -> Bool) {
    if cond() {
        print("  ✓ \(name)")
    } else {
        print("  ✗ \(name)")
        failures += 1
    }
}

print("OpenSkydiveCore tests")
check("placeholder", true)

if failures > 0 {
    print("\n\(failures) test(s) failed")
    exit(1)
}
print("\nall tests passed")
