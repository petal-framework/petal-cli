package util;

import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
import sys.io.Process;

/**
  Manages external tool binaries and libraries by downloading
  them on-demand to a persistent local directory.
**/
class ToolManager {
	static var _petalDir: Null<String> = null;

	/**
	  Returns the absolute path to the Petal runtime source directory.
	  
	  @return The path to the runtime source.
	**/
	public static function getRuntimePath(): String {
		var envPath = Sys.getEnv("PETAL_RUNTIME_DIR");
		if (envPath != null && FileSystem.exists(envPath)) {
			return envPath;
		}

		var exeDir = Path.directory(Sys.programPath());
		var devPath = Path.join([exeDir, "..", "..", "petal-runtime", "src"]);
		if (FileSystem.exists(devPath)) {
			return devPath;
		}
		
		var devPath2 = Path.join([Sys.getCwd(), "..", "petal-runtime", "src"]);
		if (FileSystem.exists(devPath2)) {
			return devPath2;
		}

		var version = "main";
		var runtimeDir = Path.join([getPetalDir(), "runtime", version]);
		var srcPath = Path.join([runtimeDir, "src"]);

		if (FileSystem.exists(srcPath)) {
			return srcPath;
		}

		Logger.info('Petal runtime not found. Downloading...');
		if (!FileSystem.exists(runtimeDir)) {
			FileSystem.createDirectory(runtimeDir);
		}

		downloadRuntime(runtimeDir, version);

		return srcPath;
	}

	static function downloadRuntime(destDir: String, version: String) {
		var url = 'https://github.com/petal-framework/petal/archive/refs/heads/$version.tar.gz';
		var tgzPath = Path.join([destDir, "runtime.tar.gz"]);

		Logger.info('Downloading runtime from $url...');
		var exitCode = Sys.command("curl", ["-Lfo", tgzPath, url]);
		if (exitCode != 0) {
			throw 'Failed to download runtime from $url';
		}

		Logger.info('Extracting runtime...');
		var tarArgs = ["-xzf", tgzPath, "-C", destDir, "--strip-components=1"];
		exitCode = Sys.command("tar", tarArgs);
		
		if (exitCode != 0) {
			Sys.command("tar", ["-xzf", tgzPath, "-C", destDir]);
		}

		FileSystem.deleteFile(tgzPath);
	}

	/**
	  Returns the absolute path to a tool binary. If the tool is not present,
	  it will be downloaded and extracted for the current platform.

	  @param name    The name of the tool (e.g., "esbuild").
	  @param version The version string.
	  @return The path to the executable binary.
	**/
	public static function getToolPath(name: String, version: String): String {
		var toolDir = Path.join([getPetalDir(), "tools", name, version]);
		var binName = (Sys.systemName() == "Windows") ? '$name.exe' : name;
		var binPath = Path.join([toolDir, binName]);

		if (FileSystem.exists(binPath)) {
			return binPath;
		}

		Logger.info('Tool $name $version not found. Downloading...');
		if (!FileSystem.exists(toolDir)) {
			FileSystem.createDirectory(toolDir);
		}

		if (name == "esbuild") {
			downloadEsbuild(toolDir, version);
		} else {
			throw 'Unknown tool: $name';
		}

		if (!FileSystem.exists(binPath)) {
			throw 'Failed to download or extract $name $version';
		}

		if (Sys.systemName() != "Windows") {
			Sys.command("chmod", ["+x", binPath]);
		}

		return binPath;
	}

	static function downloadEsbuild(destDir: String, version: String) {
		var pkg = getEsbuildPackage();
		var url = 'https://registry.npmjs.org/@esbuild/$pkg/-/$pkg-$version.tgz';
		var tgzPath = Path.join([destDir, "download.tgz"]);

		Logger.info('Downloading $url...');
		var exitCode = Sys.command("curl", ["-fo", tgzPath, url]);
		if (exitCode != 0) {
			throw 'Failed to download esbuild from $url';
		}

		var binName = (Sys.systemName() == "Windows") ? "esbuild.exe" : "esbuild";
		var entry = 'package/bin/$binName';
		
		Logger.info('Extracting $binName...');
		var tarArgs = ["-xzf", tgzPath, "-C", destDir, entry];
		exitCode = Sys.command("tar", tarArgs);
		
		if (exitCode != 0) {
			throw 'Failed to extract $binName from $tgzPath';
		}

		var extractedPath = Path.join([destDir, "package", "bin", binName]);
		var finalPath = Path.join([destDir, binName]);
		File.copy(extractedPath, finalPath);

		FileSystem.deleteFile(tgzPath);
		deleteRecursive(Path.join([destDir, "package"]));
	}

	static function getEsbuildPackage(): String {
		var os = Sys.systemName();
		var arch = getArch();

		return switch (os) {
			case "Windows":
				(arch == "arm64") ? "win32-arm64" : "win32-x64";
			case "Mac":
				(arch == "arm64") ? "darwin-arm64" : "darwin-x64";
			case "Linux":
				(arch == "arm64") ? "linux-arm64" : "linux-x64";
			case _:
				throw 'Unsupported OS for esbuild: $os';
		};
	}

	static function getArch(): String {
		if (Sys.systemName() == "Windows") {
			var arch = Sys.getEnv("PROCESSOR_ARCHITECTURE");
			if (arch == "ARM64") return "arm64";
			return "x64";
		} else {
			var p = new Process("uname", ["-m"]);
			var out = StringTools.trim(p.stdout.readAll().toString());
			p.close();
			if (out == "arm64" || out == "aarch64") return "arm64";
			return "x64";
		}
	}

	static function getPetalDir(): String {
		if (_petalDir != null) return _petalDir;

		var home = Sys.getEnv(Sys.systemName() == "Windows" ? "USERPROFILE" : "HOME");
		
		_petalDir = switch (Sys.systemName()) {
			case "Windows":
				var appData = Sys.getEnv("APPDATA");
				(appData != null) ? Path.join([appData, "petal"]) : Path.join([home, ".petal"]);
			case "Mac":
				Path.join([home, "Library", "Application Support", "petal"]);
			case "Linux":
				var dataHome = Sys.getEnv("XDG_DATA_HOME");
				(dataHome != null) ? Path.join([dataHome, "petal"]) : Path.join([home, ".local", "share", "petal"]);
			case _:
				Path.join([home, ".petal"]);
		};

		if (!FileSystem.exists(_petalDir)) {
			FileSystem.createDirectory(_petalDir);
		}

		return _petalDir;
	}

	static function deleteRecursive(path: String) {
		if (FileSystem.isDirectory(path)) {
			for (entry in FileSystem.readDirectory(path)) {
				deleteRecursive(Path.join([path, entry]));
			}
			FileSystem.deleteDirectory(path);
		} else {
			FileSystem.deleteFile(path);
		}
	}
}
