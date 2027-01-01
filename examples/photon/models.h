// Reads 3D models with Assimp and poses their skeletons, for models.bm.
// Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
//
// A model becomes one list of corners and one of triangles. Every corner follows one or more bones; parts without a
// skeleton follow the node they hang on, so everything can move the same way. Heights: Photon has z up, models y up.
//
// pmSkin, pmFill and pmRefit do what shaders/skin.glsl, fill.glsl and refit.glsl do, on the processor.
#pragma once

#include <assimp/Importer.hpp>
#include <assimp/postprocess.h>
#include <assimp/scene.h>

#define STB_IMAGE_STATIC
#define STB_IMAGE_IMPLEMENTATION
#include <stb/stb_image.h>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <map>
#include <memory>
#include <string>
#include <vector>

namespace photon {

struct Corner { // as in skin.glsl
    float pos[3];
    uint32_t first; // where its bones start in the list of influences
    float normal[3];
    uint32_t count; // how many it follows
};
struct Influence {
    uint32_t bone;
    float weight;
};
struct Skinned {
    float pos[3], pad0, normal[3], pad1;
};
struct Triangle {
    int32_t corner[3];
    int32_t material;
    float smooth = 1; // 3 if its corners have places on pictures
};
struct Material {
    float r = .8f, g = .8f, b = .8f, rough = .7f, metal = 0, er = 0, eg = 0, eb = 0;
    std::string name;
};
struct Thing { // phThingType in photon.bi
    float a[3], mat, b[3], kind, c[3], smooth, n[3][4];
};
struct Node { // phNodeType
    float lo[3], first, hi[3], count;
};

struct Bone {
    int node;
    aiMatrix4x4 offset;
};
struct Part { // one node of the skeleton, parents first
    const aiNode *node;
    int parent;
};
struct Clip {
    std::string name;
    double ticks = 1, rate = 25;
    std::vector<const aiNodeAnim *> of; // for each part, or null
};

struct Model {
    Assimp::Importer importer;
    const aiScene *scene = nullptr;
    std::vector<Corner> corners;
    std::vector<float> colors; // for each corner, 1 + red, green and blue as one number, 0 for none, or its place on pictures
    std::vector<Influence> influences;
    std::vector<Triangle> triangles;
    std::vector<Material> materials;
    std::vector<Bone> bones;
    std::vector<Part> parts;
    std::vector<Clip> clips;
    bool zUp = false;
    float unit = 1; // metres
    float low = 0, tall = 0;
};

inline std::vector<std::unique_ptr<Model>> &models() {
    static std::vector<std::unique_ptr<Model>> all;
    return all;
}
inline std::string &error() {
    static std::string text;
    return text;
}
inline Model *get(int32_t id) {
    return id >= 1 && id <= (int32_t)models().size() ? models()[id - 1].get() : nullptr;
}

inline float toScreen(float v) { return std::pow(std::max(v, 0.f), 1 / 2.2f); }
inline float toLinear(float v) { return std::pow(std::max(v, 0.f), 2.2f); }

// A material's picture, with colours as they are in the file
struct ColorMap {
    int w = 0, h = 0;
    std::vector<uint8_t> px;
    // the mean colour of a small square around a place
    aiColor3D at(float u, float v, int reach) const {
        int x = (int)std::floor((u - std::floor(u)) * w), y = (int)std::floor((v - std::floor(v)) * h);
        float s[3] = {0, 0, 0};
        int n = 0;
        for (int j = -reach; j <= reach; j++)
            for (int i = -reach; i <= reach; i++, n++) {
                const uint8_t *p = &px[(size_t)(((y + j) % h + h) % h) * w * 4 + (size_t)(((x + i) % w + w) % w) * 4];
                for (int k = 0; k < 3; k++)
                    s[k] += toLinear(p[k] / 255.f);
            }
        return aiColor3D(s[0] / n, s[1] / n, s[2] / n);
    }
};

inline ColorMap loadPicture(const Model &m, const aiMaterial *mat, std::initializer_list<aiTextureType> types, const std::string &folder) {
    ColorMap out;
    for (aiTextureType type : types) {
        aiString path;
        if (mat->GetTexture(type, 0, &path) != aiReturn_SUCCESS)
            continue;
        int n = 0;
        stbi_uc *data = nullptr;
        if (const aiTexture *t = m.scene->GetEmbeddedTexture(path.C_Str())) {
            if (t->mHeight == 0)
                data = stbi_load_from_memory((const stbi_uc *)t->pcData, (int)t->mWidth, &out.w, &out.h, &n, 4);
        } else {
            std::string file = path.C_Str();
            std::replace(file.begin(), file.end(), '\\', '/');
            data = stbi_load((folder + file).c_str(), &out.w, &out.h, &n, 4);
            if (!data) // often written with a folder from another computer
                data = stbi_load((folder + file.substr(file.find_last_of('/') + 1)).c_str(), &out.w, &out.h, &n, 4);
        }
        if (data) {
            out.px.assign(data, data + (size_t)out.w * out.h * 4);
            stbi_image_free(data);
            return out;
        }
    }
    return out;
}

inline void addParts(Model &m, const aiNode *node, int parent) {
    int me = (int)m.parts.size();
    m.parts.push_back({node, parent});
    for (unsigned i = 0; i < node->mNumChildren; i++)
        addParts(m, node->mChildren[i], me);
}

inline int findPart(const Model &m, const aiString &name) {
    for (size_t i = 0; i < m.parts.size(); i++)
        if (m.parts[i].node->mName == name)
            return (int)i;
    return -1;
}

inline void readMaterials(Model &m, const std::string &folder, std::vector<ColorMap> &pictures) {
    for (unsigned i = 0; i < m.scene->mNumMaterials; i++) {
        const aiMaterial *a = m.scene->mMaterials[i];
        Material out;
        out.name = a->GetName().C_Str();
        aiColor4D c(.8f, .8f, .8f, 1);
        bool pbr = a->Get(AI_MATKEY_BASE_COLOR, c) == aiReturn_SUCCESS;
        if (!pbr)
            a->Get(AI_MATKEY_COLOR_DIFFUSE, c);
        ColorMap picture = loadPicture(m, a, {aiTextureType_BASE_COLOR, aiTextureType_DIFFUSE}, folder);
        if (!picture.px.empty() && !pbr && c.r + c.g + c.b < .01f)
            c = aiColor4D(1, 1, 1, 1); // black under a picture means the picture alone
        if (picture.px.empty() && c.r + c.g + c.b < .01f && a->GetTextureCount(aiTextureType_DIFFUSE) + a->GetTextureCount(aiTextureType_BASE_COLOR) > 0)
            c = aiColor4D(.6f, .6f, .6f, 1); // the picture is missing
        out.r = toScreen(c.r), out.g = toScreen(c.g), out.b = toScreen(c.b);
        float v;
        if (a->Get(AI_MATKEY_ROUGHNESS_FACTOR, v) == aiReturn_SUCCESS)
            out.rough = v;
        else if (a->Get(AI_MATKEY_SHININESS, v) == aiReturn_SUCCESS && v > 0)
            out.rough = std::clamp(std::sqrt(2 / (v + 2)), .15f, .9f);
        if (a->Get(AI_MATKEY_METALLIC_FACTOR, v) == aiReturn_SUCCESS)
            out.metal = v;
        ColorMap surface = loadPicture(m, a, {aiTextureType_GLTF_METALLIC_ROUGHNESS, aiTextureType_METALNESS}, folder);
        if (!surface.px.empty()) {
            // its mean, as there is one number for the whole material
            double rough = 0, metal = 0, n = (double)surface.px.size() / 4;
            for (size_t p = 0; p < surface.px.size(); p += 4)
                rough += surface.px[p + 1], metal += surface.px[p + 2];
            out.rough *= (float)(rough / n / 255), out.metal *= (float)(metal / n / 255);
        }
        out.rough = std::clamp(out.rough, .02f, 1.f), out.metal = std::clamp(out.metal, 0.f, 1.f);
        aiColor3D e(0, 0, 0);
        a->Get(AI_MATKEY_COLOR_EMISSIVE, e);
        if (a->GetTextureCount(aiTextureType_EMISSIVE) == 0)
            out.er = e.r, out.eg = e.g, out.eb = e.b;
        m.materials.push_back(out);
        pictures.push_back(std::move(picture));
    }
}

// A place on pictures as phMap of photon.bm writes it: up to 65 to the right and up, in one number
inline float place(float u, float v) {
    const auto whole = [](float x) { return (uint32_t)std::lround(std::clamp(x, 0.f, 65.f) * 1000); };
    uint32_t n = whole(v) * 65536u + whole(u);
    n += n < 0x7F000000u ? 0x00800000u : 0x01800000u;
    float f;
    std::memcpy(&f, &n, 4);
    return f;
}

inline void addMesh(Model &m, const aiMesh *mesh, int part, const std::vector<ColorMap> &pictures) {
    if (!(mesh->mPrimitiveTypes & aiPrimitiveType_TRIANGLE))
        return;
    const int32_t base = (int32_t)m.corners.size();
    std::vector<std::vector<Influence>> follows(mesh->mNumVertices);
    for (unsigned b = 0; b < mesh->mNumBones; b++) {
        const aiBone *bone = mesh->mBones[b];
        int node = findPart(m, bone->mName);
        if (node < 0)
            continue;
        m.bones.push_back({node, bone->mOffsetMatrix});
        for (unsigned w = 0; w < bone->mNumWeights; w++)
            if (bone->mWeights[w].mWeight > 0 && bone->mWeights[w].mVertexId < mesh->mNumVertices)
                follows[bone->mWeights[w].mVertexId].push_back({(uint32_t)m.bones.size() - 1, bone->mWeights[w].mWeight});
    }
    uint32_t whole = UINT32_MAX; // the bone for corners without one: the node itself
    const ColorMap &picture = pictures[mesh->mMaterialIndex];
    const Material &mat = m.materials[mesh->mMaterialIndex];
    const bool painted = !picture.px.empty() && mesh->HasTextureCoords(0);
    for (unsigned v = 0; v < mesh->mNumVertices; v++) {
        auto &f = follows[v];
        if (f.empty()) {
            if (whole == UINT32_MAX) {
                whole = (uint32_t)m.bones.size();
                m.bones.push_back({part, aiMatrix4x4()});
            }
            f.push_back({whole, 1});
        }
        float sum = 0;
        for (auto &i : f)
            sum += i.weight;
        Corner c;
        c.first = (uint32_t)m.influences.size(), c.count = (uint32_t)f.size();
        for (auto &i : f)
            m.influences.push_back({i.bone, i.weight / sum});
        const aiVector3D &p = mesh->mVertices[v];
        const aiVector3D n = mesh->HasNormals() ? mesh->mNormals[v] : aiVector3D(0, 1, 0);
        c.pos[0] = p.x, c.pos[1] = p.y, c.pos[2] = p.z;
        c.normal[0] = n.x, c.normal[1] = n.y, c.normal[2] = n.z;
        m.corners.push_back(c);

        uint32_t color = 0;
        if (painted || mesh->HasVertexColors(0)) {
            aiColor3D k(1, 1, 1);
            if (painted) // y goes down in the picture, and Assimp turned it up
                k = picture.at(mesh->mTextureCoords[0][v].x, 1 - mesh->mTextureCoords[0][v].y, std::max(1, picture.w / 512));
            if (mesh->HasVertexColors(0)) {
                const aiColor4D &q = mesh->mColors[0][v];
                k.r *= q.r, k.g *= q.g, k.b *= q.b;
            }
            auto byte = [](float x) { return (uint32_t)std::lround(std::clamp(x, 0.f, 1.f) * 255); };
            color = 1 + byte(toScreen(k.r)) + 256 * byte(toScreen(k.g)) + 65536 * byte(toScreen(k.b)); // times the material's
            color = std::min(color, 16777216u); // what a SINGLE can hold exactly
        }
        m.colors.push_back((float)color);
    }
    const bool placed = !painted && !mesh->HasVertexColors(0) && mesh->HasTextureCoords(0);
    if (placed) {
        float u = 1e9f, v = 1e9f;
        for (unsigned i = 0; i < mesh->mNumVertices; i++)
            u = std::min(u, mesh->mTextureCoords[0][i].x), v = std::min(v, mesh->mTextureCoords[0][i].y);
        for (unsigned i = 0; i < mesh->mNumVertices; i++)
            m.colors[base + i] = place(mesh->mTextureCoords[0][i].x - std::floor(u), mesh->mTextureCoords[0][i].y - std::floor(v));
    }
    for (unsigned f = 0; f < mesh->mNumFaces; f++)
        if (mesh->mFaces[f].mNumIndices == 3) {
            const unsigned *i = mesh->mFaces[f].mIndices;
            m.triangles.push_back({{base + (int32_t)i[0], base + (int32_t)i[1], base + (int32_t)i[2]}, (int32_t)mesh->mMaterialIndex, placed ? 3.f : 1.f});
        }
}

inline void readClips(Model &m) {
    for (unsigned i = 0; i < m.scene->mNumAnimations; i++) {
        const aiAnimation *a = m.scene->mAnimations[i];
        Clip c;
        c.name = a->mName.C_Str();
        c.ticks = std::max(a->mDuration, 1e-6);
        c.rate = a->mTicksPerSecond > 0 ? a->mTicksPerSecond : 25;
        c.of.assign(m.parts.size(), nullptr);
        for (unsigned k = 0; k < a->mNumChannels; k++) {
            int part = findPart(m, a->mChannels[k]->mNodeName);
            if (part >= 0)
                c.of[part] = a->mChannels[k];
        }
        m.clips.push_back(std::move(c));
    }
}

//--- Poses ---------------------------------------------------------------------
struct Place { // of one part, to its parent
    aiVector3D move, scale;
    aiQuaternion turn;
};

// The two keys around a time, and how far it is between them
template <typename Key> inline float between(const Key *keys, unsigned n, double t, unsigned &i) {
    auto it = std::upper_bound(keys, keys + n, t, [](double v, const Key &k) { return v < k.mTime; });
    i = it == keys ? 0 : (unsigned)(it - keys) - 1;
    if (i + 1 >= n || t <= keys[i].mTime)
        return 0;
    return (float)((t - keys[i].mTime) / (keys[i + 1].mTime - keys[i].mTime));
}

inline void placesAt(const Model &m, int32_t clip, double seconds, std::vector<Place> &out) {
    out.resize(m.parts.size());
    const Clip *c = clip >= 0 && clip < (int32_t)m.clips.size() ? &m.clips[clip] : nullptr;
    double t = 0;
    if (c) {
        t = std::fmod(seconds * c->rate, c->ticks);
        if (t < 0)
            t += c->ticks;
    }
    for (size_t p = 0; p < m.parts.size(); p++) {
        Place &o = out[p];
        m.parts[p].node->mTransformation.Decompose(o.scale, o.turn, o.move);
        const aiNodeAnim *a = c ? c->of[p] : nullptr;
        if (!a)
            continue;
        unsigned i;
        if (a->mNumPositionKeys) {
            float f = between(a->mPositionKeys, a->mNumPositionKeys, t, i);
            o.move = a->mPositionKeys[i].mValue;
            if (f > 0)
                o.move += (a->mPositionKeys[i + 1].mValue - o.move) * f;
        }
        if (a->mNumScalingKeys) {
            float f = between(a->mScalingKeys, a->mNumScalingKeys, t, i);
            o.scale = a->mScalingKeys[i].mValue;
            if (f > 0)
                o.scale += (a->mScalingKeys[i + 1].mValue - o.scale) * f;
        }
        if (a->mNumRotationKeys) {
            float f = between(a->mRotationKeys, a->mNumRotationKeys, t, i);
            o.turn = a->mRotationKeys[i].mValue;
            if (f > 0)
                aiQuaternion::Interpolate(o.turn, a->mRotationKeys[i].mValue, a->mRotationKeys[i + 1].mValue, f);
            o.turn.Normalize();
        }
    }
}

// Rows of the matrix which takes a point of the file to the scene
inline aiMatrix4x4 standing(const Model &m, float x, float y, float z, float turned, float size) {
    const float s = size * m.unit, a = turned * .0174532925f, c = std::cos(a) * s, n = std::sin(a) * s;
    // turned clockwise from above, as ph.yaw is
    aiMatrix4x4 turn(c, n, 0, x, -n, c, 0, y, 0, 0, s, z, 0, 0, 0, 1);
    if (m.zUp)
        return turn;
    return turn * aiMatrix4x4(1, 0, 0, 0, 0, 0, -1, 0, 0, 1, 0, 0, 0, 0, 0, 1);
}

// What skin.glsl needs of a bone with dual quaternions: how it turns, how it moves, and its size.
// The same as TSDualQuat in TorquePhoton (ts/tsDualQuat.h, Copyright (c) 2026 Matthew A Motsinger).
inline void toDualQuat(const aiMatrix4x4 &m, float *out) {
    aiVector3D c0(m.a1, m.b1, m.c1), c1(m.a2, m.b2, m.c2), c2(m.a3, m.b3, m.c3);
    float s = (c0.Length() + c1.Length() + c2.Length()) / 3;
    std::memset(out, 0, 48);
    out[3] = 1;
    out[8] = 1;
    if (!(s > 0))
        return;
    if ((c0 ^ c1) * c2 < 0)
        s = -s;
    aiQuaternion q(aiMatrix3x3(m.a1 / s, m.a2 / s, m.a3 / s, m.b1 / s, m.b2 / s, m.b3 / s, m.c1 / s, m.c2 / s, m.c3 / s));
    q.Normalize();
    const float x = m.a4 * .5f, y = m.b4 * .5f, z = m.c4 * .5f;
    out[0] = q.x, out[1] = q.y, out[2] = q.z, out[3] = q.w;
    out[4] = x * q.w + (y * q.z - z * q.y);
    out[5] = y * q.w + (z * q.x - x * q.z);
    out[6] = z * q.w + (x * q.y - y * q.x);
    out[7] = -(x * q.x + y * q.y + z * q.z);
    out[8] = s;
}

inline void pose(const Model &m, int32_t clip, double seconds, int32_t clip2, double seconds2, float mix, bool dual, const aiMatrix4x4 &stand,
                 float *out) {
    static thread_local std::vector<Place> one, two;
    static thread_local std::vector<aiMatrix4x4> at;
    placesAt(m, clip, seconds, one);
    if (mix > 0) {
        placesAt(m, clip2, seconds2, two);
        for (size_t p = 0; p < one.size(); p++) {
            one[p].move += (two[p].move - one[p].move) * mix;
            one[p].scale += (two[p].scale - one[p].scale) * mix;
            aiQuaternion q = one[p].turn;
            aiQuaternion::Interpolate(one[p].turn, q, two[p].turn, mix);
            one[p].turn.Normalize();
        }
    }
    at.resize(m.parts.size());
    for (size_t p = 0; p < m.parts.size(); p++) {
        aiMatrix4x4 local(one[p].scale, one[p].turn, one[p].move);
        at[p] = (m.parts[p].parent < 0 ? stand : at[m.parts[p].parent]) * local;
    }
    for (size_t b = 0; b < m.bones.size(); b++) {
        const aiMatrix4x4 t = at[m.bones[b].node] * m.bones[b].offset;
        if (dual)
            toDualQuat(t, out + b * 12);
        else
            std::memcpy(out + b * 12, &t.a1, 48); // its first three rows
    }
}

//--- Skinning, as in skin.glsl ---------------------------------------------------
inline void skin(const Corner *in, int32_t n, const Influence *inf, const float *bones, bool dual, Skinned *out) {
    for (int32_t v = 0; v < n; v++) {
        const Corner &c = in[v];
        float p[3] = {0, 0, 0}, q[3] = {0, 0, 0};
        if (dual) {
            float r[4] = {0, 0, 0, 0}, d[4] = {0, 0, 0, 0}, scale = 0;
            const float *lead = bones + inf[c.first].bone * 12;
            for (uint32_t i = 0; i < c.count; i++) {
                const float *b = bones + inf[c.first + i].bone * 12, w = inf[c.first + i].weight;
                const float side = b[0] * lead[0] + b[1] * lead[1] + b[2] * lead[2] + b[3] * lead[3] < 0 ? -w : w;
                for (int k = 0; k < 4; k++)
                    r[k] += b[k] * side, d[k] += b[4 + k] * side;
                scale += b[8] * w;
            }
            const float len = std::max(std::sqrt(r[0] * r[0] + r[1] * r[1] + r[2] * r[2] + r[3] * r[3]), 1e-8f);
            aiVector3D real(r[0] / len, r[1] / len, r[2] / len), dl(d[0] / len, d[1] / len, d[2] / len);
            const float rw = r[3] / len, dw = d[3] / len;
            aiVector3D from(c.pos[0] * scale, c.pos[1] * scale, c.pos[2] * scale), nn(c.normal[0], c.normal[1], c.normal[2]);
            aiVector3D t = (dl * rw - real * dw + (real ^ dl)) * 2.f;
            aiVector3D o = from + (real ^ ((real ^ from) + from * rw)) * 2.f + t;
            aiVector3D m = (nn + (real ^ ((real ^ nn) + nn * rw)) * 2.f) * (scale < 0 ? -1.f : 1.f);
            p[0] = o.x, p[1] = o.y, p[2] = o.z, q[0] = m.x, q[1] = m.y, q[2] = m.z;
        } else
            for (uint32_t i = 0; i < c.count; i++) {
                const float *b = bones + inf[c.first + i].bone * 12, w = inf[c.first + i].weight;
                for (int k = 0; k < 3; k++, b += 4) {
                    p[k] += (b[0] * c.pos[0] + b[1] * c.pos[1] + b[2] * c.pos[2] + b[3]) * w;
                    q[k] += (b[0] * c.normal[0] + b[1] * c.normal[1] + b[2] * c.normal[2]) * w;
                }
            }
        const float len = std::sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2]);
        for (int k = 0; k < 3; k++)
            out[v].pos[k] = p[k], out[v].normal[k] = len > 0 ? q[k] / len : q[k];
    }
}

} // namespace photon

//=== What models.bm calls =========================================================
// Addresses come as whole numbers, as _OFFSET is one

namespace photon {
// Makes a model of what the importer has read, and returns its number, or 0
inline int32_t finish(std::unique_ptr<Model> m, const std::string &folder, const std::string &kind) {
    if (!m->scene || !m->scene->mRootNode || !m->scene->HasMeshes()) {
        error() = m->importer.GetErrorString();
        if (error().empty())
            error() = "no triangles in it";
        return 0;
    }
    m->zUp = kind == "stl" || kind == "ply" || kind == "3ds"; // these come from programs with z up
    if (kind == "fbx") {
        double cm = 1;
        float f;
        if (m->scene->mMetaData && !m->scene->mMetaData->Get("UnitScaleFactor", cm) && m->scene->mMetaData->Get("UnitScaleFactor", f))
            cm = f;
        m->unit = (float)cm * .01f;
    }

    std::vector<ColorMap> pictures;
    addParts(*m, m->scene->mRootNode, -1);
    readMaterials(*m, folder, pictures);
    for (size_t p = 0; p < m->parts.size(); p++)
        for (unsigned i = 0; i < m->parts[p].node->mNumMeshes; i++)
            addMesh(*m, m->scene->mMeshes[m->parts[p].node->mMeshes[i]], (int)p, pictures);
    readClips(*m);
    if (m->triangles.empty()) {
        error() = "no triangles in it";
        return 0;
    }

    // how tall it is, as it stands
    std::vector<float> bones(m->bones.size() * 12);
    std::vector<Skinned> out(m->corners.size());
    pose(*m, -1, 0, -1, 0, 0, false, standing(*m, 0, 0, 0, 0, 1), bones.data());
    skin(m->corners.data(), (int32_t)m->corners.size(), m->influences.data(), bones.data(), false, out.data());
    float lo = 1e30f, hi = -1e30f;
    for (auto &c : out)
        lo = std::min(lo, c.pos[2]), hi = std::max(hi, c.pos[2]);
    m->low = lo, m->tall = hi - lo;
    models().push_back(std::move(m));
    return (int32_t)models().size();
}

inline std::unique_ptr<Model> begin() {
    auto m = std::make_unique<Model>();
    m->importer.SetPropertyBool(AI_CONFIG_IMPORT_FBX_PRESERVE_PIVOTS, false);
    m->importer.SetPropertyInteger(AI_CONFIG_PP_SBP_REMOVE, aiPrimitiveType_POINT | aiPrimitiveType_LINE);
    return m;
}
const unsigned HOW_TO_READ = aiProcess_Triangulate | aiProcess_JoinIdenticalVertices | aiProcess_GenSmoothNormals | aiProcess_SortByPType |
                             aiProcess_LimitBoneWeights | aiProcess_FindInvalidData;
} // namespace photon

// Reads a file and returns the model's number, 0 if it can't
inline int32_t pmLoad(const char *file) {
    auto m = photon::begin();
    m->scene = m->importer.ReadFile(file, photon::HOW_TO_READ);
    std::string name = file, folder, kind;
    size_t slash = name.find_last_of("/\\");
    if (slash != std::string::npos)
        folder = name.substr(0, slash + 1);
    kind = name.substr(name.find_last_of('.') + 1);
    std::transform(kind.begin(), kind.end(), kind.begin(), [](unsigned char c) { return (char)std::tolower(c); });
    return photon::finish(std::move(m), folder, kind);
}
// The same with a file which the program has in itself. kind is what its name would end with
inline int32_t pmLoadFrom(uintptr_t data, int32_t size, const char *kind) {
    auto m = photon::begin();
    m->scene = m->importer.ReadFileFromMemory((const void *)data, (size_t)size, photon::HOW_TO_READ, kind);
    return photon::finish(std::move(m), "", kind);
}

inline const char *pmError() { return photon::error().c_str(); }

// How many of something: 0 corners, 1 triangles, 2 bones, 3 influences, 4 materials, 5 clips
inline int32_t pmCount(int32_t id, int32_t what) {
    photon::Model *m = photon::get(id);
    if (!m)
        return 0;
    const size_t n[] = {m->corners.size(), m->triangles.size(), m->bones.size(), m->influences.size(), m->materials.size(), m->clips.size()};
    return what >= 0 && what < 6 ? (int32_t)n[what] : 0;
}

// Where the corners (0) and influences (3) are, for the graphics card
inline intptr_t pmData(int32_t id, int32_t what) {
    photon::Model *m = photon::get(id);
    return !m ? 0 : what == 0 ? (intptr_t)m->corners.data() : (intptr_t)m->influences.data();
}

inline float pmTall(int32_t id) {
    photon::Model *m = photon::get(id);
    return m ? m->tall : 0;
}
inline float pmLow(int32_t id) {
    photon::Model *m = photon::get(id);
    return m ? m->low : 0;
}
inline const char *pmClipName(int32_t id, int32_t clip) {
    photon::Model *m = photon::get(id);
    return m && clip >= 0 && clip < (int32_t)m->clips.size() ? m->clips[clip].name.c_str() : "";
}
inline float pmClipLength(int32_t id, int32_t clip) {
    photon::Model *m = photon::get(id);
    return m && clip >= 0 && clip < (int32_t)m->clips.size() ? (float)(m->clips[clip].ticks / m->clips[clip].rate) : 0;
}
// r, g, b, rough, metal and the glow's r, g, b
inline float pmMaterial(int32_t id, int32_t material, int32_t which) {
    photon::Model *m = photon::get(id);
    return m && material >= 0 && material < (int32_t)m->materials.size() ? (&m->materials[material].r)[which] : 0;
}

inline const char *pmMaterialName(int32_t id, int32_t material) {
    photon::Model *m = photon::get(id);
    return m && material >= 0 && material < (int32_t)m->materials.size() ? m->materials[material].name.c_str() : "";
}

inline void pmPose(int32_t id, int32_t clip, double seconds, int32_t clip2, double seconds2, float mix, int32_t dual, float x, float y, float z,
                   float turned, float size, float lean, uintptr_t bones) {
    if (photon::Model *m = photon::get(id)) {
        aiMatrix4x4 stand = photon::standing(*m, x, y, z, turned, size);
        if (lean != 0) { // around its middle
            const float a = lean * .0174532925f, c = std::cos(a), s = std::sin(a), up = (m->low + m->tall / 2) / m->unit;
            stand = stand * (m->zUp ? aiMatrix4x4(1, 0, 0, 0, 0, c, -s, s * up, 0, s, c, up - c * up, 0, 0, 0, 1)
                                    : aiMatrix4x4(1, 0, 0, 0, 0, c, s, up - c * up, 0, -s, c, s * up, 0, 0, 0, 1));
        }
        photon::pose(*m, clip, seconds, clip2, seconds2, mix, dual != 0, stand, (float *)bones);
    }
}

//--- Things which move as a whole ---
// A model of them has a bone for each, and the program says how the bones stand: phMoveTo in models.bm.

// An empty one. id: one which isn't needed any more, or 0
inline int32_t pmRigid(int32_t id) {
    using namespace photon;
    if (!get(id)) {
        models().push_back(std::make_unique<Model>());
        id = (int32_t)models().size();
    }
    Model &m = *get(id);
    m.corners.clear(), m.influences.clear(), m.triangles.clear(), m.bones.clear();
    return id;
}

// Three rows of four: where one is, how it's turned, and its size. on: the rows of what it's fixed to, or 0.
// turned as ph.yaw is, pitch with its front up, roll with its right side down. Not 0 if that's new.
inline int32_t pmStand(uintptr_t row, uintptr_t on, float x, float y, float z, float turned, float pitch, float roll, float size) {
    const float deg = .0174532925f, s = std::sin(turned * deg), c = std::cos(turned * deg), sp = std::sin(pitch * deg), cp = std::cos(pitch * deg),
                sr = std::sin(roll * deg), cr = std::cos(roll * deg);
    float m[12] = {(c * cr + s * sp * sr) * size, s * cp * size,  (c * sr - s * sp * cr) * size,  x,
                   (c * sp * sr - s * cr) * size, c * cp * size,  (-s * sr - c * sp * cr) * size, y,
                   -cp * sr * size,               sp * size,      cp * cr * size,                 z};
    if (on) {
        const float *o = (const float *)on;
        float n[12];
        for (int i = 0; i < 3; i++)
            for (int k = 0; k < 4; k++)
                n[i * 4 + k] = o[i * 4] * m[k] + o[i * 4 + 1] * m[4 + k] + o[i * 4 + 2] * m[8 + k] + (k == 3 ? o[i * 4 + 3] : 0);
        std::memcpy(m, n, 48);
    }
    if (std::memcmp(m, (void *)row, 48) == 0)
        return 0;
    std::memcpy((void *)row, m, 48);
    return -1;
}

// Adds an object's triangles (as in phThing) as one more thing, and writes them into phThing, too, where they stand now
inline void pmRigidAdd(int32_t id, uintptr_t from, int32_t n, uintptr_t row, uintptr_t to, int32_t firstCorner, int32_t actor) {
    using namespace photon;
    Model *m = get(id);
    if (!m)
        return;
    const float *w = (const float *)row;
    const auto put = [&](const float *p, float *o, bool way) {
        for (int k = 0; k < 3; k++, w += 4)
            o[k] = w[0] * p[0] + w[1] * p[1] + w[2] * p[2] + (way ? 0 : w[3]);
        w -= 12;
    };
    const uint32_t bone = (uint32_t)m->bones.size();
    m->bones.push_back({0, aiMatrix4x4()});
    m->influences.push_back({bone, 1});
    for (int32_t i = 0; i < n; i++) {
        const Thing &f = ((const Thing *)from)[i];
        Thing &t = ((Thing *)to)[i];
        t = f;
        put(f.a, t.a, false), put(f.b, t.b, true), put(f.c, t.c, true);
        const aiVector3D flat = (aiVector3D(f.b[0], f.b[1], f.b[2]) ^ aiVector3D(f.c[0], f.c[1], f.c[2])).NormalizeSafe();
        for (int k = 0; k < 3; k++) {
            Corner c;
            for (int j = 0; j < 3; j++) {
                c.pos[j] = f.a[j] + (k == 1 ? f.b[j] : k == 2 ? f.c[j] : 0);
                c.normal[j] = f.smooth == 1 || f.smooth == 3 ? f.n[k][j] : flat[j];
            }
            c.first = bone, c.count = 1;
            t.n[k][0] = (float)(firstCorner + (int32_t)m->corners.size()), t.n[k][1] = (float)actor, t.n[k][2] = 0;
            m->corners.push_back(c);
        }
        t.smooth = f.smooth > 1 ? 3.f : 1.f, t.kind = 4;
        m->triangles.push_back({{0, 0, 0}, (int32_t)f.mat});
    }
}

// Their rows as bones, as skin.glsl wants them
inline void pmRigidBones(uintptr_t rows, int32_t n, int32_t dual, uintptr_t bones) {
    const float *r = (const float *)rows;
    float *out = (float *)bones;
    if (!dual)
        std::memcpy(out, r, n * 48ul);
    else
        for (int32_t i = 0; i < n; i++, r += 12, out += 12)
            photon::toDualQuat(aiMatrix4x4(r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9], r[10], r[11], 0, 0, 0, 1), out);
}

inline void pmSkin(int32_t id, uintptr_t bones, int32_t dual, uintptr_t out) {
    if (photon::Model *m = photon::get(id))
        photon::skin(m->corners.data(), (int32_t)m->corners.size(), m->influences.data(), (const float *)bones, dual != 0, (photon::Skinned *)out);
}

// Writes a model's triangles into phThing. actor: a character's number, whose triangles keep the numbers of their corners
// in place of the normals until fill.glsl puts in the rest; or -1, and they stand still, posed by a clip.
inline void pmThings(int32_t id, uintptr_t to, int32_t firstMaterial, int32_t firstCorner, int32_t actor, int32_t clip, double seconds, float x, float y,
                     float z, float turned, float size) {
    using namespace photon;
    Model *m = get(id);
    if (!m)
        return;
    std::vector<float> bones(m->bones.size() * 12);
    std::vector<Skinned> at(m->corners.size());
    pose(*m, clip, seconds, -1, 0, 0, false, standing(*m, x, y, z, turned, size), bones.data());
    skin(m->corners.data(), (int32_t)m->corners.size(), m->influences.data(), bones.data(), false, at.data());
    Thing *t = (Thing *)to;
    for (const Triangle &tri : m->triangles) {
        const Skinned *c[3] = {&at[tri.corner[0]], &at[tri.corner[1]], &at[tri.corner[2]]};
        for (int k = 0; k < 3; k++) {
            t->a[k] = c[0]->pos[k], t->b[k] = c[1]->pos[k] - c[0]->pos[k], t->c[k] = c[2]->pos[k] - c[0]->pos[k];
            t->n[k][3] = m->colors[tri.corner[k]];
            if (actor >= 0)
                t->n[k][0] = (float)(firstCorner + tri.corner[k]), t->n[k][1] = (float)actor, t->n[k][2] = 0;
            else
                for (int j = 0; j < 3; j++)
                    t->n[k][j] = c[k]->normal[j];
        }
        t->mat = (float)(firstMaterial + tri.material), t->smooth = tri.smooth, t->kind = actor >= 0 ? 4.f : 0.f;
        t++;
    }
}

// Puts the moved corners into their triangles, as fill.glsl does. corners: three numbers and the triangle's place.
// Written plainly, as programs are often compiled without optimizations.
inline void pmFill(uintptr_t corners, int32_t n, uintptr_t skinned, uintptr_t things, uintptr_t before) {
    using namespace photon;
    const int32_t *w = (const int32_t *)corners;
    const Skinned *s = (const Skinned *)skinned;
    for (int32_t i = 0; i < n; i++, w += 4) {
        Thing *t = (Thing *)things + w[3];
        std::memcpy((float *)before + w[3] * 12, t, 48);
        const Skinned *a = s + w[0], *b = s + w[1], *c = s + w[2];
        const float x = a->pos[0], y = a->pos[1], z = a->pos[2];
        t->a[0] = x, t->a[1] = y, t->a[2] = z;
        t->b[0] = b->pos[0] - x, t->b[1] = b->pos[1] - y, t->b[2] = b->pos[2] - z;
        t->c[0] = c->pos[0] - x, t->c[1] = c->pos[1] - y, t->c[2] = c->pos[2] - z;
        std::memcpy(t->n[0], a->normal, 12);
        std::memcpy(t->n[1], b->normal, 12);
        std::memcpy(t->n[2], c->normal, 12);
    }
}

// Fits the boxes of the tree around what has moved, children first, as refit.glsl does
inline void pmRefit(uintptr_t list, int32_t n, uintptr_t things, uintptr_t nodes) {
    using namespace photon;
    Node *all = (Node *)nodes;
    const int32_t *which = (const int32_t *)list;
    for (int32_t i = 0; i < n; i++) {
        Node *o = all + which[i];
        const int first = (int)o->first, count = (int)o->count;
        if (count == 0) {
            const Node *l = all + first, *r = l + 1;
            for (int k = 0; k < 3; k++) {
                o->lo[k] = l->lo[k] < r->lo[k] ? l->lo[k] : r->lo[k];
                o->hi[k] = l->hi[k] > r->hi[k] ? l->hi[k] : r->hi[k];
            }
            continue;
        }
        const Thing *t = (const Thing *)things + first;
        for (int k = 0; k < 3; k++) {
            float lo = 1e30f, hi = -1e30f;
            for (int j = 0; j < count; j++) {
                const float a = t[j].a[k], b = t[j].b[k], c = t[j].c[k];
                const float low = b < c ? b : c, high = b > c ? b : c;
                const float l = low < 0 ? a + low : a, h = high > 0 ? a + high : a;
                lo = l < lo ? l : lo, hi = h > hi ? h : hi;
            }
            o->lo[k] = lo, o->hi[k] = hi;
        }
    }
}
