import ContentKit
import CoreGraphics
import Foundation
import Metal
import MetalKit
import QuartzCore
import simd

struct RevealUniforms {
    var boxSize: SIMD2<Float>
    var pitch: Float
    var time: Float
    var reveal: Float
    var pattern: Float
    var revealKind: Float
    var dark: Float
    var reduced: Float
    var dotSize: Float
    var noiseScale: Float
    var zoom: Float
    var blur: Float
    var dispersion: Float
    var bend: Float
    var edgeGlow: Float
    var dotGlow: Float
    var hasImage: Float
    var dotsFade: Float
    var corner: Float
    var skipBlur: Float
    var shockwave: Float
    var grid: SIMD2<Float>
    var imageAspect: Float = 0
    var pad1: Float = 0
    var boxColor: SIMD4<Float>
    var inkColor: SIMD4<Float>
    var ring0: SIMD4<Float>
    var ring1: SIMD4<Float>
    var ring2: SIMD4<Float>
    var ring3: SIMD4<Float>
}

@MainActor
final class RevealRenderer {
    static let shared = RevealRenderer()

    let device: MTLDevice?
    private let queue: MTLCommandQueue?
    private let patternPipeline: MTLRenderPipelineState?
    private let boxPipeline: MTLRenderPipelineState?
    private let patternSampler: MTLSamplerState?
    private let imageSampler: MTLSamplerState?

    private init() {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            self.device = nil
            self.queue = nil
            self.patternPipeline = nil
            self.boxPipeline = nil
            self.patternSampler = nil
            self.imageSampler = nil
            return
        }
        self.device = device
        self.queue = queue
        let library = Self.makeLibrary(device: device)
        patternPipeline = Self.pipeline(device: device, library: library, fragment: "patternFragment", pixelFormat: .r16Float)
        boxPipeline = Self.pipeline(device: device, library: library, fragment: "boxFragment", pixelFormat: .bgra8Unorm)
        let patternDesc = MTLSamplerDescriptor()
        patternDesc.minFilter = .linear
        patternDesc.magFilter = .linear
        patternSampler = device.makeSamplerState(descriptor: patternDesc)
        let imageDesc = MTLSamplerDescriptor()
        imageDesc.minFilter = .linear
        imageDesc.magFilter = .linear
        imageDesc.mipFilter = .linear
        imageSampler = device.makeSamplerState(descriptor: imageDesc)
    }

    var isAvailable: Bool { patternPipeline != nil && boxPipeline != nil }

    func makePatternTexture(columns: Int, rows: Int) -> MTLTexture? {
        guard let device else { return nil }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .r16Float, width: max(1, columns), height: max(1, rows), mipmapped: false
        )
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .private
        return device.makeTexture(descriptor: descriptor)
    }

    func makeImageTexture(from image: CGImage) -> MTLTexture? {
        guard let device else { return nil }
        let loader = MTKTextureLoader(device: device)
        return try? loader.newTexture(cgImage: image, options: [
            .textureUsage: NSNumber(value: MTLTextureUsage.shaderRead.rawValue),
            .generateMipmaps: true,
            .SRGB: false,
        ])
    }

    func draw(
        uniforms: RevealUniforms,
        patternTexture: MTLTexture,
        imageTexture: MTLTexture?,
        drawable: CAMetalDrawable,
        still: Bool,
        onComplete: @escaping @MainActor () -> Void
    ) {
        guard let queue, let patternPipeline, let boxPipeline, let patternSampler, let imageSampler,
              let command = queue.makeCommandBuffer()
        else {
            onComplete()
            return
        }
        var uniforms = uniforms
        if !still {
            let patternPass = MTLRenderPassDescriptor()
            patternPass.colorAttachments[0].texture = patternTexture
            patternPass.colorAttachments[0].loadAction = .dontCare
            patternPass.colorAttachments[0].storeAction = .store
            if let encoder = command.makeRenderCommandEncoder(descriptor: patternPass) {
                encoder.setRenderPipelineState(patternPipeline)
                encoder.setFragmentBytes(&uniforms, length: MemoryLayout<RevealUniforms>.stride, index: 0)
                encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
                encoder.endEncoding()
            }
        }
        let boxPass = MTLRenderPassDescriptor()
        boxPass.colorAttachments[0].texture = drawable.texture
        boxPass.colorAttachments[0].loadAction = .clear
        boxPass.colorAttachments[0].storeAction = .store
        boxPass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
        if let encoder = command.makeRenderCommandEncoder(descriptor: boxPass) {
            encoder.setRenderPipelineState(boxPipeline)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<RevealUniforms>.stride, index: 0)
            encoder.setFragmentTexture(patternTexture, index: 0)
            encoder.setFragmentTexture(imageTexture ?? patternTexture, index: 1)
            encoder.setFragmentSamplerState(patternSampler, index: 0)
            encoder.setFragmentSamplerState(imageSampler, index: 1)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.endEncoding()
        }
        command.present(drawable)
        command.addCompletedHandler { _ in
            Task { @MainActor in
                onComplete()
            }
        }
        command.commit()
    }

    private static func makeLibrary(device: MTLDevice) -> MTLLibrary? {
        let bundle = Bundle.module
        let url = bundle.url(forResource: "ImageReveal", withExtension: "metal", subdirectory: "Shaders")
            ?? bundle.url(forResource: "ImageReveal", withExtension: "metal")
        guard let url, let source = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        do {
            return try device.makeLibrary(source: source, options: nil)
        } catch {
            NSLog("Image reveal shader unavailable: %@", String(describing: error))
            return nil
        }
    }

    private static func pipeline(device: MTLDevice, library: MTLLibrary?, fragment: String, pixelFormat: MTLPixelFormat) -> MTLRenderPipelineState? {
        guard let library,
              let vertex = library.makeFunction(name: "revealVertex"),
              let fragment = library.makeFunction(name: fragment)
        else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        if pixelFormat == .bgra8Unorm {
            descriptor.colorAttachments[0].isBlendingEnabled = true
            descriptor.colorAttachments[0].sourceRGBBlendFactor = .one
            descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
            descriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
            descriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        }
        return try? device.makeRenderPipelineState(descriptor: descriptor)
    }
}
