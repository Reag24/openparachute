import Carbon
import CoreGraphics
import Foundation
import OpenSkydiveCore

var failures = 0

func check(_ name: String, _ cond: @autoclosure () -> Bool) {
    if cond() {
        print("  ✓ \(name)")
    } else {
        print("  ✗ \(name)")
        failures += 1
    }
}

func approx(_ a: Double, _ b: Double, tolerance: Double = 0.001) -> Bool {
    abs(a - b) < tolerance
}

print("OpenSkydiveCore tests")

// MARK: Action parsing

check("parse single click object",
      ActionParser.parse("{\"action\":\"click\",\"x\":10,\"y\":20,\"button\":\"left\",\"clicks\":2}")
      == [.click(x: 10, y: 20, button: "left", clicks: 2)])

check("parse default clicks",
      ActionParser.parse("{\"action\":\"click\",\"x\":1,\"y\":2}")
      == [.click(x: 1, y: 2, button: "left", clicks: 1)])

check("parse fenced JSON",
      ActionParser.parse("```json\n{\"action\":\"type\",\"text\":\"hello world\"}\n```")
      == [.type(text: "hello world")])

check("parse array of actions",
      ActionParser.parse("[{\"action\":\"move\",\"x\":1,\"y\":2},{\"action\":\"wait\",\"ms\":100}]")
      == [.move(x: 1, y: 2), .wait(ms: 100)])

check("parse with surrounding prose",
      ActionParser.parse("Sure! Here you go: {\"action\":\"done\",\"summary\":\"finished\"}")
      == [.done(summary: "finished")])

check("parse concatenated objects",
      ActionParser.parse("{\"action\":\"move\",\"x\":1,\"y\":2}{\"action\":\"scroll\",\"dx\":0,\"dy\":-100}")
      == [.move(x: 1, y: 2), .scroll(dx: 0, dy: -100)])

check("parse annotate with box",
      ActionParser.parse("{\"action\":\"annotate\",\"text\":\"look\",\"box\":[1,2,3,4]}")
      == [.annotate(text: "look", box: CGRect(x: 1, y: 2, width: 3, height: 4))])

check("parse annotate with box dict",
      ActionParser.parse("{\"action\":\"annotate\",\"text\":\"look\",\"box\":{\"x\":1,\"y\":2,\"w\":3,\"h\":4}}")
      == [.annotate(text: "look", box: CGRect(x: 1, y: 2, width: 3, height: 4))])

check("parse key action",
      ActionParser.parse("{\"action\":\"key\",\"keys\":\"cmd+s\"}")
      == [.key(keys: "cmd+s")])

check("invalid JSON yields empty",
      ActionParser.parse("this is not json at all").isEmpty)

check("unknown action skipped",
      ActionParser.parse("{\"action\":\"explode\",\"x\":1}").isEmpty)

// MARK: Key chord parsing

check("parse cmd+s",
      KeyChordParser.parse("cmd+s").map { $0.keyCode == CGKeyCode(kVK_ANSI_S) && $0.modifiers.contains(.maskCommand) } ?? false)

check("parse shift+tab",
      KeyChordParser.parse("shift+tab").map { $0.keyCode == CGKeyCode(kVK_Tab) && $0.modifiers.contains(.maskShift) } ?? false)

check("parse arrow key",
      KeyChordParser.parse("up").map { $0.keyCode == CGKeyCode(kVK_UpArrow) && $0.modifiers.isEmpty } ?? false)

check("parse multi-modifier chord",
      KeyChordParser.parse("ctrl+alt+delete").map { chord in
          chord.keyCode == CGKeyCode(kVK_Delete)
              && chord.modifiers.contains(.maskControl)
              && chord.modifiers.contains(.maskAlternate)
      } ?? false)

check("parse function key",
      KeyChordParser.parse("f5").map { $0.keyCode == CGKeyCode(kVK_F5) } ?? false)

check("parse enter",
      KeyChordParser.parse("enter").map { $0.keyCode == CGKeyCode(kVK_Return) } ?? false)

check("reject invalid chord",
      KeyChordParser.parse("nonsense+xyz") == nil)

check("reject empty chord",
      KeyChordParser.parse("") == nil)

// MARK: Safety keyword matcher

check("detect delete keyword",
      SafetyMatcher.containsKeyword("please delete this file"))

check("detect format keyword",
      SafetyMatcher.containsKeyword("format the disk now"))

check("detect purchase keyword",
      SafetyMatcher.containsKeyword("purchase the item"))

check("detect case-insensitive keyword",
      SafetyMatcher.containsKeyword("Please DELETE it"))

check("no false positive on substring",
      !SafetyMatcher.containsKeyword("I am sending a message"))

check("no false positive on benign text",
      !SafetyMatcher.containsKeyword("hello world, open the folder"))

check("destructive type action",
      SafetyMatcher.isDestructive(.type(text: "submit the form")))

check("destructive key action",
      SafetyMatcher.isDestructive(.key(keys: "cmd+delete")))

check("non-destructive move action",
      !SafetyMatcher.isDestructive(.move(x: 0, y: 0)))

check("non-destructive scroll action",
      !SafetyMatcher.isDestructive(.scroll(dx: 0, dy: -100)))

// MARK: Coordinate scaling

do {
    let scaler = CoordinateScaler(captureSize: CGSize(width: 1280, height: 800),
                                  screenFrame: CGRect(x: 0, y: 0, width: 1440, height: 900))
    let topLeft = scaler.toScreenPoint(x: 0, y: 0)
    check("scale origin to top-left",
          approx(topLeft.x, 0) && approx(topLeft.y, 900))
    let bottomRight = scaler.toScreenPoint(x: 1280, y: 800)
    check("scale max to bottom-right",
          approx(bottomRight.x, 1440) && approx(bottomRight.y, 0))
    let center = scaler.toScreenPoint(x: 640, y: 400)
    check("scale center",
          approx(center.x, 720) && approx(center.y, 450))
}

do {
    let scaler = CoordinateScaler(captureSize: CGSize(width: 1000, height: 800),
                                  screenFrame: CGRect(x: 100, y: 100, width: 1000, height: 800))
    let topLeft = scaler.toScreenPoint(x: 0, y: 0)
    check("scale offset origin to top-left",
          approx(topLeft.x, 100) && approx(topLeft.y, 900))
    let bottomRight = scaler.toScreenPoint(x: 1000, y: 800)
    check("scale offset max to bottom-right",
          approx(bottomRight.x, 1100) && approx(bottomRight.y, 100))
}

do {
    let scaler = CoordinateScaler(captureSize: CGSize(width: 1280, height: 800),
                                  screenFrame: CGRect(x: 0, y: 0, width: 1440, height: 900))
    let rect = scaler.toScreenRect(x: 100, y: 200, width: 50, height: 80)
    check("scale rect origin", approx(rect.minX, 112.5) && approx(rect.minY, 585))
    check("scale rect size", approx(rect.width, 56.25) && approx(rect.height, 90))
}

if failures > 0 {
    print("\n\(failures) test(s) failed")
    exit(1)
}
print("\nall tests passed")
