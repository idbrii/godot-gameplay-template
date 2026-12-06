@tool
extends EditorImportPlugin


func _get_importer_name():
    return "com.idbrii.kenney-spritesheet"


func _get_visible_name():
    return "Kenney Spritesheet"


func _get_recognized_extensions():
    return ["xml"]


func _get_priority():
    return 0.5


func _get_import_order():
    # Need the png importer to run first so we can use its exported textures.
    return 1


func _get_save_extension():
    return "res"


func _get_resource_type():
    return "Resource"


func _get_import_options(path, _preset_index):
    var options := [
        {
            name = "destination_folder",
            default_value = path.get_basename(),
            property_hint = PROPERTY_HINT_DIR,
            #
            # TODO: description unsupported until godot-proposals#8398 is resolved.
            description =
            "Create an AtlasTexture in this directory for each image in the spritesheet.",
        },
        {
            name = "flip_ordering",
            default_value = false,
            #
            # TODO: description unsupported until godot-proposals#8398 is resolved.
            description =
            "If the names don't match images, check this to change the ordering. Some older spritesheets use y starting at the bottom.",
        },
    ]
    return options


func _get_option_visibility(_path, _option_name, _options):
    return true


func _import(source_xml_file, save_path, options, _platform_variants, gen_files):
    var atlas = read_kenney_sprite_sheet(source_xml_file)
    if not atlas:
        return ERR_FILE_NOT_FOUND
    var atlas_path = source_xml_file.get_base_dir() + "/" + atlas.image_name
    var xml_atlas = atlas_path
    if not FileAccess.file_exists(atlas_path):
        # Common to rename the png, so assume they also renamed the xml.
        atlas_path = source_xml_file.get_basename() + ".png"
    if not FileAccess.file_exists(atlas_path):
        var err_msg = (
            "kenney-spritesheet> Input xml [%s] specified missing atlas: [%s]"
            % [source_xml_file, xml_atlas]
        )
        if xml_atlas != atlas_path:
            err_msg += " and guessed alternative path [%s] did not exist." % atlas_path
        printerr(err_msg)
        print("kenney-spritesheet> Did you rename the png? The png and xml names must match.")
        return ERR_FILE_NOT_FOUND
    print("kenney-spritesheet> Importing atlas [%s] for xml [%s]" % [atlas_path, source_xml_file])

    var folder = options.destination_folder
    var folder_status = create_folder(folder)
    var created_new_folder = folder_status == OK

    # Pass the atlas image in as a reference. This wouldn't work if we were the loader for png.
    var spritesheet_tex = load(atlas_path) as Texture2D
    if not spritesheet_tex:
        printerr("kenney-spritesheet> Failed to load image file: " + atlas_path)
        return ERR_FILE_CANT_READ

    var result = create_all_atlas_textures(
        folder, spritesheet_tex, atlas.sprites, gen_files, options
    )
    if result == OK:
        # We save a dummy resource that is the owner of the created assets.
        result = ResourceSaver.save(Resource.new(), "%s.%s" % [save_path, _get_save_extension()])
        if result == OK and created_new_folder:
            # Godot 4.7 shows the new files immediately if the folder exists,
            # but if not, then we need to rescan. Not sure about older
            # versions.
            # Avoid unnecessary scanning because it often appears to reimport
            # which repeats our output.
            EditorInterface.get_resource_filesystem().scan()
    else:
        printerr("kenney-spritesheet> Failed to create atlas textures: " + error_string(result))
    return result


## Recursively creates folder path if it doesn't exist. Returns a status code.
func create_folder(folder) -> int:
    var dir := DirAccess.open("res://")
    var status = dir.make_dir_recursive(folder)
    if status != OK and status != ERR_ALREADY_EXISTS:
        printerr("kenney-spritesheet> Failed to create folder: " + folder)
    return status


func create_all_atlas_textures(
    folder: String,
    spritesheet_tex: Texture2D,
    sprite_list,
    gen_files: Array[String],
    options: Dictionary
):
    for sprite in sprite_list:
        var result = create_atlas_texture(folder, spritesheet_tex, sprite, gen_files, options)
        if result != OK:
            return result
    return OK


func create_atlas_texture(
    folder, spritesheet_tex: Texture2D, sprite, gen_files: Array[String], options: Dictionary
):
    var tex_path = "%s/%s.%s" % [folder, sprite.name.get_basename(), "tres"]
    var texture
    if ResourceLoader.exists(tex_path, "AtlasTexture"):
        texture = ResourceLoader.load(tex_path, "AtlasTexture")
    else:
        texture = AtlasTexture.new()

    var sprite_y = sprite.y
    if options.flip_ordering:
        sprite_y = spritesheet_tex.get_height() - sprite.y - sprite.height

    texture.atlas = spritesheet_tex
    texture.region = Rect2(sprite.x, sprite_y, sprite.width, sprite.height)
    texture.filter_clip = true  # Kenney has no padding, so this prevents adjacent image bleed.
    gen_files.push_back(tex_path)
    return save_resource(tex_path, texture)


func save_resource(tex_path, texture):
    var status = create_folder(tex_path.get_base_dir())
    if status != OK and status != ERR_ALREADY_EXISTS:
        printerr("kenney-spritesheet> Failed to save resource " + tex_path)
    else:
        status = ResourceSaver.save(texture, tex_path)
        if status != OK:
            printerr("kenney-spritesheet> Failed to save resource " + tex_path)
    return status


# Returns null or a Dictionary:
# {
#   image_name : String,   # Name of the atlas image (not a path)
#   sprites : Array[Dictionary], # Attributes of each SubTexture
# }
func read_kenney_sprite_sheet(xml_file):
    var parser = XMLParser.new()
    if OK != parser.open(xml_file):
        return null
    var read = parser.read()
    if read != OK:
        return null

    var atlas_image_name := ""
    var sprites = []
    while read != ERR_FILE_EOF:
        if parser.get_node_type() == XMLParser.NODE_ELEMENT:
            var node_name = parser.get_node_name()
            match node_name:
                "TextureAtlas":
                    atlas_image_name = parser.get_named_attribute_value("imagePath")

                "SubTexture":
                    var sprite = {}
                    sprite["name"] = parser.get_named_attribute_value("name")
                    sprite["x"] = float(parser.get_named_attribute_value("x"))
                    sprite["y"] = float(parser.get_named_attribute_value("y"))
                    sprite["width"] = float(parser.get_named_attribute_value("width"))
                    sprite["height"] = float(parser.get_named_attribute_value("height"))
                    sprites.append(sprite)

        read = parser.read()
    var atlas = {}
    atlas.sprites = sprites
    atlas.image_name = atlas_image_name
    return atlas
