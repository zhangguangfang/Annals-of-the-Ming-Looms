import bpy
import bmesh
import math
import os
from mathutils import Vector


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLEND_PATH = os.path.join(ROOT, "masters", "Fuyue_Yongle_Tailor_Shop.blend")
GLB_PATH = os.path.join(ROOT, "Fuyue_City", "Art", "Model", "Yongle_Tailor_Shop.glb")
TOWN_GLB_PATH = os.path.join(ROOT, "Fuyue_City", "Art", "Model", "Yongle_Tailor_Shop_Town.glb")
PREVIEW_PATH = os.path.join(ROOT, "preview", "Yongle_Tailor_Shop.png")


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in bpy.data.collections:
        if block.name != "Collection":
            bpy.data.collections.remove(block)
    for block in bpy.data.materials:
        bpy.data.materials.remove(block)


def new_collection(name):
    col = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    return col


def link_to(obj, col):
    for owner in list(obj.users_collection):
        owner.objects.unlink(obj)
    col.objects.link(obj)
    return obj


def material(name, color, roughness=0.72, metallic=0.0, emission=None):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission:
        key = "Emission Color" if "Emission Color" in bsdf.inputs else "Emission"
        bsdf.inputs[key].default_value = (*emission[0], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission[1]
    return mat


def add_cube(name, loc, size, mat, col, bevel=0.0):
    sx, sy, sz = (v * 0.5 for v in size)
    x, y, z = loc
    verts = [
        (x - sx, y - sy, z - sz), (x + sx, y - sy, z - sz),
        (x + sx, y + sy, z - sz), (x - sx, y + sy, z - sz),
        (x - sx, y - sy, z + sz), (x + sx, y - sy, z + sz),
        (x + sx, y + sy, z + sz), (x - sx, y + sy, z + sz),
    ]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
             (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    col.objects.link(obj)
    if bevel:
        mod = obj.modifiers.new("Soft cut edges", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        normal = obj.modifiers.new("Corner normals", "WEIGHTED_NORMAL")
        normal.keep_sharp = True
    return obj


def add_cylinder(name, loc, radius, depth, mat, col, vertices=16, rot=(0, 0, 0), radius2=None):
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=radius,
        radius2=radius if radius2 is None else radius2,
        depth=depth,
        location=loc,
        rotation=rot,
    )
    obj = bpy.context.object
    obj.name = name
    link_to(obj, col)
    obj.data.materials.append(mat)
    return obj


def add_sphere(name, loc, scale, mat, col, segments=16, rings=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    link_to(obj, col)
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def add_curve(name, points, radius, mat, col, cyclic=False):
    curve = bpy.data.curves.new(name + "Path", "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 2
    curve.bevel_depth = radius
    curve.bevel_resolution = 2
    spline = curve.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for point, co in zip(spline.points, points):
        point.co = (*co, 1.0)
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, curve)
    col.objects.link(obj)
    curve.materials.append(mat)
    return obj


def beam(name, a, b, width, depth, mat, col, bevel=0.0):
    a, b = Vector(a), Vector(b)
    delta = b - a
    obj = add_cube(name, (0, 0, 0), (width, depth, delta.length), mat, col, bevel)
    obj.location = (a + b) * 0.5
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = delta.to_track_quat("Z", "Y")
    return obj


def add_mesh(name, verts, faces, mat, col, solidify=0.0, bevel=0.0):
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    col.objects.link(obj)
    if solidify:
        mod = obj.modifiers.new("Cloth thickness", "SOLIDIFY")
        mod.thickness = solidify
    if bevel:
        mod = obj.modifiers.new("Soft edges", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    return obj


def add_text(name, body, loc, size, mat, col, font=None, rot=(math.pi / 2, 0, 0), align="CENTER"):
    data = bpy.data.curves.new(name + "Type", "FONT")
    data.body = body
    data.size = size
    data.align_x = align
    data.align_y = "CENTER"
    data.extrude = 0.008
    data.bevel_depth = 0.002
    data.bevel_resolution = 1
    if font:
        try:
            data.font = bpy.data.fonts.load(font, check_existing=True)
        except Exception:
            pass
    obj = bpy.data.objects.new(name, data)
    col.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    data.materials.append(mat)
    return obj


def box_between(name, p0, p1, width, mat, col, bevel=0.0):
    return beam(name, p0, p1, width, width, mat, col, bevel)


def roof_height(x, y, ridge_z=9.96):
    half_x = 5.92
    half_y = 4.72
    t = min(abs(y) / half_y, 1.0)
    end = min(abs(x) / half_x, 1.0)
    rise = 1.78
    return ridge_z - rise * t + 0.30 * (end ** 3.2) * (t ** 1.5)


def build_roof(col, mats):
    half_x, half_y = 5.92, 4.72
    x_count, y_count = 32, 12
    for side, label in [(-1, "Front"), (1, "Back")]:
        verts = []
        faces = []
        for j in range(y_count + 1):
            y = side * half_y * (j / y_count)
            for i in range(x_count + 1):
                x = -half_x + (2 * half_x * i / x_count)
                verts.append((x, y, roof_height(x, y)))
        for j in range(y_count):
            for i in range(x_count):
                a = j * (x_count + 1) + i
                b = a + 1
                c = b + x_count + 1
                d = a + x_count + 1
                faces.append((a, d, c, b) if side < 0 else (a, b, c, d))
        obj = add_mesh("RoofTilePlane_" + label, verts, faces, mats["roof"], col, solidify=0.14)
        obj.modifiers.new("Tile edge normals", "WEIGHTED_NORMAL")

        # Ridges show the handmade rows of overlapping grey-green roof tiles.
        for row, frac in enumerate((0.14, 0.31, 0.49, 0.67, 0.84, 0.98)):
            yy = side * half_y * frac
            pts = [(x, yy, roof_height(x, yy) + 0.035) for x in [(-half_x + 0.08) + i * (2 * (half_x - 0.08) / 28) for i in range(29)]]
            add_curve(f"{label}_TileCourse_{row:02d}", pts, 0.035, mats["roof_edge"], col)
        for seam, x in enumerate([-5.65, -4.25, -2.85, -1.42, 0, 1.42, 2.85, 4.25, 5.65]):
            ys = [side * half_y * i / 12 for i in range(13)]
            pts = [(x, yy, roof_height(x, yy) + 0.045) for yy in ys]
            add_curve(f"{label}_TileSeam_{seam:02d}", pts, 0.022, mats["roof_edge"], col)

        # Raised edge fascia along the front and back eaves.
        pts = [(x, side * half_y, roof_height(x, side * half_y) - 0.025) for x in [-half_x + i * 2 * half_x / 28 for i in range(29)]]
        add_curve(f"{label}_EaveFascia", pts, 0.115, mats["roof_ridge"], col)

    # Eave bars running along both gable ends.
    for side, label in [(-1, "Left"), (1, "Right")]:
        x = side * half_x
        pts = [(x, y, roof_height(x, y) - 0.02) for y in [-half_y + i * 2 * half_y / 20 for i in range(21)]]
        add_curve(label + "_RakeBeam", pts, 0.10, mats["roof_ridge"], col)

    add_cylinder("RidgeCap", (0, 0, 10.03), 0.16, 11.94, mats["roof_ridge"], col, vertices=12, rot=(0, math.pi / 2, 0))
    for x in (-5.86, 5.86):
        add_sphere("RidgeEndGlaze", (x, 0, 10.05), (0.31, 0.24, 0.28), mats["glaze_gold"], col, 12, 8)
        for y in (-4.70, 4.70):
            add_sphere("EaveEndGlaze", (x, y, roof_height(x, y) + 0.10), (0.22, 0.22, 0.19), mats["glaze_gold"], col, 12, 8)


def build_gables(col, mats):
    # Gable end walls close the loft beneath the long roof ridge.
    for x, label in [(-4.31, "Left"), (4.31, "Right")]:
        verts = [(x, -2.92, 7.22), (x, 2.92, 7.22), (x, 0, 8.22)]
        add_mesh(label + "_GableWall", verts, [(0, 1, 2)], mats["plaster"], col, solidify=0.16)
        for side in (-1, 1):
            beam(label + "_GableTrim", (x + side * 0.06, -3.02, 7.20), (x + side * 0.06, 0, 8.25), 0.12, 0.12, mats["timber"], col, 0.02)
            beam(label + "_GableTrim", (x + side * 0.06, 0, 8.25), (x + side * 0.06, 3.02, 7.20), 0.12, 0.12, mats["timber"], col, 0.02)
        add_cylinder(label + "_GableVentFrame", (x + (0.12 if x < 0 else -0.12), 0, 7.62), 0.34, 0.10,
                     mats["timber"], col, 12, rot=(0, math.pi / 2, 0))
        add_cylinder(label + "_GableVent", (x + (0.18 if x < 0 else -0.18), 0, 7.62), 0.22, 0.08,
                     mats["dark"], col, 12, rot=(0, math.pi / 2, 0))
        for yy in (-0.16, 0.0, 0.16):
            beam(label + "_VentLattice", (x + (0.24 if x < 0 else -0.24), yy, 7.39),
                 (x + (0.24 if x < 0 else -0.24), yy, 7.85), 0.035, 0.035, mats["timber_light"], col)


def build_textiles(col, mats):
    # Left-hand hanging silk samples, with tiny woven stripes and tasseled hems.
    rack_y = -4.02
    for x in (-4.48, -3.25):
        add_cylinder("TextileRackPost", (x, rack_y, 1.77), 0.065, 2.7, mats["timber"], col, 10)
    beam("TextileRackTop", (-4.52, rack_y, 3.05), (-3.21, rack_y, 3.05), 0.09, 0.09, mats["timber_light"], col)
    swatches = [(-4.28, mats["silk_red"], 0.52), (-3.88, mats["silk_teal"], 0.56), (-3.48, mats["silk_indigo"], 0.50)]
    for index, (x, mat, width) in enumerate(swatches):
        top, bottom = 2.93, 0.79 + (index % 2) * 0.12
        add_mesh(f"HangingSilk_{index}", [(x-width/2, rack_y-0.10, bottom), (x+width/2, rack_y-0.10, bottom+0.12),
                                          (x+width/2, rack_y-0.10, top), (x-width/2, rack_y-0.10, top)],
                 [(0, 1, 2, 3)], mat, col, solidify=0.035)
        for stripe in (-0.14, 0.14):
            add_cube(f"WovenStripe_{index}", (x+stripe, rack_y-0.125, (bottom+top)/2), (0.035, 0.018, top-bottom-0.06), mats["glaze_gold"], col)
        for tassel in (-1, 0, 1):
            tx = x + tassel * width * 0.28
            add_cylinder("SilkTassel", (tx, rack_y-0.12, bottom-0.11), 0.018, 0.22, mats["glaze_gold"], col, 6)

    # Rolled bolts of silk stacked beside the doorway and on the inner shelf.
    bolt_colors = [mats["silk_red"], mats["silk_teal"], mats["silk_indigo"], mats["silk_cream"]]
    for i, x in enumerate((2.85, 3.47, 4.09)):
        y = -1.68 + (i % 2) * 0.25
        z = 0.88 + (i // 2) * 0.46
        add_cylinder(f"SilkBolt_{i}", (x, y, z), 0.24, 1.18, bolt_colors[i % len(bolt_colors)], col,
                     vertices=16, rot=(0, math.pi / 2, 0))
        add_cylinder(f"SilkBoltCore_{i}", (x, y, z), 0.075, 1.21, mats["wood_end"], col,
                     vertices=12, rot=(0, math.pi / 2, 0))
        for xend in (x - 0.61, x + 0.61):
            add_cylinder("BoltGoldBinding", (xend, y, z), 0.26, 0.035, mats["glaze_gold"], col,
                         vertices=16, rot=(0, math.pi / 2, 0))


def build_storefront(col, mats, font_path):
    z0 = 0.47
    # L-shaped plaster shell keeps the front bay open for a readable shop interior.
    add_cube("RearPlasterWall", (0, 2.98, z0 + 1.77), (8.75, 0.30, 3.54), mats["plaster"], col, 0.04)
    for side in (-1, 1):
        add_cube("SidePlasterWall", (side * 4.28, 0.02, z0 + 1.77), (0.30, 5.9, 3.54), mats["plaster"], col, 0.04)
        add_cube("StoneGroundSkirt", (side * 4.28, 0.02, z0 + 0.38), (0.36, 5.92, 0.58), mats["brick"], col, 0.03)

    # Timber frame and raised threshold.
    for x in (-4.3, -1.72, 1.72, 4.3):
        add_cube("GroundStoryColumn", (x, -2.96, z0 + 1.77), (0.34, 0.34, 3.58), mats["red_lacquer"], col, 0.035)
        add_cube("ColumnStoneFoot", (x, -2.96, z0 + 0.19), (0.52, 0.52, 0.34), mats["stone_light"], col, 0.04)
        add_cube("ColumnCapital", (x, -2.96, z0 + 3.45), (0.55, 0.48, 0.22), mats["timber_light"], col, 0.04)
    add_cube("GroundLintel", (0, -2.97, z0 + 3.55), (8.95, 0.40, 0.36), mats["timber"], col, 0.04)
    add_cube("GroundFloorBand", (0, 0, z0 + 3.73), (9.1, 6.0, 0.30), mats["red_lacquer"], col, 0.03)

    # Open, warm shop interior.
    add_cube("InteriorStoneFloor", (0, 0, z0 + 0.09), (8.2, 5.5, 0.12), mats["stone_floor"], col, 0.02)
    for i in range(6):
        x = -3.4 + i * 1.36
        add_cube("BackWallShelf", (x, 2.70, z0 + 2.62), (1.14, 0.20, 0.13), mats["timber_light"], col, 0.02)
        for j in range(2):
            add_cube("ShelfStackedCloth", (x, 2.52, z0 + 2.20 + j * 0.23), (0.74, 0.32, 0.14),
                     [mats["silk_teal"], mats["silk_red"], mats["silk_cream"]][(i + j) % 3], col, 0.025)
    for x in (-3.1, 3.1):
        add_cube("WallCabinet", (x, 2.50, z0 + 1.42), (1.55, 0.32, 1.22), mats["timber"], col, 0.04)
        add_cube("CabinetInset", (x, 2.31, z0 + 1.47), (1.28, 0.05, 0.88), mats["dark"], col, 0.015)
        for j in range(4):
            add_cube("CabinetFoldedSilk", (x - 0.45 + j * 0.30, 2.26, z0 + 1.48), (0.25, 0.08, 0.52),
                     bolt_colorsafe(mats, j), col, 0.015)

    # Tailor's cutting table.
    add_cube("CuttingTableTop", (-1.72, 0.22, z0 + 1.32), (2.95, 2.18, 0.16), mats["wood_light"], col, 0.05)
    for x in (-2.88, -0.56):
        for y in (-0.55, 0.92):
            add_cube("CuttingTableLeg", (x, y, z0 + 0.68), (0.13, 0.13, 1.22), mats["timber"], col, 0.025)
    add_cube("CuttingMat", (-1.72, 0.22, z0 + 1.415), (1.86, 1.36, 0.035), mats["silk_cream"], col, 0.02)
    for i in range(5):
        add_cube("PatternChalkLine", (-2.38 + i * 0.32, 0.20, z0 + 1.44), (0.025, 1.16, 0.012), mats["glaze_gold"], col)
    add_cube("TailorRuler", (-1.80, -0.26, z0 + 1.49), (1.48, 0.07, 0.025), mats["wood_end"], col)
    # A pair of oversized tailoring shears, recognizable in the open front bay.
    for xx in (-0.04, 0.47):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.20, minor_radius=0.045, major_segments=20, minor_segments=8,
                                         location=(xx, -0.56, z0 + 1.47), rotation=(math.pi / 2, 0, 0))
        ring = bpy.context.object
        ring.name = "TailorShearHandle"
        link_to(ring, col)
        ring.data.materials.append(mats["iron"])
        for poly in ring.data.polygons:
            poly.use_smooth = True
    beam("ShearsBladeA", (0.20, -0.55, z0 + 1.46), (0.95, -0.55, z0 + 2.20), 0.045, 0.04, mats["iron"], col)
    beam("ShearsBladeB", (0.20, -0.56, z0 + 1.46), (0.78, -0.56, z0 + 0.98), 0.045, 0.04, mats["iron"], col)

    # Counter is a low front island so the interior remains visible from the street.
    add_cube("TailorCounter", (0.52, -1.76, z0 + 0.67), (4.55, 0.82, 1.25), mats["timber"], col, 0.06)
    add_cube("TailorCounterInlay", (0.52, -2.19, z0 + 0.82), (4.18, 0.045, 0.45), mats["wood_light"], col, 0.015)
    add_cube("CounterStoneTop", (0.52, -1.76, z0 + 1.33), (4.82, 1.00, 0.13), mats["wood_light"], col, 0.035)
    for i, x in enumerate((-1.20, -0.32, 0.58, 1.52, 2.18)):
        add_cylinder("ThreadSpool", (x, -1.78, z0 + 1.59), 0.16, 0.39, bolt_colorsafe(mats, i), col, 12)
        add_cylinder("SpoolCore", (x, -1.78, z0 + 1.59), 0.047, 0.42, mats["wood_end"], col, 10)
        for dz in (-0.16, 0.16):
            add_cylinder("SpoolWoodFlange", (x, -1.78, z0 + 1.59 + dz), 0.19, 0.035, mats["wood_light"], col, 12)

    # Display mannequin with a vermilion robe and a carved wooden stand.
    mannequin_x, mannequin_y = -3.24, -1.40
    add_cylinder("DressFormStand", (mannequin_x, mannequin_y, z0 + 0.58), 0.13, 0.98, mats["timber"], col, 10)
    add_cube("DressFormBase", (mannequin_x, mannequin_y, z0 + 0.12), (0.74, 0.54, 0.14), mats["wood_light"], col, 0.05)
    add_sphere("RobeTorso", (mannequin_x, mannequin_y, z0 + 1.72), (0.54, 0.34, 0.78), mats["silk_red"], col, 16, 10)
    add_cube("RobeSkirt", (mannequin_x, mannequin_y, z0 + 0.96), (1.16, 0.50, 0.67), mats["silk_red"], col, 0.13)
    add_cube("RobeCollar", (mannequin_x, mannequin_y - 0.30, z0 + 2.23), (0.58, 0.10, 0.14), mats["silk_cream"], col, 0.03)
    for side in (-1, 1):
        beam("RobeSleeve", (mannequin_x + side * 0.32, mannequin_y, z0 + 2.03),
             (mannequin_x + side * 0.72, mannequin_y - 0.02, z0 + 1.49), 0.23, 0.22, mats["silk_red"], col, 0.03)
    for dx in (-0.27, 0.27):
        add_cube("RobeGoldEmbroidery", (mannequin_x + dx, mannequin_y - 0.264, z0 + 1.05), (0.035, 0.012, 0.46), mats["glaze_gold"], col)

    # Upper timber floor, front balcony and openwork rails.
    add_cube("UpperFloorDeck", (0, 0, z0 + 3.78), (9.05, 6.06, 0.32), mats["timber"], col, 0.035)
    add_cube("BalconyDeck", (0, -3.52, z0 + 3.96), (8.78, 1.42, 0.22), mats["wood_light"], col, 0.035)
    rail_y = -4.16
    add_cube("BalconyRailTop", (0, rail_y, z0 + 4.92), (8.78, 0.17, 0.15), mats["red_lacquer"], col, 0.035)
    add_cube("BalconyRailBottom", (0, rail_y, z0 + 4.30), (8.78, 0.14, 0.12), mats["red_lacquer"], col, 0.025)
    for i in range(15):
        x = -4.12 + i * 0.588
        add_cube("BalconyBaluster", (x, rail_y, z0 + 4.62), (0.09, 0.10, 0.58), mats["timber"], col, 0.02)
        add_sphere("BalusterPearl", (x, rail_y, z0 + 4.63), (0.085, 0.085, 0.085), mats["glaze_gold"], col, 8, 6)
    for x in (-4.14, 4.14):
        add_cube("BalconyCornerPost", (x, rail_y, z0 + 4.66), (0.20, 0.22, 1.05), mats["red_lacquer"], col, 0.025)

    # Upper storey enclosure.
    add_cube("UpperRearWall", (0, 2.92, z0 + 5.32), (8.72, 0.28, 2.78), mats["plaster"], col, 0.04)
    for side in (-1, 1):
        add_cube("UpperSideWall", (side * 4.27, 0.0, z0 + 5.32), (0.28, 5.85, 2.78), mats["plaster"], col, 0.04)
    for x in (-4.22, -2.1, 0, 2.1, 4.22):
        add_cube("UpperFacadeColumn", (x, -2.96, z0 + 5.33), (0.23, 0.26, 2.74), mats["red_lacquer"], col, 0.025)
    add_cube("UpperWindowBand", (0, -2.96, z0 + 6.70), (8.85, 0.36, 0.24), mats["timber"], col, 0.03)
    add_cube("UpperEaveBeam", (0, -2.98, z0 + 7.05), (9.22, 0.46, 0.24), mats["red_lacquer"], col, 0.03)

    # Three warm lattice windows on the upper floor.
    for wi, cx in enumerate((-2.45, 0.0, 2.45)):
        wy, wz = -3.125, z0 + 5.74
        ww, wh = 1.54, 1.62
        add_cube(f"UpperWindowDark_{wi}", (cx, wy, wz), (ww, 0.045, wh), mats["window_dark"], col)
        add_cube(f"UpperWindowFrameTop_{wi}", (cx, wy - 0.04, wz + wh/2), (ww + 0.22, 0.13, 0.13), mats["timber_light"], col, 0.02)
        add_cube(f"UpperWindowFrameBottom_{wi}", (cx, wy - 0.04, wz - wh/2), (ww + 0.22, 0.13, 0.13), mats["timber_light"], col, 0.02)
        for xx in (-ww/2, ww/2):
            add_cube(f"UpperWindowJamb_{wi}", (cx + xx, wy - 0.04, wz), (0.13, 0.13, wh + 0.12), mats["timber_light"], col, 0.02)
        for j in range(1, 6):
            xx = cx - ww/2 + ww * j / 6
            add_cube(f"WindowLatticeV_{wi}", (xx, wy - 0.085, wz), (0.045, 0.07, wh), mats["red_lacquer"], col, 0.01)
        for j in range(1, 5):
            zz = wz - wh/2 + wh * j / 5
            add_cube(f"WindowLatticeH_{wi}", (cx, wy - 0.09, zz), (ww, 0.06, 0.045), mats["red_lacquer"], col, 0.01)
        add_cube(f"WindowLedge_{wi}", (cx, -3.33, wz - wh/2 - 0.12), (ww + 0.38, 0.42, 0.12), mats["wood_light"], col, 0.025)
        # Small cloud-shaped bracket supports beneath each sill.
        for side in (-1, 1):
            beam(f"WindowSillBracket_{wi}", (cx + side * 0.55, -3.22, wz - wh/2 - 0.14),
                 (cx + side * 0.55, -3.06, wz - wh/2 - 0.43), 0.11, 0.10, mats["timber"], col, 0.02)

    # A narrow decorative lattice shutter along the right upper bay.
    add_cube("SidePanel", (3.75, -3.09, z0 + 5.72), (0.68, 0.08, 1.48), mats["dark"], col, 0.015)
    for i in range(5):
        xx = 3.48 + i * 0.135
        add_cube("SidePanelLattice", (xx, -3.15, z0 + 5.72), (0.045, 0.06, 1.40), mats["glaze_gold"], col, 0.008)

    # Carved fascia bands and simple floral medallions.
    add_cube("CarvedUpperFascia", (0, -3.18, z0 + 7.25), (8.95, 0.18, 0.18), mats["wood_light"], col, 0.025)
    for x in (-3.55, -1.80, 0.0, 1.80, 3.55):
        add_sphere("FasciaMedallion", (x, -3.29, z0 + 7.25), (0.11, 0.045, 0.11), mats["glaze_gold"], col, 12, 8)

    # Small bracket sets carry the projecting eave above the upper columns.
    for x in (-4.05, -2.05, 0.0, 2.05, 4.05):
        add_cube("DougongBlock", (x, -3.16, 7.68), (0.52, 0.40, 0.16), mats["timber_light"], col, 0.025)
        beam("DougongArm", (x, -3.27, 7.60), (x, -4.08, 7.66), 0.16, 0.16, mats["red_lacquer"], col, 0.018)
        beam("DougongCrossArm", (x - 0.38, -3.23, 7.69), (x + 0.38, -3.23, 7.69), 0.16, 0.15, mats["timber_light"], col, 0.018)


def bolt_colorsafe(mats, index):
    keys = ("silk_teal", "silk_red", "silk_cream", "silk_indigo")
    return mats[keys[index % len(keys)]]


def build_awning_signs_lanterns(col, mats, font_path):
    # Alternating silk panels slope toward the lane, ending in an embroidered scallop edge.
    x_edges = [-4.18 + i * 1.19 for i in range(8)]
    for i in range(7):
        x0, x1 = x_edges[i], x_edges[i + 1]
        verts = [(x0, -2.96, 3.42), (x1, -2.96, 3.42), (x1, -4.78, 2.82), (x0, -4.78, 2.82)]
        add_mesh(f"AwningSilkPanel_{i}", verts, [(0, 1, 2, 3)], mats["silk_teal"] if i % 2 == 0 else mats["silk_cream"], col, solidify=0.055)
    beam("AwningWallRail", (-4.26, -2.97, 3.44), (4.26, -2.97, 3.44), 0.13, 0.13, mats["timber"], col)
    beam("AwningFrontRod", (-4.23, -4.78, 2.82), (4.23, -4.78, 2.82), 0.12, 0.12, mats["timber_light"], col)
    for i in range(8):
        x = -4.0 + i * 1.14
        beam("AwningTie", (x, -2.98, 3.38), (x, -4.76, 2.82), 0.055, 0.055, mats["timber"], col)
        # Individual hanging scallops make the canvas edge look sewn, not rigid.
        panel_mat = mats["silk_teal"] if i % 2 == 0 else mats["silk_cream"]
        add_mesh("AwningValance", [(x - 0.48, -4.80, 2.82), (x + 0.48, -4.80, 2.82),
                                    (x + 0.40, -4.80, 2.52), (x - 0.40, -4.80, 2.52)],
                 [(0, 1, 2, 3)], panel_mat, col, solidify=0.04)
        add_curve("ValanceHem", [(x - 0.39, -4.83, 2.54), (x, -4.83, 2.48), (x + 0.39, -4.83, 2.54)],
                  0.022, mats["glaze_gold"], col)

    # Main dark lacquer plaque, framed in warm carved timber.
    add_cube("ShopSignBack", (0, -3.55, 3.82), (3.62, 0.24, 0.78), mats["timber"], col, 0.07)
    add_cube("ShopSignFace", (0, -3.695, 3.82), (3.25, 0.075, 0.56), mats["dark_red"], col, 0.035)
    add_cube("ShopSignInlayTop", (0, -3.745, 4.04), (3.05, 0.025, 0.026), mats["glaze_gold"], col)
    add_cube("ShopSignInlayBottom", (0, -3.745, 3.60), (3.05, 0.025, 0.026), mats["glaze_gold"], col)
    for x in (-1.51, 1.51):
        add_cube("ShopSignInlaySide", (x, -3.745, 3.82), (0.026, 0.025, 0.44), mats["glaze_gold"], col)
    add_text("ShopName_永樂裁縫", "永樂裁縫", (0, -3.755, 3.82), 0.39, mats["glaze_gold"], col, font_path)
    for x in (-1.28, 1.28):
        add_cylinder("SignSuspension", (x, -3.55, 4.29), 0.035, 0.18, mats["glaze_gold"], col, 10)

    # Street banner and hanging lanterns.
    add_cylinder("BannerPole", (4.80, -3.52, 3.04), 0.07, 4.80, mats["timber"], col, 10)
    add_cylinder("BannerCrossBar", (4.31, -3.52, 4.50), 0.045, 1.10, mats["wood_light"], col, 10, rot=(0, math.pi / 2, 0))
    add_mesh("TailorBanner", [(3.81, -3.57, 4.42), (4.81, -3.57, 4.42), (4.73, -3.57, 2.84), (3.89, -3.57, 2.75)],
             [(0, 1, 2, 3)], mats["silk_red"], col, solidify=0.055)
    add_cube("BannerGoldHem", (4.30, -3.61, 2.91), (0.86, 0.035, 0.075), mats["glaze_gold"], col)
    add_text("BannerCharacter", "裁", (4.31, -3.615, 3.65), 0.61, mats["glaze_gold"], col, font_path)
    for x in (-3.98, 3.98):
        add_cylinder("LanternTopCap", (x, -4.70, 2.76), 0.23, 0.11, mats["timber"], col, 12)
        add_sphere("LanternBody", (x, -4.70, 2.45), (0.19, 0.19, 0.28), mats["lantern_glow"], col, 16, 10)
        add_cylinder("LanternLowerCap", (x, -4.70, 2.15), 0.18, 0.09, mats["timber"], col, 12)
        add_cylinder("LanternTassel", (x, -4.70, 1.99), 0.025, 0.25, mats["glaze_gold"], col, 6)


def build_base(col, mats):
    # 11.4 m square stone platform centered in one 14 m city grid cell.
    add_cube("ShopStonePlinth", (0, 0, 0.19), (11.4, 11.4, 0.38), mats["stone"], col, 0.08)
    add_cube("PlinthPaleInlay", (0, 0, 0.414), (10.92, 10.92, 0.075), mats["stone_light"], col, 0.035)
    add_cube("PlinthTop", (0, 0, 0.475), (10.58, 10.58, 0.09), mats["stone_floor"], col, 0.025)
    # Raised border stones and fine joints make the footprint legible in an isometric game view.
    for i in range(11):
        x = -4.8 + i * 0.96
        for y in (-5.22, 5.22):
            add_cube("BorderStoneJoint", (x, y, 0.472), (0.018, 0.10, 0.025), mats["stone"], col)
    for i in range(11):
        y = -4.8 + i * 0.96
        for x in (-5.22, 5.22):
            add_cube("BorderStoneJoint", (x, y, 0.472), (0.10, 0.018, 0.025), mats["stone"], col)
    # Three broad entrance steps on the street-facing (-Y) side.
    for i in range(3):
        depth = 0.38
        add_cube(f"EntryStep_{i}", (0, -5.74 - i * 0.35, 0.31 - i * 0.09), (3.1, depth, 0.22 - i * 0.035), mats["stone_light"], col, 0.035)
    for x in (-4.7, 4.7):
        add_cube("CornerPavingStone", (x, -5.12, 0.55), (0.64, 0.50, 0.12), mats["stone_light"], col, 0.025)


def setup_scene(asset_col, studio_col, mats):
    scene = bpy.context.scene
    # Presentation-only floor. It is excluded from the game export.
    add_cube("PresentationGround", (0, 0, -0.17), (16.5, 16.5, 0.16), mats["ground"], studio_col, 0.03)
    for i in range(8):
        offset = -7.0 + i * 2.0
        add_cube("GroundPavingJoint", (offset, 0, -0.081), (0.012, 15.0, 0.006), mats["ground_joint"], studio_col)
        add_cube("GroundPavingJoint", (0, offset, -0.081), (15.0, 0.012, 0.006), mats["ground_joint"], studio_col)

    world = bpy.data.worlds.new("Warm studio world") if not bpy.data.worlds else bpy.data.worlds[0]
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.23, 0.28, 0.30, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.34

    def area_light(name, loc, energy, size, color):
        data = bpy.data.lights.new(name, "AREA")
        data.energy = energy
        data.shape = "DISK"
        data.size = size
        data.color = color
        obj = bpy.data.objects.new(name, data)
        studio_col.objects.link(obj)
        obj.location = loc
        obj.rotation_euler = (Vector((0, 0, 4.4)) - obj.location).to_track_quat("-Z", "Y").to_euler()
        return obj

    area_light("Key softbox", (-10, -14, 18), 2100, 10, (1.0, 0.82, 0.63))
    area_light("Street fill", (12, -7, 10), 1250, 8, (0.66, 0.82, 1.0))
    area_light("Roof rim", (2, 8, 16), 2400, 9, (1.0, 0.91, 0.72))

    interior_data = bpy.data.lights.new("Warm shop interior", "POINT")
    interior_data.energy = 620
    interior_data.color = (1.0, 0.58, 0.29)
    interior_data.shadow_soft_size = 2.3
    interior = bpy.data.objects.new("Warm shop interior", interior_data)
    studio_col.objects.link(interior)
    interior.location = (0.0, -0.15, 1.70)

    cam_data = bpy.data.cameras.new("Shop hero camera")
    cam = bpy.data.objects.new("Shop hero camera", cam_data)
    studio_col.objects.link(cam)
    cam.location = (10.0, -14.0, 9.2)
    cam.rotation_euler = (Vector((0, -0.05, 2.56)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 12.8
    scene.camera = cam

    engines = [item.identifier for item in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = next((engine for engine in engines if "EEVEE" in engine), engines[0])
    if hasattr(scene, "eevee"):
        scene.eevee.taa_render_samples = 96
    scene.render.resolution_x = 1400
    scene.render.resolution_y = 1400
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    scene.render.filepath = PREVIEW_PATH
    scene.render.image_settings.color_depth = "8"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.resolution_percentage = 100

    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = PREVIEW_PATH
    scene.camera.data.lens = 50
    # Keep the studio collection visually present in the master but separate in the outliner.
    studio_col.hide_select = True
    return cam


def make_town_lod(asset_col):
    """Create one merged, decimated town mesh while keeping the editable model intact."""
    town_col = new_collection("Yongle Tailor Shop | Town LOD <= 10k tris")
    town_col["triangle_limit"] = 10000
    depsgraph = bpy.context.evaluated_depsgraph_get()
    lod_objects = []
    for source in list(asset_col.objects):
        if source.type == "EMPTY":
            continue
        evaluated = source.evaluated_get(depsgraph)
        source_mesh = evaluated.to_mesh()
        if source_mesh is None or not source_mesh.polygons:
            evaluated.to_mesh_clear()
            continue
        mesh = source_mesh.copy()
        world_matrix = source.matrix_world.copy()
        for vertex in mesh.vertices:
            vertex.co = world_matrix @ vertex.co
        mesh.update()
        evaluated.to_mesh_clear()
        obj = bpy.data.objects.new("TownPart_" + source.name, mesh)
        town_col.objects.link(obj)
        lod_objects.append(obj)

    bpy.ops.object.select_all(action="DESELECT")
    for obj in lod_objects:
        obj.select_set(True)
    active = lod_objects[0]
    bpy.context.view_layer.objects.active = active
    bpy.ops.object.join()
    active.name = "Yongle_Tailor_Shop_TownLOD"
    active.data.name = "Yongle_Tailor_Shop_TownLODMesh"

    decimate = active.modifiers.new("Town LOD triangle budget", "DECIMATE")
    decimate.decimate_type = "COLLAPSE"
    decimate.ratio = 0.24
    triangle_count = 0
    for _ in range(32):
        bpy.context.view_layer.update()
        evaluated = active.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = evaluated.to_mesh()
        mesh.calc_loop_triangles()
        triangle_count = len(mesh.loop_triangles)
        evaluated.to_mesh_clear()
        if triangle_count <= 9800:
            break
        decimate.ratio *= 0.84
    bpy.ops.object.modifier_apply(modifier=decimate.name)
    if active.data.validate(verbose=True, clean_customdata=True):
        print("Town LOD invalid mesh data cleaned")
    bm = bmesh.new()
    bm.from_mesh(active.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(active.data)
    bm.free()
    active.data.calc_loop_triangles()
    triangle_count = len(active.data.loop_triangles)
    active["lod"] = "town"
    active["triangle_count"] = triangle_count
    active["front_direction_gltf"] = "+Z"
    active["footprint_max_m"] = 6.3
    if triangle_count > 10000:
        raise RuntimeError(f"Town LOD exceeds triangle budget: {triangle_count}")
    return town_col, active, triangle_count


def export_glb(filepath, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.hide_set(False)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_cameras=False,
        export_lights=False,
        export_materials="EXPORT",
    )


def main():
    clear_scene()
    os.makedirs(os.path.dirname(BLEND_PATH), exist_ok=True)
    os.makedirs(os.path.dirname(GLB_PATH), exist_ok=True)
    os.makedirs(os.path.dirname(TOWN_GLB_PATH), exist_ok=True)
    os.makedirs(os.path.dirname(PREVIEW_PATH), exist_ok=True)

    asset_col = new_collection("Fuyue | Yongle Tailor Shop")
    studio_col = new_collection("Preview studio | excluded from export")

    mats = {
        "stone": material("Blue grey foundation stone", (0.28, 0.34, 0.35), 0.88),
        "stone_light": material("Pale cut granite", (0.58, 0.56, 0.48), 0.86),
        "stone_floor": material("Warm grey flagstone", (0.42, 0.42, 0.36), 0.91),
        "brick": material("Foundation brick", (0.35, 0.24, 0.18), 0.91),
        "plaster": material("Warm lime plaster", (0.75, 0.68, 0.53), 0.9),
        "timber": material("Aged dark timber", (0.18, 0.075, 0.039), 0.73),
        "timber_light": material("Carved honey timber", (0.37, 0.20, 0.095), 0.72),
        "wood_light": material("Waxed chestnut wood", (0.48, 0.30, 0.16), 0.66),
        "wood_end": material("Wood end grain", (0.26, 0.15, 0.09), 0.85),
        "red_lacquer": material("Vermilion lacquer", (0.43, 0.075, 0.052), 0.43, 0.05),
        "dark_red": material("Deep red sign lacquer", (0.23, 0.035, 0.026), 0.44),
        "dark": material("Ink black brown", (0.065, 0.045, 0.035), 0.88),
        "roof": material("Muted celadon roof tiles", (0.18, 0.27, 0.28), 0.83),
        "roof_edge": material("Glazed tile relief", (0.28, 0.38, 0.38), 0.72),
        "roof_ridge": material("Ridge tile dark jade", (0.14, 0.21, 0.22), 0.75),
        "glaze_gold": material("Aged brass glaze", (0.69, 0.42, 0.16), 0.42, 0.32),
        "silk_red": material("Crimson silk", (0.59, 0.095, 0.07), 0.73),
        "silk_teal": material("Blue green silk", (0.12, 0.36, 0.36), 0.78),
        "silk_indigo": material("Indigo silk", (0.14, 0.19, 0.36), 0.79),
        "silk_cream": material("Unbleached silk", (0.85, 0.74, 0.55), 0.83),
        "window_dark": material("Lattice shadow", (0.12, 0.14, 0.13), 0.91),
        "iron": material("Forged iron scissors", (0.34, 0.38, 0.36), 0.31, 0.72),
        "lantern_glow": material("Warm lantern silk", (0.98, 0.39, 0.095), 0.55, emission=((1.0, 0.18, 0.025), 0.28)),
        "ground": material("Preview ground", (0.30, 0.32, 0.29), 0.92),
        "ground_joint": material("Ground joint", (0.20, 0.23, 0.21), 0.92),
    }

    font_path = "C:/Windows/Fonts/simhei.ttf"
    if not os.path.exists(font_path):
        font_path = None

    root = bpy.data.objects.new("Fuyue_Yongle_Tailor_Shop", None)
    asset_col.objects.link(root)
    root.empty_display_type = "PLAIN_AXES"
    root.empty_display_size = 0.65
    root["building_name"] = "明代永乐裁缝铺"
    root["dynasty"] = "Ming Yongle, 1403–1424"
    root["grid_footprint"] = "1 x 1 cell"
    root["grid_cell_m"] = 7.0
    root["plinth_footprint_m"] = 5.7
    root["approx_height_m"] = 5.165
    root["grid_placement_scale"] = 1.0
    root["front_direction_gltf"] = "+Z"
    root["front_direction_blender"] = "-Y"

    build_base(asset_col, mats)
    build_storefront(asset_col, mats, font_path)
    build_awning_signs_lanterns(asset_col, mats, font_path)
    build_textiles(asset_col, mats)
    build_gables(asset_col, mats)
    build_roof(asset_col, mats)

    # Parent every model part to a single root for clean placement in game engines.
    for obj in list(asset_col.objects):
        if obj is not root:
            obj.parent = root
    # Bake the v1.1 half-scale building into the asset so both footprint and height match the 7 m grid.
    root.scale = (0.5, 0.5, 0.5)

    setup_scene(asset_col, studio_col, mats)
    bpy.context.view_layer.update()
    town_col, town_obj, town_tris = make_town_lod(asset_col)
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    bpy.context.view_layer.objects.active = root

    # Pack fonts and any other external data into the native master file.
    bpy.ops.file.pack_all()
    # Export the scaled detailed model and required town LOD.
    export_glb(GLB_PATH, list(asset_col.objects))
    town_col.hide_viewport = False
    town_col.hide_render = False
    export_glb(TOWN_GLB_PATH, [town_obj])
    town_col.hide_viewport = True
    town_col.hide_render = True
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)

    bpy.context.scene.render.filepath = PREVIEW_PATH
    bpy.ops.render.render(write_still=True)
    print("Created:", BLEND_PATH)
    print("Created:", GLB_PATH)
    print("Created:", TOWN_GLB_PATH, "triangles:", town_tris)
    print("Created:", PREVIEW_PATH)
    print("Asset objects:", len(asset_col.objects))


if __name__ == "__main__":
    main()
