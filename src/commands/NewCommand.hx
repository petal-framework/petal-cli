package commands;

import cli.Args;
import cli.Args.ParsedArgs;
import cli.Prompt;
import util.Logger;

class NewCommand {
	static final DEFAULT_TEMPLATE = "https://github.com/petal-framework/petal-template";
	static final NAME_PATTERN = ~/^[a-zA-Z][a-zA-Z0-9_-]*$/;

	/** Runs the interactive new project flow, optionally skipping prompts if args are provided. */
	public static function run(args: ParsedArgs): Void {
		var name = Args.getPositional(args, 0);

		if (name == null) {
			name = Prompt.ask("project name", "my-petal-app");
		}

		if (!NAME_PATTERN.match(name)) {
			Logger.error('invalid project name "$name" -- use letters, numbers, hyphens, and underscores, starting with a letter.');
			return;
		}

		if (sys.FileSystem.exists(name)) {
			Logger.error('directory "$name" already exists.');
			return;
		}

		var templateUrl = Args.getFlag(args, "template", DEFAULT_TEMPLATE);

		Logger.info('creating project "$name" from template...');

		var exitCode = Sys.command('git', ["clone", templateUrl, name]);

		if (exitCode != 0) {
			Logger.error("failed to clone template -- make sure git is installed and the template repo is accessible.");
			return;
		}

		deleteDirectory('$name/.git');
		replaceInDirectory(name, "petal-template", name);

		Logger.success('project "$name" created!');
		Sys.println('');
		Sys.println('  cd $name');
		Sys.println('  petal run web');
		Sys.println('');
	}

	/** Recursively deletes a directory and all its contents. */
	static function deleteDirectory(path: String): Void {
		if (!sys.FileSystem.exists(path))
			return;
		for (entry in sys.FileSystem.readDirectory(path)) {
			var fullPath = '$path/$entry';
			if (sys.FileSystem.isDirectory(fullPath)) {
				deleteDirectory(fullPath);
			} else {
				sys.FileSystem.deleteFile(fullPath);
			}
		}
		sys.FileSystem.deleteDirectory(path);
	}

	/** Recursively replaces a string in all files within a directory. */
	static function replaceInDirectory(dir: String, from: String, to: String): Void {
		for (entry in sys.FileSystem.readDirectory(dir)) {
			var fullPath = '$dir/$entry';
			if (sys.FileSystem.isDirectory(fullPath)) {
				replaceInDirectory(fullPath, from, to);
			} else {
				replaceInFile(fullPath, from, to);
			}
		}
	}

	/** Replaces a string in a single file, skipping it silently on read errors (e.g. binary files). */
	static function replaceInFile(path: String, from: String, to: String): Void {
		try {
			var content = sys.io.File.getContent(path);
			if (content.indexOf(from) == -1)
				return;
			sys.io.File.saveContent(path, StringTools.replace(content, from, to));
		} catch (e: Dynamic) {}
	}
}
