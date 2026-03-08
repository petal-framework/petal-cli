package commands;

import cli.Args;
import cli.Args.ParsedArgs;
import util.Logger;

class AddCommand {
	/** Adds a package to the project, resolving the latest compatible version. */
	public static function run(args: ParsedArgs): Void {
		var pkg = Args.getPositional(args, 0);

		if (pkg == null) {
			Logger.error("please specify a package: petal add <package>");
			return;
		}

		var version = Args.getFlag(args, "version");

		if (version != null) {
			Logger.info('adding $pkg@$version...');
		} else {
			Logger.info('adding $pkg (resolving latest compatible version)...');
		}

		Logger.info("(package registry not yet implemented)");
	}

	/** Updates one or all packages to their latest compatible versions. */
	public static function update(args: ParsedArgs): Void {
		var pkg = Args.getPositional(args, 0);

		if (pkg != null) {
			Logger.info('updating $pkg...');
		} else {
			Logger.info("updating all packages...");
		}

		Logger.info("(package registry not yet implemented)");
	}
}
