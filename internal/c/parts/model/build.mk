# Assimp, which reads 3D models. Only built for programs with $ASSIMP.
#
# This is a part of Assimp 6.0.5: the importers named in ASSIMP_FORMATS, without the exporters.

ASSIMP_PATH := $(PATH_INTERNAL_C)/parts/model/assimp

ASSIMP_FORMATS := 3DS Collada FBX Obj Ply STL glTF2 glTFCommon

ASSIMP_SRCS := \
	$(foreach dir,Common PostProcessing CApi Geometry Material $(addprefix AssetLib/,$(ASSIMP_FORMATS)),$(wildcard $(ASSIMP_PATH)/code/$(dir)/*.cpp)) \
	$(ASSIMP_PATH)/contrib/pugixml/src/pugixml.cpp

ASSIMP_C_SRCS := \
	$(ASSIMP_PATH)/contrib/unzip/ioapi.c \
	$(ASSIMP_PATH)/contrib/unzip/unzip.c

ASSIMP_OBJS := $(ASSIMP_SRCS:.cpp=.o) $(ASSIMP_C_SRCS:.c=.o)

# What programs need to use it
ASSIMP_CXXFLAGS := -I$(ASSIMP_PATH)/include -I$(ASSIMP_PATH)/contrib

ASSIMP_BUILD_FLAGS := \
	-O2 -w \
	-I$(ASSIMP_PATH)/include \
	-I$(ASSIMP_PATH) \
	-I$(ASSIMP_PATH)/code \
	-I$(ASSIMP_PATH)/contrib \
	-I$(ASSIMP_PATH)/contrib/miniz_as_zlib \
	-I$(ASSIMP_PATH)/contrib/pugixml/src \
	-I$(ASSIMP_PATH)/contrib/rapidjson/include \
	-I$(ASSIMP_PATH)/contrib/unzip \
	-I$(ASSIMP_PATH)/contrib/utf8cpp/source \
	-DASSIMP_BUILD_NO_EXPORT \
	-DASSIMP_BUILD_NO_OWN_ZLIB \
	-DNOUNCRYPT \
	-DRAPIDJSON_HAS_STDSTRING=1 \
	-DRAPIDJSON_NOMEMBERITERATORCLASS \
	$(foreach format,3D 3MF AC AMF ASE ASSBIN B3D BLEND BVH C4D COB CSM DXF GLTF1 HMP IFC IQM IRR IRRMESH LWO LWS M3D MD2 MD3 MD5 MDC MDL MMD MS3D NDO NFF OFF OGRE OPENGEX PMX Q3BSP Q3D RAW SIB SMD STEP TERRAGEN USD VRML X X3D XGL,-DASSIMP_BUILD_NO_$(format)_IMPORTER)

$(ASSIMP_PATH)/%.o: $(ASSIMP_PATH)/%.cpp
	$(CXX) $(CXXFLAGS) -std=gnu++17 $(ASSIMP_BUILD_FLAGS) $< -c -o $@

$(ASSIMP_PATH)/%.o: $(ASSIMP_PATH)/%.c
	$(CC) $(CFLAGS) $(ASSIMP_BUILD_FLAGS) $< -c -o $@

ASSIMP_LIB := $(ASSIMP_PATH)/assimp.a

$(ASSIMP_LIB): $(ASSIMP_OBJS)
	$(AR) rcs $@ $(ASSIMP_OBJS)

CLEAN_LIST += $(ASSIMP_LIB) $(ASSIMP_OBJS)
