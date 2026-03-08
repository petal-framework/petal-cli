package project;

typedef PetalFile = {
	var path: String;
	var isPage: Bool;
}

typedef EnumeratedFiles = {
	var pages: Array<PetalFile>;
	var components: Array<PetalFile>;
	var haxeFiles: Array<String>;
}

class FileEnumerator {
	/** Recursively enumerates all petal and haxe source files starting from rootDir. */
	public static function enumerate(rootDir: String): EnumeratedFiles {
		var result: EnumeratedFiles = {
			pages: [],
			components: [],
			haxeFiles: []
		};

		if (!sys.FileSystem.exists(rootDir) || !sys.FileSystem.isDirectory(rootDir))
			return result;

		walk(rootDir, rootDir, result);
		return result;
	}

	static function walk(rootDir: String, currentDir: String, result: EnumeratedFiles): Void {
		for (entry in sys.FileSystem.readDirectory(currentDir)) {
			var fullPath = '$currentDir/$entry';
			if (sys.FileSystem.isDirectory(fullPath)) {
				walk(rootDir, fullPath, result);
			} else {
				var ext = haxe.io.Path.extension(entry);
				if (ext == "petal") {
					var isPage = isPotentialPage(rootDir, fullPath);
					var file: PetalFile = {path: fullPath, isPage: isPage};
					if (isPage) {
						result.pages.push(file);
					} else {
						result.components.push(file);
					}
				} else if (ext == "hx") {
					result.haxeFiles.push(fullPath);
				}
			}
		}
	}

	/** Returns true if the file lives directly under a pages/ directory relative to the source root. */
	static function isPotentialPage(rootDir: String, filePath: String): Bool {
		var relative = filePath.substr(rootDir.length);
		return StringTools.startsWith(relative, "/pages/") || StringTools.startsWith(relative, "\\pages\\");
	}
}
