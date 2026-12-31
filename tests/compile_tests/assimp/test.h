#include <assimp/Importer.hpp>
#include <assimp/postprocess.h>
#include <assimp/scene.h>

static Assimp::Importer importer;

// Reads a model from memory and returns how many triangles it has, -1 if it can't be read
static int32_t load_model(char *data, int32_t size, char *kind) {
    const aiScene *scene = importer.ReadFileFromMemory(data, size, aiProcess_Triangulate | aiProcess_JoinIdenticalVertices, kind);
    if (!scene || !scene->HasMeshes())
        return -1;
    return scene->mMeshes[0]->mNumFaces;
}

static int32_t count_corners() { return importer.GetScene()->mMeshes[0]->mNumVertices; }
static float get_corner(int32_t corner, int32_t axis) { return importer.GetScene()->mMeshes[0]->mVertices[corner][axis]; }
static const char *load_error() { return importer.GetErrorString(); }
