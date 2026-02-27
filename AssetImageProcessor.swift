import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision

/// Processes lens assets with depth-based bokeh and exposure simulation.
/// Uses Vision's person/object segmentation to generate depth masks,
/// then applies CIFilter chains for aperture DOF and ISO/shutter exposure.
final class AssetImageProcessor {

    // Shared Core Image context (reuse for performance)
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    // Cached source images per lens (scaled down for speed)
    private var sourceImages: [Int: CIImage] = [:]

    // Cached depth masks per lens (generated once via Vision)
    private var depthMasks: [Int: CIImage] = [:]

    // Max processing resolution (keeps CIFilter fast)
    private let maxProcessingEdge: CGFloat = 1200

    // Available lens focal lengths
    let lenses = [50, 100, 400]

    // MARK: - Initialization

    /// Load, scale down, and cache all lens assets on init.
    func preload() {
        for lens in lenses {
            if let uiImage = UIImage(named: "\(lens)mm"),
               let ci = CIImage(image: uiImage) {
                // Scale down for fast processing
                let scaled = scaleDown(ci)
                sourceImages[lens] = scaled
                generateDepthMask(for: lens, from: scaled)
            }
        }
    }

    /// Scale image so longest edge ≤ maxProcessingEdge.
    private func scaleDown(_ image: CIImage) -> CIImage {
        let w = image.extent.width
        let h = image.extent.height
        let longest = max(w, h)
        guard longest > maxProcessingEdge else { return image }
        let scale = maxProcessingEdge / longest
        return image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    }

    // MARK: - Depth Mask Generation

    /// Uses Vision framework to segment the subject from background.
    /// Creates a soft mask: subject = 0 (no blur), background = 1 (max blur).
    private func generateDepthMask(for lens: Int, from source: CIImage) {
        let request = VNGenerateForegroundInstanceMaskRequest()

        let handler = VNImageRequestHandler(ciImage: source, options: [:])
        do {
            try handler.perform([request])
            if let result = request.results?.first {
                // Get the mask as a pixel buffer
                let maskBuffer = try result.generateScaledMaskForImage(
                    forInstances: result.allInstances,
                    from: handler
                )
                let maskCI = CIImage(cvPixelBuffer: maskBuffer)

                // Invert: we want background = white (blur), subject = black (sharp)
                let inverted = maskCI.applyingFilter("CIColorInvert")

                // Soften the edges for a natural bokeh falloff
                let softened = inverted.applyingGaussianBlur(sigma: 8)

                // Scale mask to match source image dimensions
                let scaleX = source.extent.width / softened.extent.width
                let scaleY = source.extent.height / softened.extent.height
                let scaled = softened.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

                depthMasks[lens] = scaled
            }
        } catch {
            print("⚠️ AssetImageProcessor: Depth mask generation failed for \(lens)mm: \(error)")
            // Fallback: gradient depth map (top = far, bottom = close)
            depthMasks[lens] = createGradientDepthMap(size: source.extent.size)
        }
    }

    /// Fallback gradient depth map: simulates depth with top=far, bottom=near.
    private func createGradientDepthMap(size: CGSize) -> CIImage {
        let gradient = CIFilter.linearGradient()
        gradient.point0 = CGPoint(x: size.width / 2, y: 0)        // bottom = near
        gradient.point1 = CGPoint(x: size.width / 2, y: size.height)  // top = far
        gradient.color0 = CIColor.black  // near = no blur
        gradient.color1 = CIColor.white  // far = max blur
        return gradient.outputImage!.cropped(to: CGRect(origin: .zero, size: size))
    }

    /// Apply aperture bokeh + exposure adjustment to the asset.
    /// - Parameters:
    ///   - lens: focal length (50, 100, 400)
    ///   - fStop: aperture value (1.4 – 22.0)
    ///   - exposureEV: exposure adjustment in EV stops (-4 to +4)
    ///   - focusX: normalized focus point X (0–1), default 0.5
    ///   - focusY: normalized focus point Y (0–1), default 0.5
    /// - Returns: Processed UIImage ready for display
    func processedImage(lens: Int, fStop: CGFloat, exposureEV: CGFloat,
                        focusX: CGFloat = 0.5, focusY: CGFloat = 0.5) -> UIImage? {
        guard let source = sourceImages[lens] else { return nil }

        var result = source

        // Step 1: Apply depth-based bokeh with focus point
        result = applyDepthBokeh(to: result, lens: lens, fStop: fStop,
                                 focusX: focusX, focusY: focusY)

        // Step 2: Apply exposure adjustment (ISO/shutter simulation)
        result = applyExposure(to: result, ev: exposureEV)

        // Render to UIImage
        guard let cgImage = ciContext.createCGImage(result, from: source.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    // MARK: - Aperture Bokeh

    private func applyDepthBokeh(to image: CIImage, lens: Int, fStop: CGFloat,
                                  focusX: CGFloat, focusY: CGFloat) -> CIImage {
        let maxRadius: CGFloat = 25.0
        let blurRadius = max(0, maxRadius * (1.0 - (fStop - 1.4) / 20.6))

        if blurRadius < 0.5 {
            return image // f/22 = no blur
        }

        // Start with the subject segmentation mask (if available)
        let subjectMask = depthMasks[lens]

        // Only create a focus spotlight if D-Pad has moved from center
        let movedFromCenter = abs(focusX - 0.5) > 0.01 || abs(focusY - 0.5) > 0.01
        var finalMask: CIImage

        if movedFromCenter {
            // Create focus spotlight centered on D-Pad position
            let w = image.extent.width
            let h = image.extent.height
            let centerX = w * focusX
            let centerY = h * (1.0 - focusY) // CIImage Y is flipped
            let focusRadius = min(w, h) * 0.35

            let spotlight = CIFilter.radialGradient()
            spotlight.center = CGPoint(x: centerX, y: centerY)
            spotlight.radius0 = Float(focusRadius * 0.5)
            spotlight.radius1 = Float(focusRadius * 1.8)
            spotlight.color0 = CIColor.black  // sharp
            spotlight.color1 = CIColor.white  // blur
            let spotMask = spotlight.outputImage!.cropped(to: image.extent)

            if let subject = subjectMask {
                // Minimum: EITHER being dark (sharp) keeps that area sharp
                let minFilter = CIFilter(name: "CIMinimumCompositing")!
                minFilter.setValue(spotMask, forKey: kCIInputImageKey)
                minFilter.setValue(subject.cropped(to: image.extent), forKey: kCIInputBackgroundImageKey)
                finalMask = minFilter.outputImage?.cropped(to: image.extent) ?? spotMask
            } else {
                finalMask = spotMask
            }
        } else if let subject = subjectMask {
            // Default: just subject segmentation (subject sharp, background blurred)
            finalMask = subject.cropped(to: image.extent)
        } else {
            // No mask at all — skip bokeh
            return image
        }

        let filter = CIFilter(name: "CIMaskedVariableBlur")!
        filter.setValue(image, forKey: kCIInputImageKey)
        filter.setValue(finalMask, forKey: "inputMask")
        filter.setValue(blurRadius, forKey: kCIInputRadiusKey)

        if let output = filter.outputImage {
            return output.cropped(to: image.extent)
        }
        return image
    }

    // MARK: - Exposure Adjustment

    private func applyExposure(to image: CIImage, ev: CGFloat) -> CIImage {
        if abs(ev) < 0.05 { return image } // no change needed

        let filter = CIFilter.exposureAdjust()
        filter.inputImage = image
        filter.ev = Float(ev)
        return filter.outputImage ?? image
    }

    // MARK: - Exposure EV Calculation

    /// Calculate exposure EV offset from "neutral" settings.
    /// Neutral = ISO 200, 1/125s, f/4.0 (typical daylight).
    static func calculateExposureEV(
        isoString: String,
        shutterString: String,
        apertureString: String
    ) -> CGFloat {
        let iso = Double(isoString) ?? 200
        let shutter = parseShutter(shutterString)
        let fStop = Double(apertureString.replacingOccurrences(of: "f/", with: "")) ?? 4.0

        // Reference: ISO 200, 1/125, f/4.0 = EV 0 (neutral)
        let refISO: Double = 200
        let refShutter: Double = 1.0 / 125.0
        let refAperture: Double = 4.0

        let isoStops = log2(iso / refISO)           // higher ISO = brighter
        let shutterStops = log2(shutter / refShutter) // longer shutter = brighter
        let apertureStops = log2((refAperture * refAperture) / (fStop * fStop)) // wider = brighter

        return CGFloat(isoStops + shutterStops + apertureStops)
    }

    private static func parseShutter(_ str: String) -> Double {
        if str.contains("/") {
            let parts = str.split(separator: "/")
            if parts.count == 2,
               let num = Double(parts[0]),
               let den = Double(parts[1]) {
                return num / den
            }
        }
        if str.hasSuffix("s"), let val = Double(str.dropLast()) {
            return val
        }
        return Double(str) ?? 1.0 / 125.0
    }
}
