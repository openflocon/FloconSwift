#if FloconEnabled
import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Flocon

@Suite struct FloconAppIconTests {
    private static let pngSignature = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])

    @Test func readsAppIconFromIconComposerBundle() async throws {
        let bundle = try fixtureBundle(named: "IconComposerApp")

        let encoded = await FloconAppIcon.base64PNG(bundle: bundle)
        let image = try decodePNG(from: encoded)

        #if canImport(UIKit)
        #expect(image.width == 120)
        #expect(image.height == 120)
        #else
        #expect(image.width == 300)
        #expect(image.height == 300)
        #endif
    }

    @Test func readsAppIconFromClassicPngBundle() async throws {
        let bundle = try fixtureBundle(named: "ClassicPngApp")

        let encoded = await FloconAppIcon.base64PNG(bundle: bundle)
        let image = try decodePNG(from: encoded)

        #if canImport(UIKit)
        #expect(image.width == 120)
        #expect(image.height == 120)
        #else
        #expect(image.width == 300)
        #expect(image.height == 300)
        #endif
    }

    #if canImport(UIKit)
    @Test func picksLargestMatchingIconAndIgnoresUnrelatedPNGs() async throws {
        let bundle = try makeSyntheticBundle(
            iconFiles: ["AppIcon60x60"],
            pngSizes: [
                "AppIcon60x60@2x.png": (120, 120),
                "AppIcon60x60@3x.png": (180, 180),
                "Splash.png": (500, 500),
            ]
        )

        let encoded = await FloconAppIcon.base64PNG(bundle: bundle)
        let image = try decodePNG(from: encoded)

        #expect(image.width == 180)
        #expect(image.height == 180)
    }

    @Test func scalesOversizedIconDownTo300Pixels() async throws {
        let bundle = try makeSyntheticBundle(
            iconFiles: ["AppIcon60x60"],
            pngSizes: [
                "AppIcon60x60@3x.png": (600, 600),
            ]
        )

        let encoded = await FloconAppIcon.base64PNG(bundle: bundle)
        let image = try decodePNG(from: encoded)

        #expect(image.width == 300)
        #expect(image.height == 300)
    }

    @Test func returnsNilWhenBundleHasNoAppIcon() async throws {
        let bundle = try makeSyntheticBundle(iconFiles: nil, pngSizes: [:])

        let encoded = await FloconAppIcon.base64PNG(bundle: bundle)

        #expect(encoded == nil)
    }
    #endif

    // MARK: - Helpers

    private func fixtureBundle(named name: String) throws -> Bundle {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "bundle", subdirectory: "Fixtures"))
        return try #require(Bundle(url: url))
    }

    private func decodePNG(from base64: String?) throws -> CGImage {
        let base64 = try #require(base64)
        let data = try #require(Data(base64Encoded: base64))
        #expect(data.prefix(Self.pngSignature.count) == Self.pngSignature)
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        return try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    }

    #if canImport(UIKit)
    private func makeSyntheticBundle(
        iconFiles: [String]?,
        pngSizes: [String: (width: Int, height: Int)]
    ) throws -> Bundle {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("flocon-icon-test-\(UUID().uuidString).bundle", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)

        var info: [String: Any] = [
            "CFBundleIdentifier": "dev.flocon.tests.\(UUID().uuidString)",
            "CFBundleName": "SyntheticApp",
            "CFBundlePackageType": "BNDL",
            "CFBundleVersion": "1",
        ]
        if let iconFiles {
            info["CFBundleIcons"] = [
                "CFBundlePrimaryIcon": [
                    "CFBundleIconFiles": iconFiles,
                    "CFBundleIconName": "AppIcon",
                ],
            ]
        }
        let plistData = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try plistData.write(to: url.appendingPathComponent("Info.plist"))

        for (fileName, size) in pngSizes {
            let pngData = try makePNG(width: size.width, height: size.height)
            try pngData.write(to: url.appendingPathComponent(fileName))
        }

        return try #require(Bundle(url: url))
    }

    private func makePNG(width: Int, height: Int) throws -> Data {
        let context = try #require(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(red: 0.2, green: 0.4, blue: 0.8, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data as CFMutableData, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }
    #endif
}
#endif
