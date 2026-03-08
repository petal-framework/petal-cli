package commands;

import cli.Args;
import cli.Args.ParsedArgs;
import project.FileEnumerator;
import project.PetalParser;
import util.Logger;

class BuildCommand {
	/** Builds the project for the given target, optionally in release mode. */
	public static function run(args: ParsedArgs): Void {
		var target = Args.getPositional(args, 0);

		if (target == null) {
			Logger.error("please specify a target: petal build <target>");
			Logger.info("run `petal help` to see available targets.");
			return;
		}

		if (!sys.FileSystem.exists("petal.json")) {
			Logger.warn("no petal.json found -- are you in a petal project directory?");
		}

		var isRelease = Args.hasFlag(args, "release");
		var mode = isRelease ? "release" : "debug";

		Logger.info('building $target ($mode)...');

		var files = FileEnumerator.enumerate("src");
		Logger.info('found ${files.pages.length} page(s), ${files.components.length} component(s), ${files.haxeFiles.length} haxe file(s)');

		for (page in files.pages) {
			Logger.info('  page      ${page.path}');
			var parsed = PetalParser.parseFile(page.path);
			if (parsed.script != null) {
				Logger.info('            ${parsed.script.length} chars of haxe script');
			}
			if (parsed.style != null) {
				Logger.info('            ${parsed.style.length} chars of css');
			}
		}

		for (comp in files.components) {
			Logger.info('  component ${comp.path}');
		}

		for (hx in files.haxeFiles) {
			Logger.info('  haxe      $hx');
		}

		Logger.info("(build pipeline not yet implemented)");
	}
}
