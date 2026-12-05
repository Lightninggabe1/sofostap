# Usage: python3 -I tools/merge_props.py <unzipped kit>/Exports/glTF game/assets/props Barrel,Chair_1,...
# Merge each Quaternius glTF into one primitive: texture layer in TEXCOORD_1.x, tint in COLOR_0.
# No textures are written; the game samples one shared texture array.
import json, struct, sys, os, math
src, dst = sys.argv[1], sys.argv[2]
names = sys.argv[3].split(",")
# texture-array layer per material (Fantasy Props MegaKit, then Medieval Village MegaKit); 15 = window glass (glows)
LAYERS = {"MI_Trim_Furniture": 0, "MI_Trim_Metal": 1, "MI_Trim_Metal_Vertex": 1, "MI_Trim_Props": 2, "MI_Trim_Props_Vertex": 2,
          "MI_Trim_Cloth": 3, "MI_Banner": 3, "MI_Page_Empty": 2,
          "MI_WoodTrim": 4, "MI_WoodTrim_Wear": 4, "MI_Plaster": 5, "MI_RockTrim": 6, "MI_Brick": 7, "MI_RedBrick": 7,
          "MI_RoundTiles": 8, "MI_UnevenBrick": 9, "MI_MetalOrnaments": 10, "MI_WindowGlass": 15}
CT = {5126: ('f', 4), 5123: ('H', 2), 5121: ('B', 1), 5125: ('I', 4)}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def qmat(q):
    x, y, z, w = q
    return [[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]
out_info = {}
for name in names:
    d = json.load(open(os.path.join(src, name + ".gltf")))
    bins = {}
    def acc(i):
        a = d['accessors'][i]; bv = d['bufferViews'][a['bufferView']]; uri = d['buffers'][bv['buffer']]['uri']
        if uri not in bins: bins[uri] = open(os.path.join(src, uri), 'rb').read()
        data = bins[uri]; off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        f, s = CT[a['componentType']]; n = NC[a['type']]; st = bv.get('byteStride', s * n)
        norm = {5123: 65535.0, 5121: 255.0}.get(a['componentType']) if a.get('normalized') else None
        res = []
        for k in range(a['count']):
            v = struct.unpack_from('<%d%s' % (n, f), data, off + k * st)
            res.append(tuple(x / norm for x in v) if norm else v)
        return res
    P, N, U, C, L, I = [], [], [], [], [], []
    def walk(ni, M, S):
        node = d['nodes'][ni]
        t = node.get('translation', [0, 0, 0]); r = node.get('rotation', [0, 0, 0, 1]); s = node.get('scale', [1, 1, 1])
        R = qmat(r)
        def xf(p): 
            q = [sum(R[i][j] * p[j] * s[j] for j in range(3)) + t[i] for i in range(3)]
            return M(q)
        def xn(n):
            q = [sum(R[i][j] * n[j] / s[j] for j in range(3)) for i in range(3)]
            return S(q)
        if 'mesh' in node:
            for p in d['meshes'][node['mesh']]['primitives']:
                mname = d['materials'][p['material']]['name']
                layer = LAYERS[mname]
                use_vc = ('Vertex' in mname or 'Banner' in mname or 'Page' in mname)
                base = len(P)
                pos = acc(p['attributes']['POSITION']); nor = acc(p['attributes']['NORMAL']); uv = acc(p['attributes']['TEXCOORD_0'])
                col = acc(p['attributes']['COLOR_0']) if use_vc and 'COLOR_0' in p['attributes'] else None
                for k in range(len(pos)):
                    P.append(xf(pos[k])); nn = xn(nor[k]); ln = math.sqrt(sum(x * x for x in nn)) or 1; N.append([x / ln for x in nn])
                    U.append(uv[k]); L.append((float(layer), 0.0))
                    c = col[k] if col else (1, 1, 1, 1)
                    c = tuple(min(1.0, max(0.0, x) * (3.0 if col else 1.0)) ** (1 / 2.2) for x in c[:3]) + tuple(c[3:])  # stored as sRGB, like instance tints
                    C.append(tuple(c) + (1,) * (4 - len(c)))
                I.extend(base + i[0] for i in acc(p["indices"]))
        for c in node.get('children', []):
            walk(c, xf, xn)
    for root in d['scenes'][d.get('scene', 0)]['nodes']:
        walk(root, lambda q: q, lambda q: q)
    lo = [min(p[i] for p in P) for i in range(3)]; hi = [max(p[i] for p in P) for i in range(3)]
    blob = bytearray(); views = []; accs = []
    def add(arr, fmt, typ, ctype, target, mm=False):
        off = len(blob)
        for v in arr: blob.extend(struct.pack('<' + fmt, *v) if isinstance(v, (tuple, list)) else struct.pack('<' + fmt, v))
        while len(blob) % 4: blob.append(0)
        views.append({"buffer": 0, "byteOffset": off, "byteLength": len(blob) - off, "target": target})
        a = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(arr), "type": typ}
        if mm: a["min"] = lo; a["max"] = hi
        accs.append(a); return len(accs) - 1
    ip = add(P, '3f', 'VEC3', 5126, 34962, True); inn = add(N, '3f', 'VEC3', 5126, 34962)
    iu = add(U, '2f', 'VEC2', 5126, 34962); il = add(L, '2f', 'VEC2', 5126, 34962); ic = add(C, '4f', 'VEC4', 5126, 34962)
    ii = add(I, 'I', 'SCALAR', 5125, 34963)
    g = {"asset": {"version": "2.0", "generator": "merge_props (Quaternius MegaKits, CC0)"},
         "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": name, "mesh": 0}],
         "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": ip, "NORMAL": inn, "TEXCOORD_0": iu, "TEXCOORD_1": il, "COLOR_0": ic}, "indices": ii, "material": 0}]}],
         "materials": [{"name": "prop", "pbrMetallicRoughness": {"metallicFactor": 0.0}}],
         "buffers": [{"uri": name + ".bin", "byteLength": len(blob)}], "bufferViews": views, "accessors": accs}
    import hashlib
    g["asset"]["extras"] = {"bin_md5": hashlib.md5(bytes(blob)).hexdigest()}  # so Godot sees .bin changes
    json.dump(g, open(os.path.join(dst, name + ".gltf"), "w"))
    open(os.path.join(dst, name + ".bin"), "wb").write(blob)
    out_info[name] = (len(I) // 3, [round(x, 2) for x in lo], [round(x, 2) for x in hi])
for k, v in out_info.items(): print(k, v)
