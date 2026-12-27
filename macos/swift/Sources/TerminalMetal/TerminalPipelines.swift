// All terminal layers use BGRA8 and the same premultiplied blending. Compile their immutable
// pipelines once while views share a device. Each renderer still owns its queue and buffers.

import Metal

@MainActor
final class TerminalPipelines {
    let solid: MTLRenderPipelineState
    let glyph: MTLRenderPipelineState
    let image: MTLRenderPipelineState

    private static weak var current: TerminalPipelines?

    static func shared(on device: MTLDevice) throws -> TerminalPipelines {
        if let current, current.solid.device === device { return current }
        let pipelines = try TerminalPipelines(device: device)
        current = pipelines
        return pipelines
    }

    private init(device: MTLDevice) throws {
        let library: MTLLibrary
        do { library = try device.makeLibrary(source: Shaders.source + "\n" + ImageShaders.source, options: nil) } catch { throw RendererError.pipeline("\(error)") }
        func pipeline(_ vertex: String, _ fragment: String) throws -> MTLRenderPipelineState {
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = library.makeFunction(name: vertex)
            descriptor.fragmentFunction = library.makeFunction(name: fragment)
            let attachment = descriptor.colorAttachments[0]!
            attachment.pixelFormat = .bgra8Unorm
            // Premultiplied alpha: the fragment returns colour already multiplied by coverage.
            attachment.isBlendingEnabled = true
            attachment.sourceRGBBlendFactor = .one
            attachment.sourceAlphaBlendFactor = .one
            attachment.destinationRGBBlendFactor = .oneMinusSourceAlpha
            attachment.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            do { return try device.makeRenderPipelineState(descriptor: descriptor) } catch { throw RendererError.pipeline("\(error)") }
        }
        solid = try pipeline("solid_vertex", "solid_fragment")
        glyph = try pipeline("glyph_vertex", "glyph_fragment")
        image = try pipeline("image_vertex", "image_fragment")
    }
}
