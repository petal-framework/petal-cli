package project;

/**
  Metadata for a discovered .petal file.
**/
typedef PetalFile = {
	/** Absolute path to the file. **/
	var path: String;
	/** Capitalized name of the component/page. **/
	var name: String;
	/** The URL route if this file is a page. **/
	var route: Null<String>;
	/** True if the file was found in a pages/ directory. **/
	var isPage: Bool;
}

/**
  A collection of discovered project files.
**/
typedef EnumeratedFiles = {
	/** List of Petal pages. **/
	var pages: Array<PetalFile>;
	/** List of Petal components. **/
	var components: Array<PetalFile>;
	/** List of standalone Haxe files. **/
	var haxeFiles: Array<String>;
}

/**
  Utility for discovering and categorizing source files in a Petal project.
**/
class FileEnumerator {
	/**
	  Recursively enumerates all Petal and Haxe source files starting from rootDir.

	  @param rootDir The source directory to scan (e.g., "src").
	  @return Categorized list of discovered files.
	**/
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
					var name = entry.substring(0, entry.lastIndexOf("."));
					if (name.length > 0) {
						name = name.charAt(0).toUpperCase() + name.substring(1);
					}
					
					var route: Null<String> = null;
					if (isPage) {
						var relative = fullPath.substring(rootDir.length);
						route = relative.substring(0, relative.lastIndexOf("."));
						if (StringTools.startsWith(route, "/pages/")) route = route.substring(7);
						else if (StringTools.startsWith(route, "\\pages\\")) route = route.substring(7);
						
						route = StringTools.replace(route, "\\", "/");
						
						if (route == "index" || StringTools.endsWith(route, "/index")) {
							route = route.substring(0, route.length - 5);
						}
						
						if (!StringTools.startsWith(route, "/")) route = "/" + route;
						if (route.length > 1 && StringTools.endsWith(route, "/")) route = route.substring(0, route.length - 1);
					}

					var file: PetalFile = {path: fullPath, name: name, route: route, isPage: isPage};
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

	static function isPotentialPage(rootDir: String, filePath: String): Bool {
		var relative = filePath.substr(rootDir.length);
		return StringTools.startsWith(relative, "/pages/") || StringTools.startsWith(relative, "\\pages\\");
	}
}
