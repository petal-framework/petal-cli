package commands;

import cli.Args.ParsedArgs;
import util.Logger;

class LintCommand {
	/** Lints all petal and haxe source files in the project. */
	public static function run(args: ParsedArgs): Void {
		Logger.info("linter not yet implemented.");
	}

	/** Starts the Petal language server for editor integration. */
	public static function runLsp(args: ParsedArgs): Void {
		Logger.info("LSP not yet implemented.");
	}
}
