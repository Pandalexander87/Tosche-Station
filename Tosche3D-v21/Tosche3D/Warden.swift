import Cocoa
import SceneKit
import simd

private struct ArmourGroup: Decodable {
    let color: Int
    let glow: Bool
    let positions: [Float]
    let indices: [Int]
}

func ironWarden() -> SCNNode {
    let url = Bundle.main.url(forResource: "iron-warden", withExtension: "json")!
    let groups = try! JSONDecoder().decode([ArmourGroup].self, from: Data(contentsOf: url))
    let root = SCNNode()
    root.name = "Iron Warden"
    for group in groups {
        var vertices = [SCNVector3]()
        var normals = [SCNVector3]()
        for i in stride(from: 0, to: group.indices.count, by: 3) {
            let points = group.indices[i..<i+3].map { index -> SIMD3<Float> in
                let j = index * 3
                return SIMD3(group.positions[j], group.positions[j+1], group.positions[j+2])
            }
            let cross = simd_cross(points[1] - points[0], points[2] - points[0])
            guard simd_length_squared(cross) > 1e-16 else { continue }
            let normal = simd_normalize(cross)
            for point in points {
                vertices.append(SCNVector3(CGFloat(point.x), CGFloat(point.y), CGFloat(point.z)))
                normals.append(SCNVector3(CGFloat(normal.x), CGFloat(normal.y), CGFloat(normal.z)))
            }
        }
        let element = SCNGeometryElement(indices: vertices.indices.map { Int32($0) }, primitiveType: .triangles)
        let geometry = SCNGeometry(sources: [SCNGeometrySource(vertices: vertices), SCNGeometrySource(normals: normals)], elements: [element])
        let material = SCNMaterial()
        material.diffuse.contents = color(group.color)
        material.specular.contents = NSColor.darkGray
        if group.glow { material.emission.contents = color(group.color) }
        geometry.materials = [material]
        root.addChildNode(SCNNode(geometry: geometry))
    }
    return root
}
