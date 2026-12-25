import math
from pxr import Usd, UsdGeom, UsdShade, UsdUtils, Sdf, Gf, Vt

stage = Usd.Stage.CreateNew("burger.usdc")
UsdGeom.SetStageUpAxis(stage, UsdGeom.Tokens.y)
UsdGeom.SetStageMetersPerUnit(stage, 1.0)
root = UsdGeom.Xform.Define(stage, "/Burger")
stage.SetDefaultPrim(root.GetPrim())
N = 48

def layer(name, profile, color):
    pts, counts, idx = [], [], []
    for r, y in profile:
        for i in range(N):
            a = 2 * math.pi * i / N
            pts.append(Gf.Vec3f(r * math.cos(a), y, r * math.sin(a)))
    for k in range(len(profile) - 1):
        for i in range(N):
            a, b = k * N + i, k * N + (i + 1) % N
            counts.append(4)
            idx += [a, a + N, b + N, b]
    top = (len(profile) - 1) * N
    counts += [N, N]
    idx += list(range(N)) + [top + i for i in reversed(range(N))]
    m = UsdGeom.Mesh.Define(stage, "/Burger/" + name)
    m.CreatePointsAttr(pts)
    m.CreateFaceVertexCountsAttr(counts)
    m.CreateFaceVertexIndicesAttr(idx)
    m.CreateSubdivisionSchemeAttr("none")
    m.CreateExtentAttr(UsdGeom.PointBased.ComputeExtent(Vt.Vec3fArray(pts)))
    mat = UsdShade.Material.Define(stage, "/Burger/M_" + name)
    s = UsdShade.Shader.Define(stage, "/Burger/M_" + name + "/S")
    s.CreateIdAttr("UsdPreviewSurface")
    s.CreateInput("diffuseColor", Sdf.ValueTypeNames.Color3f).Set(Gf.Vec3f(*color))
    s.CreateInput("roughness", Sdf.ValueTypeNames.Float).Set(0.6)
    mat.CreateSurfaceOutput().ConnectToSource(s.ConnectableAPI(), "surface")
    UsdShade.MaterialBindingAPI.Apply(m.GetPrim()).Bind(mat)

def disc(name, r, y0, y1, color):
    layer(name, [(r * 0.92, y0), (r, y0 + 0.002), (r, y1 - 0.002), (r * 0.92, y1)], color)

disc("BunBottom", 0.058, 0.000, 0.022, (0.62, 0.32, 0.08))
disc("Patty",     0.060, 0.022, 0.040, (0.12, 0.04, 0.02))
disc("Cheese",    0.059, 0.040, 0.044, (0.95, 0.55, 0.02))
disc("Tomato",    0.055, 0.044, 0.052, (0.60, 0.02, 0.01))
disc("Lettuce",   0.060, 0.052, 0.058, (0.10, 0.40, 0.04))
dome = [(0.058 * math.cos(t * math.pi / 20), 0.058 + 0.032 * math.sin(t * math.pi / 20)) for t in range(10)]
layer("BunTop", dome + [(0.008, 0.090)], (0.70, 0.36, 0.08))
stage.Save()
UsdUtils.CreateNewUsdzPackage("burger.usdc", "Sources/burger.usdz")
b = UsdGeom.BBoxCache(0, ["default"]).ComputeWorldBound(root.GetPrim()).ComputeAlignedRange().GetSize()
print("size cm:", [round(v * 100, 1) for v in b])
