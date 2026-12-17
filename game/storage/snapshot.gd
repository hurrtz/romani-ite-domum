extends RefCounted

func digest(data: PackedByteArray) -> PackedByteArray:
	var sha := HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(data)
	return sha.finish()

func decode(filename: String, ceiling: int) -> Dictionary:
	if not FileAccess.file_exists(filename):
		return {}
	var input := FileAccess.open(filename, FileAccess.READ)
	if not input or input.get_length() <= 32 or input.get_length() > ceiling:
		return {}
	var checksum := input.get_buffer(32)
	var body := input.get_buffer(input.get_length() - 32)
	input.close()
	if digest(body) != checksum:
		return {}
	var result = bytes_to_var(body)
	return result if result is Dictionary else {}

func write_checked(target: String, envelope: Dictionary, read_back: Callable) -> Error:
	var err := DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if err != OK:
		return err
	var tmp := target + ".tmp"
	var output := FileAccess.open(tmp, FileAccess.WRITE)
	if not output:
		return FileAccess.get_open_error()
	var body := var_to_bytes(envelope)
	output.store_buffer(digest(body))
	output.store_buffer(body)
	output.flush()
	output.close()
	if read_back.call(tmp).is_empty():
		return ERR_FILE_CORRUPT
	# Keep the latest valid snapshot available even across an interrupted rename.
	if not read_back.call(target).is_empty():
		err = DirAccess.rename_absolute(target, target + ".bak")
		if err != OK:
			return err
	return DirAccess.rename_absolute(tmp, target)
